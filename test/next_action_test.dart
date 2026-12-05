import 'package:flutter_test/flutter_test.dart';
import 'package:kiroku/model/checkin.dart';
import 'package:kiroku/review/next_action.dart';

CheckIn _checkIn(int id, String text, int timestamp) => CheckIn(
  id: id,
  text: text,
  mood: null,
  createdAt: timestamp,
  day: '2026-01-01',
);

void main() {
  test('extracts the latest inline Next action, ignoring case', () {
    final result = extractLatestNextAction(<CheckIn>[
      _checkIn(1, 'Next: water the plants', 1),
      _checkIn(2, 'next: take a short walk', 2),
    ]);

    expect(result, 'take a short walk');
  });

  test('reads a Next action from the following line', () {
    expect(
      extractLatestNextAction(<CheckIn>[
        _checkIn(1, 'A note\nNext:\n- Call a friend', 1),
      ]),
      '- Call a friend',
    );
  });

  test('returns null when no Next action is present', () {
    expect(
      extractLatestNextAction(<CheckIn>[_checkIn(1, 'Just a note', 1)]),
      isNull,
    );
  });
}
