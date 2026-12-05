import '../model/task.dart';

const List<String> _shortWeekdays = <String>[
  'Mon',
  'Tue',
  'Wed',
  'Thu',
  'Fri',
  'Sat',
  'Sun',
];

bool isTaskDueOn(Task task, DateTime date, String dayKey) {
  switch (task.schedule) {
    case TaskSchedule.once:
      return task.dueDay == dayKey;
    case TaskSchedule.daily:
      return true;
    case TaskSchedule.weekly:
      return task.weekdays.contains(date.weekday);
  }
}

bool isTaskDone(Task task, int count) => count >= task.targetPerDay;

int nextTickCount(Task task, int current) {
  if (current < task.targetPerDay) return current + 1;
  return 0;
}

String formatTimeMinutes(int minutes) {
  final total = minutes.clamp(0, 1439);
  final h24 = total ~/ 60;
  final min = (total % 60).toString().padLeft(2, '0');
  final period = h24 >= 12 ? 'PM' : 'AM';
  final h12 = h24 % 12 == 0 ? 12 : h24 % 12;
  return '$h12:$min $period';
}

DateTime? nextReminderTime(
  Task task,
  TaskReminder reminder,
  DateTime now, {
  bool skipCurrentDay = false,
}) {
  final timeMinutes = reminder.timeMinutes;
  final remindBefore = reminder.remindBefore;
  if (timeMinutes < 0 ||
      timeMinutes >= 24 * 60 ||
      remindBefore == null ||
      (remindBefore != 0 && remindBefore != 15)) {
    return null;
  }

  final hour = timeMinutes ~/ 60;
  final minute = timeMinutes % 60;
  final offset = Duration(minutes: remindBefore);

  if (task.schedule == TaskSchedule.once) {
    final dueDay = task.dueDay;
    if (dueDay == null) return null;
    final parts = dueDay.split('-');
    if (parts.length != 3) return null;
    final year = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final day = int.tryParse(parts[2]);
    if (year == null || month == null || day == null) return null;
    final dueDate = DateTime(year, month, day);
    if (dueDate.year != year || dueDate.month != month || dueDate.day != day) {
      return null;
    }
    if (skipCurrentDay && _sameDate(dueDate, now)) return null;
    final trigger = DateTime(
      dueDate.year,
      dueDate.month,
      dueDate.day,
      hour,
      minute,
    ).subtract(offset);
    return trigger.isAfter(now) ? trigger : null;
  }

  for (var delta = 0; delta <= 7; delta++) {
    final candidateDay = DateTime(now.year, now.month, now.day + delta);
    if (skipCurrentDay && _sameDate(candidateDay, now)) continue;
    if (task.schedule == TaskSchedule.weekly &&
        !task.weekdays.contains(candidateDay.weekday)) {
      continue;
    }
    final trigger = DateTime(
      candidateDay.year,
      candidateDay.month,
      candidateDay.day,
      hour,
      minute,
    ).subtract(offset);
    if (trigger.isAfter(now)) return trigger;
  }
  return null;
}

String formatTaskSchedule(Task task, {int? count}) {
  final base = switch (task.schedule) {
    TaskSchedule.once => 'Today',
    TaskSchedule.daily => 'Daily',
    TaskSchedule.weekly => _formatWeekdays(task.weekdays),
  };
  final parts = <String>[base];
  if (task.reminders.length == 1) {
    parts.add(formatTimeMinutes(task.reminders.single.timeMinutes));
  } else if (task.reminders.length > 1) {
    parts.add('${task.reminders.length} reminders');
  }
  if (task.targetPerDay > 1) {
    if (count == null) {
      parts.add('${task.targetPerDay}x/day');
    } else {
      parts.add('$count/${task.targetPerDay}');
    }
  }
  return parts.join(' · ');
}

bool _sameDate(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

String _formatWeekdays(List<int> days) {
  if (days.isEmpty) return 'Weekly';
  final sorted = days.toSet().toList()..sort();
  return sorted
      .where((d) => d >= 1 && d <= 7)
      .map((d) => _shortWeekdays[d - 1])
      .join(' · ');
}
