import 'mood.dart';

class CheckIn {
  const CheckIn({
    required this.id,
    required this.text,
    required this.mood,
    required this.createdAt,
    required this.day,
  });

  final int id;
  final String text;
  final Mood? mood;
  final int createdAt;
  final String day;
}
