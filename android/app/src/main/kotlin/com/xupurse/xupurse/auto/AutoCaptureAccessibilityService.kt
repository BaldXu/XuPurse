package com.xupurse.xupurse.auto

import android.accessibilityservice.AccessibilityService
import android.accessibilityservice.AccessibilityService.ScreenshotResult
import android.accessibilityservice.AccessibilityService.TakeScreenshotCallback
import android.accessibilityservice.AccessibilityServiceInfo
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Rect
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.view.Display
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityManager
import android.view.accessibility.AccessibilityNodeInfo
import android.view.accessibility.AccessibilityWindowInfo
import com.xupurse.xupurse.MainActivity
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.io.FileOutputStream
import java.util.concurrent.Executors

/**
 * 自动记账：无障碍采集（节点文本 + 状态栏一键截图 OCR）。
 *
 * 设计要点（见 .hermes/plans/2026-12-09_auto-capture-plan.md 第 3 章）：
 * 1. **事件驱动，不做轮询**。窗口切换 / 内容变化触发，靠 debounce 等待页面稳定。
 * 2. **onAccessibilityEvent 里只做判定与投递**，节点树读取放到后台单线程，
 *    避免阻塞主线程（该回调有系统级超时判定，拖慢会连累整条无障碍通道）。
 * 3. **不写死 XPath**：只把「有文字的节点 + 类名 + 屏幕坐标」如实 dump 出来，
 *    字段解析（金额/商户/时间/单号）统一在 Dart 侧做，规则集中可测。
 * 4. **自动监听覆盖支付与主流电商 / 本地生活应用**：包名写进 serviceInfo
 *    并在回调里双重校验；名单见 [MONITOR_PACKAGES]。
 * 5. **截图 OCR 两条路**：用户点状态栏通知手动识别；以及节点树文字很少、
 *    重试后仍读不到金额时的自动 OCR 兜底（页面签名冷却 + 60 秒 3 次上限）。
 */
class AutoCaptureAccessibilityService : AccessibilityService() {

    companion object {
        /** 服务是否已连接（区分「权限已开」与「真的在跑」，两者不同）。 */
        @Volatile
        var connected: Boolean = false
            private set

        /**
         * 无障碍「权限」是否已开（与「服务是否连接」是两件事）。
         *
         * 不能用服务生命周期判断：进程被杀后服务不再连接，但权限仍然是开着的。
         * 先查系统已启用列表，再用 Settings.Secure 的字符串兜底——部分 ROM 的
         * getEnabledAccessibilityServiceList 只返回「已绑定」的服务。
         *
         * 前台服务启动前必须先过这一关：权限没了还挂常驻通知，会让用户误以为
         * 自动记账还在工作。
         */
        fun isPermissionEnabled(context: Context): Boolean {
            val expected = AutoCaptureAccessibilityService::class.java.name
            try {
                val am = context.getSystemService(Context.ACCESSIBILITY_SERVICE) as? AccessibilityManager
                val services = am?.getEnabledAccessibilityServiceList(
                    AccessibilityServiceInfo.FEEDBACK_ALL_MASK,
                )
                if (services != null) {
                    for (info in services) {
                        val si = info.resolveInfo?.serviceInfo ?: continue
                        if (si.packageName == context.packageName &&
                            sameServiceClass(si.name, expected)
                        ) {
                            return true
                        }
                    }
                }
            } catch (_: Throwable) {
                // 继续走 Settings.Secure 兜底
            }
            return try {
                val raw = Settings.Secure.getString(
                    context.contentResolver,
                    Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES,
                ) ?: return false
                raw.split(':').any { entry ->
                    val parts = entry.split('/')
                    parts.size == 2 &&
                        parts[0] == context.packageName &&
                        sameServiceClass(parts[1], expected)
                }
            } catch (_: Throwable) {
                false
            }
        }

        /** 允许 `.AutoCaptureXxx` 简写与全限定名两种写法（不同 ROM 写法不一致）。 */
        private fun sameServiceClass(actual: String?, expected: String): Boolean {
            if (actual == null) return false
            if (actual == expected) return true
            return actual.substringAfterLast('.') == expected.substringAfterLast('.')
        }

        /**
         * 自动监听范围：支付应用 + 主流电商 / 本地生活应用。
         *
         * 不再提供逐应用开关；名单与 Dart 侧 `kAutoCaptureTargets` 保持一致。
         * 其它应用仍可用状态栏「识别」走截图 OCR（一键识别不受此名单限制）。
         */
        val MONITOR_PACKAGES = setOf(
            "com.tencent.mm", // 微信
            "com.eg.android.AlipayGphone", // 支付宝
            "com.sankuai.meituan", // 美团
            "com.sankuai.meituan.takeoutnew", // 美团外卖
            "com.taobao.taobao", // 淘宝
            "com.jingdong.app.mall", // 京东
            "com.xunmeng.pinduoduo", // 拼多多
            "com.ss.android.ugc.aweme", // 抖音
            "com.taobao.idlefish", // 闲鱼
            "com.xingin.xhs", // 小红书
            "me.ele", // 饿了么
        )

        /** 最近一次收到目标应用事件的时间（心跳，仅用于状态页展示）。 */
        @Volatile
        var lastEventAt: Long = 0L
            private set

        /** 配置缓存：事件回调里不能每条都读 SharedPreferences。 */
        @Volatile
        private var enabledCache: Boolean = false

        /** 手动识别开关缓存（状态栏常驻入口 + 手动截图，独立于自动监测）。 */
        @Volatile
        private var screenCaptureEnabledCache: Boolean = false

        /** 截图是否走 AI 识别（由 Dart 算好「开关 + AI 可用 + 图片能力已验证」后下发）。 */
        @Volatile
        private var screenCaptureAiCache: Boolean = false

        private var instance: AutoCaptureAccessibilityService? = null

        /** 配置变更后由 MethodChannel 调用，立即生效（无需重启服务）。 */
        fun refreshConfig(context: Context) {
            enabledCache = AutoCaptureStore.isEnabled(context)
            screenCaptureEnabledCache = AutoCaptureStore.isScreenCaptureEnabled(context)
            screenCaptureAiCache = AutoCaptureStore.isScreenCaptureAiEnabled(context)
            instance?.applyMonitorPackages()
            instance?.reloadTemplateAnchors()
        }

        /**
         * 状态栏通知被点开：等状态栏收起、目标应用回到前台后截图 + OCR。
         *
         * 调用方是广播接收器，这里只做「取服务实例 + 延时调度」，不阻塞广播。
         */
        fun requestScreenCapture(context: Context) {
            if (!AutoCaptureStore.isScreenCaptureEnabled(context)) {
                AutoCaptureStore.noteRejected(
                    context,
                    "screen_capture_disabled",
                    System.currentTimeMillis(),
                )
                return
            }
            val service = instance
            if (service == null) {
                AutoCaptureStore.noteRejected(
                    context,
                    "service_not_connected",
                    System.currentTimeMillis(),
                )
                AutoCaptureTriggerService.updateText(context, "无障碍服务未连接，回 App 重新开启")
                return
            }
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) {
                AutoCaptureStore.noteRejected(
                    context,
                    "screenshot_unsupported",
                    System.currentTimeMillis(),
                )
                AutoCaptureStore.noteScreenCaptureResult(context, "系统版本不支持截图（需 Android 11+）")
                AutoCaptureTriggerService.updateText(context, "系统版本不支持截图（需 Android 11+）")
                return
            }
            // 通知按钮点击**不一定会收起**状态栏（MIUI 尤其如此）：先看焦点是不是
            // 还在 SystemUI，是的话按一次返回键把栏收起来，再等目标应用回到前台。
            service.main.postDelayed({
                if (service.isShadeOpen()) {
                    service.performGlobalAction(AccessibilityService.GLOBAL_ACTION_BACK)
                }
                service.main.postDelayed({ service.captureForTrigger(0) }, 400L)
            }, 120L)
        }

