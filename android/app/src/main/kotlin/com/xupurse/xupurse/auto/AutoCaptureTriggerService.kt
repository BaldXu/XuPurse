package com.xupurse.xupurse.auto

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.widget.RemoteViews
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import com.xupurse.xupurse.MainActivity
import com.xupurse.xupurse.R

/**
 * 识屏记账·手动识别：状态栏「识别」常驻通知前台服务。
 *
 * 开关是「识屏记账」页里的「手动识别」，与「自动监测」互不影响。
 * 点通知右侧「识别」按钮 → 无障碍服务截取当前屏幕 → AI 识别（开了 AI 识别时）
 * 或本机 OCR（默认）→ 待确认草稿。整张卡其余区域只打开 App。
 */
class AutoCaptureTriggerService : Service() {

    companion object {
        // 渠道 id 带版本号：Android 会记住「已删除渠道」的旧设置，用同 id 重建
        // 会恢复成最初的低重要性（MIUI 还会折进「更多通知」）。换新 id 才能生效。
        private const val CHANNEL_ID = "auto_capture_trigger_v3"
        private const val ONGOING_ID = 4711
        private const val RESULT_ID = 4712

        /** 点「识别」按钮：截图 + OCR。 */
        const val ACTION_TRIGGER = "com.xupurse.xupurse.action.CAPTURE_TRIGGER"

        /** 通知被划掉：把常驻通知补回来。 */
        const val ACTION_REPOST = "com.xupurse.xupurse.action.REPOST_NOTIFICATION"

        const val DEFAULT_TEXT = "点「识别」截取当前页面"

        @Volatile
        private var running: Boolean = false

        /**
         * 启动前台服务；App 不在前台时启动会失败，调用方负责在合适时机调用。
         *
         * 启动前必须先检查权限：**没有无障碍权限就绝不显示这个常驻通知**
         * （截图依赖无障碍服务的 takeScreenshot）；
         * 通知权限没开同样不启动（Android 13+ 常驻通知会被系统隐藏）。
         */
        fun start(context: Context) {
            if (!AutoCaptureStore.isScreenCaptureEnabled(context)) return
            if (!AutoCaptureAccessibilityService.isPermissionEnabled(context)) return
            if (!NotificationManagerCompat.from(context).areNotificationsEnabled()) return
            val intent = Intent(context, AutoCaptureTriggerService::class.java)
            try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    context.startForegroundService(intent)
                } else {
                    context.startService(intent)
                }
            } catch (_: Throwable) {
                // 后台启动受限（Android 12+）时静默失败：下次回到 App 会再启。
            }
        }

        fun stop(context: Context) {
            try {
                context.stopService(Intent(context, AutoCaptureTriggerService::class.java))
            } catch (_: Throwable) {
                // 忽略
            }
        }

        /** 更新常驻通知文案（识别结果反馈，不额外弹通知）。 */
        fun updateText(context: Context, text: String) {
            if (!running) return
            try {
                ensureChannel(context)
                val nm = context.getSystemService(NotificationManager::class.java)
                nm?.notify(ONGOING_ID, buildOngoing(context, text))
            } catch (_: Throwable) {
                // 忽略
            }
        }

        /**
         * 通知被用户划掉后补回。
         *
         * Android 13+ 允许用户划掉前台服务通知（服务本身不会被杀），
         * 这里延时一拍再 notify：立即重发经常会被系统的收起动画吞掉。
         */
        fun repost(context: Context) {
            if (!running) return
            Handler(Looper.getMainLooper()).postDelayed({
                if (!running) return@postDelayed
                try {
                    ensureChannel(context)
                    val nm = context.getSystemService(NotificationManager::class.java)
                    nm?.notify(ONGOING_ID, buildOngoing(context, DEFAULT_TEXT))
                } catch (_: Throwable) {
                    // 忽略
                }
            }, 300L)
        }

        /** 识别成功：弹一条可点的结果通知，点开 App 去确认。 */
        fun notifyCaptured(context: Context) {
            updateText(context, "已识别一笔，打开 XuPurse 在动态中心确认")
            try {
                ensureChannel(context)
                val nm = context.getSystemService(NotificationManager::class.java) ?: return
                val notification = NotificationCompat.Builder(context, CHANNEL_ID)
                    .setSmallIcon(R.drawable.ic_notification)
                    .setContentTitle("已识别一笔账单")
                    .setContentText("点开 XuPurse，在动态中心确认或修改")
                    .setAutoCancel(true)
                    .setContentIntent(openAppPendingIntent(context))
                    .setPriority(NotificationCompat.PRIORITY_DEFAULT)
                    .build()
                nm.notify(RESULT_ID, notification)
            } catch (_: Throwable) {
                // 忽略
            }
        }

        private fun ensureChannel(context: Context) {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
            val nm = context.getSystemService(NotificationManager::class.java) ?: return
            // 旧版本用过的渠道 id 清掉，别在系统设置里留一串重复的「自动记账」。
            nm.deleteNotificationChannel("auto_capture_trigger")
            nm.deleteNotificationChannel("auto_capture_trigger_v2")
            val existing = nm.getNotificationChannel(CHANNEL_ID)
            if (existing != null) {
                // 渠道已存在：只更新展示名/描述（功能已独立为「截图记账」），
                // 不改重要性/声音设置，避免覆盖用户在系统里的选择。
                val updated = NotificationChannel(
                    CHANNEL_ID,
                    "识屏记账",
                    existing.importance,
                ).apply {
                    description = "状态栏「识别」截取当前页面并记账"
                    setShowBadge(false)
                }
                nm.createNotificationChannel(updated)
                return
            }
            val channel = NotificationChannel(
                CHANNEL_ID,
                "识屏记账",
                NotificationManager.IMPORTANCE_DEFAULT,
            ).apply {
                description = "状态栏「识别」截取当前页面并记账"
                setShowBadge(false)
                enableVibration(false)
                setSound(null, null)
            }
            nm.createNotificationChannel(channel)
        }

        private fun buildOngoing(context: Context, text: String): Notification {
            val views = RemoteViews(context.packageName, R.layout.notification_auto_capture)
            views.setTextViewText(R.id.notif_text, text)
            views.setOnClickPendingIntent(R.id.notif_action, triggerPendingIntent(context))
            return NotificationCompat.Builder(context, CHANNEL_ID)
                .setSmallIcon(R.drawable.ic_notification)
                .setContentTitle("识屏记账")
                .setContentText(text)
                .setCustomContentView(views)
                .setStyle(NotificationCompat.DecoratedCustomViewStyle())
                .setOngoing(true)
                .setOnlyAlertOnce(true)
                .setShowWhen(false)
                .setPriority(NotificationCompat.PRIORITY_DEFAULT)
                .setCategory(NotificationCompat.CATEGORY_SERVICE)
                .setForegroundServiceBehavior(
                    NotificationCompat.FOREGROUND_SERVICE_IMMEDIATE,
                )
                // 点卡片其余区域只打开 App；截图只认「识别」按钮。
                .setContentIntent(openAppPendingIntent(context))
                // 被划掉时补回来。
                .setDeleteIntent(repostPendingIntent(context))
                .build()
        }

        private fun openAppPendingIntent(context: Context): PendingIntent {
            return PendingIntent.getActivity(
                context,
                2,
                Intent(context, MainActivity::class.java).addFlags(
                    Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP,
                ),
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
            )
        }

        private fun triggerPendingIntent(context: Context): PendingIntent {
            val intent = Intent(context, AutoCaptureTriggerReceiver::class.java)
                .setAction(ACTION_TRIGGER)
            return PendingIntent.getBroadcast(
                context,
                1,
                intent,
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
            )
        }

        private fun repostPendingIntent(context: Context): PendingIntent {
            val intent = Intent(context, AutoCaptureTriggerReceiver::class.java)
                .setAction(ACTION_REPOST)
            return PendingIntent.getBroadcast(
                context,
                3,
                intent,
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
            )
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        running = true
        ensureChannel(this)
        startAsForeground()
    }

    private fun startAsForeground() {
        try {
            val notification = buildOngoing(this, DEFAULT_TEXT)
            if (Build.VERSION.SDK_INT >= 34) {
                startForeground(
                    ONGOING_ID,
                    notification,
                    ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE,
                )
            } else {
                startForeground(ONGOING_ID, notification)
            }
        } catch (_: Throwable) {
            // 前台服务被系统拒绝时直接结束，别留一个空进程。
            stopSelf()
        }
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        // 开关中途被关 / 权限被收回（或 START_STICKY 被系统拉起时开关已关）：
        // 直接结束，别把常驻通知留在状态栏上。
        if (!AutoCaptureStore.isScreenCaptureEnabled(this) ||
            !AutoCaptureAccessibilityService.isPermissionEnabled(this)
        ) {
            stopSelf()
            return START_NOT_STICKY
        }
        running = true
        startAsForeground()
        return START_STICKY
    }

    override fun onDestroy() {
        running = false
        try {
            stopForeground(STOP_FOREGROUND_REMOVE)
        } catch (_: Throwable) {
            // 忽略
        }
        super.onDestroy()
    }
}
