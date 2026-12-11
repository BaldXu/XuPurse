package com.xupurse.xupurse.auto

import android.accessibilityservice.AccessibilityServiceInfo
import android.app.Activity
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.provider.Settings
import android.view.accessibility.AccessibilityManager
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * 自动记账的 Flutter 通道（`xupurse/auto_capture`）。
 *
 * 职责刻意很薄：配置读写、状态查询、队列搬运、跳系统设置页。
 * 业务解析/去重/入账全在 Dart 侧，原生不碰数据库。
 *
 * 方法：
 * - `status`：权限/连接/队列/最近抓取与最近一次被丢弃原因（真机调参靠它）
 * - `setConfig`：{enabled, targets}，立即生效并刷新 serviceInfo 包名白名单
 * - `drain`：取出全部采集事件（JSON 行文本）并清空队列
 * - `clearQueue`：丢弃未消费事件
 * - `openSettings` / `openAppDetails` / `openBatterySettings`：权限引导
 */
class AutoCaptureBridge(
    private val activity: Activity,
    messenger: BinaryMessenger,
) : MethodChannel.MethodCallHandler {

    companion object {
        const val CHANNEL = "xupurse/auto_capture"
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
                    val targets = call.argument<List<String>>("targets") ?: emptyList()
                    AutoCaptureStore.setEnabled(activity, enabled)
                    AutoCaptureStore.setTargets(activity, targets)
                    AutoCaptureAccessibilityService.refreshConfig(activity)
                    result.success(statusMap())
                }
                "drain" -> result.success(AutoCaptureStore.drain(activity))
                "clearQueue" -> {
                    AutoCaptureStore.clear(activity)
                    result.success(statusMap())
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

    private fun statusMap(): Map<String, Any> {
        val sample = AutoCaptureStore.lastSample(activity)
        val sampleTexts = ArrayList<String>()
        val arr = sample?.optJSONArray("texts")
        if (arr != null) {
            for (i in 0 until arr.length()) sampleTexts.add(arr.optString(i))
        }
        return mapOf(
            "enabled" to AutoCaptureStore.isEnabled(activity),
            "permissionEnabled" to accessibilityPermissionEnabled(),
            "serviceConnected" to AutoCaptureAccessibilityService.connected,
            "targets" to AutoCaptureStore.targets(activity),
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
     * 无障碍「权限」是否已开。
     *
     * 不能用服务生命周期判断：进程被杀后服务不再连接，但权限仍然是开着的。
     * 这里查系统已启用列表，再用 Settings.Secure 的字符串兜底——部分 ROM 的
     * getEnabledAccessibilityServiceList 只返回「已绑定」的服务。
     */
    private fun accessibilityPermissionEnabled(): Boolean {
        try {
            val am = activity.getSystemService(Context.ACCESSIBILITY_SERVICE) as? AccessibilityManager
            val services = am?.getEnabledAccessibilityServiceList(AccessibilityServiceInfo.FEEDBACK_ALL_MASK)
            if (services != null) {
                for (info in services) {
                    val si = info.resolveInfo?.serviceInfo ?: continue
                    if (si.packageName == activity.packageName &&
                        sameServiceClass(si.name, AutoCaptureAccessibilityService::class.java.name)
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
                activity.contentResolver,
                Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES,
            ) ?: return false
            raw.split(':').any { entry ->
                val parts = entry.split('/')
                parts.size == 2 &&
                    parts[0] == activity.packageName &&
                    sameServiceClass(parts[1], AutoCaptureAccessibilityService::class.java.name)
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
