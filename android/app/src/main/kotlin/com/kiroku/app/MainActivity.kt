package com.kiroku.app

import android.Manifest
import android.content.pm.PackageManager
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var notificationPermissionResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.kiroku.app/notifications")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "requestNotificationPermission" -> {
                        requestNotificationPermission(result)
                    }
                    "syncTask" -> {
                        val taskId = call.argument<Int>("taskId")
                        val title = call.argument<String>("title")
                        val schedule = call.argument<String>("schedule")
                        val weekdays = call.argument<String>("weekdays")
                        val reminders = parseReminders(call.argument<List<*>>("reminders"))
                        if (taskId == null ||
                            title == null ||
                            schedule == null ||
                            weekdays == null ||
                            reminders == null
                        ) {
                            result.error(
                                "invalid_task_reminders",
                                "Task reminder data was incomplete or invalid.",
                                null,
                            )
                            return@setMethodCallHandler
                        }
                        TaskReminderReceiver.syncTask(
                            context = applicationContext,
                            taskId = taskId,
                            title = title,
                            schedule = schedule,
                            weekdays = weekdays,
                            dueDay = call.argument<String>("dueDay"),
                            completedForDay =
                                call.argument<Boolean>("completedForDay") ?: false,
                            reminders = reminders,
                        )
                        result.success(null)
                    }
                    "cancel" -> {
                        val taskId = call.argument<Int>("taskId")
                        if (taskId == null) {
                            result.error("invalid_task_id", "Task id is required.", null)
                            return@setMethodCallHandler
                        }
                        TaskReminderReceiver.cancelTask(applicationContext, taskId)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun parseReminders(
            values: List<*>?,
    ): List<TaskReminderReceiver.ReminderAlarm>? {
            if (values == null) return null
            val result = mutableListOf<TaskReminderReceiver.ReminderAlarm>()
            for (value in values) {
                val reminder = value as? Map<*, *> ?: return null
                val id = (reminder["id"] as? Number)?.toInt() ?: return null
                val timeMinutes =
                    (reminder["timeMinutes"] as? Number)?.toInt() ?: return null
                val remindBefore =
                    (reminder["remindBefore"] as? Number)?.toInt() ?: return null
                val triggerAtMs =
                    (reminder["triggerAtMs"] as? Number)?.toLong() ?: return null
                val body = reminder["body"] as? String ?: return null
                if (id < 0 ||
                    timeMinutes !in 0 until 24 * 60 ||
                    (remindBefore != 0 && remindBefore != 15)
                ) {
                    return null
                }
                if (triggerAtMs <= System.currentTimeMillis()) continue
                result.add(
                    TaskReminderReceiver.ReminderAlarm(
                        id = id,
                        timeMinutes = timeMinutes,
                        remindBefore = remindBefore,
                        triggerAtMs = triggerAtMs,
                        body = body,
                    ),
                )
            }
            return result
    }

    private fun requestNotificationPermission(result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU ||
            checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) ==
            PackageManager.PERMISSION_GRANTED
        ) {
            result.success(true)
            return
        }

        if (notificationPermissionResult != null) {
            result.error(
                "permission_request_in_progress",
                "A notification permission request is already active.",
                null,
            )
            return
        }
        notificationPermissionResult = result
        requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 1001)
    }

    @Deprecated("Deprecated in Android")
    override fun onRequestPermissionsResult(
            requestCode: Int,
            permissions: Array<out String>,
            grantResults: IntArray,
    ) {
            super.onRequestPermissionsResult(requestCode, permissions, grantResults)
            if (requestCode != 1001) return

            notificationPermissionResult?.success(
                grantResults.firstOrNull() == PackageManager.PERMISSION_GRANTED,
            )
            notificationPermissionResult = null
    }
}
