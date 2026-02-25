package com.focusshield.app.services

import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import android.util.Log
import com.focusshield.app.storage.ScheduleStorage

/**
 * FocusShield Notification Listener Service
 *
 * Purpose: Suppresses (cancels) notifications from blocked apps during
 *          active focus schedule windows.
 *
 * What it does:
 * - Intercepts incoming notifications
 * - Checks if the notification's source app is currently blocked
 * - Cancels (suppresses) the notification if blocked
 * - Does NOT permanently delete notifications — they reappear when block ends
 *
 * What it DOES NOT do:
 * - Read notification content
 * - Store or transmit notification data
 * - Affect notifications from non-blocked apps
 *
 * Note: On iOS, notification suppression via Screen Time API is not supported
 * for third-party apps. This feature is Android-only.
 */
class FocusNotificationListenerService : NotificationListenerService() {

    companion object {
        private const val TAG = "FocusNotification"
    }

    private lateinit var scheduleStorage: ScheduleStorage

    override fun onCreate() {
        super.onCreate()
        scheduleStorage = ScheduleStorage(applicationContext)
        Log.d(TAG, "NotificationListenerService created")
    }

    override fun onNotificationPosted(sbn: StatusBarNotification?) {
        super.onNotificationPosted(sbn)
        sbn ?: return

        val packageName = sbn.packageName

        // Never suppress our own notifications (e.g., foreground service)
        if (packageName == applicationContext.packageName) return

        // Check if this app is currently in a blocking window
        if (!scheduleStorage.isAppBlockedNow(packageName)) return

        Log.d(TAG, "Suppressing notification from blocked app: $packageName")

        // Cancel (suppress) the notification during focus time
        // The notification is NOT deleted from the notification history —
        // it will reappear or be visible in notification shade after block ends
        try {
            cancelNotification(sbn.key)
        } catch (e: Exception) {
            Log.e(TAG, "Failed to cancel notification: ${e.message}")
        }
    }

    override fun onNotificationRemoved(sbn: StatusBarNotification?) {
        super.onNotificationRemoved(sbn)
        // No-op — we don't need to track removed notifications
    }

    override fun onListenerConnected() {
        super.onListenerConnected()
        Log.d(TAG, "NotificationListenerService connected")
    }

    override fun onListenerDisconnected() {
        super.onListenerDisconnected()
        Log.d(TAG, "NotificationListenerService disconnected")
    }
}
