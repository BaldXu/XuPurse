package com.xupurse.xupurse.auto

import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.os.Handler
import android.os.Looper
import android.util.Log
import android.util.Xml
import com.xupurse.xupurse.MainActivity
import org.json.JSONArray
import org.json.JSONObject
import org.xmlpull.v1.XmlPullParser
import java.io.BufferedReader
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.FileOutputStream
import java.io.InputStreamReader
import java.io.StringReader
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit

/**
 * ROOT 采集通道（实验性）：不依赖无障碍服务，用 root 执行系统命令读屏。
 *
 * 通道选择（2026-01-02 小米6 / Android 16、小米14 / Android 17 实测）：
 * - 触发：`logcat -b events` 同时监听 `wm_on_resume_called`（取
 *   `,RESUME_ACTIVITY` 前的类名）与 `input_focus`（自带「应用包名/组件名」，
 *   支付宝这类类名与包名不同的 App 也能认出来）；长驻不需要 UiAutomation。
 * - 读内容：`uiautomator dump`（UiAutomation，系统自动化通道，豁免
 *   accessibilityDataSensitive）读节点树；
 * - 兜底：`screencap -p` 截图 → 本机 OCR（或交给 Dart 侧 AI 识别）。
 *
 * 为什么不是「`uiautomator events` 长驻 + `uiautomator dump`」：UiAutomation
 * 同一时刻只能有一个连接，events 进程在跑时 dump 进程会被系统杀掉
 * （真机实测 SIGKILL），所以触发改用 logcat。
 *
 * 产物格式与 [AutoCaptureAccessibilityService] 完全一致（同一个 queue.jsonl），
 * Dart 侧解析 / 去重 / 入账不感知权限来源。
 */
object RootCapture {

    private const val TAG = "XuPurseRoot"

    // ---- 采集节奏（与无障碍通道保持同一口径） ----
    private const val SETTLE_MS = 400L
    private const val MAX_WAIT_MS = 1500L
    private const val PAGE_COOLDOWN_MS = 10_000L
    private const val MAX_ATTEMPTS = 2
    private const val RETRY_DELAY_MS = 700L
    private const val DUMP_PATH = "/data/local/tmp/xupurse_root_ui.xml"

    /** 状态栏「识别」在 root 模式下等待状态栏收起的重试次数（12 × 250ms ≈ 3s）。 */
    private const val MANUAL_RETRY = 12

    /** 最近一次 root 检查结果（status 里展示 / 判断监听是否可用）。 */
    @Volatile
    var rootGranted: Boolean = false
        private set

    /** 监测线程是否在运行。 */
    @Volatile
    var running: Boolean = false
        private set

    private var appContext: Context? = null

    /** 节点读取 / OCR 串行执行：一次只跑一个 dump，避免无谓抢 UiAutomation。 */
    private val worker = Executors.newSingleThreadExecutor { r ->
        Thread(r, "xupurse-root-worker").apply { isDaemon = true }
    }
    private val main = Handler(Looper.getMainLooper())

    private var monitorThread: Thread? = null

    @Volatile
    private var eventsProc: Process? = null

    /** 一次「页面候选会话」：从 resume 事件开始，到 dump 结束。 */
    private var sessionPkg: String? = null
    private var sessionFirstAt: Long = 0L
    private var sessionRunnable: Runnable? = null

    /** 页面级冷却：包名 + 文本签名 → 上次处理时间。 */
    private val recentPages = object : LinkedHashMap<String, Long>(16, 0.75f, true) {
        override fun removeEldestEntry(eldest: MutableMap.MutableEntry<String, Long>?): Boolean =
            size > 24
    }

    /** 自动 OCR 兜底的页面级冷却（包名 + 页面签名 → 上次尝试时间）。 */
    private val ocrFallbackPages = object : LinkedHashMap<String, Long>(16, 0.75f, true) {
        override fun removeEldestEntry(eldest: MutableMap.MutableEntry<String, Long>?): Boolean =
            size > 24
    }

    /** 自动 OCR 兜底的滚动窗口（异常保护；上限由调用方传入：节点兜底 3 次/分，直接 OCR 20 次/分）。 */
    private val ocrFallbackTimes = ArrayDeque<Long>()

