import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kiroku/app.dart';
import 'package:kiroku/data/db.dart';
import 'package:kiroku/ui/components/icons.dart';
import 'package:kiroku/ui/theme.dart';
import 'package:material_ui/material_ui.dart';

const MethodChannel _pathProviderChannel = MethodChannel(
  'plugins.flutter.io/path_provider',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final directory = await Directory.systemTemp.createTemp('kiroku-layout-');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_pathProviderChannel, (call) async {
          if (call.method == 'getApplicationSupportDirectory') {
            return directory.path;
          }
          return null;
        });
    await Db.I.init();
  });

  testWidgets('navigation adapts at compact, medium, and expanded widths', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(400, 800);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final controller = ThemeController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      ThemeScope(
        controller: controller,
        theme: themes['sage']!,
        child: const MaterialApp(home: RootShell()),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pumpAndSettle();

    expect(find.byType(NavigationRail), findsNothing);
    expect(find.text('Check in'), findsOneWidget);

    tester.view.physicalSize = const Size(700, 900);
    await tester.pumpAndSettle();
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.text('Check in'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byType(PlusIcon).first);
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(Dialog),
        matching: find.byType(ClipRRect),
      ),
      findsOneWidget,
    );
    expect(find.text('Ctrl+Enter to save'), findsOneWidget);
    await tester.tap(find.byType(TextField));
    await tester.enterText(find.byType(TextField), 'Next: drink more water');
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    expect(HardwareKeyboard.instance.isControlPressed, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsNothing);

    await tester.tap(find.byType(PlusIcon).first);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsNothing);

    tester.view.physicalSize = const Size(1200, 900);
    await tester.pumpAndSettle();
    expect(find.byType(NavigationRail), findsNothing);
    expect(find.text('Kiroku'), findsNWidgets(2));
    expect(find.text('Check in'), findsOneWidget);
    expect(tester.takeException(), isNull);

    final viewportBeforeResize = tester.getRect(
      find.byType(SingleChildScrollView).first,
    );
    final latestBeforeResize = tester.getRect(
      find.text('Next: drink more water').first,
    );
    final alignmentBeforeResize =
        (latestBeforeResize.center.dy - viewportBeforeResize.top) /
        viewportBeforeResize.height;

    tester.view.physicalSize = const Size(1920, 1080);
    await tester.pumpAndSettle();
    final viewportAfterResize = tester.getRect(
      find.byType(SingleChildScrollView).first,
    );
    final latestAfterResize = tester.getRect(
      find.text('Next: drink more water').first,
    );
    final alignmentAfterResize =
        (latestAfterResize.center.dy - viewportAfterResize.top) /
        viewportAfterResize.height;
    expect(alignmentAfterResize, closeTo(alignmentBeforeResize, 0.02));

    await tester.tap(find.text('Settings').first);
    await tester.pumpAndSettle();
    expect(
      tester.getCenter(find.text('Appearance')).dx,
      lessThan(tester.getCenter(find.text('Your data')).dx),
    );
    expect(tester.takeException(), isNull);
  });
}
