const List<String> _months = <String>[
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

const List<String> _weekdays = <String>[
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

String _two(int value) => value.toString().padLeft(2, '0');

String _clock(int hour, int minute) {
  final hour12 = hour % 12 == 0 ? 12 : hour % 12;
  final suffix = hour < 12 ? 'AM' : 'PM';
  return '$hour12:${_two(minute)} $suffix';
}

DateTime parseDay(String day) {
  final parts = day.split('-');
  return DateTime(
    int.parse(parts[0]),
    int.parse(parts[1]),
    int.parse(parts[2]),
  );
}

String fmtTime(int ms) {
  final date = DateTime.fromMillisecondsSinceEpoch(ms);
  return _clock(date.hour, date.minute);
}

String fmtTimelineDay(String day, {DateTime? now}) {
  final today = now ?? DateTime.now();
  final todayKey = _dayKey(today);
  if (day == todayKey) return 'Today';
  if (day == _dayKey(DateTime(today.year, today.month, today.day - 1))) {
    return 'Yesterday';
  }

  final date = parseDay(day);
  final weekday = _weekdays[date.weekday - 1].substring(0, 3);
  final month = _months[date.month - 1].substring(0, 3);
  final year = date.year == today.year ? '' : ', ${date.year}';
  return '$weekday, $month ${date.day}$year';
}

String fmtHour(int ms) {
  final date = DateTime.fromMillisecondsSinceEpoch(ms);
  return _clock(date.hour, 0);
}

String fmtLongDate(String day) {
  final date = parseDay(day);
  final weekday = _weekdays[date.weekday - 1];
  final month = _months[date.month - 1];
  return '$weekday, $month ${date.day}, ${date.year}';
}

String fmtMonth(String day) {
  final date = parseDay(day);
  return '${_months[date.month - 1]} ${date.year}';
}

String fmtDayShort(String day, String todayKey, String yesterdayKey) {
  if (day == todayKey) return 'Today';
  if (day == yesterdayKey) return 'Yesterday';
  final date = parseDay(day);
  return '${_weekdays[date.weekday - 1]} ${date.day}';
}

String _dayKey(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';