    /**
     * dump 读不到文字的 App（微信这类做了节点隐藏的）：记住包名，10 分钟内
     * 后续触发直接走截图 OCR，省掉每次 2~3 秒的 dump。dump 又能读到文字就清掉。
     */
    private val emptyDumpPkgs = HashMap<String, Long>()
    private const val EMPTY_DUMP_TTL_MS = 10 * 60_000L

    /** 直接 OCR 路径（空树 App / 跳过 dump）的页面冷却：只防同一页面重复触发，别把下一页挡掉。 */
    private const val OCR_DIRECT_COOLDOWN_MS = 1_200L
    private const val OCR_DIRECT_MAX_PER_MINUTE = 20

    // ---------- root shell ----------

    private data class ShellResult(val finished: Boolean, val code: Int, val output: String)

    /**
     * 执行一条 root 命令并收集输出（阻塞调用，必须在后台线程用）。
     *
     * 输出在独立线程读取：dump 的 XML 可能大于管道缓冲区，先 waitFor 再读
     * 会被子进程写满管道卡死。
     */
    private fun runSu(command: String, timeoutMs: Long = 15_000L): ShellResult {
        return try {
            val proc = ProcessBuilder("su", "-c", command).redirectErrorStream(true).start()
            val buf = ByteArrayOutputStream()
            val reader = Thread {
                try {
                    proc.inputStream.use { it.copyTo(buf) }
                } catch (_: Throwable) {
                }
            }.apply { start() }
            val finished = proc.waitFor(timeoutMs, TimeUnit.MILLISECONDS)
            if (!finished) proc.destroyForcibly()
            reader.join(1_500L)
            ShellResult(
                finished,
                if (finished) proc.exitValue() else -1,
                buf.toString("UTF-8"),
            )
        } catch (t: Throwable) {
            ShellResult(false, -1, t.message ?: "")
        }
    }

    /** 二进制输出（screencap -p 的 PNG 走 stdout，不经文件，避免权限问题）。 */
    private fun runSuBytes(command: String, timeoutMs: Long = 10_000L): ByteArray? {
        return try {
            val proc = ProcessBuilder("su", "-c", command).start()
            val buf = ByteArrayOutputStream()
            val reader = Thread {
                try {
                    proc.inputStream.use { it.copyTo(buf) }
                } catch (_: Throwable) {
                }
            }.apply { start() }
            val finished = proc.waitFor(timeoutMs, TimeUnit.MILLISECONDS)
            if (!finished) proc.destroyForcibly()
            reader.join(1_500L)
            if (!finished || buf.size() == 0) null else buf.toByteArray()
        } catch (_: Throwable) {
            null
        }
    }

    /** 检查 root 是否可用（已授权时 su 直接执行，不弹窗）。 */
    fun checkRoot(): Boolean {
        val r = runSu("id", 8_000L)
        val ok = r.finished && r.code == 0 && r.output.contains("uid=0")
        rootGranted = ok
        return ok
    }

    /** 主动申请 root：未授权时由 Magisk / KernelSU / SuperSU 弹窗。 */
    fun requestRoot(): Boolean {
        val r = runSu("id", 30_000L)
        val ok = r.finished && r.code == 0 && r.output.contains("uid=0")
        rootGranted = ok
        return ok
    }

    // ---------- lifecycle ----------

    /** 按当前配置启动 / 停止监测（ROOT 开关、自动监测 / 手动识别开关变化时调用）。 */
    fun refreshConfig(context: Context) {
        val app = context.applicationContext
        appContext = app
        AutoCaptureRules.reloadTemplateAnchors(app)
        // 只在「自动监测」需要时起 logcat 监测；手动识别是点击触发，不需要常驻巡检。
        val wanted = AutoCaptureStore.isRootMode(app) && AutoCaptureStore.isEnabled(app)
        if (wanted) start() else stop()
    }

    @Synchronized
    private fun start() {
        if (running) return
        running = true
        val t = Thread({ monitorLoop() }, "xupurse-root-monitor").apply { isDaemon = true }
        monitorThread = t
        t.start()
    }

