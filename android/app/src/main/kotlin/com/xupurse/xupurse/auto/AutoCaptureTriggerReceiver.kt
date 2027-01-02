package com.xupurse.xupurse.auto

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * 自动记账：状态栏通知上的两个入口。
 *
 * - 「识别」按钮（[AutoCaptureTriggerService.ACTION_TRIGGER]）→ 截图 + OCR；
 *   点卡片其余区域不会走到这里（那是打开 App 的 Activity PendingIntent）。
 * - 通知被划掉（[AutoCaptureTriggerService.ACTION_REPOST]）→ 把常驻通知补回来。
 *
 * Receiver 只做转发，耗时的截图/识别不在这里做。
 */
class AutoCaptureTriggerReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        val app = context.applicationContext
        when (intent?.action) {
            AutoCaptureTriggerService.ACTION_REPOST ->
                AutoCaptureTriggerService.repost(app)
            else -> {
                if (AutoCaptureStore.isRootMode(app)) {
                    RootCapture.requestManualCapture(app)
                } else {
                    AutoCaptureAccessibilityService.requestScreenCapture(app)
                }
            }
        }
    }
}
