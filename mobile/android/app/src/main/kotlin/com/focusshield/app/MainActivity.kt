package com.focusshield.app

import android.app.AppOpsManager
import android.content.Context
import android.content.Intent
import android.os.Process
import android.provider.Settings
import android.text.TextUtils
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import com.focusshield.app.services.FocusMonitorService
import com.focusshield.app.storage.ScheduleStorage

/**
 * Main Activity — extends FlutterFragmentActivity for biometric support.
 *
 * Sets up MethodChannels for Flutter ↔ Android native communication:
 * - permissions: check/request special permissions
 * - schedules: sync schedule data to native storage
 * - blocking: control blocking service
 */
class MainActivity : FlutterFragmentActivity() {

    companion object {
        private const val PERMISSIONS_CHANNEL = "com.focusshield.app/permissions"
        private const val SCHEDULES_CHANNEL = "com.focusshield.app/schedules"
        private const val BLOCKING_CHANNEL = "com.focusshield.app/blocking"
    }

    private lateinit var scheduleStorage: ScheduleStorage

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        scheduleStorage = ScheduleStorage(applicationContext)

        setupPermissionsChannel(flutterEngine)
        setupSchedulesChannel(flutterEngine)
        setupBlockingChannel(flutterEngine)
    }

    // ─── Permissions Channel ─────────────────────────────────────────────────

    private fun setupPermissionsChannel(flutterEngine: FlutterEngine) {
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            PERMISSIONS_CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "isAccessibilityEnabled" ->
                    result.success(isAccessibilityServiceEnabled())

                "openAccessibilitySettings" -> {
                    startActivity(Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS))
                    result.success(null)
                }

                "isUsageStatsPermissionGranted" ->
                    result.success(isUsageStatsPermissionGranted())

                "openUsageAccessSettings" -> {
                    startActivity(Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS))
                    result.success(null)
                }

                "isNotificationListenerEnabled" ->
                    result.success(isNotificationListenerEnabled())

                "openNotificationListenerSettings" -> {
                    startActivity(Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS))
                    result.success(null)
                }

                "requestBatteryOptimizationExemption" -> {
                    requestBatteryOptimizationExemption()
                    result.success(null)
                }

                else -> result.notImplemented()
            }
        }
    }

    // ─── Schedules Channel ───────────────────────────────────────────────────

    private fun setupSchedulesChannel(flutterEngine: FlutterEngine) {
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            SCHEDULES_CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "saveSchedules" -> {
                    val json = call.argument<String>("schedulesJson")
                    if (json != null) {
                        scheduleStorage.saveSchedules(json)
                        result.success(null)
                    } else {
                        result.error("INVALID_ARG", "schedulesJson is required", null)
                    }
                }

                "getSchedules" ->
                    result.success(scheduleStorage.getSchedulesJson())

                else -> result.notImplemented()
            }
        }
    }

    // ─── Blocking Channel ────────────────────────────────────────────────────

    private fun setupBlockingChannel(flutterEngine: FlutterEngine) {
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            BLOCKING_CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "startMonitorService" -> {
                    FocusMonitorService.start(applicationContext)
                    result.success(null)
                }

                "stopMonitorService" -> {
                    FocusMonitorService.stop(applicationContext)
                    result.success(null)
                }

                else -> result.notImplemented()
            }
        }
    }

    // ─── Permission Checks ───────────────────────────────────────────────────

    private fun isAccessibilityServiceEnabled(): Boolean {
        val serviceName = "${packageName}/${packageName}.services.FocusAccessibilityService"
        val enabledServices = Settings.Secure.getString(
            contentResolver,
            Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES,
        ) ?: return false
        return enabledServices.split(":").any {
            it.equals(serviceName, ignoreCase = true)
        }
    }

    private fun isUsageStatsPermissionGranted(): Boolean {
        val appOps = getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager
        val mode = appOps.checkOpNoThrow(
            AppOpsManager.OPSTR_GET_USAGE_STATS,
            Process.myUid(),
            packageName,
        )
        return mode == AppOpsManager.MODE_ALLOWED
    }

    private fun isNotificationListenerEnabled(): Boolean {
        val enabledListeners = Settings.Secure.getString(
            contentResolver,
            "enabled_notification_listeners",
        ) ?: return false
        val serviceName = "${packageName}/${packageName}.services.FocusNotificationListenerService"
        return enabledListeners.split(":").any {
            it.equals(serviceName, ignoreCase = true)
        }
    }

    private fun requestBatteryOptimizationExemption() {
        val intent = Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS).apply {
            data = android.net.Uri.parse("package:$packageName")
        }
        startActivity(intent)
    }
}
