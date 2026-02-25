package com.focusshield.app.services

import android.app.*
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.IBinder
import android.util.Log
import androidx.core.app.NotificationCompat
import com.focusshield.app.MainActivity
import com.focusshield.app.R

/**
 * FocusShield Monitor Foreground Service
 *
 * Keeps the app alive in the background to ensure blocking remains active
 * even when the main Flutter UI is not running.
 *
 * A persistent notification is shown (required by Android for foreground services).
 * The notification tells the user that focus mode is active — not a hidden service.
 *
 * Battery Optimization: Users should add FocusShield to the battery optimization
 * whitelist for reliable blocking. The onboarding flow guides them through this.
 */
class FocusMonitorService : Service() {

    companion object {
        private const val TAG = "FocusMonitor"
        const val CHANNEL_ID = "focus_shield_monitor"
        const val NOTIFICATION_ID = 200

        fun start(context: Context) {
            val intent = Intent(context, FocusMonitorService::class.java)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(intent)
            } else {
                context.startService(intent)
            }
        }

        fun stop(context: Context) {
            context.stopService(Intent(context, FocusMonitorService::class.java))
        }
    }

    override fun onCreate() {
        super.onCreate()
        createNotificationChannel()
        Log.d(TAG, "FocusMonitorService created")
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        startForeground(NOTIFICATION_ID, buildNotification())
        Log.d(TAG, "FocusMonitorService running in foreground")

        // Service returns START_STICKY: system will restart it if killed
        return START_STICKY
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onDestroy() {
        super.onDestroy()
        Log.d(TAG, "FocusMonitorService destroyed — will restart via boot receiver")
    }

    private fun buildNotification(): Notification {
        val openIntent = PendingIntent.getActivity(
            this,
            0,
            Intent(this, MainActivity::class.java),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setContentTitle("FocusShield Active")
            .setContentText("Blocking distracting apps during your focus time")
            .setSmallIcon(R.drawable.ic_shield_notification)
            .setOngoing(true)           // Cannot be swiped away by user
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setCategory(NotificationCompat.CATEGORY_SERVICE)
            .setContentIntent(openIntent)
            .setShowWhen(false)
            .build()
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "Focus Mode Active",
                NotificationManager.IMPORTANCE_LOW,
            ).apply {
                description = "Shows when FocusShield is actively blocking apps"
                setShowBadge(false)
            }

            val manager = getSystemService(NotificationManager::class.java)
            manager.createNotificationChannel(channel)
        }
    }
}
