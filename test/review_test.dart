import 'package:flutter_test/flutter_test.dart';
import 'package:kiroku/model/checkin.dart';
import 'package:kiroku/model/mood.dart';
import 'package:kiroku/review/review.dart';

const int hour = 3600000;

CheckIn checkIn(int id, int createdAt, Mood? mood) {
  return CheckIn(
    id: id,
    text: 'note',
    mood: mood,
    createdAt: createdAt,
    day: '2026-12-05',
  );
}

// Local midnight, so hour rows line up the same way in every timezone.
final int base = DateTime(2026, 1, 1).millisecondsSinceEpoch;

void main() {
  group('buildReview', () {
    test('empty input produces no rows or percentages', () {
      final result = buildReview(const <CheckIn>[], 0);
      expect(result.rows, isEmpty);
      expect(result.pct, isEmpty);
      expect(result.total, 0);
    });

    test('a single mood lasts until the end of the window', () {
      final result = buildReview(<CheckIn>[
        checkIn(1, base, Mood.calm),
      ], base + 2 * hour);

      expect(result.total, 1);
      expect(result.pct.single.mood, Mood.calm);
      expect(result.pct.single.pct, 100);
      expect(result.rows.length, 2);
    });

    test('percentages are time weighted', () {
      final result = buildReview(<CheckIn>[
        checkIn(1, base, Mood.calm),
        checkIn(2, base + hour, Mood.good),
      ], base + 3 * hour);

      final calm = result.pct.firstWhere((entry) => entry.mood == Mood.calm);
      final good = result.pct.firstWhere((entry) => entry.mood == Mood.good);
      expect(calm.pct, 33);
      expect(good.pct, 67);
    });

    test('unrated check-ins do not open a mood segment', () {
      final result = buildReview(<CheckIn>[
        checkIn(1, base, null),
        checkIn(2, base + hour, Mood.calm),
      ], base + 2 * hour);

      expect(result.total, 2);
      expect(result.pct.single.mood, Mood.calm);
      expect(result.pct.single.pct, 100);
    });

    test('each hour row partitions the hour into weighted parts', () {
      final result = buildReview(<CheckIn>[
        checkIn(1, base, Mood.calm),
        checkIn(2, base + hour ~/ 2, Mood.anxious),
      ], base + 2 * hour);

      expect(result.rows.length, 2);
      final firstHour = result.rows.first.parts
          .fold<int>(0, (sum, part) => sum + part.flex);
      expect(firstHour, hour);
      expect(result.rows.first.parts.first.mood, Mood.calm);
      expect(result.rows.first.parts.last.mood, Mood.anxious);
    });

    test('legacy moods fill segments but are left out of percentages', () {
      final result = buildReview(<CheckIn>[
        checkIn(1, base, Mood.low),
        checkIn(2, base + hour, Mood.calm),
      ], base + 2 * hour);

      expect(result.total, 2);
      expect(result.pct.single.mood, Mood.calm);
      // Legacy time counts towards the denominator but is not listed itself.
      expect(result.pct.single.pct, 50);
      expect(result.rows.first.parts.first.mood, Mood.low);
    });
  });

  group('Mood', () {
    test('legacy keys resolve but stay out of the picker', () {
      expect(Mood.fromKey('low'), Mood.low);
      expect(Mood.fromKey('great'), Mood.great);
      expect(Mood.all.contains(Mood.low), isFalse);
      expect(Mood.all.contains(Mood.great), isFalse);
    });

    test('unknown keys resolve to null', () {
      expect(Mood.fromKey('nope'), isNull);
      expect(Mood.fromKey(null), isNull);
    });
  });
}
