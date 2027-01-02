package com.xupurse.xupurse.auto

import android.app.Activity
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.net.Uri
import android.provider.Settings
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray
import org.json.JSONObject
import java.io.File

/**
 * 自动记账的 Flutter 通道（`xupurse/auto_capture`）。
 *
 * 职责刻意很薄：配置读写、状态查询、队列搬运、跳系统设置页。
 * 业务解析/去重/入账全在 Dart 侧，原生不碰数据库。
 *
 * 方法：
 * - `status`：权限/连接/队列/最近抓取与最近一次被丢弃原因（真机调参靠它）
 * - `setConfig`：{enabled}，自动记账总开关，立即生效；监听名单见 AutoCaptureAccessibilityService
 * - `setScreenCaptureConfig`：{enabled}，截图记账独立开关（常驻通知/一键截图）
 * - `takePendingScreenCapture`：取走待识别的截图（路径 + 来源/时间，只返回一次）
 * - `clearPendingScreenCapture`：丢弃待识别截图（取消/关闭开关）
 * - `setTemplateAnchors`：{rules} 下发学习模板的「包名 + 锚点」索引（原生放行用）
 * - `peek` / `ack`：读取全部采集事件（JSON 行文本）；Dart 完整处理成功后再确认消费
 * - `clearQueue`：丢弃未消费事件
 * - `ocrImage`：对相册选中的图片做一次本机 OCR，返回图宽高 + 行文本/坐标
 * - `ocrRegions`：{path, regions:[{x,y,w,h}]} 对归一化区域裁剪放大后分别 OCR
 * - `latestLearnSample` / `clearLearnSample`：最近一次手动识别截图与 OCR 文本（教它识别用）
 * - `openSettings` / `openAppDetails` / `openBatterySettings`：权限引导
 * - `rootStatus` / `requestRoot` / `setRootMode`：ROOT 通道（实验性）状态、授权、开关
 */