    @Synchronized
    fun stop() {
        running = false
        try {
            eventsProc?.destroy()
        } catch (_: Throwable) {
        }
        eventsProc = null
        monitorThread?.interrupt()
        monitorThread = null
        main.removeCallbacksAndMessages(null)
        cancelSessionLocked()
    }

    private fun monitorLoop() {
        val ctx = appContext ?: return
        if (!checkRoot()) {
            running = false
            AutoCaptureStore.noteRejected(ctx, "root_denied", System.currentTimeMillis())
            return
        }
        var backoff = 1_000L
        while (running) {
            var proc: Process? = null
            try {
                // exec 让 su 直接变成 logcat：stop() 销毁进程时能一起带走。
                proc = ProcessBuilder(
                    "su",
                    "-c",
                    "exec logcat -b events -T 1 -v brief -s wm_on_resume_called input_focus",
                ).redirectErrorStream(true).start()
                eventsProc = proc
                backoff = 1_000L
                val reader = BufferedReader(InputStreamReader(proc.inputStream))
                while (running) {
                    val line = reader.readLine() ?: break
                    handleEventLine(ctx, line)
                }
            } catch (_: Throwable) {
                // 进程异常退出：走下面的退避重启
            } finally {
                try {
                    proc?.destroy()
                } catch (_: Throwable) {
                }
                eventsProc = null
            }
            if (!running) break
            try {
                Thread.sleep(backoff)
            } catch (_: InterruptedException) {
                break
            }
            backoff = (backoff * 2).coerceAtMost(5_000L)
        }
        running = false
    }

    /**
     * Resume 事件的 payload 在不同 Android 版本里字段数不同：
     * - Android 16（小米6）：`[<activityId>,<class>,RESUME_ACTIVITY,<n>]`
     * - Android 17（小米14/HyperOS 4）：`[0,<activityId>,<class>,RESUME_ACTIVITY,<n>]`
     * 统一取 `,RESUME_ACTIVITY` 前面那个字段（类名），别再按逗号位置猜。
     */
    private val resumeClassRe = Regex("([A-Za-z0-9_.$]+),RESUME_ACTIVITY")

    /**
     * input_focus 事件自带的 `包名/组件名`（如
     * `focus update to f62f628 com.eg.android.AlipayGphone/com.alipay...`）。
     * 这是唯一能拿到「真实应用包名」的廉价信号：支付宝的 Activity 类名是
     * `com.alipay.*`，跟应用包名 `com.eg.android.AlipayGphone` 对不上，光靠
     * resume 的类名前缀永远匹配不到。
     */
    private val focusPkgRe = Regex("\\b([A-Za-z][A-Za-z0-9_.]*)/[A-Za-z0-9_.$]+")

    private fun handleEventLine(ctx: Context, line: String) {
        if (!AutoCaptureStore.isEnabled(ctx)) return
        // 1) input_focus：直接拿真实包名（微信/支付宝/淘宝等都适用）。
        if (line.contains("input_focus")) {
            for (m in focusPkgRe.findAll(line)) {
                val pkg = m.groupValues.getOrNull(1) ?: continue
                if (pkg in AutoCaptureRules.MONITOR_PACKAGES) {
                    noteTargetEvent(ctx, pkg)
                    return
                }
            }
            return
        }
        // 2) wm_on_resume_called：类名前缀匹配（微信等类名与包名同前缀的 App 快路径）。
        if (line.contains("wm_on_resume_called")) {
            val cls = resumeClassRe.find(line)?.groupValues?.getOrNull(1) ?: return
            val pkg = AutoCaptureRules.MONITOR_PACKAGES.firstOrNull {
                cls == it || cls.startsWith("$it.")
            } ?: return
            noteTargetEvent(ctx, pkg)
        }
    }

    private fun noteTargetEvent(ctx: Context, pkg: String) {
        AutoCaptureAccessibilityService.noteEventHeartbeat()
        startSession(ctx, pkg)
    }

