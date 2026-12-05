import 'package:material_ui/material_ui.dart';

/// The feelings a check-in can carry.
///
/// [low] and [great] are legacy keys kept so older check-ins still resolve;
/// they are not offered in the picker.
enum Mood {
  happy('happy', 'Happy', Color(0xFF4CC9A0)),
  calm('calm', 'Calm', Color(0xFF6FAE8A)),
  good('good', 'Good', Color(0xFF4A88D6)),
  okay('okay', 'Okay', Color(0xFF9B7FD4)),
  drained('drained', 'Drained', Color(0xFF8A8FA8)),
  anxious('anxious', 'Anxious', Color(0xFFE0A04A)),
  sad('sad', 'Sad', Color(0xFF6C8EDB)),
  angry('angry', 'Angry', Color(0xFFE06A5A)),
  low('low', 'Low', Color(0xFFF0875A), picker: false),
  great('great', 'Great', Color(0xFF4CC9A0), picker: false);

  const Mood(this.key, this.label, this.color, {this.picker = true});

  final String key;
  final String label;
  final Color color;
  final bool picker;

  /// Moods offered in the picker, in display order.
  static List<Mood> get all => values.where((m) => m.picker).toList();

  static Mood? fromKey(String? key) {
    if (key == null) return null;
    for (final mood in values) {
      if (mood.key == key) return mood;
    }
    return null;
  }
}

Color moodColor(Mood? mood, {Color fallback = const Color(0xFF888888)}) =>
    mood?.color ?? fallback;
