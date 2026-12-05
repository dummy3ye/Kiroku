enum TaskSchedule {
  once('once', 'Once'),
  daily('daily', 'Daily'),
  weekly('weekly', 'Weekly');

  const TaskSchedule(this.key, this.label);

  final String key;
  final String label;

  static TaskSchedule fromKey(String? key) {
    for (final s in values) {
      if (s.key == key) return s;
    }
    return TaskSchedule.daily;
  }
}

class Task {
  const Task({
    required this.id,
    required this.title,
    required this.schedule,
    required this.weekdays,
    required this.targetPerDay,
    required this.dueDay,
    required this.createdAt,
    this.reminders = const <TaskReminder>[],
  });

  final int id;
  final String title;
  final TaskSchedule schedule;

  /// ISO weekdays (1 = Mon .. 7 = Sun) when [schedule] is [TaskSchedule.weekly].
  final List<int> weekdays;

  /// How many times this task should be completed per due day (>= 1).
  final int targetPerDay;

  /// `'YYYY-MM-DD'` when [schedule] is [TaskSchedule.once].
  final String? dueDay;

  final int createdAt;

  final List<TaskReminder> reminders;
}

class TaskReminder {
  const TaskReminder({
    this.id,
    required this.timeMinutes,
    required this.remindBefore,
  });

  final int? id;

  /// Local time of day in minutes since midnight (`0..1439`).
  final int timeMinutes;

  /// Minutes before the scheduled time (`0`, `15`, or `null` for off).
  final int? remindBefore;
}

class TaskWithCount {
  const TaskWithCount({required this.task, required this.count});

  final Task task;
  final int count;
}
