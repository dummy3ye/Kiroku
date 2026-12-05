import 'package:flutter_test/flutter_test.dart';
import 'package:kiroku/model/checkin.dart';
import 'package:kiroku/ui/components/timeline.dart';
import 'package:kiroku/ui/format.dart';
import 'package:kiroku/ui/theme.dart';
import 'package:material_ui/material_ui.dart';

import 'fixtures/infinitum_checkins.dart';

String _dayKey(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

Widget _timelineApp(
  KirokuTheme theme,
  List<CheckIn> items,
  DateTime today, {
  bool newestFirst = true,
}) {
  return MaterialApp(
    home: ThemeScope(
      controller: ThemeController(),
      theme: theme,
      child: Scaffold(
        body: SingleChildScrollView(
          child: TimelineByDay(
            items: items,
            todayKey: _dayKey(today),
            newestFirst: newestFirst,
            now: today,
          ),
        ),
      ),
    ),
  );
}

void main() {
  test('Infinitum preference defaults off and restores enabled state', () {
    expect(ThemeController().infinitum, isFalse);
    expect(ThemeController(infinitumKey: '1').infinitum, isTrue);
    expect(ThemeController(infinitumKey: '0').infinitum, isFalse);
    expect(ThemeController().infinitumNewestFirst, isTrue);
    expect(
      ThemeController(infinitumNewestFirstKey: '1').infinitumNewestFirst,
      isTrue,
    );
    expect(
      ThemeController(infinitumNewestFirstKey: '0').infinitumNewestFirst,
      isFalse,
    );
  });

  test('preview check-ins cover the four completed days before today', () {
    final today = DateTime(2026, 12, 5, 12);
    final items = infinitumPreviewCheckIns(today);
    final dayKeys = items.map((item) => item.day).toSet().toList()..sort();

    expect(dayKeys, <String>[
      '2026-12-01',
      '2026-12-02',
      '2026-12-03',
      '2026-12-04',
    ]);
    expect(items, hasLength(8));
    for (var index = 1; index < items.length; index++) {
      expect(
        items[index].createdAt,
        greaterThanOrEqualTo(items[index - 1].createdAt),
      );
    }
  });

  testWidgets('unified timeline shows each entry date and time in themes', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final today = DateTime(2026, 12, 5, 12);
    final items = infinitumPreviewCheckIns(today);
    final todayEntry = CheckIn(
      id: 100,
      text: 'Made a little time to reset today.',
      mood: null,
      createdAt: DateTime(2026, 12, 5, 12, 20).millisecondsSinceEpoch,
      day: _dayKey(today),
    );
    final withToday = <CheckIn>[...items, todayEntry]
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    for (final themeKey in <String>['sage', 'midnight']) {
      await tester.pumpWidget(_timelineApp(themes[themeKey]!, items, today));
      await tester.pumpAndSettle();

      expect(find.text('Today'), findsOneWidget);
      expect(find.text('What just happened?'), findsOneWidget);
      final dayKeys = <String>{
        _dayKey(today),
        ...items.map((item) => item.day),
      }.toList()..sort((a, b) => b.compareTo(a));
      final dayLabels = dayKeys
          .map((day) => fmtTimelineDay(day, now: today))
          .toList();
      for (final day in dayKeys) {
        expect(find.text(fmtTimelineDay(day, now: today)), findsOneWidget);
      }
      for (var index = 1; index < dayLabels.length; index++) {
        expect(
          tester.getTopLeft(find.text(dayLabels[index])).dy,
          greaterThan(tester.getTopLeft(find.text(dayLabels[index - 1])).dy),
        );
      }
      for (final item in items) {
        expect(find.text(fmtTime(item.createdAt)), findsOneWidget);
      }
      expect(find.text('A little walk cleared my head.'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        _timelineApp(themes[themeKey]!, withToday, today),
      );
      await tester.pumpAndSettle();
      expect(find.text(todayEntry.text), findsOneWidget);
      expect(find.text('What just happened?'), findsNothing);
      expect(
        tester.getTopLeft(find.text('Today')).dy,
        lessThan(tester.getTopLeft(find.text('Yesterday')).dy),
      );
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        _timelineApp(themes[themeKey]!, withToday, today, newestFirst: false),
      );
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(find.text('Today')).dy,
        greaterThan(tester.getTopLeft(find.text('Yesterday')).dy),
      );
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('a new latest entry expands and pushes older rows upward', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final controller = ThemeController();
    addTearDown(controller.dispose);
    final preview = infinitumPreviewCheckIns(DateTime(2026, 12, 5, 12));
    var items = preview.take(2).toList();
    var animateLatest = false;
    var animationEndCount = 0;
    late StateSetter updateTimeline;

    await tester.pumpWidget(
      MaterialApp(
        home: ThemeScope(
          controller: controller,
          theme: themes['sage']!,
          child: Scaffold(
            body: Center(
              child: SizedBox(
                height: 500,
                child: StatefulBuilder(
                  builder: (context, setState) {
                    updateTimeline = setState;
                    return Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        const SizedBox(height: 40, child: Text('Today')),
                        Timeline(
                          items: items,
                          animateLatest: animateLatest,
                          onLatestEntryAnimationEnd: () {
                            animationEndCount++;
                          },
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final olderEntry = find.text(preview.first.text);
    final initialTop = tester.getTopLeft(olderEntry).dy;

    updateTimeline(() {
      items = preview.take(3).toList();
      animateLatest = true;
    });
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));

    expect(tester.getTopLeft(olderEntry).dy, lessThan(initialTop));
    expect(animationEndCount, 0);

    await tester.pumpAndSettle();
    expect(animationEndCount, 1);
    expect(find.text(preview[2].text), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
