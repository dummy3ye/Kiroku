import 'package:flutter/services.dart';

import '../model/task.dart';
import 'tasklogic.dart';

class TaskNotifications {
  TaskNotifications._();

  static const MethodChannel _channel = MethodChannel(
    'com.kiroku.app/notifications',
  );

  static Future<bool> requestPermission() async {
    try {
      return await _channel.invokeMethod<bool>(
            'requestNotificationPermission',
          ) ??
          false;
    } on MissingPluginException {
      return false;
    }
  }

  static Future<void> syncTask(Task task, {int completionCount = 0}) async {
    final now = DateTime.now();
    final completedForDay =
        isTaskDueOn(task, now, _dayKey(now)) &&
        completionCount >= task.targetPerDay;
    final reminders = <Map<String, Object?>>[];
    for (final reminder in task.reminders) {
      if (reminder.remindBefore == null || reminder.id == null) continue;
      final trigger = nextReminderTime(
        task,
        reminder,
        now,
        skipCurrentDay: completedForDay,
      );
      if (trigger == null) continue;
      final timeText = formatTimeMinutes(reminder.timeMinutes);
      reminders.add(<String, Object?>{
        'id': reminder.id,
        'timeMinutes': reminder.timeMinutes,
        'remindBefore': reminder.remindBefore,
        'triggerAtMs': trigger.millisecondsSinceEpoch,
        'body': reminder.remindBefore == 15
            ? 'In 15 minutes ($timeText)'
            : 'Scheduled for $timeText',
      });
    }
    try {
      await _channel.invokeMethod<void>('syncTask', <String, Object?>{
        'taskId': task.id,
        'title': task.title,
        'schedule': task.schedule.key,
        'weekdays': task.weekdays.join(','),
        'dueDay': task.dueDay,
        'completedForDay': completedForDay,
        'reminders': reminders,
      });
    } on MissingPluginException {
      // Ignored in unit tests or unsupported platforms.
    }
  }

  static Future<void> cancelTask(int id) async {
    try {
      await _channel.invokeMethod<void>('cancel', <String, Object?>{
        'taskId': id,
      });
    } on MissingPluginException {
      // Ignored in unit tests or unsupported platforms.
    }
  }

  static Future<void> syncAll(List<TaskWithCount> tasks) async {
    for (final entry in tasks) {
      await syncTask(entry.task, completionCount: entry.count);
    }
  }

  static String _dayKey(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }
}
