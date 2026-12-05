import '../model/checkin.dart';
import '../model/mood.dart';

class MoodPart {
  const MoodPart(this.flex, this.mood);

  final int flex;
  final Mood? mood;
}

class ReviewRow {
  const ReviewRow(this.hourStart, this.parts);

  final int hourStart;
  final List<MoodPart> parts;
}

class MoodPct {
  const MoodPct(this.mood, this.pct);

  final Mood mood;
  final int pct;
}

class ReviewResult {
  const ReviewResult({
    required this.rows,
    required this.pct,
    required this.total,
  });

  final List<ReviewRow> rows;
  final List<MoodPct> pct;
  final int total;
}

const int _hour = 3600000;

class _Segment {
  const _Segment(this.start, this.end, this.mood);

  final int start;
  final int end;
  final Mood mood;
}

/// A mood lasts from its check-in until the next rated check-in (or [endMs]).
ReviewResult buildReview(List<CheckIn> items, int endMs) {
  final rated = items.where((item) => item.mood != null).toList();

  final segments = <_Segment>[];
  for (var k = 0; k < rated.length; k++) {
    final item = rated[k];
    final end = k + 1 < rated.length ? rated[k + 1].createdAt : endMs;
    if (end > item.createdAt) {
      segments.add(_Segment(item.createdAt, end, item.mood!));
    }
  }

  final totals = <Mood, int>{};
  for (final segment in segments) {
    totals[segment.mood] =
        (totals[segment.mood] ?? 0) + (segment.end - segment.start);
  }
  final sum = totals.values.fold<int>(0, (a, b) => a + b);
  final denominator = sum < 1 ? 1 : sum;
  final pct = Mood.all
      .where((mood) => (totals[mood] ?? 0) > 0)
      .map((mood) {
        final raw = (totals[mood]! * 100.0) / denominator;
        return MoodPct(mood, raw.round());
      })
      .toList();

  final rows = <ReviewRow>[];
  if (segments.isNotEmpty) {
    final first = DateTime.fromMillisecondsSinceEpoch(segments.first.start);
    var hourStart =
        DateTime(first.year, first.month, first.day, first.hour)
            .millisecondsSinceEpoch;

    while (hourStart < endMs) {
      final parts = <MoodPart>[];
      var cursor = hourStart;
      for (final segment in segments) {
        final a = segment.start > hourStart ? segment.start : hourStart;
        final b = segment.end < hourStart + _hour
            ? segment.end
            : hourStart + _hour;
        if (b <= a) continue;
        if (a > cursor) parts.add(MoodPart(a - cursor, null));
        parts.add(MoodPart(b - a, segment.mood));
        cursor = b;
      }
      if (cursor < hourStart + _hour) {
        parts.add(MoodPart(hourStart + _hour - cursor, null));
      }
      rows.add(ReviewRow(hourStart, parts));
      hourStart += _hour;
    }
  }

  return ReviewResult(rows: rows, pct: pct, total: items.length);
}