        // ---- 采集节奏与判定阈值（调参集中在这里） ----

        /** 页面内容静默多久算稳定。 */
        const val SETTLE_MS = 400L

        /** 最长等待（支付页有动画/倒计时会一直刷，不能无限等）。 */
        const val MAX_WAIT_MS = 1500L

        /** 同一页面（windowId + 文本签名）的冷却时间。 */
        const val PAGE_COOLDOWN_MS = 10_000L

        /** 节点树遍历上限：微信聊天页这类超大树的成本必须可控。 */
        const val MAX_NODES = 300
        const val MAX_DEPTH = 12

        /** 同一页面最多抓几次：空壳/金额后加载时补一次（支付宝 H5 常见）。 */
        const val MAX_ATTEMPTS = 2

        /** 第一次没抓到内容时的重试延迟。 */
        const val RETRY_DELAY_MS = 700L

        /**
         * 结果页/详情页的「强」特征：出现即基本可认定是交易页。
         *
         * 与「弱特征」分开的原因（2026-12-11 真机取证）：支付宝的
         * 「资金往来记录」聊天页里会出现「刘全转账给你」「¥1580.00」，
         * 只按「转账给」这种弱词判定会把聊天页当支付页，识别出一堆假账单。
         */
        val STRONG_KEYWORDS = listOf(
            "支付成功", "付款成功", "交易成功", "支付完成", "已支付", "付款金额",
            "收款成功", "收款到账", "转账成功", "收到转账",
            "退款成功", "已退款", "原路退回",
            "还款成功", "缴费成功", "充值成功", "提现成功", "扣款成功",
            "交易详情", "账单详情", "订单详情", "付款详情", "交易单号", "订单号",
            "订单编号",
        )

        /**
         * 聊天 / 会话页排除特征：命中 2 条以上直接判 `chat_page`。
         *
         * 支付宝的转账聊天页是自动记账最大的假阳性来源：页面里有金额、
         * 有「转账」字样，但那是历史消息，不是一笔新交易。
         */
        val CHAT_NOISE = listOf(
            "发送消息", "聊天设置", "资金往来记录", "灵感回复", "回个话",
            "表情", "语音", "通讯录", "消息列表", "加为好友", "聊天记录",
        )

        /** 金额形态：带币种符号，或「数字 + 元」。 */
        val AMOUNT_RE = Regex("[¥￥]\\s*\\d[\\d,]*(?:\\.\\d{1,2})?|\\d[\\d,]*(?:\\.\\d{1,2})?\\s*元")

        /** 带符号金额：账单详情页的主金额常常是不带 ¥ 的「-25.00」「+1,580.00」。 */
        val SIGNED_AMOUNT_RE = Regex("^[+\\-−＋－]\\s*[¥￥]?\\s*\\d[\\d,]*(?:\\.\\d{1,2})?$")

        /** 单号标签（出现即认为值得采集，即使金额没读出来）。 */
        val TXID_HINT_RE = Regex("(交易单号|订单编号|订单号|商户单号|流水号)")

        /** 整屏独立金额节点（`¥ 0.01` / `12.34`）：个人收款结果页只有这种形态。 */
        val STANDALONE_AMOUNT_RE = Regex("^[¥￥]\\s*\\d[\\d,]*(?:\\.\\d{1,2})?$")

        /** 结果页底部的按钮文案（配合独立金额一起判定）。 */
        val RESULT_BUTTON_TEXTS = setOf("完成", "返回", "返回首页", "查看账单", "账单详情", "查看详情")

