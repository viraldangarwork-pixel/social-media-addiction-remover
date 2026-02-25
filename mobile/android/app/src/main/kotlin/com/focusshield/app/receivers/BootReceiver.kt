package com.focusshield.app.receivers

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log
import com.focusshield.app.services.FocusMonitorService

/**
 * Boot Receiver — restarts the FocusMonitorService after device reboot.
 *
 * Without this, blocking would stop working after the user reboots their device.
 * The receiver fires as soon as the system boot is complete.
 *
 * Required permissions in AndroidManifest.xml:
 *   <uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED" />
 */
class BootReceiver : BroadcastReceiver() {

    companion object {
        private const val TAG = "BootReceiver"
    }

    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            Intent.ACTION_BOOT_COMPLETED,
            "android.intent.action.QUICKBOOT_POWERON",  // HTC devices
            "com.htc.intent.action.QUICKBOOT_POWERON",   // HTC devices variant
            -> {
                Log.d(TAG, "Device booted — restarting FocusMonitorService")
                FocusMonitorService.start(context)
            }
        }
    }
}
