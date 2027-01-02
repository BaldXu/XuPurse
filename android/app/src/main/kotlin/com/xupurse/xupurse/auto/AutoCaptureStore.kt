package com.xupurse.xupurse.auto

import android.content.Context
import android.content.SharedPreferences
import org.json.JSONArray
import org.json.JSONObject
import java.io.File

/**
 * 自动记账原生侧持久化：配置 + 采集事件队列。
 *
 * 为什么用文件队列而不是直接写数据库：
 * - 无障碍服务可能在 App 完全没启动时触发，此时 Flutter 引擎不存在，
 *   drift 库（book-<id>.sqlite）既不能安全打开也不该由原生去猜账本；
 * - 原生只负责「如实记录发生了什么」，所有业务判断（字段解析、合并、
 *   去重、置信度、入账）都留在 Dart 侧单点，避免两套逻辑漂移。
 *
 * 配置走独立 prefs（`xupurse_auto_capture`），不读 Flutter 的
 * FlutterSharedPreferences：原生组件可能先于 Flutter 启动。
 * 自动监听范围见 AutoCaptureAccessibilityService.MONITOR_PACKAGES。
 */
object AutoCaptureStore {
    private const val PREFS_NAME = "xupurse_auto_capture"
    private const val KEY_ENABLED = "enabled"
    private const val KEY_ROOT_MODE = "root_mode"
    private const val KEY_LAST_CAPTURE_AT = "last_capture_at"
    private const val KEY_LAST_REJECT_REASON = "last_reject_reason"
    private const val KEY_LAST_REJECT_AT = "last_reject_at"
    private const val KEY_LAST_SAMPLE = "last_sample"
    private const val KEY_TEMPLATE_ANCHORS = "template_anchors"
    private const val KEY_SCREEN_CAPTURE_ENABLED = "screen_capture_enabled"
    private const val KEY_SCREEN_CAPTURE_AI = "screen_capture_ai_enabled"
    private const val KEY_SCREEN_CAPTURE_LAST = "screen_capture_last_result"

    /** 队列文件超过该体积时裁剪（防止用户长期不开 App 撑爆存储）。 */
    private const val MAX_FILE_BYTES = 256 * 1024

    /** 裁剪时保留最近多少行。 */
    private const val KEEP_LINES_ON_TRIM = 120

    private fun prefs(context: Context): SharedPreferences =
        context.applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

    fun isEnabled(context: Context): Boolean = prefs(context).getBoolean(KEY_ENABLED, false)

    fun setEnabled(context: Context, enabled: Boolean) {
        prefs(context).edit().putBoolean(KEY_ENABLED, enabled).apply()
    }

    /** ROOT 通道开关（实验性）：用 root 代替无障碍做识屏 + 监听。 */
    fun isRootMode(context: Context): Boolean =
        prefs(context).getBoolean(KEY_ROOT_MODE, false)

    fun setRootMode(context: Context, enabled: Boolean) {
        prefs(context).edit().putBoolean(KEY_ROOT_MODE, enabled).apply()
    }

    fun noteCaptured(context: Context, at: Long) {
        prefs(context).edit().putLong(KEY_LAST_CAPTURE_AT, at).apply()
    }

    fun lastCaptureAt(context: Context): Long =
        prefs(context).getLong(KEY_LAST_CAPTURE_AT, 0L)

    /** 记录「这次页面为什么没生成候选」，供状态页排查（真机调参关键）。 */
    fun noteRejected(context: Context, reason: String, at: Long) {
        prefs(context).edit()
            .putString(KEY_LAST_REJECT_REASON, reason)
            .putLong(KEY_LAST_REJECT_AT, at)
            .apply()
    }

    fun lastRejectReason(context: Context): String =
        prefs(context).getString(KEY_LAST_REJECT_REASON, "") ?: ""

    fun lastRejectAt(context: Context): Long =
        prefs(context).getLong(KEY_LAST_REJECT_AT, 0L)

    /** 学习模板的锚点索引（JSON 字符串，由 Dart 下发）。 */
    fun templateAnchors(context: Context): String =
        prefs(context).getString(KEY_TEMPLATE_ANCHORS, "") ?: ""