        /** 个人收款/转账的对方昵称形态，如「小号（**鑫）」。 */
        val PERSONAL_NAME_RE = Regex("[（(]\\*{2}")
    }

    private val main = Handler(Looper.getMainLooper())

    /** 节点树读取 + 解析投递：单线程，天然串行，避免并发读窗口。 */
    private val worker = Executors.newSingleThreadExecutor()

    /** 一次「页面候选会话」：从窗口稳定开始，到读完节点树结束。 */
    private var sessionWindowId: Int = -1
    private var sessionFirstAt: Long = 0L
    private var sessionRunnable: Runnable? = null

    /** 页面级冷却：windowId + 文本签名 → 上次处理时间。 */
    private val recentPages = object : LinkedHashMap<String, Long>(16, 0.75f, true) {
        override fun removeEldestEntry(eldest: MutableMap.MutableEntry<String, Long>?): Boolean =
            size > 24
    }

    /** 自动 OCR 兜底的页面级冷却（包名 + 页面签名 → 上次尝试时间）。 */
    private val ocrFallbackPages = object : LinkedHashMap<String, Long>(16, 0.75f, true) {
        override fun removeEldestEntry(eldest: MutableMap.MutableEntry<String, Long>?): Boolean =
            size > 24
    }

    /** 自动 OCR 兜底的滚动窗口：60 秒内最多 3 次（异常保护，不是业务限流）。 */
    private val ocrFallbackTimes = java.util.ArrayDeque<Long>()

    /** 应用名缓存（包名 → 展示名）。 */
    private val labelCache = HashMap<String, String>()

    override fun onServiceConnected() {
        super.onServiceConnected()
        connected = true
        instance = this
        enabledCache = AutoCaptureStore.isEnabled(this)
        screenCaptureEnabledCache = AutoCaptureStore.isScreenCaptureEnabled(this)
        screenCaptureAiCache = AutoCaptureStore.isScreenCaptureAiEnabled(this)
        applyMonitorPackages()
        reloadTemplateAnchors()
    }

    override fun onUnbind(intent: android.content.Intent?): Boolean {
        connected = false
        instance = null
        cancelSession()
        return super.onUnbind(intent)
    }

    override fun onDestroy() {
        connected = false
        instance = null
        cancelSession()
        worker.shutdownNow()
        super.onDestroy()
    }

    override fun onInterrupt() {
        cancelSession()
    }

    /** 学习模板的锚点索引：包名 → 锚点文案列表（由 Dart 侧下发并持久化）。 */
    @Volatile
    private var templateAnchors: Map<String, List<String>> = emptyMap()

    private fun reloadTemplateAnchors() {
        val raw = AutoCaptureStore.templateAnchors(this)
        if (raw.isBlank()) {
            templateAnchors = emptyMap()
            return
        }
        templateAnchors = try {
            val arr = JSONArray(raw)
            val map = HashMap<String, List<String>>()
            for (i in 0 until arr.length()) {
                val obj = arr.optJSONObject(i) ?: continue
                val pkg = obj.optString("p").trim()
                if (pkg.isEmpty()) continue
                val anchorsArr = obj.optJSONArray("a") ?: continue
                val anchors = ArrayList<String>()
                for (j in 0 until anchorsArr.length()) {
                    val s = anchorsArr.optString(j).trim()
                    if (s.isNotEmpty()) anchors.add(s)
                }
                if (anchors.isNotEmpty()) map[pkg] = anchors
            }
            map
        } catch (_: Throwable) {
            emptyMap()
        }
    }

    /** 当前页面是否命中某个学习模板的锚点（命中一半以上）。 */
    private fun templateMatches(pkg: String, texts: Collection<String>): Boolean {
        val anchors = templateAnchors[pkg] ?: return false
        if (anchors.isEmpty()) return false
        val normalized = texts.map { it.replace(Regex("\\s+"), "").lowercase() }
        var hits = 0
        for (anchor in anchors) {
            val needle = anchor.replace(Regex("\\s+"), "").lowercase()
            if (needle.isNotEmpty() && normalized.any { it.contains(needle) }) hits++
        }
        return hits >= maxOf(1, (anchors.size + 1) / 2)
    }

    /**
     * 把监听包名写进 serviceInfo，系统层就不会投递名单外应用的事件。
     * 一键识别走截图 OCR，不受这个名单限制。
     */
    private fun applyMonitorPackages() {
        try {
            val info = serviceInfo ?: return
            info.packageNames = MONITOR_PACKAGES.toTypedArray()
            info.eventTypes = AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED or
                AccessibilityEvent.TYPE_WINDOW_CONTENT_CHANGED or
                AccessibilityEvent.TYPE_WINDOWS_CHANGED
            info.notificationTimeout = 200
            serviceInfo = info
        } catch (_: Throwable) {
            // 个别 ROM 上设置 serviceInfo 会抛异常：回调里仍有包名校验兜底。
        }
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        if (event == null) return
        if (!enabledCache) return

        val pkg = event.packageName?.toString() ?: return
        // 自动监听只覆盖名单内应用（双重校验，防止个别 ROM 无视 serviceInfo）。
        if (pkg !in MONITOR_PACKAGES) return

        lastEventAt = System.currentTimeMillis()

        when (event.eventType) {
            // 页面切换：开启一次候选会话。
            AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED,
            AccessibilityEvent.TYPE_WINDOWS_CHANGED -> {
                startSession(event.windowId, pkg)
            }
            // 内容变化：只用于刷新 debounce 计时；没有会话时不读节点树，
            // 除非事件本身带出了支付关键词（金额往往在页面打开后才刷出来）。
            AccessibilityEvent.TYPE_WINDOW_CONTENT_CHANGED -> {
                if (sessionWindowId == event.windowId) {
                    touchSession(pkg)
                } else if (eventTextLooksRelevant(event, pkg)) {
                    startSession(event.windowId, pkg)
                }
            }
        }
    }

    // ---------- 会话（debounce） ----------

    private fun startSession(windowId: Int, pkg: String) {
        if (sessionWindowId != windowId) {
            cancelSession()
            sessionWindowId = windowId
            sessionFirstAt = System.currentTimeMillis()
        }
        touchSession(pkg)
    }

    private fun touchSession(pkg: String) {
        sessionRunnable?.let { main.removeCallbacks(it) }
        val elapsed = System.currentTimeMillis() - sessionFirstAt
        // 页面已稳定 400ms 就抓；最长等 1.5s（支付页有动画/倒计时会一直刷）。
        val delay = if (elapsed >= MAX_WAIT_MS) 0L else SETTLE_MS
        val runnable = Runnable { fireSession(pkg) }
        sessionRunnable = runnable
        main.postDelayed(runnable, delay)
    }

    private fun cancelSession() {
        sessionRunnable?.let { main.removeCallbacks(it) }
        sessionRunnable = null
        sessionWindowId = -1
        sessionFirstAt = 0L
    }

    private fun fireSession(pkg: String) {
        sessionRunnable = null
        sessionWindowId = -1
        sessionFirstAt = 0L
        val firedAt = System.currentTimeMillis()
        worker.execute { capture(pkg, firedAt) }
    }

    // ---------- 采集 ----------

    private fun capture(pkg: String, firedAt: Long, attempt: Int = 0) {
        val roots = candidateRoots(pkg)
        if (roots.isEmpty()) {
            AutoCaptureStore.noteRejected(this, "root_unavailable", firedAt)
            AutoCaptureStore.noteSample(this, "root_unavailable", "", emptyList(), 0, lastWindowCount)
            retryCapture(pkg, attempt)
            return
        }

        // 支付宝会同时挂多个窗口：活动窗口常常只是个空白壳，文字在另一个窗口里。
        // 逐个读、取「读到文字最多」的那份，避免被空白壳窗口骗成 empty_tree。
        var snapshot: Snapshot? = null
        var scannedNodes = 0
        for (root in roots) {
            val snap = readSnapshot(root)
            scannedNodes += snap.nodeCount
            val current = snapshot
            if (current == null || snap.texts.size > current.texts.size) {
                snapshot = snap
            }
        }
        val best = snapshot ?: return

        if (best.texts.isEmpty()) {
            AutoCaptureStore.noteRejected(this, "empty_tree", firedAt)
            AutoCaptureStore.noteSample(
                this,
                "empty_tree",
                best.rootClass,
                emptyList(),
                scannedNodes,
                lastWindowCount,
            )
            retryCapture(pkg, attempt)
            return
        }

        val pageKey = pkg + "|" + best.signature
        val last = recentPages[pageKey]
        if (last != null && firedAt - last < PAGE_COOLDOWN_MS) {
            AutoCaptureStore.noteRejected(this, "cooldown", firedAt)
            return
        }

        val verdict = classify(pkg, best.texts)
        // 无论通过与否都留一份"最近页面"样本：真机调参全靠它判断
        // 是规则太窄，还是页面根本读不出节点。
        AutoCaptureStore.noteSample(
            this,
            if (verdict.looksLikeTransaction) "ok" else verdict.reason,
            best.rootClass,
            best.texts,
            best.nodeCount,
            lastWindowCount,
        )
        if (!verdict.looksLikeTransaction) {
            AutoCaptureStore.noteRejected(this, verdict.reason, firedAt)
            // H5 / 自绘支付结果页常常只在节点树里露出商户名，金额和「支付成功」
            // 都读不到（支付宝扫码付款页真机实测只剩一个商户名节点）。
            // 节点重试仍无结果时，自动截一张当前页面走本地 OCR 兜底。
            if (verdict.reason == "no_amount_no_txid" &&
                attempt + 1 >= MAX_ATTEMPTS &&
                best.texts.size <= 8 &&
                tryAutoOcrFallback(pkg, pageKey, firedAt)
            ) {
                return
            }
            // 只有「像支付页但金额还没出来」才值得再等一次：
            // H5 / 自绘结果页的金额常比标题晚几百毫秒渲染。
            if (verdict.reason == "no_amount_no_txid") retryCapture(pkg, attempt)
            return
        }

        recentPages[pageKey] = firedAt
        val displayMetrics = resources.displayMetrics
        val event = JSONObject().apply {
            put("id", java.util.UUID.randomUUID().toString())
            put("package", pkg)
            put("appLabel", appLabel(pkg))
            put("capturedAt", firedAt)
            put("status", "ok")
            put("windowTitle", best.windowTitle)
            put("windowClass", best.rootClass)
            put("w", displayMetrics.widthPixels)
            put("h", displayMetrics.heightPixels)
            put("texts", JSONArray(best.texts))
            put("nodes", best.nodes)
        }
        AutoCaptureStore.append(this, event)
        AutoCaptureStore.noteCaptured(this, firedAt)
    }

    /**
     * 空树 / 金额未渲染时的补抓。
     *
     * 只在还在同一目标应用时执行（重试时会重新按包名找窗口），最多
     * [MAX_ATTEMPTS] 次，不做轮询。
     */
    private fun retryCapture(pkg: String, attempt: Int) {
        if (attempt + 1 >= MAX_ATTEMPTS) return
        main.postDelayed({
            worker.execute {
                capture(pkg, System.currentTimeMillis(), attempt + 1)
            }
        }, RETRY_DELAY_MS)
    }

    /**
     * 自动 OCR 兜底：无障碍节点读不到金额时，截一张当前页面交给本地 OCR。
     *
     * 同一页面签名 10 秒内只试一次、滚动 60 秒最多 3 次；截图不落盘。
     * 仅在节点树文字很少（≤ 8 条）且重试后仍 `no_amount_no_txid` 时触发。
     */
    private fun tryAutoOcrFallback(
        pkg: String,
        pageKey: String,
        firedAt: Long,
    ): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) return false
        val last = ocrFallbackPages[pageKey]
        if (last != null && firedAt - last < PAGE_COOLDOWN_MS) return false
        while (
            ocrFallbackTimes.isNotEmpty() &&
            firedAt - ocrFallbackTimes.peekFirst() >= 60_000L
        ) {
            ocrFallbackTimes.pollFirst()
        }
        if (ocrFallbackTimes.size >= 3) return false
        ocrFallbackPages[pageKey] = firedAt
        ocrFallbackTimes.addLast(firedAt)
        main.postDelayed({
            if (!enabledCache) return@postDelayed
            try {
                takeScreenshot(
                    Display.DEFAULT_DISPLAY,
                    mainExecutor,
                    object : TakeScreenshotCallback {
                        override fun onSuccess(screenshot: ScreenshotResult) {
                            if (screenCaptureAiCache) {
                                // AI 识别开启：自动兜底也走 AI（不唤起 App，
                                // App 回前台后静默处理成待确认草稿）。
                                handleScreenCaptureShot(
                                    pkg,
                                    screenshot,
                                    firedAt,
                                    mode = "auto",
                                    launchApp = false,
                                )
                            } else {
                                handleScreenshot(pkg, screenshot, firedAt, manual = false)
                            }
                        }

                        override fun onFailure(errorCode: Int) {
                            AutoCaptureStore.noteRejected(
                                this@AutoCaptureAccessibilityService,
                                "screenshot_failed_$errorCode",
                                System.currentTimeMillis(),
                            )
                        }
                    },
                )
            } catch (_: Throwable) {
                AutoCaptureStore.noteRejected(this, "screenshot_failed", firedAt)
            }
        }, 120L)
        return true
    }

    // ---------- 状态栏一键识别（截图 + OCR） ----------

    /**
     * 找到当前前台的目标应用，然后截屏。
     *
     * 通知点击后状态栏要收起几百毫秒，这里做有限次重试（最多约 1.3s），
     * 拿不到目标应用就放弃并给一句通知反馈，不无限等。
     */
    private fun captureForTrigger(attempt: Int) {
        // 截图记账独立开关：自动监听总开关关着不影响这里。
        if (!screenCaptureEnabledCache) {
            AutoCaptureStore.noteRejected(
                this,
                "screen_capture_disabled",
                System.currentTimeMillis(),
            )
            AutoCaptureTriggerService.updateText(this, "截图记账已关闭")
            return
        }
        val pkg = currentForegroundPackage()
        // 任意应用都可识别；只跳过自己与仍是状态栏的瞬间。
        val unusable = pkg == null ||
            pkg == packageName ||
            pkg.contains("systemui", ignoreCase = true)
        if (unusable) {
            // HyperOS 收起状态栏要几百毫秒，这期间 rootInActiveWindow 还是 SystemUI。
            // 等足约 3 秒（12 × 250ms）再判定失败，别把「栏还没收完」当「不能识别」。
            if (attempt < 12) {
                main.postDelayed({ captureForTrigger(attempt + 1) }, 250L)
            } else {
                val seen = currentForegroundPackage()
                AutoCaptureStore.noteRejected(
                    this,
                    "not_target",
                    System.currentTimeMillis(),
                )
                AutoCaptureTriggerService.updateText(
                    this,
                    when {
                        seen?.contains("systemui", ignoreCase = true) == true ->
                            "状态栏没收起，再点一次「识别」"
                        seen == packageName ->
                            "请切到要识别的页面，再点状态栏「识别」"
                        else -> "当前页面无法识别，换个页面再点"
                    },
                )
            }
            return
        }

        val firedAt = System.currentTimeMillis()
        val targetPackage = pkg ?: return
        // 状态栏收起动画可能还没完全结束：再等 120ms 截图，避免截到半收起的通知栏。
        main.postDelayed({
            try {
                takeScreenshot(
                    Display.DEFAULT_DISPLAY,
                    mainExecutor,
                    object : TakeScreenshotCallback {
                        override fun onSuccess(screenshot: ScreenshotResult) {
                            if (screenCaptureAiCache) {
                                // AI 识别开启：压缩存临时文件 → 唤起 App 走 AI 理解。
                                handleScreenCaptureShot(
                                    targetPackage,
                                    screenshot,
                                    firedAt,
                                    mode = "manual",
                                    launchApp = true,
                                )
                            } else {
                                // 未开 AI 识别（或没配可用的 AI）：和以前一样走本机 OCR。
                                handleScreenshot(targetPackage, screenshot, firedAt)
                            }
                        }

                        override fun onFailure(errorCode: Int) {
                            AutoCaptureStore.noteRejected(
                                this@AutoCaptureAccessibilityService,
                                "screenshot_failed_$errorCode",
                                System.currentTimeMillis(),
                            )
                            AutoCaptureStore.noteScreenCaptureResult(
                                this@AutoCaptureAccessibilityService,
                                "截图失败（系统限制）",
                            )
                            AutoCaptureTriggerService.updateText(
                                this@AutoCaptureAccessibilityService,
                                "截图失败（系统限制），换个页面再点",
                            )
                        }
                    },
                )
            } catch (_: Throwable) {
                AutoCaptureStore.noteRejected(this, "screenshot_failed", firedAt)
            }
        }, 120L)
    }

    // ---------- 识屏记账·AI 识图（外部截图 → 临时文件 → App 内 AI 理解） ----------

    /**
     * 截屏只做压缩 + 写 cacheDir 临时文件，不在原生跑 OCR。
     *
     * 识别（图片 → 交易明细草稿）由 Dart 侧统一 AI 记账理解引擎完成，
     * 处理完成后临时文件立即删除。
     *
     * [mode]：manual = 用户点状态栏「识别」触发；auto = 自动监测读不到节点时兜底。
     * [launchApp]：手动识别要唤起 App 走确认页；自动兜底不打断用户，等 App 回前台静默处理。
     */
    private fun handleScreenCaptureShot(
        pkg: String,
        screenshot: ScreenshotResult,
        firedAt: Long,
        mode: String,
        launchApp: Boolean,
    ) {
        var bitmap: Bitmap? = null
        try {
            val buffer = screenshot.hardwareBuffer
            try {
                val hardware = Bitmap.wrapHardwareBuffer(buffer, screenshot.colorSpace)
                bitmap = hardware?.copy(Bitmap.Config.ARGB_8888, false)
                hardware?.recycle()
            } finally {
                buffer.close()
            }
        } catch (_: Throwable) {
            bitmap = null
        }
        val shot = bitmap
        if (shot == null) {
            AutoCaptureStore.noteRejected(this, "screenshot_decode_failed", firedAt)
            AutoCaptureStore.noteScreenCaptureResult(this, "截图解析失败")
            AutoCaptureTriggerService.updateText(this, "截图失败，请重试")
            return
        }
        worker.execute {
            try {
                savePendingScreenShot(pkg, shot, firedAt, mode, launchApp)
            } finally {
                shot.recycle()
            }
        }
    }

    /** 最长边压到 1600 以内、JPEG 82 写入缓存目录，然后按 mode 决定是否唤起 App。 */
    private fun savePendingScreenShot(
        pkg: String,
        bitmap: Bitmap,
        firedAt: Long,
        mode: String,
        launchApp: Boolean,
    ) {
        try {
            val maxDim = 1600
            val longer = maxOf(bitmap.width, bitmap.height)
            val scaled = if (longer > maxDim) {
                val scale = maxDim.toFloat() / longer
                Bitmap.createScaledBitmap(
                    bitmap,
                    (bitmap.width * scale).toInt().coerceAtLeast(1),
                    (bitmap.height * scale).toInt().coerceAtLeast(1),
                    true,
                )
            } else {
                bitmap
            }
            val out = java.io.ByteArrayOutputStream()
            try {
                scaled.compress(Bitmap.CompressFormat.JPEG, 82, out)
            } finally {
                if (scaled !== bitmap) scaled.recycle()
            }
            val bytes = out.toByteArray()
            val meta = JSONObject()
                .put("package", pkg)
                .put("appLabel", appLabel(pkg))
                .put("capturedAt", firedAt)
                .put("mode", mode)
            val ok = bytes.isNotEmpty() &&
                AutoCaptureStore.writePendingScreenShot(this, bytes, meta)
            if (!ok) {
                AutoCaptureStore.noteRejected(this, "screenshot_save_failed", firedAt)
                AutoCaptureStore.noteScreenCaptureResult(this, "截图保存失败")
                AutoCaptureTriggerService.updateText(this, "截图保存失败，请重试")
                return
            }
            if (launchApp) {
                AutoCaptureStore.noteScreenCaptureResult(this, "已截图，正在打开 App 识别")
                AutoCaptureTriggerService.updateText(this, "已截图，正在打开 XuPurse…")
                main.post { launchAppForScreenCapture() }
            } else {
                AutoCaptureStore.noteScreenCaptureResult(this, "自动监测已截图，待 App 内 AI 识别")
            }
        } catch (_: Throwable) {
            AutoCaptureStore.noteRejected(this, "screenshot_save_failed", firedAt)
            AutoCaptureStore.noteScreenCaptureResult(this, "截图保存失败")
            AutoCaptureTriggerService.updateText(this, "截图保存失败，请重试")
        }
    }

    /**
     * 唤起 App 读取临时截图。
     *
     * 后台启动可能被系统限制（Android 10+）：静默失败即可，常驻通知卡片
     * 本身可点开 App；App 回前台会再检查待处理截图。
     */
    private fun launchAppForScreenCapture() {
        try {
            val intent = Intent(this, MainActivity::class.java).apply {
                addFlags(
                    Intent.FLAG_ACTIVITY_NEW_TASK or
                        Intent.FLAG_ACTIVITY_SINGLE_TOP or
                        Intent.FLAG_ACTIVITY_CLEAR_TOP,
                )
                putExtra("xupurse_screen_capture", true)
            }
            startActivity(intent)
        } catch (_: Throwable) {
            // 交给通知点击兜底
        }
    }

    /** 当前前台窗口所属包名；读不到返回 null。 */
    private fun currentForegroundPackage(): String? {
        return try {
            rootInActiveWindow?.packageName?.toString()
        } catch (_: Throwable) {
            null
        }
    }

    /** 当前焦点是否在状态栏（下拉通知栏展开时，活动窗口是 SystemUI）。 */
    private fun isShadeOpen(): Boolean {
        try {
            val all = windows
            for (window in all) {
                if (!window.isActive) continue
                val pkg = try {
                    window.root?.packageName?.toString()
                } catch (_: Throwable) {
                    null
                }
                return pkg?.contains("systemui", ignoreCase = true) == true
            }
        } catch (_: Throwable) {
            // 落到下面的包名判断
        }
        return currentForegroundPackage()?.contains("systemui", true) == true
    }

    /** 截图结果转 Bitmap，再丢给工作线程做 OCR（主线程不做识别）。 */
    private fun handleScreenshot(
        pkg: String,
        screenshot: ScreenshotResult,
        firedAt: Long,
        manual: Boolean = true,
    ) {
        var bitmap: Bitmap? = null
        try {
            val buffer = screenshot.hardwareBuffer
            try {
                val hardware = Bitmap.wrapHardwareBuffer(buffer, screenshot.colorSpace)
                bitmap = hardware?.copy(Bitmap.Config.ARGB_8888, false)
                hardware?.recycle()
            } finally {
                buffer.close()
            }
        } catch (_: Throwable) {
            bitmap = null
        }

        val shot = bitmap
        if (shot == null) {
            AutoCaptureStore.noteRejected(this, "screenshot_decode_failed", firedAt)
            return
        }
        worker.execute {
            try {
                processOcrScreenshot(pkg, shot, firedAt, manual)
            } finally {
                shot.recycle()
            }
        }
    }

    /** OCR → 文本行 → 同一套 classify/事件格式，后续解析/去重全在 Dart。 */
    private fun processOcrScreenshot(
        pkg: String,
        bitmap: Bitmap,
        firedAt: Long,
        manual: Boolean = true,
    ) {
        val lines = OcrEngine.recognize(bitmap)
        val texts = lines.map { it.text }
        // 手动「一键识别」的截图保留最近一张（含 OCR 文本/坐标），供识别失败或
        // 识别有误时在 App 里「教它识别」；下一次手动识别会覆盖。
        // 自动兜底截图不保留，只在本次 OCR 内存里用完即回收。
        val learnShot = if (manual) {
            saveLearnSample(pkg, bitmap, texts, lines, firedAt)
        } else {
            null
        }
        if (texts.isEmpty()) {
            AutoCaptureStore.noteRejected(this, "ocr_empty", firedAt)
            AutoCaptureStore.noteSample(
                this,
                "ocr_empty",
                "ocr",
                emptyList(),
                0,
                lastWindowCount,
            )
            if (manual) {
                AutoCaptureTriggerService.updateText(this, "没识别到文字，换个页面再点")
            }
            return
        }

        val verdict = classify(pkg, texts)
        AutoCaptureStore.noteSample(
            this,
            if (verdict.looksLikeTransaction) "ok_ocr" else verdict.reason,
            "ocr",
            texts,
            lines.size,
            lastWindowCount,
        )
        if (!verdict.looksLikeTransaction) {
            AutoCaptureStore.noteRejected(this, verdict.reason, firedAt)
            if (manual) {
                AutoCaptureTriggerService.updateText(this, "这页不像账单，换个页面再点")
            }
            return
        }

        val nodes = JSONArray()
        for (line in lines) {
            if (line.text.length > 200) continue
            nodes.put(
                JSONObject()
                    .put("t", line.text)
                    .put("c", "ocr")
                    .put(
                        "b",
                        JSONArray()
                            .put(line.bounds.left)
                            .put(line.bounds.top)
                            .put(line.bounds.right)
                            .put(line.bounds.bottom),
                    ),
            )
        }
        val event = JSONObject().apply {
            put("id", java.util.UUID.randomUUID().toString())
            put("package", pkg)
            put("appLabel", appLabel(pkg))
            put("capturedAt", firedAt)
            put("status", "ok")
            put("windowTitle", "")
            put("windowClass", "ocr")
            put("w", bitmap.width)
            put("h", bitmap.height)
            put("shot", learnShot ?: "")
            put("texts", JSONArray(texts))
            put("nodes", nodes)
        }
        AutoCaptureStore.append(this, event)
        AutoCaptureStore.noteCaptured(this, firedAt)
        if (manual) AutoCaptureTriggerService.notifyCaptured(this)
    }

    /**
     * 暂存最近一次手动识别截图 + OCR 文本/坐标：给 App 的「教它识别」用。
     * 只写应用私有目录，下一次手动识别覆盖，不联网、不上传。
     */
    private fun saveLearnSample(
        pkg: String,
        bitmap: Bitmap,
        texts: List<String>,
        lines: List<OcrEngine.Line>,
        firedAt: Long,
    ): String? {
        return try {
            val dir = AutoCaptureStore.captureDir(this)
            val image = File(dir, "last_manual.jpg")
            FileOutputStream(image).use { out ->
                bitmap.compress(Bitmap.CompressFormat.JPEG, 85, out)
            }
            val nodes = JSONArray()
            for (line in lines) {
                if (line.text.length > 200) continue
                nodes.put(
                    JSONObject()
                        .put("t", line.text)
                        .put("c", "ocr")
                        .put(
                            "b",
                            JSONArray()
                                .put(line.bounds.left)
                                .put(line.bounds.top)
                                .put(line.bounds.right)
                                .put(line.bounds.bottom),
                        ),
                )
            }
            val obj = JSONObject()
                .put("path", image.absolutePath)
                .put("w", bitmap.width)
                .put("h", bitmap.height)
                .put("package", pkg)
                .put("appLabel", appLabel(pkg))
                .put("capturedAt", firedAt)
                .put("texts", JSONArray(texts))
                .put("nodes", nodes)
            File(dir, "last_manual.json").writeText(obj.toString(), Charsets.UTF_8)
            image.absolutePath
        } catch (_: Throwable) {
            null
        }
    }

    /** 本次抓取时可见窗口数（诊断用：区分「没读到」与「读错窗口」）。 */
    private var lastWindowCount: Int = 0

    /**
     * 该应用当前所有可读窗口的根节点（活动窗口优先）。
     *
     * 逐个返回而不是「第一个匹配就返回」：支付宝的壳窗口 / 弹层窗口
     * 也会匹配包名，先读到它就会得到空页面。调用方按文本量择优。
     */
    private fun candidateRoots(pkg: String): List<AccessibilityNodeInfo> {
        val roots = ArrayList<AccessibilityNodeInfo>(4)
        val seen = HashSet<Int>()
        try {
            val active = rootInActiveWindow
            if (active != null && active.packageName == pkg && seen.add(active.windowId)) {
                roots.add(active)
            }
        } catch (_: Throwable) {
            // 某些 ROM 会抛 SecurityException，走下面的窗口兜底。
        }
        try {
            val all = windows
            lastWindowCount = all.size
            // 两轮：先只看应用窗口，再退到所有窗口类型（H5 结果页可能挂在弹层窗口）。
            for (pass in 0..1) {
                for (window in all) {
                    if (pass == 0 &&
                        window.type != AccessibilityWindowInfo.TYPE_APPLICATION
                    ) {
                        continue
                    }
                    val root = try { window.root } catch (_: Throwable) { null } ?: continue
                    if (root.packageName != pkg) continue
                    if (!seen.add(root.windowId)) continue
                    roots.add(root)
                    if (roots.size >= 3) return roots
                }
            }
        } catch (_: Throwable) {
            // 忽略
        }
        return roots
    }

    private class Snapshot(
        val texts: List<String>,
        val nodes: JSONArray,
        val windowTitle: String,
        val rootClass: String,
        val signature: String,
        val nodeCount: Int,
    )

    /**
     * 遍历节点树，收集有文字的节点。
     *
     * 硬上限（节点数 300 / 深度 12 / 单条 200 字）：微信聊天页这类超大树的
     * 遍历成本必须可控，否则一次抓取就能卡住后台线程几百毫秒。
     */
    private fun readSnapshot(root: AccessibilityNodeInfo): Snapshot {
        val texts = LinkedHashSet<String>()
        val nodes = JSONArray()
        var count = 0
        val bounds = Rect()

        fun visit(node: AccessibilityNodeInfo?, depth: Int) {
            if (node == null || depth > MAX_DEPTH || count >= MAX_NODES) return
            count++
            val raw = node.text?.toString()?.trim().orEmpty().ifEmpty {
                node.contentDescription?.toString()?.trim().orEmpty()
            }
            if (raw.isNotEmpty() && raw.length <= 200) {
                if (texts.add(raw) && nodes.length() < MAX_NODES) {
                    try {
                        node.getBoundsInScreen(bounds)
                        nodes.put(
                            JSONObject()
                                .put("t", raw)
                                .put("c", node.className?.toString() ?: "")
                                .put("b", JSONArray().put(bounds.left).put(bounds.top).put(bounds.right).put(bounds.bottom)),
                        )
                    } catch (_: Throwable) {
                        // 坐标拿不到不影响文本解析。
                    }
                }
            }
            val childCount = try { node.childCount } catch (_: Throwable) { 0 }
            for (i in 0 until childCount) {
                val child = try { node.getChild(i) } catch (_: Throwable) { null }
                visit(child, depth + 1)
            }
        }

        visit(root, 0)
        val title = try { root.text?.toString()?.trim().orEmpty() } catch (_: Throwable) { "" }
        val rootClass = try { root.className?.toString()?.trim().orEmpty() } catch (_: Throwable) { "" }
        // 签名取前若干条文本的哈希：同一页面重复触发时可命中冷却。
        val signature = texts.take(12).joinToString("|").hashCode().toString()
        return Snapshot(texts.toList(), nodes, title, rootClass, signature, count)
    }

    private class Verdict(val looksLikeTransaction: Boolean, val reason: String)

    /**
     * 廉价判定：必须同时出现「强支付特征」与「金额/单号」，才认为值得生成候选。
     *
     * 宁缺勿滥：聊天页里出现「¥」或「转账给」不生成（真机实测支付宝
     * 资金往来聊天页会连出 4 条假账单）；纯详情页没有金额也不生成。
     */
    private fun classify(pkg: String, texts: Collection<String>): Verdict {
        // 用户教出来的模板：锚点命中即放行，不受通用关键词 / 列表页规则限制。
        if (templateMatches(pkg, texts)) return Verdict(true, "ok_template")
        var hasStrong = false
        var chatNoise = 0
        var hasAmount = false
        var hasStandaloneAmount = false
        var standaloneAmounts = 0
        var hasTxId = false
        var hasResultButton = false
        var hasPersonalName = false
        for (text in texts) {
            if (!hasStrong) {
                for (k in STRONG_KEYWORDS) {
                    if (text.contains(k)) {
                        hasStrong = true
                        break
                    }
                }
            }
            if (chatNoise < 2) {
                for (k in CHAT_NOISE) {
                    if (text.contains(k)) {
                        chatNoise++
                        break
                    }
                }
            }
            if (!hasAmount && AMOUNT_RE.containsMatchIn(text)) hasAmount = true
            if (!hasStandaloneAmount) {
                val trimmed = text.trim()
                if (STANDALONE_AMOUNT_RE.matches(trimmed) ||
                    SIGNED_AMOUNT_RE.matches(trimmed)
                ) {
                    hasStandaloneAmount = true
                }
            }
            val trimmedText = text.trim()
            if (STANDALONE_AMOUNT_RE.matches(trimmedText) ||
                SIGNED_AMOUNT_RE.matches(trimmedText)
            ) {
                standaloneAmounts++
            }
            if (!hasAmount && SIGNED_AMOUNT_RE.matches(text.trim())) hasAmount = true
            if (!hasTxId && TXID_HINT_RE.containsMatchIn(text)) hasTxId = true
            if (!hasResultButton && text.trim() in RESULT_BUTTON_TEXTS) hasResultButton = true
            if (!hasPersonalName && PERSONAL_NAME_RE.containsMatchIn(text)) hasPersonalName = true
        }
        // 聊天/会话页先排除：它的转账气泡里既有金额也有「转账给」。
        if (chatNoise >= 2) return Verdict(false, "chat_page")
        // 列表页（账单/消息列表）：整屏多个独立金额，是翻阅历史而不是一笔新交易。
        // 但带单号标签的订单详情页常有多个商品金额，不能按列表页丢掉。
        if (standaloneAmounts >= 3 && !hasTxId) return Verdict(false, "list_page")
        return when {
            hasStrong && (hasAmount || hasTxId) -> Verdict(true, "ok")
            // 个人收款/转账结果页：微信这类页面**没有任何「支付成功」字样**，
            // 只有「昵称（**X） + 整屏独立金额 + 完成按钮」。用组合特征认它，
            // 单看关键词会把这类最常见的场景漏掉（真机实测踩到）。
            hasStandaloneAmount && hasResultButton ->
                Verdict(true, "ok_result_page")
            // 有些结果页不暴露底部按钮节点，但能读到对方昵称与独立金额。
            hasStandaloneAmount && hasPersonalName ->
                Verdict(true, "ok_result_page")
            // 强特征有了但金额没读出来：金额可能后加载，交给重试。
            hasStrong -> Verdict(false, "no_amount_no_txid")
            !hasAmount && !hasTxId -> Verdict(false, "no_amount_no_txid")
            else -> Verdict(false, "no_payment_keyword")
        }
    }

    /** 内容变化事件自带的文本里是否已出现支付特征（金额刷新场景）。 */
    private fun eventTextLooksRelevant(event: AccessibilityEvent, pkg: String): Boolean {
        try {
            val items = event.text ?: return false
            if (templateMatches(pkg, items.map { it.toString() })) return true
            for (item in items) {
                val s = item.toString()
                for (k in STRONG_KEYWORDS) if (s.contains(k)) return true
                // 电商订单页的金额标签（实付款等）常在标题前先刷出来。
                if (s.contains("实付款") || s.contains("实付金额")) return true
                // 结果页有时先刷出金额、关键词在后面的节点里；金额形态也当作线索，
                // 否则「内容变化 + 没有关键词」的页面会永远不触发会话。
                if (AMOUNT_RE.containsMatchIn(s)) return true
                val trimmed = s.trim()
                if (STANDALONE_AMOUNT_RE.matches(trimmed)) return true
                if (SIGNED_AMOUNT_RE.matches(trimmed)) return true
                if (TXID_HINT_RE.containsMatchIn(s)) return true
            }
        } catch (_: Throwable) {
            return false
        }
        return false
    }

    private fun appLabel(pkg: String): String {
        labelCache[pkg]?.let { return it }
        val label = try {
            val pm = packageManager
            val info = pm.getApplicationInfo(pkg, 0)
            pm.getApplicationLabel(info).toString()
        } catch (_: Throwable) {
            pkg
        }
        labelCache[pkg] = label
        return label
    }
}
