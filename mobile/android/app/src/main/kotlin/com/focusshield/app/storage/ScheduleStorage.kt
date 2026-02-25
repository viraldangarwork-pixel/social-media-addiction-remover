package com.focusshield.app.storage

import android.content.Context
import android.content.SharedPreferences
import org.json.JSONArray
import org.json.JSONObject
import java.util.Calendar

/**
 * ScheduleStorage — reads blocking rules from SharedPreferences.
 *
 * Flutter writes schedule data to SharedPreferences via the platform channel.
 * The Kotlin services read from the same SharedPreferences for blocking decisions.
 *
 * This bridges the Flutter data layer and Android native services.
 * Uses a simple JSON format for interoperability.
 *
 * Key format in SharedPreferences:
 *   "schedules" → JSON array of schedule objects
 *   Each schedule: { id, name, startHour, startMinute, endHour, endMinute,
 *                    activeDays: [0-6], blockedPackages: [...], enabled: bool }
 */
class ScheduleStorage(private val context: Context) {

    companion object {
        private const val PREFS_NAME = "focus_shield_schedules"
        private const val KEY_SCHEDULES = "schedules"
    }

    private val prefs: SharedPreferences
        get() = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

    /**
     * Returns true if [packageName] should be blocked right now based on
     * the stored schedules.
     *
     * Logic:
     * 1. Get current time and day of week
     * 2. For each enabled schedule:
     *    a. Check if current day is in activeDays
     *    b. Check if current time is within start–end range
     *    c. Check if packageName is in blockedPackages
     * 3. Return true if any matching schedule found
     */
    fun isAppBlockedNow(packageName: String): Boolean {
        val schedulesJson = prefs.getString(KEY_SCHEDULES, null) ?: return false

        val now = Calendar.getInstance()
        val currentDay = (now.get(Calendar.DAY_OF_WEEK) - 2 + 7) % 7 // 0=Mon, 6=Sun
        val currentMinutes = now.get(Calendar.HOUR_OF_DAY) * 60 + now.get(Calendar.MINUTE)

        return try {
            val schedules = JSONArray(schedulesJson)

            for (i in 0 until schedules.length()) {
                val schedule = schedules.getJSONObject(i)

                if (!schedule.optBoolean("enabled", false)) continue

                val activeDays = schedule.getJSONArray("activeDays")
                val dayMatch = (0 until activeDays.length()).any {
                    activeDays.getInt(it) == currentDay
                }
                if (!dayMatch) continue

                val startMinutes = schedule.getInt("startHour") * 60 +
                    schedule.getInt("startMinute")
                val endMinutes = schedule.getInt("endHour") * 60 +
                    schedule.getInt("endMinute")

                val inTimeWindow = if (startMinutes <= endMinutes) {
                    // Normal range: e.g., 9AM–6PM
                    currentMinutes in startMinutes until endMinutes
                } else {
                    // Overnight range: e.g., 10PM–6AM
                    currentMinutes >= startMinutes || currentMinutes < endMinutes
                }

                if (!inTimeWindow) continue

                val blockedPackages = schedule.getJSONArray("blockedPackages")
                val appMatch = (0 until blockedPackages.length()).any {
                    blockedPackages.getString(it) == packageName
                }

                if (appMatch) return true
            }

            false
        } catch (e: Exception) {
            false
        }
    }

    /**
     * Saves serialized schedule JSON from Flutter to SharedPreferences.
     * Called via MethodChannel from the Flutter side.
     */
    fun saveSchedules(schedulesJson: String) {
        prefs.edit().putString(KEY_SCHEDULES, schedulesJson).apply()
    }

    /**
     * Returns the raw JSON string of all schedules.
     */
    fun getSchedulesJson(): String {
        return prefs.getString(KEY_SCHEDULES, "[]") ?: "[]"
    }
}