    private fun startSession(ctx: Context, pkg: String) {
        val now = System.currentTimeMillis()
        if (sessionPkg != pkg) {
            cancelSessionLocked()
            sessionPkg = pkg
            sessionFirstAt = now
        }
        sessionRunnable?.let { main.removeCallbacks(it) }
        val elapsed = now - sessionFirstAt
        // 页面已稳定 400ms 就抓；最长等 1.5s（支付页有动画/倒计时会一直刷）。
        val delay = if (elapsed >= MAX_WAIT_MS) 0L else SETTLE_MS
        val runnable = Runnable {
            sessionRunnable = null
            sessionPkg = null
            sessionFirstAt = 0L
            Log.i(TAG, "session fire pkg=$pkg delay=${delay}ms")
            worker.execute { capture(ctx, pkg, System.currentTimeMillis()) }
        }
        sessionRunnable = runnable
        main.postDelayed(runnable, delay)
    }

    private fun cancelSessionLocked() {
        sessionRunnable?.let { main.removeCallbacks(it) }
        sessionRunnable = null
        sessionPkg = null
        sessionFirstAt = 0L
    }

    // ---------- capture ----------

    private class DumpSnapshot(
        val packageName: String,
        val texts: List<String>,
        val nodes: JSONArray,
        val windowTitle: String,
        val rootClass: String,
        val signature: String,
        val nodeCount: Int,
    )

    private fun capture(ctx: Context, pkg: String, firedAt: Long, attempt: Int = 0) {
        if (!running || !AutoCaptureStore.isRootMode(ctx) || !AutoCaptureStore.isEnabled(ctx)) {
            Log.i(TAG, "capture skip pkg=$pkg running=$running rootMode=${AutoCaptureStore.isRootMode(ctx)} enabled=${AutoCaptureStore.isEnabled(ctx)}")
            return
        }
        // 之前确认过这个 App 的 dump 是空树：直接截图 OCR，省掉 2~3 秒的 dump。
        val lastEmpty = emptyDumpPkgs[pkg]
        if (lastEmpty != null && firedAt - lastEmpty < EMPTY_DUMP_TTL_MS) {
            Log.i(TAG, "capture skip dump pkg=$pkg -> ocr")
            tryAutoOcrFallback(
                ctx,
                pkg,
                "$pkg|ocr",
                firedAt,
                pageCooldownMs = OCR_DIRECT_COOLDOWN_MS,
                maxPerMinute = OCR_DIRECT_MAX_PER_MINUTE,
            )
            return
        }
        val res = runSu(
            "uiautomator dump $DUMP_PATH >/dev/null 2>&1 && cat $DUMP_PATH",
            12_000L,
        )
        val snap = if (res.finished && res.output.isNotBlank()) parseDump(res.output) else null
        Log.i(TAG, "capture dump pkg=$pkg attempt=$attempt snapPkg=${snap?.packageName} texts=${snap?.texts?.size} nodes=${snap?.nodeCount}")
        if (snap == null || snap.packageName != pkg) {
            AutoCaptureStore.noteRejected(ctx, "root_unavailable", firedAt)
            AutoCaptureStore.noteSample(ctx, "root_unavailable", "", emptyList(), 0, 0)
            retryCapture(ctx, pkg, attempt)
            return
        }
        if (snap.texts.isEmpty()) {
            AutoCaptureStore.noteRejected(ctx, "empty_tree", firedAt)
            AutoCaptureStore.noteSample(
                ctx,
                "empty_tree",
                snap.rootClass,
                emptyList(),
                snap.nodeCount,
                1,
            )
            // 空树（微信节点隐藏 / 支付宝 H5 结果页）：不再重试 dump，
            // 直接走 root 截图 OCR 兜底，和手动识别同一条路。
            emptyDumpPkgs[pkg] = firedAt
            tryAutoOcrFallback(
                ctx,
                pkg,
                "$pkg|empty",
                firedAt,
                pageCooldownMs = OCR_DIRECT_COOLDOWN_MS,
                maxPerMinute = OCR_DIRECT_MAX_PER_MINUTE,
            )
            return
        }

        // dump 能读到文字：清掉「空树 App」提示，后续继续走节点树。
        emptyDumpPkgs.remove(pkg)
        val pageKey = pkg + "|" + snap.signature
        val last = recentPages[pageKey]
        if (last != null && firedAt - last < PAGE_COOLDOWN_MS) {
            AutoCaptureStore.noteRejected(ctx, "cooldown", firedAt)
            return
        }

        val verdict = AutoCaptureRules.classify(pkg, snap.texts)
        AutoCaptureStore.noteSample(
            ctx,
            if (verdict.looksLikeTransaction) "ok" else verdict.reason,
            snap.rootClass,
            snap.texts,
            snap.nodeCount,
            1,
        )
        if (!verdict.looksLikeTransaction) {
            AutoCaptureStore.noteRejected(ctx, verdict.reason, firedAt)
            // 判定失败页面同样写冷却，避免反复 dump 同一页节点树；
            // 仍在等待金额重试时晚一点再写，避免挡掉重试机会。
            val willRetry = verdict.reason == "no_amount_no_txid" &&
                attempt + 1 < MAX_ATTEMPTS
            if (!willRetry) recentPages[pageKey] = firedAt
            // H5 / 自绘支付结果页节点里只剩商户名：dump 重试仍无结果时截图 OCR 兜底。
            if (verdict.reason == "no_amount_no_txid" &&
                attempt + 1 >= MAX_ATTEMPTS &&
                snap.texts.size <= 8 &&
                tryAutoOcrFallback(ctx, pkg, pageKey, firedAt)
            ) {
                return
            }
            if (verdict.reason == "no_amount_no_txid") retryCapture(ctx, pkg, attempt)
            return
        }

        recentPages[pageKey] = firedAt
        val dm = ctx.resources.displayMetrics
        val event = JSONObject().apply {
            put("id", java.util.UUID.randomUUID().toString())
            put("package", pkg)
            put("appLabel", AutoCaptureRules.appLabel(ctx, pkg))
            put("capturedAt", firedAt)
            put("status", "ok")
            put("windowTitle", snap.windowTitle)
            put("windowClass", snap.rootClass)
            put("w", dm.widthPixels)
            put("h", dm.heightPixels)
            put("texts", JSONArray(snap.texts))
            put("nodes", snap.nodes)
        }
        AutoCaptureStore.append(ctx, event)
        AutoCaptureStore.noteCaptured(ctx, firedAt)
    }

