package com.focusshield.app.services

import android.accessibilityservice.AccessibilityService
import android.content.Intent
import android.content.SharedPreferences
import android.util.Log
import android.view.accessibility.AccessibilityEvent
import com.focusshield.app.blocking.BlockingOverlayActivity
import com.focusshield.app.storage.ScheduleStorage
import org.json.JSONArray

/**
 * FocusShield Accessibility Service
 *
 * Purpose: Detects when a user opens a blocked app and launches the
 *          fullscreen blocking overlay in response.
 *
 * What it does:
 * - Listens for TYPE_WINDOW_STATE_CHANGED events (app foreground changes)
 * - Checks if the new foreground app is in the blocked list
 * - If blocked AND in an active schedule window: shows BlockingOverlayActivity
 *
 * What it DOES NOT do:
 * - Read screen content
 * - Collect keystrokes or user input
 * - Monitor app usage beyond detecting app launches
 * - Send any data to remote servers
 *
 * Play Store Compliance:
 * This Accessibility Service is used ONLY for blocking distracting apps.
 * It does not monitor user behavior for any purpose other than focus enforcement.
 */
class FocusAccessibilityService : AccessibilityService() {

    companion object {
        private const val TAG = "FocusAccessibility"
        private const val PREFS_NAME = "focus_shield_prefs"
        private const val KEY_BLOCKED_APPS = "blocked_packages"
    }

    private lateinit var scheduleStorage: ScheduleStorage
    private var lastBlockedPackage: String? = null
    private var lastBlockTime: Long = 0

    override fun onServiceConnected() {
        super.onServiceConnected()
        scheduleStorage = ScheduleStorage(applicationContext)
        Log.d(TAG, "FocusShield Accessibility Service connected")
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        // Only care about window state changes (app switching)
        if (event?.eventType != AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED) return

        val packageName = event.packageName?.toString() ?: return

        // Ignore our own app and system UI
        if (packageName == applicationContext.packageName) return
        if (packageName.startsWith("com.android.systemui")) return
        if (packageName == "com.focusshield.app.blocking") return

        // Check if this app is currently blocked
        if (!isAppCurrentlyBlocked(packageName)) return

        // Debounce — don't re-show overlay within 2 seconds of last block
        val now = System.currentTimeMillis()
        if (packageName == lastBlockedPackage && now - lastBlockTime < 2000) return

        lastBlockedPackage = packageName
        lastBlockTime = now

        // Get app name for display
        val appName = getAppName(packageName)

        Log.d(TAG, "Blocking app: $packageName ($appName)")

        // Launch fullscreen blocking overlay
        val intent = Intent(applicationContext, BlockingOverlayActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP or
                    Intent.FLAG_ACTIVITY_NO_ANIMATION
            putExtra(BlockingOverlayActivity.EXTRA_APP_NAME, appName)
            putExtra(BlockingOverlayActivity.EXTRA_PACKAGE_NAME, packageName)
        }
        startActivity(intent)
    }

    override fun onInterrupt() {
        Log.d(TAG, "FocusShield Accessibility Service interrupted")
    }

    override fun onDestroy() {
        super.onDestroy()
        Log.d(TAG, "FocusShield Accessibility Service destroyed")
    }

    /**
     * Checks if [packageName] should be blocked right now.
     * Considers: (1) is it in the blocked list? (2) is there an active schedule?
     */
    private fun isAppCurrentlyBlocked(packageName: String): Boolean {
        return try {
            scheduleStorage.isAppBlockedNow(packageName)
        } catch (e: Exception) {
            Log.e(TAG, "Error checking block status: ${e.message}")
            false
        }
    }

    /**
     * Gets a human-readable app name from package name.
     * Falls back to package name if app info not available.
     */
    private fun getAppName(packageName: String): String {
        return try {
            val pm = applicationContext.packageManager
            val appInfo = pm.getApplicationInfo(packageName, 0)
            pm.getApplicationLabel(appInfo).toString()
        } catch (e: Exception) {
            // Extract readable name from package (e.g., com.instagram.android -> Instagram)
            packageName.split(".").getOrElse(1) { packageName }
                .replaceFirstChar { it.uppercase() }
        }
    }
}
