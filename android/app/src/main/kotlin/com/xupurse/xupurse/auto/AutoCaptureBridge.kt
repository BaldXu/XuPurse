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

/**
 * 自动记账的 Flutter 通道（`xupurse/auto_capture`）。
 *
 * 职责刻意很薄：配置读写、状态查询、队列搬运、跳系统设置页。
 * 业务解析/去重/入账全在 Dart 侧，原生不碰数据库。
 *
 * 方法：
 * - `status`：权限/连接/队列/最近抓取与最近一次被丢弃原因（真机调参靠它）
 * - `setConfig`：{enabled}，立即生效；自动监听固定为微信 / 支付宝
 * - `drain`：取出全部采集事件（JSON 行文本）并清空队列
 * - `clearQueue`：丢弃未消费事件
 * - `ocrImage`：对相册选中的图片做一次本机 OCR，返回行文本 + 坐标（JSON 字符串）
 * - `openSettings` / `openAppDetails` / `openBatterySettings`：权限引导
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
                "drain" -> result.success(AutoCaptureStore.drain(activity))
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
                                val lines = OcrEngine.recognize(bitmap)
                                bitmap.recycle()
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
                                activity.runOnUiThread { result.success(arr.toString()) }
                            } catch (t: Throwable) {
                                activity.runOnUiThread {
                                    result.error("ocr_failed", t.message ?: t.toString(), null)
                                }
                            }
                        }.start()
                    }
                }
                // 状态栏「一键识别」前台服务：用户打开自动记账且已授通知权限时启动。
                "startTrigger" -> {
                    AutoCaptureTriggerService.start(activity)
                    result.success(true)
                }
                "stopTrigger" -> {
                    AutoCaptureTriggerService.stop(activity)
                    result.success(true)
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

    private fun statusMap(): Map<String, Any> {
        val sample = AutoCaptureStore.lastSample(activity)
        val sampleTexts = ArrayList<String>()
        val arr = sample?.optJSONArray("texts")
        if (arr != null) {
            for (i in 0 until arr.length()) sampleTexts.add(arr.optString(i))
        }
        return mapOf(
            "enabled" to AutoCaptureStore.isEnabled(activity),
            "permissionEnabled" to AutoCaptureAccessibilityService.isPermissionEnabled(activity),
            "serviceConnected" to AutoCaptureAccessibilityService.connected,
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