    private fun retryCapture(ctx: Context, pkg: String, attempt: Int) {
        if (attempt + 1 >= MAX_ATTEMPTS) return
        main.postDelayed({
            if (running) {
                worker.execute { capture(ctx, pkg, System.currentTimeMillis(), attempt + 1) }
            }
        }, RETRY_DELAY_MS)
    }

    /**
     * 解析 `uiautomator dump` 的 XML：只收集有文字的节点（text 优先，
     * content-desc 兜底），字段口径与无障碍快照完全一致。
     */
    private fun parseDump(xml: String): DumpSnapshot? {
        return try {
            val parser = Xml.newPullParser()
            parser.setFeature(XmlPullParser.FEATURE_PROCESS_NAMESPACES, false)
            parser.setInput(StringReader(xml))
            val texts = LinkedHashSet<String>()
            val nodes = JSONArray()
            var count = 0
            var depth = 0
            var rootPkg = ""
            var rootClass = ""
            var rootTitle = ""
            var ev = parser.eventType
            while (ev != XmlPullParser.END_DOCUMENT) {
                when (ev) {
                    XmlPullParser.START_TAG -> {
                        depth++
                        if (parser.name == "node") {
                            val cls = parser.getAttributeValue(null, "class") ?: ""
                            val pkg = parser.getAttributeValue(null, "package") ?: ""
                            if (rootPkg.isEmpty() && pkg.isNotEmpty()) rootPkg = pkg
                            if (rootClass.isEmpty()) rootClass = cls
                            if (count >= AutoCaptureRules.MAX_NODES ||
                                depth > AutoCaptureRules.MAX_DEPTH
                            ) {
                                // 超过上限不再收集，但仍继续走 XML 以保持 depth 平衡。
                            } else {
                                count++
                                val text = parser.getAttributeValue(null, "text")?.trim().orEmpty()
                                val desc = parser
                                    .getAttributeValue(null, "content-desc")
                                    ?.trim()
                                    .orEmpty()
                                val raw = text.ifEmpty { desc }
                                if (rootTitle.isEmpty() && text.isNotEmpty()) rootTitle = text
                                if (raw.isNotEmpty() && raw.length <= 200) {
                                    if (texts.add(raw) &&
                                        nodes.length() < AutoCaptureRules.MAX_NODES
                                    ) {
                                        val b = parseBounds(
                                            parser.getAttributeValue(null, "bounds") ?: "",
                                        )
                                        nodes.put(
                                            JSONObject()
                                                .put("t", raw)
                                                .put("c", cls)
                                                .put(
                                                    "b",
                                                    JSONArray()
                                                        .put(b[0])
                                                        .put(b[1])
                                                        .put(b[2])
                                                        .put(b[3]),
                                                ),
                                        )
                                    }
                                }
                            }
                        }
                    }
                    XmlPullParser.END_TAG -> depth--
                }
                ev = parser.next()
            }
            if (rootPkg.isEmpty()) return null
            val signature = texts.take(12).joinToString("|").hashCode().toString()
            DumpSnapshot(rootPkg, texts.toList(), nodes, rootTitle, rootClass, signature, count)
        } catch (_: Throwable) {
            null
        }
    }

