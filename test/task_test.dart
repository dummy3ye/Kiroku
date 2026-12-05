import 'package:flutter_test/flutter_test.dart';
import 'package:kiroku/model/task.dart';
import 'package:kiroku/tasks/tasklogic.dart';

Task _task({
  TaskSchedule schedule = TaskSchedule.daily,
  List<int> weekdays = const <int>[],
  int targetPerDay = 1,
  String? dueDay,
  List<TaskReminder> reminders = const <TaskReminder>[],
}) {
  return Task(
    id: 1,
    title: 'Test',
    schedule: schedule,
    weekdays: weekdays,
    targetPerDay: targetPerDay,
    dueDay: dueDay,
    createdAt: 0,
    reminders: reminders,
  );
}

void main() {
  group('task scheduling', () {
    test('once task is only due on its dueDay', () {
      final task = _task(schedule: TaskSchedule.once, dueDay: '2026-12-05');
      expect(isTaskDueOn(task, DateTime(2026, 12, 5), '2026-12-05'), isTrue);
      expect(isTaskDueOn(task, DateTime(2026, 12, 6), '2026-12-06'), isFalse);
    });

    test('daily task is due every day', () {
      final task = _task(schedule: TaskSchedule.daily);
      expect(isTaskDueOn(task, DateTime(2026, 12, 5), '2026-12-05'), isTrue);
      expect(isTaskDueOn(task, DateTime(2026, 12, 7), '2026-12-07'), isTrue);
    });

    test('weekly task is due only on selected weekdays', () {
      // 2026-12-05 is Saturday (weekday 6), 2026-12-07 is Monday (weekday 1).
      final task = _task(
        schedule: TaskSchedule.weekly,
        weekdays: const <int>[1, 3, 5],
      );
      expect(isTaskDueOn(task, DateTime(2026, 12, 5), '2026-12-05'), isFalse);
      expect(isTaskDueOn(task, DateTime(2026, 12, 7), '2026-12-07'), isTrue);
    });
  });

  group('task completion', () {
    test('single-tick task toggles 0 <-> 1', () {
      final task = _task(targetPerDay: 1);
      expect(isTaskDone(task, 0), isFalse);
      expect(nextTickCount(task, 0), 1);
      expect(isTaskDone(task, 1), isTrue);
      expect(nextTickCount(task, 1), 0);
    });

    test('multi-per-day task increments until target then resets', () {
      final task = _task(targetPerDay: 3);
      expect(nextTickCount(task, 0), 1);
      expect(nextTickCount(task, 1), 2);
      expect(nextTickCount(task, 2), 3);
      expect(isTaskDone(task, 2), isFalse);
      expect(isTaskDone(task, 3), isTrue);
      expect(nextTickCount(task, 3), 0);
    });
  });

  group('task reminders', () {
    test('each daily reminder has its own next trigger', () {
      final task = _task(
        reminders: const <TaskReminder>[
          TaskReminder(timeMinutes: 9 * 60, remindBefore: 0),
          TaskReminder(timeMinutes: 11 * 60, remindBefore: 0),
        ],
      );

      expect(
        nextReminderTime(
          task,
          task.reminders.first,
          DateTime(2026, 12, 5, 8, 59),
        ),
        DateTime(2026, 12, 5, 9),
      );
      expect(
        nextReminderTime(
          task,
          task.reminders.last,
          DateTime(2026, 12, 5, 8, 59),
        ),
        DateTime(2026, 12, 5, 11),
      );
    });

    test('weekly reminders skip unselected weekdays', () {
      final task = _task(
        schedule: TaskSchedule.weekly,
        weekdays: const <int>[1],
        reminders: const <TaskReminder>[
          TaskReminder(timeMinutes: 9 * 60, remindBefore: 0),
        ],
      );

      expect(
        nextReminderTime(task, task.reminders.single, DateTime(2026, 12, 5, 8)),
        DateTime(2026, 12, 7, 9),
      );
    });

    test('one-time reminders do not fire after their scheduled time', () {
      final task = _task(
        schedule: TaskSchedule.once,
        dueDay: '2026-12-05',
        reminders: const <TaskReminder>[
          TaskReminder(timeMinutes: 9 * 60, remindBefore: 0),
        ],
      );

      expect(
        nextReminderTime(task, task.reminders.single, DateTime(2026, 12, 5, 9)),
        isNull,
      );
    });

    test('15 minute reminder may fire on the previous calendar date', () {
      final task = _task(
        reminders: const <TaskReminder>[
          TaskReminder(timeMinutes: 5, remindBefore: 15),
        ],
      );

      expect(
        nextReminderTime(
          task,
          task.reminders.single,
          DateTime(2026, 12, 4, 23, 40),
        ),
        DateTime(2026, 12, 4, 23, 50),
      );
    });

    test('completed tasks skip remaining triggers until the next due day', () {
      final task = _task(
        reminders: const <TaskReminder>[
          TaskReminder(timeMinutes: 9 * 60, remindBefore: 0),
          TaskReminder(timeMinutes: 11 * 60, remindBefore: 15),
        ],
      );

      expect(
        nextReminderTime(
          task,
          task.reminders.first,
          DateTime(2026, 12, 5, 8),
          skipCurrentDay: true,
        ),
        DateTime(2026, 12, 6, 9),
      );
      expect(
        nextReminderTime(
          _task(
            schedule: TaskSchedule.once,
            dueDay: '2026-02-31',
            reminders: const <TaskReminder>[
              TaskReminder(timeMinutes: 9 * 60, remindBefore: 0),
            ],
          ),
          const TaskReminder(timeMinutes: 9 * 60, remindBefore: 0),
          DateTime(2026, 2, 1),
        ),
        isNull,
      );
    });

    test('disabled reminders do not schedule', () {
      final task = _task(
        reminders: const <TaskReminder>[
          TaskReminder(timeMinutes: 9 * 60, remindBefore: null),
        ],
      );
      expect(
        nextReminderTime(task, task.reminders.single, DateTime(2026, 12, 5)),
        isNull,
      );
    });
  });
}
