import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as timezone_data;
import 'package:timezone/timezone.dart' as timezone;

import '../model/task.dart';
import 'tasklogic.dart';

class TaskNotifications {
  TaskNotifications._();

  static const MethodChannel _channel = MethodChannel(
    'com.kiroku.app/notifications',
  );
  static const Duration _recurringHorizon = Duration(days: 30);
  static const String _payloadPrefix = 'kiroku:task=';
  static const NotificationDetails _desktopDetails = NotificationDetails(
    macOS: DarwinNotificationDetails(),
    linux: LinuxNotificationDetails(),
    windows: WindowsNotificationDetails(),
  );

  static final FlutterLocalNotificationsPlugin _desktopPlugin =
      FlutterLocalNotificationsPlugin();
  static final Map<int, Timer> _foregroundTimers = <int, Timer>{};
  static final Map<int, int> _foregroundTimerOwners = <int, int>{};
  static Future<void>? _initialization;

  static bool get _isDesktop =>
      defaultTargetPlatform == TargetPlatform.windows ||
      defaultTargetPlatform == TargetPlatform.linux ||
      defaultTargetPlatform == TargetPlatform.macOS;

  static bool get supportsReminders =>
      defaultTargetPlatform == TargetPlatform.android || _isDesktop;

  static String? get reminderCapabilityNote => switch (defaultTargetPlatform) {
    TargetPlatform.windows =>
      'Windows reminders are delivered while Kiroku is open.',
    TargetPlatform.linux => 'Linux reminders need Kiroku to stay open, and availability varies by desktop environment.',
    _ => null,
  };

  static Future<void> initialize() async {
    if (!_isDesktop) return;
    await (_initialization ??= _initializeDesktop());
  }

  static Future<bool> requestPermission() async {
    if (defaultTargetPlatform == TargetPlatform.android) {
      try {
        return await _channel.invokeMethod<bool>(
              'requestNotificationPermission',
            ) ??
            false;
      } on MissingPluginException {
        return false;
      }
    }

    if (!_isDesktop) return false;
    await initialize();
    if (defaultTargetPlatform == TargetPlatform.macOS) {
      return await _desktopPlugin
              .resolvePlatformSpecificImplementation<
                MacOSFlutterLocalNotificationsPlugin
              >()
              ?.requestPermissions(alert: true, sound: true, badge: false) ??
          false;
    }

    // Windows and Linux rely on their desktop notification settings rather
    // than presenting an in-app permission prompt.
    return true;
  }

  static Future<void> syncTask(Task task, {int completionCount = 0}) async {
    if (_isDesktop) {
      await initialize();
      await _cancelDesktopTask(task.id, task: task);
      final now = DateTime.now();
      final completedForDay =
          isTaskDueOn(task, now, _dayKey(now)) &&
          completionCount >= task.targetPerDay;

      for (final reminder in task.reminders) {
        if (reminder.remindBefore == null || reminder.id == null) continue;
        final upcoming = _upcomingTriggers(
          task,
          reminder,
          now,
          skipCurrentDay: completedForDay,
        );
        final triggers = defaultTargetPlatform == TargetPlatform.macOS
            ? upcoming
            : upcoming.take(1);
        for (final trigger in triggers) {
          final notificationId = _notificationId(reminder.id!, trigger);
          final payload =
              '$_payloadPrefix${task.id};reminder=${reminder.id};day=${_dayKey(trigger)}';
          final timeText = formatTimeMinutes(reminder.timeMinutes);
          final body = reminder.remindBefore == 15
              ? 'In 15 minutes ($timeText)'
              : 'Scheduled for $timeText';

          if (defaultTargetPlatform != TargetPlatform.macOS) {
            _scheduleForegroundNotification(
              notificationId: notificationId,
              taskId: task.id,
              trigger: trigger,
              title: task.title,
              body: body,
              payload: payload,
              task: task,
              completionCount: completionCount,
            );
          } else {
            await _desktopPlugin.zonedSchedule(
              id: notificationId,
              title: task.title,
              body: body,
              scheduledDate: timezone.TZDateTime.from(trigger, timezone.local),
              notificationDetails: _desktopDetails,
              androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
              payload: payload,
            );
          }
        }
      }
      return;
    }

    if (defaultTargetPlatform != TargetPlatform.android) return;
    await _syncAndroidTask(task, completionCount: completionCount);
  }

  static Future<void> cancelTask(int id, {Task? task}) async {
    if (_isDesktop) {
      await initialize();
      await _cancelDesktopTask(id, task: task);
      return;
    }

    if (defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _channel.invokeMethod<void>('cancel', <String, Object?>{
        'taskId': id,
      });
    } on MissingPluginException {
      // Ignored in unit tests or unsupported platforms.
    }
  }

