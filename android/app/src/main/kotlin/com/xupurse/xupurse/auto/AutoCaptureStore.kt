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
 */
object AutoCaptureStore {
    private const val PREFS_NAME = "xupurse_auto_capture"
    private const val KEY_ENABLED = "enabled"
    private const val KEY_TARGETS = "targets"
    private const val KEY_LAST_CAPTURE_AT = "last_capture_at"
    private const val KEY_LAST_REJECT_REASON = "last_reject_reason"
    private const val KEY_LAST_REJECT_AT = "last_reject_at"
    private const val KEY_LAST_SAMPLE = "last_sample"

    /** 队列文件超过该体积时裁剪（防止用户长期不开 App 撑爆存储）。 */
    private const val MAX_FILE_BYTES = 256 * 1024

    /** 裁剪时保留最近多少行。 */
    private const val KEEP_LINES_ON_TRIM = 120

    /** 默认监听目标：微信、支付宝。用户可在 App 内逐项关闭。 */
    val DEFAULT_TARGETS = listOf("com.tencent.mm", "com.eg.android.AlipayGphone")

    private fun prefs(context: Context): SharedPreferences =
        context.applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

    fun isEnabled(context: Context): Boolean = prefs(context).getBoolean(KEY_ENABLED, false)

    fun setEnabled(context: Context, enabled: Boolean) {
        prefs(context).edit().putBoolean(KEY_ENABLED, enabled).apply()
    }

    fun targets(context: Context): List<String> {
        val raw = prefs(context).getString(KEY_TARGETS, null) ?: return DEFAULT_TARGETS
        val list = raw.split(',').map { it.trim() }.filter { it.isNotEmpty() }
        return if (list.isEmpty()) DEFAULT_TARGETS else list
    }

    fun setTargets(context: Context, targets: List<String>) {
        val normalized = targets.map { it.trim() }.filter { it.isNotEmpty() }.distinct()
        prefs(context).edit().putString(KEY_TARGETS, normalized.joinToString(",")).apply()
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
        val dir = File(context.applicationContext.filesDir, "auto_capture")
        if (!dir.exists()) dir.mkdirs()
        return File(dir, "queue.jsonl")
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

    /** 取出全部事件并清空队列（Dart 侧消费一次拿走）。 */
    @Synchronized
    fun drain(context: Context): String {
        val file = queueFile(context)
        if (!file.exists()) return ""
        return try {
            val content = file.readText(Charsets.UTF_8)
            file.writeText("", Charsets.UTF_8)
            content
        } catch (_: Throwable) {
            ""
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
