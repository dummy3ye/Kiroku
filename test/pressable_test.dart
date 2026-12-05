import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kiroku/ui/components/pressable.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('pressable actions respond to keyboard activation', (
    tester,
  ) async {
    var activations = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Pressable(
            semanticLabel: 'Save',
            onTap: () => activations++,
            child: const Text('Save'),
          ),
        ),
      ),
    );

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pump();

    expect(activations, 2);
  });
}