  static Future<void> syncAll(List<TaskWithCount> tasks) async {
    if (_isDesktop) {
      await initialize();
      if (defaultTargetPlatform == TargetPlatform.macOS) {
        final taskIds = tasks.map((entry) => entry.task.id).toSet();
        final pending = await _desktopPlugin.pendingNotificationRequests();
        for (final request in pending) {
          final taskId = _taskIdFromPayload(request.payload);
          if (taskId != null && !taskIds.contains(taskId)) {
            await _desktopPlugin.cancel(id: request.id);
          }
        }
      }
    }

    for (final entry in tasks) {
      await syncTask(entry.task, completionCount: entry.count);
    }
  }

  static Future<void> _initializeDesktop() async {
    timezone_data.initializeTimeZones();
    final localTimezone = await FlutterTimezone.getLocalTimezone();
    timezone.setLocalLocation(timezone.getLocation(localTimezone.identifier));

    await _desktopPlugin.initialize(
      settings: const InitializationSettings(
        macOS: DarwinInitializationSettings(),
        linux: LinuxInitializationSettings(defaultActionName: 'Open Kiroku'),
        windows: WindowsInitializationSettings(
          appName: 'Kiroku',
          appUserModelId: 'com.kiroku.app',
          guid: '{E3B1A28A-0C23-4B5A-9D41-4A60C9C011D8}',
        ),
      ),
    );
  }

  static Future<void> _syncAndroidTask(
    Task task, {
    required int completionCount,
  }) async {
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

  static List<DateTime> _upcomingTriggers(
    Task task,
    TaskReminder reminder,
    DateTime now, {
    required bool skipCurrentDay,
  }) {
    final triggers = <DateTime>[];
    final horizon = now.add(_recurringHorizon);
    var cursor = now;
    var skipDay = skipCurrentDay;
    while (true) {
      final trigger = nextReminderTime(
        task,
        reminder,
        cursor,
        skipCurrentDay: skipDay,
      );
      if (trigger == null) break;
      if (task.schedule != TaskSchedule.once && trigger.isAfter(horizon)) break;
      triggers.add(trigger);
      if (task.schedule == TaskSchedule.once) break;
      cursor = trigger.add(const Duration(milliseconds: 1));
      skipDay = false;
    }
    return triggers;
  }

  static void _scheduleForegroundNotification({
    required int notificationId,
    required int taskId,
    required DateTime trigger,
    required String title,
    required String body,
    required String payload,
    required Task task,
    required int completionCount,
  }) {
    final delay = trigger.difference(DateTime.now());
    if (delay.isNegative) return;
    _foregroundTimerOwners[notificationId] = taskId;
    _foregroundTimers[notificationId] = Timer(delay, () async {
      _foregroundTimers.remove(notificationId);
      _foregroundTimerOwners.remove(notificationId);
      await _desktopPlugin.show(
        id: notificationId,
        title: title,
        body: body,
        notificationDetails: _desktopDetails,
        payload: payload,
      );
      await syncTask(task, completionCount: completionCount);
    });
  }

  static Future<void> _cancelDesktopTask(int taskId, {Task? task}) async {
    final timerIds = _foregroundTimerOwners.entries
        .where((entry) => entry.value == taskId)
        .map((entry) => entry.key)
        .toList();
    for (final id in timerIds) {
      _foregroundTimers.remove(id)?.cancel();
      _foregroundTimerOwners.remove(id);
    }

    if (defaultTargetPlatform == TargetPlatform.macOS) {
      final pending = await _desktopPlugin.pendingNotificationRequests();
      for (final request in pending) {
        if (request.payload?.startsWith('$_payloadPrefix$taskId;') ?? false) {
          await _desktopPlugin.cancel(id: request.id);
        }
      }
    }

    if (task == null || defaultTargetPlatform != TargetPlatform.macOS) return;
    final now = DateTime.now();
    for (final reminder in task.reminders) {
      if (reminder.id == null || reminder.remindBefore == null) continue;
      var cursor = now.subtract(const Duration(days: 1));
      final end = now.add(_recurringHorizon + const Duration(days: 1));
      while (true) {
        final trigger = nextReminderTime(task, reminder, cursor);
        if (trigger == null) break;
        if (task.schedule != TaskSchedule.once && trigger.isAfter(end)) break;
        await _desktopPlugin.cancel(id: _notificationId(reminder.id!, trigger));
        if (task.schedule == TaskSchedule.once) break;
        cursor = trigger.add(const Duration(milliseconds: 1));
      }
    }
  }

  static int? _taskIdFromPayload(String? payload) {
    if (payload == null || !payload.startsWith(_payloadPrefix)) return null;
    final separator = payload.indexOf(';', _payloadPrefix.length);
    if (separator < 0) return null;
    return int.tryParse(payload.substring(_payloadPrefix.length, separator));
  }

  static int _notificationId(int reminderId, DateTime trigger) {
    final dateKey = trigger.year * 10000 + trigger.month * 100 + trigger.day;
    var hash = 0x811c9dc5;
    for (final character in '$reminderId:$dateKey'.codeUnits) {
      hash = ((hash ^ character) * 0x01000193) & 0x7fffffff;
    }
    return hash;
  }

  static String _dayKey(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }
}
