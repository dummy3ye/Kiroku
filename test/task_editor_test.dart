import 'package:flutter_test/flutter_test.dart';
import 'package:kiroku/ui/screens/taskeditorscreen.dart';
import 'package:kiroku/ui/theme.dart';
import 'package:material_ui/material_ui.dart';

Widget _app(KirokuTheme theme) {
  return MaterialApp(
    home: ThemeScope(
      controller: ThemeController(),
      theme: theme,
      child: const TaskEditorScreen(),
    ),
  );
}

void main() {
  testWidgets('task editor stays themed and only its action follows keyboard', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetViewInsets);

    for (final themeKey in <String>[
      'sage',
      'blush',
      'latte',
      'linen',
      'midnight',
    ]) {
      await tester.pumpWidget(_app(themes[themeKey]!));
      await tester.pumpAndSettle();

      expect(find.text('New task'), findsOneWidget);
      expect(find.text('Set time'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(find.text('Notification'), findsOneWidget);
    await tester.tap(find.text('Add reminder time'));
    await tester.pumpAndSettle();
    expect(find.text('9:00 AM'), findsOneWidget);
    expect(find.text('9:01 AM'), findsOneWidget);
    expect(tester.takeException(), isNull);

    final titleTop = tester.getTopLeft(find.byType(TextField)).dy;
    final scheduleTop = tester.getTopLeft(find.text('Schedule')).dy;
    final actionBottom = tester.getBottomRight(find.text('Add task')).dy;

    tester.view.viewInsets = const FakeViewPadding(bottom: 280);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(tester.getTopLeft(find.byType(TextField)).dy, titleTop);
    expect(tester.getTopLeft(find.text('Schedule')).dy, scheduleTop);
    expect(
      tester.getBottomRight(find.text('Add task')).dy,
      lessThan(actionBottom),
    );
    expect(tester.takeException(), isNull);
  });
}