    fun setTemplateAnchors(context: Context, raw: String) {
        prefs(context).edit().putString(KEY_TEMPLATE_ANCHORS, raw).apply()
    }

    /** 自动记账的私有目录（队列、最近一次手动识别截图都在这里）。 */
    fun captureDir(context: Context): File {
        val dir = File(context.applicationContext.filesDir, "auto_capture")
        if (!dir.exists()) dir.mkdirs()
        return dir
    }

    /** 截图记账开关（与自动监听总开关独立，互不影响）。 */
    fun isScreenCaptureEnabled(context: Context): Boolean =
        prefs(context).getBoolean(KEY_SCREEN_CAPTURE_ENABLED, false)

    fun setScreenCaptureEnabled(context: Context, enabled: Boolean) {
        prefs(context).edit().putBoolean(KEY_SCREEN_CAPTURE_ENABLED, enabled).apply()
    }

    /**
     * 截图识别是否走 AI（识屏记账的「AI 识别」开关 + AI 已配置 + 图片能力已验证，
     * 由 Dart 侧算好「实际是否可用」再下发）。false = 走原来的本机 OCR。
     */
    fun isScreenCaptureAiEnabled(context: Context): Boolean =
        prefs(context).getBoolean(KEY_SCREEN_CAPTURE_AI, false)

    fun setScreenCaptureAiEnabled(context: Context, enabled: Boolean) {
        prefs(context).edit().putBoolean(KEY_SCREEN_CAPTURE_AI, enabled).apply()
    }

    /** 截图记账最近一次结果文案（设置页状态展示用，不含任何交易内容）。 */
    fun noteScreenCaptureResult(context: Context, message: String) {
        prefs(context).edit().putString(KEY_SCREEN_CAPTURE_LAST, message).apply()
    }

    fun lastScreenCaptureResult(context: Context): String =
        prefs(context).getString(KEY_SCREEN_CAPTURE_LAST, "") ?: ""

    /** 临时截图目录（cacheDir 下，处理完由 Dart 读取后立即删除，不进相册/备份）。 */
    fun screenCaptureDir(context: Context): File {
        val dir = File(context.applicationContext.cacheDir, "screen_capture")
        if (!dir.exists()) dir.mkdirs()
        return dir
    }

    /**
     * 写入一张待识别的截图。
     *
     * 只保留最近一张：先删旧 meta（提交标记）再写图，最后写 meta —— 中途被杀
     * 只会留下无 meta 的孤儿图，Dart 侧读不到半成品。
     */
    @Synchronized
    fun writePendingScreenShot(context: Context, bytes: ByteArray, meta: JSONObject): Boolean {
        val dir = screenCaptureDir(context)
        return try {
            val metaFile = File(dir, "pending.json")
            if (metaFile.exists()) metaFile.delete()
            val image = File(dir, "pending.jpg")
            image.writeBytes(bytes)
            meta.put("path", image.absolutePath)
            metaFile.writeText(meta.toString(), Charsets.UTF_8)
            true
        } catch (_: Throwable) {
            false
        }
    }

    /**
     * 取走待识别的截图元信息（只返回一次：读后删除 meta；图片由 Dart 读完删除）。
     * meta.mode = manual（手动识别）/ auto（自动监测兜底）。
     */
    @Synchronized
    fun takePendingScreenShot(context: Context): String? {
        val dir = screenCaptureDir(context)
        val metaFile = File(dir, "pending.json")
        if (!metaFile.exists()) return null
        return try {
            val raw = metaFile.readText(Charsets.UTF_8)
            metaFile.delete()
            raw
        } catch (_: Throwable) {
            null
        }
    }

    /** 清理待处理截图（关闭开关 / 识别失败 / 取消时兜底调用）。 */
    @Synchronized
    fun clearPendingScreenShot(context: Context) {
        val dir = screenCaptureDir(context)
        try {
            File(dir, "pending.json").delete()
            dir.listFiles()?.forEach { f ->
                if (f.name.startsWith("pending.")) f.delete()
            }
        } catch (_: Throwable) {
            // 忽略
        }
    }

