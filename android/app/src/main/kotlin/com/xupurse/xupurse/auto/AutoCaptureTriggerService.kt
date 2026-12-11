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
 * 自动记账：状态栏「一键识别」前台服务。
 *
 * 为什么是前台服务而不是常驻通知：
 * - Android 8+ 长期驻留的通知必须挂在前台服务上，否则会被系统清掉；
 * - 前台服务让进程有存活优先级，点通知时无障碍服务还在，才能立刻截图；
 * - 通知本身就是入口：用户付款完下拉状态栏点「识别」按钮，自动截图 OCR。
 *
 * 交互（2026-12-11 用户反馈后调整）：
 * - 只有卡片右侧的「识别」按钮会触发截图，整张卡不再可点；
 * - 点卡片其余区域只打开 XuPurse，避免下拉时手抖误触；
 * - 通知被误划掉时自动补回（Android 13+ 允许用户划掉前台服务通知，
 *   但服务本身还在跑，补一条同名通知即可）。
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

        const val DEFAULT_TEXT = "支付后点「识别」"

        @Volatile
        private var running: Boolean = false

        /**
         * 启动前台服务；App 不在前台时启动会失败，调用方负责在合适时机调用。
         *
         * 启动前必须先检查权限：**没有无障碍权限就绝不显示这个常驻通知**
         * （服务本身没意义，挂着只会让用户以为自动记账还在工作）；
         * 通知权限没开同样不启动（Android 13+ 常驻通知会被系统隐藏）。
         */
        fun start(context: Context) {
            if (!AutoCaptureStore.isEnabled(context)) return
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
                // 渠道已存在就不再重建（重建会恢复旧设置）。
                return
            }
            val channel = NotificationChannel(
                CHANNEL_ID,
                "自动记账",
                NotificationManager.IMPORTANCE_DEFAULT,
            ).apply {
                description = "状态栏一键识别当前支付页面"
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
                .setContentTitle("自动记账")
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
        // 权限中途被关（或 START_STICKY 被系统拉起时开关已关）：直接结束，
        // 别把「自动记账正在工作」的常驻通知留在状态栏上。
        if (!AutoCaptureStore.isEnabled(this) ||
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
