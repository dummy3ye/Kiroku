import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kiroku/tasks/notifications.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('cancelTask sends the taskId expected by the native bridge', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);

    const channel = MethodChannel('com.kiroku.app/notifications');
    MethodCall? receivedCall;
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      receivedCall = call;
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    await TaskNotifications.cancelTask(42);

    expect(receivedCall?.method, 'cancel');
    expect(receivedCall?.arguments, <String, Object?>{'taskId': 42});
  });

  test('reminder support reports desktop delivery limitations', () {
    addTearDown(() => debugDefaultTargetPlatformOverride = null);

    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    expect(TaskNotifications.supportsReminders, isTrue);
    expect(
      TaskNotifications.reminderCapabilityNote,
      'Windows reminders are delivered while Kiroku is open.',
    );

    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    expect(
      TaskNotifications.reminderCapabilityNote,
      contains('availability varies'),
    );

    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    expect(TaskNotifications.reminderCapabilityNote, isNull);

    debugDefaultTargetPlatformOverride = TargetPlatform.fuchsia;
    expect(TaskNotifications.supportsReminders, isFalse);
  });
}