class AutoCaptureBridge(
    private val activity: Activity,
    messenger: BinaryMessenger,
) : MethodChannel.MethodCallHandler {

    companion object {
        const val CHANNEL = "xupurse/auto_capture"
        private const val OCR_MAX_DIMENSION = 3000
    }

    private val channel = MethodChannel(messenger, CHANNEL)

    fun install() {
        channel.setMethodCallHandler(this)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        try {
            when (call.method) {
                "status" -> result.success(statusMap())
                "setConfig" -> {
                    val enabled = call.argument<Boolean>("enabled") ?: false
                    AutoCaptureStore.setEnabled(activity, enabled)
                    AutoCaptureAccessibilityService.refreshConfig(activity)
                    result.success(statusMap())
                }
                "setScreenCaptureConfig" -> {
                    val enabled = call.argument<Boolean>("enabled") ?: false
                    AutoCaptureStore.setScreenCaptureEnabled(activity, enabled)
                    if (!enabled) AutoCaptureStore.clearPendingScreenShot(activity)
                    AutoCaptureAccessibilityService.refreshConfig(activity)
                    result.success(statusMap())
                }
                "setScreenCaptureAiConfig" -> {
                    val enabled = call.argument<Boolean>("enabled") ?: false
                    AutoCaptureStore.setScreenCaptureAiEnabled(activity, enabled)
                    AutoCaptureAccessibilityService.refreshConfig(activity)
                    result.success(statusMap())
                }
                "takePendingScreenCapture" -> result.success(AutoCaptureStore.takePendingScreenShot(activity))
                "clearPendingScreenCapture" -> {
                    AutoCaptureStore.clearPendingScreenShot(activity)
                    result.success(true)
                }
                "setTemplateAnchors" -> {
                    val raw = call.argument<String>("rules") ?: "[]"
                    AutoCaptureStore.setTemplateAnchors(activity, raw)
                    AutoCaptureAccessibilityService.refreshConfig(activity)
                    result.success(true)
                }
                "peek" -> result.success(AutoCaptureStore.peek(activity))
                "ack" -> {
                    val consumed = call.argument<String>("consumed") ?: ""
                    AutoCaptureStore.ack(activity, consumed)
                    result.success(true)
                }
                "clearQueue" -> {
                    AutoCaptureStore.clear(activity)
                    result.success(statusMap())
                }
                // 识图调账：对指定图片做一次本机 OCR（不依赖无障碍服务、不写候选队列）。
                // OcrEngine 内部阻塞等待 ML Kit 回调，必须离开主线程，识别完再回主线程。
                "ocrImage" -> {
                    val path = call.argument<String>("path")
                    if (path.isNullOrBlank()) {
                        result.error("bad_args", "缺少图片路径", null)
                    } else {
                        Thread {
                            try {
                                val bitmap = decodeOcrBitmap(path)
                                if (bitmap == null) {
                                    activity.runOnUiThread {
                                        result.error("decode_failed", "图片读取失败", null)
                                    }
                                    return@Thread
                                }
                                val width = bitmap.width
                                val height = bitmap.height
                                val lines = OcrEngine.recognize(bitmap)
                                bitmap.recycle()
                                val out = JSONObject()
                                    .put("w", width)
                                    .put("h", height)
                                    .put("lines", linesJson(lines))
                                activity.runOnUiThread { result.success(out.toString()) }
                            } catch (t: Throwable) {
                                activity.runOnUiThread {
                                    result.error("ocr_failed", t.message ?: t.toString(), null)
                                }
                            }
                        }.start()
                    }
                }
                // 识图调账·模板补识别：按归一化区域裁剪并放大后 OCR（整图漏读时兜底）。
                // 返回与 regions 等长的数组，每项 {w,h,lines:[{t,b}]}。
                "ocrRegions" -> {
                    val path = call.argument<String>("path")
                    val regions = call.argument<List<*>>("regions")
                    if (path.isNullOrBlank() || regions == null) {
                        result.error("bad_args", "缺少图片路径或区域", null)
                    } else {
                        Thread {
                            try {
                                val bitmap = decodeOcrBitmap(path)
                                if (bitmap == null) {
                                    activity.runOnUiThread {
                                        result.error("decode_failed", "图片读取失败", null)
                                    }
                                    return@Thread
                                }
                                val out = try {
                                    val arr = JSONArray()
                                    for (region in regions) {
                                        arr.put(
                                            if (region is Map<*, *>) {
                                                cropAndRecognize(bitmap, region)
                                            } else {
                                                emptyOcrJson()
                                            },
                                        )
                                    }
                                    arr
                                } finally {
                                    bitmap.recycle()
                                }
                                activity.runOnUiThread { result.success(out.toString()) }
                            } catch (t: Throwable) {
                                activity.runOnUiThread {
                                    result.error("ocr_failed", t.message ?: t.toString(), null)
                                }
                            }
                        }.start()
                    }
                }
                // 状态栏「一键识别」前台服务：用户打开自动记账且已授通知权限时启动。
                "latestLearnSample" -> result.success(readLearnSample())
                "clearLearnSample" -> {
                    val dir = AutoCaptureStore.captureDir(activity)
                    File(dir, "last_manual.jpg").delete()
                    File(dir, "last_manual.json").delete()
                    result.success(true)
                }
                "startTrigger" -> {
                    AutoCaptureTriggerService.start(activity)
                    result.success(true)
                }
                "stopTrigger" -> {
                    AutoCaptureTriggerService.stop(activity)
                    result.success(true)
                }
                // ROOT 通道（实验性）：状态检查 / 主动申请授权 / 开关切换。
                // su 可能弹授权框或跑命令，不能阻塞平台线程（主线程），一律丢后台线程。
                "rootStatus" -> {
                    Thread {
                        val ok = RootCapture.checkRoot()
                        if (ok) RootCapture.refreshConfig(activity)
                        activity.runOnUiThread { result.success(ok) }
                    }.start()
                }
                "requestRoot" -> {
                    Thread {
                        val ok = RootCapture.requestRoot()
                        if (ok) RootCapture.refreshConfig(activity)
                        activity.runOnUiThread { result.success(ok) }
                    }.start()
                }
                "setRootMode" -> {
                    val enabled = call.argument<Boolean>("enabled") ?: false
                    AutoCaptureStore.setRootMode(activity, enabled)
                    RootCapture.refreshConfig(activity)
                    result.success(statusMap())
                }
                "openSettings" -> {
                    result.success(openAccessibilitySettings())
                }
                "openAppDetails" -> {
                    result.success(openAppDetails())
                }
                "openBatterySettings" -> {
                    result.success(openBatterySettings())
                }
                else -> result.notImplemented()
            }
        } catch (t: Throwable) {
            result.error("auto_capture_failed", t.message ?: t.toString(), null)
        }
    }

    /**
     * 解码 OCR 用 Bitmap：先读尺寸，再按最长边 ≤ 3000px 做 2 的幂降采样，
     * 避免相册大图解码后 OOM。坐标跟着位图走，Dart 只用相对位置。
     */
    private fun decodeOcrBitmap(path: String): Bitmap? {
        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeFile(path, bounds)
        if (bounds.outWidth <= 0 || bounds.outHeight <= 0) return null
        var sample = 1
        val maxDim = maxOf(bounds.outWidth, bounds.outHeight)
        while (maxDim / sample > OCR_MAX_DIMENSION) sample *= 2
        val opts = BitmapFactory.Options().apply {
            inSampleSize = sample
            inPreferredConfig = Bitmap.Config.ARGB_8888
        }
        return BitmapFactory.decodeFile(path, opts)
    }

    /** OCR 行 → [{t, b:[l,t,r,b]}]。 */
    private fun linesJson(lines: List<OcrEngine.Line>): JSONArray {
        val arr = JSONArray()
        for (line in lines) {
            arr.put(
                JSONObject()
                    .put("t", line.text)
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
        return arr
    }

    private fun emptyOcrJson(): JSONObject =
        JSONObject().put("w", 0).put("h", 0).put("lines", JSONArray())

    /**
     * 裁剪归一化区域（相对解码后的整图）→ 小图最长边 ≤ 800 时放大 2 倍再 OCR。
     * 返回坐标是小图局部坐标，调用方只用来取金额文本。
     */
    private fun cropAndRecognize(base: Bitmap, region: Map<*, *>): JSONObject {
        val x = (region["x"] as? Number)?.toDouble() ?: 0.0
        val y = (region["y"] as? Number)?.toDouble() ?: 0.0
        val w = (region["w"] as? Number)?.toDouble() ?: 0.0
        val h = (region["h"] as? Number)?.toDouble() ?: 0.0
        if (w <= 0.0 || h <= 0.0) return emptyOcrJson()

        val left = (x * base.width).toInt().coerceIn(0, base.width - 1)
        val top = (y * base.height).toInt().coerceIn(0, base.height - 1)
        val right = ((x + w) * base.width).toInt().coerceIn(left + 1, base.width)
        val bottom = ((y + h) * base.height).toInt().coerceIn(top + 1, base.height)
        val crop = Bitmap.createBitmap(base, left, top, right - left, bottom - top)
        val scale = if (maxOf(crop.width, crop.height) <= 800) 2 else 1
        val target = if (scale > 1) {
            Bitmap.createScaledBitmap(crop, crop.width * scale, crop.height * scale, true)
        } else {
            crop
        }
        return try {
            val lines = OcrEngine.recognize(target)
            JSONObject()
                .put("w", target.width)
                .put("h", target.height)
                .put("lines", linesJson(lines))
        } finally {
            if (target !== crop) target.recycle()
            crop.recycle()
        }
    }

    /** 最近一次手动识别暂存的截图 + OCR 文本（识别失败 / 有误时给学习配置用）。 */
    private fun readLearnSample(): String? {
        val dir = AutoCaptureStore.captureDir(activity)
        val json = File(dir, "last_manual.json")
        val image = File(dir, "last_manual.jpg")
        if (!json.exists() || !image.exists()) return null
        return try {
            json.readText(Charsets.UTF_8)
        } catch (_: Throwable) {
            null
        }
    }

    private fun statusMap(): Map<String, Any> {
        val sample = AutoCaptureStore.lastSample(activity)
        val sampleTexts = ArrayList<String>()
        val arr = sample?.optJSONArray("texts")
        if (arr != null) {
            for (i in 0 until arr.length()) sampleTexts.add(arr.optString(i))
        }
        return mapOf(
            "enabled" to AutoCaptureStore.isEnabled(activity),
            "screenCaptureEnabled" to AutoCaptureStore.isScreenCaptureEnabled(activity),
            "screenCaptureAiEnabled" to AutoCaptureStore.isScreenCaptureAiEnabled(activity),
            "screenCaptureLast" to AutoCaptureStore.lastScreenCaptureResult(activity),
            "permissionEnabled" to AutoCaptureAccessibilityService.isPermissionEnabled(activity),
            "serviceConnected" to AutoCaptureAccessibilityService.connected,
            "rootMode" to AutoCaptureStore.isRootMode(activity),
            "rootGranted" to RootCapture.rootGranted,
            "queueSize" to AutoCaptureStore.size(activity),
            "lastCaptureAt" to AutoCaptureStore.lastCaptureAt(activity),
            "lastRejectReason" to AutoCaptureStore.lastRejectReason(activity),
            "lastRejectAt" to AutoCaptureStore.lastRejectAt(activity),
            "lastEventAt" to AutoCaptureAccessibilityService.lastEventAt,
            "packageName" to activity.packageName,
            // 诊断：最近一次被判定过的页面（原文样本 + 窗口类名）。
            "lastSampleReason" to (sample?.optString("reason") ?: ""),
            "lastSampleClass" to (sample?.optString("windowClass") ?: ""),
            "lastSampleTexts" to sampleTexts,
            "lastSampleNodeCount" to (sample?.optInt("nodeCount") ?: 0),
            "lastSampleWindowCount" to (sample?.optInt("windowCount") ?: 0),
        )
    }

    /**
     * 无障碍「权限」是否已开（判断逻辑在 [AutoCaptureAccessibilityService]，
     * 前台服务启动前也要用同一份判断）。
     */
    private fun accessibilityPermissionEnabled(): Boolean =
        AutoCaptureAccessibilityService.isPermissionEnabled(activity)

    private fun openAccessibilitySettings(): Boolean = try {
        activity.startActivity(
            Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
        )
        true
    } catch (_: Throwable) {
        try {
            activity.startActivity(Intent(Settings.ACTION_SETTINGS).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
            true
        } catch (_: Throwable) {
            false
        }
    }

    private fun openAppDetails(): Boolean = try {
        activity.startActivity(
            Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:${activity.packageName}"))
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
        )
        true
    } catch (_: Throwable) {
        false
    }

    private fun openBatterySettings(): Boolean = try {
        activity.startActivity(
            Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
        )
        true
    } catch (_: Throwable) {
        openAppDetails()
    }
}