    private fun parseBounds(raw: String): IntArray {
        val nums = Regex("-?\\d+").findAll(raw).map { it.value.toInt() }.toList()
        if (nums.size >= 4) return intArrayOf(nums[0], nums[1], nums[2], nums[3])
        return intArrayOf(0, 0, 0, 0)
    }

    private fun tryAutoOcrFallback(
        ctx: Context,
        pkg: String,
        pageKey: String,
        firedAt: Long,
        pageCooldownMs: Long = PAGE_COOLDOWN_MS,
        maxPerMinute: Int = 3,
    ): Boolean {
        val last = ocrFallbackPages[pageKey]
        if (last != null && firedAt - last < pageCooldownMs) return false
        while (ocrFallbackTimes.isNotEmpty() && firedAt - ocrFallbackTimes.first() >= 60_000L) {
            ocrFallbackTimes.removeFirst()
        }
        if (ocrFallbackTimes.size >= maxPerMinute) return false
        ocrFallbackPages[pageKey] = firedAt
        ocrFallbackTimes.addLast(firedAt)
        worker.execute {
            val bitmap = rootScreenshot()
            if (bitmap == null) {
                AutoCaptureStore.noteRejected(ctx, "screenshot_failed", firedAt)
                return@execute
            }
            try {
                val lines = OcrEngine.recognize(bitmap)
                val texts = lines.map { it.text }
                if (texts.isEmpty()) {
                    AutoCaptureStore.noteRejected(ctx, "ocr_empty", firedAt)
                    AutoCaptureStore.noteSample(ctx, "ocr_empty", "ocr", emptyList(), 0, 1)
                    return@execute
                }
                val verdict = AutoCaptureRules.classify(pkg, texts)
                AutoCaptureStore.noteSample(
                    ctx,
                    if (verdict.looksLikeTransaction) "ok_ocr" else verdict.reason,
                    "ocr",
                    texts,
                    lines.size,
                    1,
                )
                if (!verdict.looksLikeTransaction) {
                    AutoCaptureStore.noteRejected(ctx, verdict.reason, firedAt)
                    return@execute
                }
                appendOcrEvent(
                    ctx,
                    pkg,
                    firedAt,
                    bitmap.width,
                    bitmap.height,
                    texts,
                    lines,
                    null,
                )
                AutoCaptureStore.noteCaptured(ctx, firedAt)
            } finally {
                bitmap.recycle()
            }
        }
        return true
    }

    private fun rootScreenshot(): Bitmap? {
        val bytes = runSuBytes("screencap -p", 8_000L) ?: return null
        return try {
            BitmapFactory.decodeByteArray(bytes, 0, bytes.size)
        } catch (_: Throwable) {
            null
        }
    }

    // ---------- 手动识别（状态栏「识别」按钮，root 模式） ----------

