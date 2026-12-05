package com.kiroku.app

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import org.json.JSONException
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Locale

class TaskReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val reminderId = intent.getIntExtra(EXTRA_REMINDER_ID, -1)
        val taskId = intent.getIntExtra(EXTRA_TASK_ID, -1)
        if (reminderId < 0 || taskId < 0) return

        val title = intent.getStringExtra(EXTRA_TITLE) ?: "Kiroku"
        val body = intent.getStringExtra(EXTRA_BODY) ?: "Task reminder"
        val schedule = intent.getStringExtra(EXTRA_SCHEDULE) ?: "once"
        val weekdays = intent.getStringExtra(EXTRA_WEEKDAYS) ?: ""
        val dueDay = intent.getStringExtra(EXTRA_DUE_DAY)
        val timeMinutes = intent.getIntExtra(EXTRA_TIME_MINUTES, -1)
        val remindBefore = intent.getIntExtra(EXTRA_REMIND_BEFORE, 0)
        val occurrenceDay =
            intent.getStringExtra(EXTRA_OCCURRENCE_DAY) ?: todayKey()
        val preferences =
            context.getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE)
        val isCompleted = preferences.getString(completedDayKey(taskId), null) ==
            occurrenceDay

        ensureChannel(context)
        val canNotify = Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU ||
            context.checkSelfPermission(android.Manifest.permission.POST_NOTIFICATIONS) ==
            PackageManager.PERMISSION_GRANTED
        if (canNotify && !isCompleted) {
            val openIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val contentPending = PendingIntent.getActivity(
                context,
                taskId,
                openIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            val notification = Notification.Builder(context, CHANNEL_ID)
                .setSmallIcon(R.drawable.ic_launcher_monochrome)
                .setContentTitle(title)
                .setContentText(body)
                .setContentIntent(contentPending)
                .setAutoCancel(true)
                .build()

            val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            nm.notify(reminderId, notification)
        }

        if (schedule == "daily" || schedule == "weekly") {
            val completedToday = preferences.getString(completedDayKey(taskId), null) ==
                todayKey()
            val nextTrigger = computeNextTriggerMs(
                schedule = schedule,
                weekdaysRaw = weekdays,
                timeMinutes = timeMinutes,
                remindBefore = remindBefore,
                skipToday = completedToday,
            )
            if (nextTrigger != null) {
                scheduleAlarm(
                    context = context,
                    taskId = taskId,
                    reminderId = reminderId,
                    title = title,
                    body = body,
                    triggerAtMs = nextTrigger,
                    occurrenceDay = occurrenceDay(nextTrigger, remindBefore),
                    schedule = schedule,
                    weekdays = weekdays,
                    dueDay = dueDay,
                    timeMinutes = timeMinutes,
                    remindBefore = remindBefore,
                )
            } else {
                cancelReminderAlarm(context, reminderId)
            }
        } else {
            cancelReminderAlarm(context, reminderId)
        }
    }

    data class ReminderAlarm(
        val id: Int,
        val timeMinutes: Int,
        val remindBefore: Int,
        val triggerAtMs: Long,
        val body: String,
    )

    companion object {
        const val CHANNEL_ID = "kiroku_tasks"
        const val EXTRA_TASK_ID = "task_id"
        private const val EXTRA_REMINDER_ID = "reminder_id"
        private const val EXTRA_TITLE = "title"
        private const val EXTRA_BODY = "body"
        private const val EXTRA_SCHEDULE = "schedule"
        private const val EXTRA_WEEKDAYS = "weekdays"
        private const val EXTRA_DUE_DAY = "due_day"
        private const val EXTRA_OCCURRENCE_DAY = "occurrence_day"
        private const val EXTRA_TIME_MINUTES = "time_minutes"
        private const val EXTRA_REMIND_BEFORE = "remind_before"
        private const val EXTRA_TRIGGER_AT_MS = "trigger_at_ms"
        private const val PREFERENCES = "kiroku_task_reminders"
        private const val REMINDER_PREFIX = "reminder_"
        private const val LEGACY_PREFIX = "task_"
        private const val COMPLETED_PREFIX = "completed_day_"

        fun ensureChannel(context: Context) {
            val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            if (nm.getNotificationChannel(CHANNEL_ID) == null) {
                val channel = NotificationChannel(
                    CHANNEL_ID,
                    "Task reminders",
                    NotificationManager.IMPORTANCE_HIGH,
                ).apply {
                    description = "Reminders for scheduled Kiroku tasks"
                }
                nm.createNotificationChannel(channel)
            }
        }

        fun syncTask(
            context: Context,
            taskId: Int,
            title: String,
            schedule: String,
            weekdays: String,
            dueDay: String?,
            completedForDay: Boolean,
            reminders: List<ReminderAlarm>,
        ) {
            cancelTaskAlarms(context, taskId)
            val preferences =
                context.getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE)
            val editor = preferences.edit()
            if (completedForDay) {
                editor.putString(completedDayKey(taskId), todayKey())
            } else {
                editor.remove(completedDayKey(taskId))
            }
            editor.apply()

            for (reminder in reminders) {
                if (reminder.triggerAtMs <= System.currentTimeMillis()) continue
                scheduleAlarm(
                    context = context,
                    taskId = taskId,
                    reminderId = reminder.id,
                    title = title,
                    body = reminder.body,
                    triggerAtMs = reminder.triggerAtMs,
                    occurrenceDay = occurrenceDay(
                        reminder.triggerAtMs,
                        reminder.remindBefore,
                    ),
                    schedule = schedule,
                    weekdays = weekdays,
                    dueDay = dueDay,
                    timeMinutes = reminder.timeMinutes,
                    remindBefore = reminder.remindBefore,
                )
            }
        }

        fun cancelTask(context: Context, taskId: Int) {
            cancelTaskAlarms(context, taskId)
            context.getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE)
                .edit()
                .remove(completedDayKey(taskId))
                .apply()
        }

        private fun scheduleAlarm(
            context: Context,
            taskId: Int,
            reminderId: Int,
            title: String,
            body: String,
            triggerAtMs: Long,
            occurrenceDay: String,
            schedule: String,
            weekdays: String,
            dueDay: String?,
            timeMinutes: Int,
            remindBefore: Int,
        ) {
            ensureChannel(context)
            val data = JSONObject()
                .put(EXTRA_TASK_ID, taskId)
                .put(EXTRA_REMINDER_ID, reminderId)
                .put(EXTRA_TITLE, title)
                .put(EXTRA_BODY, body)
                .put(EXTRA_SCHEDULE, schedule)
                .put(EXTRA_WEEKDAYS, weekdays)
                .put(EXTRA_DUE_DAY, dueDay)
                .put(EXTRA_OCCURRENCE_DAY, occurrenceDay)
                .put(EXTRA_TIME_MINUTES, timeMinutes)
                .put(EXTRA_REMIND_BEFORE, remindBefore)
                .put(EXTRA_TRIGGER_AT_MS, triggerAtMs)
                .toString()
            context.getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE)
                .edit()
                .putString(reminderKey(reminderId), data)
                .apply()

            val alarmIntent = Intent(context, TaskReminderReceiver::class.java).apply {
                putExtra(EXTRA_TASK_ID, taskId)
                putExtra(EXTRA_REMINDER_ID, reminderId)
                putExtra(EXTRA_TITLE, title)
                putExtra(EXTRA_BODY, body)
                putExtra(EXTRA_SCHEDULE, schedule)
                putExtra(EXTRA_WEEKDAYS, weekdays)
                putExtra(EXTRA_DUE_DAY, dueDay)
                putExtra(EXTRA_OCCURRENCE_DAY, occurrenceDay)
                putExtra(EXTRA_TIME_MINUTES, timeMinutes)
                putExtra(EXTRA_REMIND_BEFORE, remindBefore)
            }
            val pending = PendingIntent.getBroadcast(
                context,
                reminderRequestCode(reminderId),
                alarmIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            val alarmManager =
                context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            val canExact = Build.VERSION.SDK_INT < Build.VERSION_CODES.S ||
                alarmManager.canScheduleExactAlarms()
            if (canExact) {
                try {
                    alarmManager.setExactAndAllowWhileIdle(
                        AlarmManager.RTC_WAKEUP,
                        triggerAtMs,
                        pending,
                    )
                } catch (_: SecurityException) {
                    alarmManager.setAndAllowWhileIdle(
                        AlarmManager.RTC_WAKEUP,
                        triggerAtMs,
                        pending,
                    )
                }
            } else {
                alarmManager.setAndAllowWhileIdle(
                    AlarmManager.RTC_WAKEUP,
                    triggerAtMs,
                    pending,
                )
            }
        }

        private fun cancelTaskAlarms(context: Context, taskId: Int) {
            cancelLegacyAlarm(context, taskId)
            val preferences =
                context.getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE)
            val matching = preferences.all
                .filterKeys { it.startsWith(REMINDER_PREFIX) }
                .mapNotNull { (key, raw) ->
                    val json = (raw as? String)?.let(::parseReminder)
                    if (json?.optInt(EXTRA_TASK_ID, -1) == taskId) {
                        key to json.optInt(EXTRA_REMINDER_ID, -1)
                    } else {
                        null
                    }
                }
            val editor = preferences.edit().remove("$LEGACY_PREFIX$taskId")
            for ((key, reminderId) in matching) {
                editor.remove(key)
                if (reminderId >= 0) cancelReminderAlarm(context, reminderId)
            }
            editor.apply()
        }

        private fun cancelLegacyAlarm(context: Context, taskId: Int) {
            val alarmManager =
                context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            val intent = Intent(context, TaskReminderReceiver::class.java)
            val pending = PendingIntent.getBroadcast(
                context,
                taskId,
                intent,
                PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE,
            )
            if (pending != null) {
                alarmManager.cancel(pending)
                pending.cancel()
            }
        }

        private fun cancelReminderAlarm(context: Context, reminderId: Int) {
            val preferences =
                context.getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE)
            preferences.edit().remove(reminderKey(reminderId)).apply()
            val alarmManager =
                context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            val intent = Intent(context, TaskReminderReceiver::class.java)
            val pending = PendingIntent.getBroadcast(
                context,
                reminderRequestCode(reminderId),
                intent,
                PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE,
            )
            if (pending != null) {
                alarmManager.cancel(pending)
                pending.cancel()
            }
        }

        fun computeNextTriggerMs(
            schedule: String,
            weekdaysRaw: String,
            timeMinutes: Int,
            remindBefore: Int,
            skipToday: Boolean = false,
        ): Long? {
            if (schedule != "daily" && schedule != "weekly") return null
            if (timeMinutes !in 0 until 24 * 60 ||
                (remindBefore != 0 && remindBefore != 15)
            ) {
                return null
            }
            val allowed = weekdaysRaw.split(",")
                .mapNotNull { it.trim().toIntOrNull() }
                .filter { it in 1..7 }
                .toSet()
            if (schedule == "weekly" && allowed.isEmpty()) return null
            val nowMs = System.currentTimeMillis()

            for (delta in 0..7) {
                if (delta == 0 && skipToday) continue
                val cal = Calendar.getInstance().apply {
                    add(Calendar.DAY_OF_YEAR, delta)
                    set(Calendar.HOUR_OF_DAY, timeMinutes / 60)
                    set(Calendar.MINUTE, timeMinutes % 60)
                    set(Calendar.SECOND, 0)
                    set(Calendar.MILLISECOND, 0)
                }
                val isoWeekday = isoWeekday(cal.get(Calendar.DAY_OF_WEEK))
                if (schedule == "weekly" && isoWeekday !in allowed) continue
                cal.add(Calendar.MINUTE, -remindBefore)
                if (cal.timeInMillis > nowMs) return cal.timeInMillis
            }
            return null
        }

        private fun computeOneTimeTriggerMs(
            dueDay: String?,
            timeMinutes: Int,
            remindBefore: Int,
        ): Long? {
            if (dueDay == null ||
                timeMinutes !in 0 until 24 * 60 ||
                (remindBefore != 0 && remindBefore != 15)
            ) {
                return null
            }
            val parts = dueDay.split("-")
            if (parts.size != 3) return null
            val year = parts[0].toIntOrNull() ?: return null
            val month = parts[1].toIntOrNull() ?: return null
            val day = parts[2].toIntOrNull() ?: return null
            val cal = Calendar.getInstance().apply {
                isLenient = false
                clear()
                set(year, month - 1, day, timeMinutes / 60, timeMinutes % 60, 0)
                set(Calendar.MILLISECOND, 0)
            }
            val scheduledAt = try {
                cal.timeInMillis
            } catch (_: IllegalArgumentException) {
                return null
            }
            cal.timeInMillis = scheduledAt
            cal.add(Calendar.MINUTE, -remindBefore)
            return cal.timeInMillis.takeIf { it > System.currentTimeMillis() }
        }

        fun restoreSavedSchedules(context: Context) {
            val preferences =
                context.getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE)
            val saved = preferences.all.filterKeys { it.startsWith(REMINDER_PREFIX) }
            for ((key, raw) in saved) {
                val json = (raw as? String)?.let(::parseReminder)
                if (json == null) {
                    preferences.edit().remove(key).apply()
                    continue
                }
                val taskId = json.optInt(EXTRA_TASK_ID, -1)
                val reminderId = json.optInt(EXTRA_REMINDER_ID, -1)
                val schedule = json.optString(EXTRA_SCHEDULE)
                val weekdays = json.optString(EXTRA_WEEKDAYS)
                val dueDay = json.optString(EXTRA_DUE_DAY).takeUnless {
                    it == "null" || it.isEmpty()
                }
                val timeMinutes = json.optInt(EXTRA_TIME_MINUTES, -1)
                val remindBefore = json.optInt(EXTRA_REMIND_BEFORE, -1)
                if (taskId < 0 ||
                    reminderId < 0 ||
                    (schedule != "once" && schedule != "daily" && schedule != "weekly")
                ) {
                    preferences.edit().remove(key).apply()
                    continue
                }
                val trigger = if (schedule == "once") {
                    computeOneTimeTriggerMs(dueDay, timeMinutes, remindBefore)
                } else {
                    val completedToday =
                        preferences.getString(completedDayKey(taskId), null) == todayKey()
                    computeNextTriggerMs(
                        schedule,
                        weekdays,
                        timeMinutes,
                        remindBefore,
                        skipToday = completedToday,
                    )
                }
                if (trigger == null) {
                    cancelReminderAlarm(context, reminderId)
                    continue
                }
                scheduleAlarm(
                    context = context,
                    taskId = taskId,
                    reminderId = reminderId,
                    title = json.optString(EXTRA_TITLE, "Kiroku"),
                    body = json.optString(EXTRA_BODY, "Task reminder"),
                    triggerAtMs = trigger,
                    occurrenceDay = occurrenceDay(trigger, remindBefore),
                    schedule = schedule,
                    weekdays = weekdays,
                    dueDay = dueDay,
                    timeMinutes = timeMinutes,
                    remindBefore = remindBefore,
                )
            }
        }

        private fun parseReminder(raw: String): JSONObject? = try {
            JSONObject(raw)
        } catch (_: JSONException) {
            null
        }

        private fun reminderRequestCode(reminderId: Int) = -reminderId

        private fun reminderKey(reminderId: Int) = "$REMINDER_PREFIX$reminderId"

        private fun completedDayKey(taskId: Int) = "$COMPLETED_PREFIX$taskId"

        private fun todayKey(): String =
            SimpleDateFormat("yyyy-MM-dd", Locale.US).format(System.currentTimeMillis())

        private fun occurrenceDay(triggerAtMs: Long, remindBefore: Int): String {
            val cal = Calendar.getInstance().apply {
                timeInMillis = triggerAtMs
                add(Calendar.MINUTE, remindBefore)
            }
            return SimpleDateFormat("yyyy-MM-dd", Locale.US).format(cal.time)
        }

        private fun isoWeekday(calendarDay: Int): Int =
            if (calendarDay == Calendar.SUNDAY) 7 else calendarDay - 1
    }
}
