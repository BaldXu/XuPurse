package com.xupurse.xupurse.auto

import android.accessibilityservice.AccessibilityService
import android.content.Context
import android.graphics.Rect
import android.os.Handler
import android.os.Looper
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityNodeInfo
import android.view.accessibility.AccessibilityWindowInfo
import org.json.JSONArray
import org.json.JSONObject
import java.util.concurrent.Executors

/**
 * 自动记账：一级采集（无障碍节点）。
 *
 * 设计要点（见 .hermes/plans/2026-12-09_auto-capture-plan.md 第 3 章）：
 * 1. **事件驱动，不做轮询**。窗口切换 / 内容变化触发，靠 debounce 等待页面稳定。
 * 2. **onAccessibilityEvent 里只做判定与投递**，节点树读取放到后台单线程，
 *    避免阻塞主线程（该回调有系统级超时判定，拖慢会连累整条无障碍通道）。
 * 3. **不写死 XPath**：只把「有文字的节点 + 类名 + 屏幕坐标」如实 dump 出来，
 *    字段解析（金额/商户/时间/单号）统一在 Dart 侧做，规则集中可测。
 * 4. **不做无差别监听**：包名白名单同时写进 serviceInfo.packageNames（系统层
 *    就不投递其他应用的事件）与事件回调双重校验。
 *
 * 本阶段（Phase 2）不截图、不 OCR：只采集节点文本，字段缺失时留空由用户补全。
 */
class AutoCaptureAccessibilityService : AccessibilityService() {

