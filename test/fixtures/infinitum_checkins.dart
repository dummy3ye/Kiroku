import 'package:kiroku/model/checkin.dart';
import 'package:kiroku/model/mood.dart';

class _PreviewCheckIn {
  const _PreviewCheckIn({
    required this.daysAgo,
    required this.hour,
    required this.minute,
    required this.text,
    required this.mood,
  });

  final int daysAgo;
  final int hour;
  final int minute;
  final String text;
  final Mood? mood;
}

List<CheckIn> infinitumPreviewCheckIns(DateTime today) {
  const preview = <_PreviewCheckIn>[
    _PreviewCheckIn(
      daysAgo: 4,
      hour: 8,
      minute: 15,
      text: 'Took a while to settle into the morning.',
      mood: Mood.okay,
    ),
    _PreviewCheckIn(
      daysAgo: 4,
      hour: 17,
      minute: 40,
      text: 'Finished a small task I had been avoiding.',
      mood: Mood.good,
    ),
    _PreviewCheckIn(
      daysAgo: 3,
      hour: 9,
      minute: 5,
      text: 'A little walk cleared my head.',
      mood: Mood.calm,
    ),
    _PreviewCheckIn(
      daysAgo: 3,
      hour: 18,
      minute: 20,
      text: 'Dinner was simple and unhurried.',
      mood: Mood.calm,
    ),
    _PreviewCheckIn(
      daysAgo: 2,
      hour: 8,
      minute: 50,
      text: 'The day started noisier than expected.',
      mood: Mood.anxious,
    ),
    _PreviewCheckIn(
      daysAgo: 2,
      hour: 15,
      minute: 10,
      text: 'Got through the difficult call.',
      mood: Mood.good,
    ),
    _PreviewCheckIn(
      daysAgo: 1,
      hour: 10,
      minute: 30,
      text: 'Made space for a slower start.',
      mood: Mood.okay,
    ),
    _PreviewCheckIn(
      daysAgo: 1,
      hour: 19,
      minute: 25,
      text: 'Closed the laptop before dinner.',
      mood: Mood.calm,
    ),
  ];

  final todayDate = DateTime(today.year, today.month, today.day);
  final entries = <({DateTime createdAt, String text, Mood? mood})>[
    for (final item in preview)
      (
        createdAt: DateTime(
          todayDate.year,
          todayDate.month,
          todayDate.day - item.daysAgo,
          item.hour,
          item.minute,
        ),
        text: item.text,
        mood: item.mood,
      ),
  ]..sort((a, b) => a.createdAt.compareTo(b.createdAt));

  return <CheckIn>[
    for (var index = 0; index < entries.length; index++)
      CheckIn(
        id: index + 1,
        text: entries[index].text,
        mood: entries[index].mood,
        createdAt: entries[index].createdAt.millisecondsSinceEpoch,
        day: _dayKey(entries[index].createdAt),
      ),
  ];
}

String _dayKey(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';