    /** 状态栏「识别」按钮在 ROOT 模式下的入口。 */
    fun requestManualCapture(context: Context) {
        val app = context.applicationContext
        if (!AutoCaptureStore.isScreenCaptureEnabled(app)) {
            AutoCaptureStore.noteRejected(app, "screen_capture_disabled", System.currentTimeMillis())
            return
        }
        if (!AutoCaptureStore.isRootMode(app) || !rootGranted) {
            AutoCaptureStore.noteRejected(app, "root_denied", System.currentTimeMillis())
            AutoCaptureTriggerService.updateText(app, "ROOT 权限不可用")
            return
        }
        // 点了通知按钮后状态栏可能还没收起：先确认焦点还在 SystemUI，是的话注入返回键。
        // 整条链路都跑在 worker 线程：focusedPackage() 要起 su / dumpsys，不能阻塞主线程。
        worker.execute {
            try {
                Thread.sleep(120L)
                if (isShadeOpen()) runSu("input keyevent 4", 3_000L)
                Thread.sleep(400L)
                captureForTrigger(app, 0)
            } catch (_: InterruptedException) {
                Thread.currentThread().interrupt()
            }
        }
    }

    private fun isShadeOpen(): Boolean {
        val r = runSu("dumpsys window | grep -e mCurrentFocus", 5_000L)
        return r.finished && r.output.contains("NotificationShade")
    }

    private fun focusedPackage(): String? {
        val r = runSu("dumpsys window | grep -e mCurrentFocus -e mFocusedApp", 5_000L)
        if (!r.finished) return null
        val focused = Regex("mFocusedApp=ActivityRecord\\{[^ ]* u\\d+ ([^/ ]+)/").find(r.output)
        if (focused != null) return focused.groupValues[1]
        val current = Regex("mCurrentFocus=Window\\{[^}]* u\\d+ ([^/}]+)/").find(r.output)
        return current?.groupValues?.getOrNull(1)
    }

    private fun captureForTrigger(ctx: Context, attempt: Int) {
        if (!AutoCaptureStore.isScreenCaptureEnabled(ctx)) return
        val pkg = focusedPackage()
        val unusable = pkg == null ||
            pkg == ctx.packageName ||
            pkg.contains("systemui", ignoreCase = true)
        if (unusable) {
            if (attempt < MANUAL_RETRY) {
                try {
                    Thread.sleep(250L)
                } catch (_: InterruptedException) {
                    Thread.currentThread().interrupt()
                    return
                }
                captureForTrigger(ctx, attempt + 1)
            } else {
                AutoCaptureStore.noteRejected(ctx, "not_target", System.currentTimeMillis())
                AutoCaptureTriggerService.updateText(ctx, "当前页面无法识别，换个页面再点")
            }
            return
        }
        val targetPackage = pkg ?: return
        val firedAt = System.currentTimeMillis()
        val bitmap = rootScreenshot()
        if (bitmap == null) {
            AutoCaptureStore.noteRejected(ctx, "screenshot_failed", firedAt)
            AutoCaptureStore.noteScreenCaptureResult(ctx, "截图失败（系统限制）")
            AutoCaptureTriggerService.updateText(ctx, "截图失败（系统限制），换个页面再点")
            return
        }
        try {
            if (AutoCaptureStore.isScreenCaptureAiEnabled(ctx)) {
                savePendingScreenShot(ctx, targetPackage, bitmap, firedAt)
            } else {
                val lines = OcrEngine.recognize(bitmap)
                val texts = lines.map { it.text }
                if (texts.isEmpty()) {
                    AutoCaptureStore.noteRejected(ctx, "ocr_empty", firedAt)
                    AutoCaptureTriggerService.updateText(ctx, "没识别到文字，换个页面再点")
                    return
                }
                val verdict = AutoCaptureRules.classify(targetPackage, texts)
                AutoCaptureStore.noteSample(
                    ctx,
                    if (verdict.looksLikeTransaction) "ok_ocr" else verdict.reason,
                    "ocr",
                    texts,
                    lines.size,
                    1,
                )
                if (!verdict.looksLikeTransaction) {
                    AutoCaptureStore.noteRejected(ctx, verdict.reason, firedAt)
                    AutoCaptureTriggerService.updateText(ctx, "这页不像账单，换个页面再点")
                    return
                }
                val shot = saveLearnSample(ctx, targetPackage, bitmap, texts, lines, firedAt)
                appendOcrEvent(
                    ctx,
                    targetPackage,
                    firedAt,
                    bitmap.width,
                    bitmap.height,
                    texts,
                    lines,
                    shot,
                )
                AutoCaptureStore.noteCaptured(ctx, firedAt)
                AutoCaptureTriggerService.notifyCaptured(ctx)
            }
        } finally {
            bitmap.recycle()
        }
    }