    companion object {
        /** 服务是否已连接（区分「权限已开」与「真的在跑」，两者不同）。 */
        @Volatile
        var connected: Boolean = false
            private set

        /** 最近一次收到目标应用事件的时间（心跳，仅用于状态页展示）。 */
        @Volatile
        var lastEventAt: Long = 0L
            private set

        /** 配置缓存：事件回调里不能每条都读 SharedPreferences。 */
        @Volatile
        private var enabledCache: Boolean = false

        @Volatile
        private var targetsCache: Set<String> = emptySet()

        private var instance: AutoCaptureAccessibilityService? = null

        /** 配置变更后由 MethodChannel 调用，立即生效（无需重启服务）。 */
        fun refreshConfig(context: Context) {
            enabledCache = AutoCaptureStore.isEnabled(context)
            targetsCache = AutoCaptureStore.targets(context).toSet()
            instance?.applyTargets(targetsCache)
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

        /** 支付语义关键词（页面级判定的第一道闸）。 */
        val PAYMENT_KEYWORDS = listOf(
            "支付成功", "付款成功", "交易成功", "支付完成", "已支付",
            "收款成功", "转账成功", "转账给",
            "退款成功", "已退款", "原路退回",
            "交易详情", "账单详情", "订单详情", "付款详情", "交易单号", "收款方", "付款方",
        )

        /** 金额形态：带币种符号，或「数字 + 元」。 */
        val AMOUNT_RE = Regex("[¥￥]\\s*\\d[\\d,]*(?:\\.\\d{1,2})?|\\d[\\d,]*(?:\\.\\d{1,2})?\\s*元")

        /** 单号标签（出现即认为值得采集，即使金额没读出来）。 */
        val TXID_HINT_RE = Regex("(交易单号|订单号|商户单号|流水号)")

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

    /** 应用名缓存（包名 → 展示名）。 */
    private val labelCache = HashMap<String, String>()

    override fun onServiceConnected() {
        super.onServiceConnected()
        connected = true
        instance = this
        enabledCache = AutoCaptureStore.isEnabled(this)
        targetsCache = AutoCaptureStore.targets(this).toSet()
        applyTargets(targetsCache)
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

    /** 把白名单写到 serviceInfo：未启用的应用系统层就不投递事件。 */
    private fun applyTargets(targets: Set<String>) {
        try {
            val info = serviceInfo ?: return
            // 注意：null 表示「所有应用」，空数组表示「不接收任何应用」。
            // 用户把目标全部关掉时必须传空数组，否则会退化成无差别监听。
            info.packageNames = targets.toTypedArray()
            info.eventTypes = AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED or
                AccessibilityEvent.TYPE_WINDOW_CONTENT_CHANGED or
                AccessibilityEvent.TYPE_WINDOWS_CHANGED
            info.notificationTimeout = 200
            serviceInfo = info
        } catch (_: Throwable) {
            // 个别 ROM 上设置 serviceInfo 会抛异常：回调里仍有包名双重校验兜底。
        }
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        if (event == null) return
        if (!enabledCache) return

        val pkg = event.packageName?.toString() ?: return
        if (pkg == packageName) return // 忽略自身界面
        if (pkg !in targetsCache) return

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
                } else if (eventTextLooksRelevant(event)) {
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

    private fun capture(pkg: String, firedAt: Long) {
        val root = activeRoot(pkg)
        if (root == null) {
            AutoCaptureStore.noteRejected(this, "root_unavailable", firedAt)
            AutoCaptureStore.noteSample(this, "root_unavailable", "", emptyList(), 0, lastWindowCount)
            return
        }
        val snapshot = readSnapshot(root)
        if (snapshot.texts.isEmpty()) {
            AutoCaptureStore.noteRejected(this, "empty_tree", firedAt)
            AutoCaptureStore.noteSample(
                this,
                "empty_tree",
                snapshot.rootClass,
                emptyList(),
                snapshot.nodeCount,
                lastWindowCount,
            )
            return
        }

        val pageKey = pkg + "|" + snapshot.signature
        val last = recentPages[pageKey]
        if (last != null && firedAt - last < PAGE_COOLDOWN_MS) {
            AutoCaptureStore.noteRejected(this, "cooldown", firedAt)
            return
        }

        val verdict = classify(snapshot.texts)
        // 无论通过与否都留一份"最近页面"样本：真机调参全靠它判断
        // 是规则太窄，还是页面根本读不出节点。
        AutoCaptureStore.noteSample(
            this,
            if (verdict.looksLikeTransaction) "ok" else verdict.reason,
            snapshot.rootClass,
            snapshot.texts,
            snapshot.nodeCount,
            lastWindowCount,
        )
        if (!verdict.looksLikeTransaction) {
            AutoCaptureStore.noteRejected(this, verdict.reason, firedAt)
            return
        }

        recentPages[pageKey] = firedAt
        val event = JSONObject().apply {
            put("id", java.util.UUID.randomUUID().toString())
            put("package", pkg)
            put("appLabel", appLabel(pkg))
            put("capturedAt", firedAt)
            put("status", "ok")
            put("windowTitle", snapshot.windowTitle)
            put("windowClass", snapshot.rootClass)
            put("texts", JSONArray(snapshot.texts))
            put("nodes", snapshot.nodes)
        }
        AutoCaptureStore.append(this, event)
        AutoCaptureStore.noteCaptured(this, firedAt)
    }

    /** 本次抓取时可见窗口数（诊断用：区分「没读到」与「读错窗口」）。 */
    private var lastWindowCount: Int = 0

    /** 取当前活动窗口根节点；活动窗口拿不到时遍历可见窗口按包名兜底。 */
    private fun activeRoot(pkg: String): AccessibilityNodeInfo? {
        try {
            rootInActiveWindow?.let { if (it.packageName == pkg) return it }
        } catch (_: Throwable) {
            // 某些 ROM 会抛 SecurityException，走下面的兜底。
        }
        try {
            val all = windows
            lastWindowCount = all.size
            // 两轮：先只看应用窗口，再退到所有窗口类型。
            // 微信的支付结果页有时挂在非 TYPE_APPLICATION 的弹层窗口上，
            // 只认应用窗口会得到「空页面」的假结论（真机踩到）。
            for (pass in 0..1) {
                for (window in all) {
                    if (pass == 0 &&
                        window.type != AccessibilityWindowInfo.TYPE_APPLICATION
                    ) {
                        continue
                    }
                    val root = window.root ?: continue
                    if (root.packageName == pkg) return root
                }
            }
        } catch (_: Throwable) {
            // 忽略
        }
        return null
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
     * 廉价判定：必须同时出现「支付语义关键词」与「金额/单号」，才认为值得生成候选。
     *
     * 宁缺勿滥：微信聊天里出现「¥」不生成；纯详情页没有金额也不生成（本阶段
     * 没有 OCR，生成了也只是噪声）。
     */
    private fun classify(texts: Collection<String>): Verdict {
        var hasKeyword = false
        var hasAmount = false
        var hasStandaloneAmount = false
        var hasTxId = false
        var hasResultButton = false
        var hasPersonalName = false
        for (text in texts) {
            if (!hasKeyword) {
                for (k in PAYMENT_KEYWORDS) {
                    if (text.contains(k)) {
                        hasKeyword = true
                        break
                    }
                }
            }
            if (!hasAmount && AMOUNT_RE.containsMatchIn(text)) hasAmount = true
            if (!hasStandaloneAmount && STANDALONE_AMOUNT_RE.matches(text.trim())) {
                hasStandaloneAmount = true
            }
            if (!hasTxId && TXID_HINT_RE.containsMatchIn(text)) hasTxId = true
            if (!hasResultButton && text.trim() in RESULT_BUTTON_TEXTS) hasResultButton = true
            if (!hasPersonalName && PERSONAL_NAME_RE.containsMatchIn(text)) hasPersonalName = true
        }
        return when {
            hasKeyword && (hasAmount || hasTxId) -> Verdict(true, "ok")
            // 个人收款/转账结果页：微信这类页面**没有任何「支付成功」字样**，
            // 只有「昵称（**X） + 整屏独立金额 + 完成按钮」。用组合特征认它，
            // 单看关键词会把这类最常见的场景漏掉（真机实测踩到）。
            hasStandaloneAmount && hasResultButton ->
                Verdict(true, "ok_result_page")
            // 有些结果页不暴露底部按钮节点，但能读到对方昵称与独立金额。
            hasStandaloneAmount && hasPersonalName ->
                Verdict(true, "ok_result_page")
            !hasAmount && !hasTxId -> Verdict(false, "no_amount_no_txid")
            else -> Verdict(false, "no_payment_keyword")
        }
    }

    /** 内容变化事件自带的文本里是否已出现支付关键词（金额刷新场景）。 */
    private fun eventTextLooksRelevant(event: AccessibilityEvent): Boolean {
        try {
            val items = event.text ?: return false
            for (item in items) {
                val s = item.toString()
                for (k in PAYMENT_KEYWORDS) if (s.contains(k)) return true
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