    /**
     * 记录「最近一次被判定过的页面」原文样本。
     *
     * 真机调参的唯一依据：微信/支付宝改版后，只有看到实际读到的文字，
     * 才知道是「规则太窄」还是「页面根本读不出节点」（后者才需要上 OCR）。
     * 只保留最近一次，最多 8 条文本，不落盘到文件、不联网。
     */
    fun noteSample(
        context: Context,
        reason: String,
        windowClass: String,
        texts: List<String>,
        nodeCount: Int = 0,
        windowCount: Int = 0,
    ) {
        try {
            val obj = JSONObject()
                .put("reason", reason)
                .put("windowClass", windowClass)
                .put("at", System.currentTimeMillis())
                .put("nodeCount", nodeCount)
                .put("windowCount", windowCount)
                .put("texts", JSONArray(texts.take(8)))
            prefs(context).edit().putString(KEY_LAST_SAMPLE, obj.toString()).apply()
        } catch (_: Throwable) {
            // 诊断信息写失败不影响采集。
        }
    }

    /** 读取最近一次页面样本；没有则返回 null。 */
    fun lastSample(context: Context): JSONObject? {
        val raw = prefs(context).getString(KEY_LAST_SAMPLE, null) ?: return null
        return try {
            JSONObject(raw)
        } catch (_: Throwable) {
            null
        }
    }

    private fun queueFile(context: Context): File {
        return File(captureDir(context), "queue.jsonl")
    }

    /**
     * 追加一条采集事件（一行一个 JSON）。
     *
     * 同步方法：服务线程与 MethodChannel 线程可能并发，必须串行化。
     */
    @Synchronized
    fun append(context: Context, event: JSONObject) {
        val file = queueFile(context)
        try {
            file.appendText(event.toString() + "\n", Charsets.UTF_8)
            if (file.length() > MAX_FILE_BYTES) trim(file)
        } catch (_: Throwable) {
            // 写队列失败不影响服务本身（下一次事件还能重试）。
        }
    }

    /** 裁剪：只保留最近 [KEEP_LINES_ON_TRIM] 行，整文件重写。 */
    private fun trim(file: File) {
        try {
            val lines = file.readLines(Charsets.UTF_8).filter { it.isNotBlank() }
            val kept = if (lines.size > KEEP_LINES_ON_TRIM) {
                lines.subList(lines.size - KEEP_LINES_ON_TRIM, lines.size)
            } else {
                lines
            }
            file.writeText(kept.joinToString("\n", postfix = if (kept.isEmpty()) "" else "\n"), Charsets.UTF_8)
        } catch (_: Throwable) {
            // 裁剪失败就留着，下次再试。
        }
    }

    /** 读取全部事件但不删除（Dart 处理成功后通过 [ack] 只移除已消费部分）。 */
    @Synchronized
    fun peek(context: Context): String {
        val file = queueFile(context)
        if (!file.exists()) return ""
        return try {
            file.readText(Charsets.UTF_8)
        } catch (_: Throwable) {
            ""
        }
    }

    /**
     * 确认消费：只移除 [consumed] 这段前缀。
     *
     * 读取之后若又有新事件追加（或队列被裁剪），旧内容可能已不是当前文件前缀；
     * 此时不清空，宁可下次重放（Dart 侧按指纹幂等合并），也不能误删新事件。
     */
    @Synchronized
    fun ack(context: Context, consumed: String) {
        if (consumed.isEmpty()) return
        val file = queueFile(context)
        if (!file.exists()) return
        try {
            val content = file.readText(Charsets.UTF_8)
            if (content.startsWith(consumed)) {
                file.writeText(content.substring(consumed.length), Charsets.UTF_8)
            }
        } catch (_: Throwable) {
            // 忽略：ack 失败下次会重放，由 Dart 侧幂等去重。
        }
    }

    @Synchronized
    fun size(context: Context): Int {
        val file = queueFile(context)
        if (!file.exists()) return 0
        return try {
            file.readLines(Charsets.UTF_8).count { it.isNotBlank() }
        } catch (_: Throwable) {
            0
        }
    }

    @Synchronized
    fun clear(context: Context) {
        try {
            queueFile(context).writeText("", Charsets.UTF_8)
        } catch (_: Throwable) {
            // 忽略
        }
    }
}