    /** AI 识别路径：压缩截图写 cacheDir 临时文件，唤起 App 走 Dart 侧 AI 理解。 */
    private fun savePendingScreenShot(
        ctx: Context,
        pkg: String,
        bitmap: Bitmap,
        firedAt: Long,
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
            val out = ByteArrayOutputStream()
            try {
                scaled.compress(Bitmap.CompressFormat.JPEG, 82, out)
            } finally {
                if (scaled !== bitmap) scaled.recycle()
            }
            val bytes = out.toByteArray()
            val meta = JSONObject()
                .put("package", pkg)
                .put("appLabel", AutoCaptureRules.appLabel(ctx, pkg))
                .put("capturedAt", firedAt)
                .put("mode", "manual")
            val ok = bytes.isNotEmpty() &&
                AutoCaptureStore.writePendingScreenShot(ctx, bytes, meta)
            if (!ok) {
                AutoCaptureStore.noteRejected(ctx, "screenshot_save_failed", firedAt)
                AutoCaptureStore.noteScreenCaptureResult(ctx, "截图保存失败")
                AutoCaptureTriggerService.updateText(ctx, "截图保存失败，请重试")
                return
            }
            AutoCaptureStore.noteScreenCaptureResult(ctx, "已截图，正在打开 App 识别")
            AutoCaptureTriggerService.updateText(ctx, "已截图，正在打开 XuPurse…")
            main.post { launchAppForScreenCapture(ctx) }
        } catch (_: Throwable) {
            AutoCaptureStore.noteRejected(ctx, "screenshot_save_failed", firedAt)
            AutoCaptureStore.noteScreenCaptureResult(ctx, "截图保存失败")
            AutoCaptureTriggerService.updateText(ctx, "截图保存失败，请重试")
        }
    }

    private fun launchAppForScreenCapture(ctx: Context) {
        try {
            val intent = Intent(ctx, MainActivity::class.java).apply {
                addFlags(
                    Intent.FLAG_ACTIVITY_NEW_TASK or
                        Intent.FLAG_ACTIVITY_SINGLE_TOP or
                        Intent.FLAG_ACTIVITY_CLEAR_TOP,
                )
                putExtra("xupurse_screen_capture", true)
            }
            ctx.startActivity(intent)
        } catch (_: Throwable) {
            // 交给常驻通知点击兜底
        }
    }

    private fun appendOcrEvent(
        ctx: Context,
        pkg: String,
        firedAt: Long,
        width: Int,
        height: Int,
        texts: List<String>,
        lines: List<OcrEngine.Line>,
        learnShot: String?,
    ) {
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
            put("appLabel", AutoCaptureRules.appLabel(ctx, pkg))
            put("capturedAt", firedAt)
            put("status", "ok")
            put("windowTitle", "")
            put("windowClass", "ocr")
            put("w", width)
            put("h", height)
            put("shot", learnShot ?: "")
            put("texts", JSONArray(texts))
            put("nodes", nodes)
        }
        AutoCaptureStore.append(ctx, event)
    }

    /** 最近一次手动识别截图 + OCR 文本/坐标（「教它识别」用）。 */
    private fun saveLearnSample(
        ctx: Context,
        pkg: String,
        bitmap: Bitmap,
        texts: List<String>,
        lines: List<OcrEngine.Line>,
        firedAt: Long,
    ): String? {
        return try {
            val dir = AutoCaptureStore.captureDir(ctx)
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
                .put("appLabel", AutoCaptureRules.appLabel(ctx, pkg))
                .put("capturedAt", firedAt)
                .put("texts", JSONArray(texts))
                .put("nodes", nodes)
            File(dir, "last_manual.json").writeText(obj.toString(), Charsets.UTF_8)
            image.absolutePath
        } catch (_: Throwable) {
            null
        }
    }
}
