import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'data/db.dart';
import 'platform/window_state.dart';
import 'tasks/notifications.dart';
import 'ui/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Db.I.init();
  await DesktopWindowState.initialize();
  await TaskNotifications.initialize();
  final tasks = await Db.I.getTasksWithCount(Db.I.dayKey());
  await TaskNotifications.syncAll(tasks);

  final controller = ThemeController(
    modeKey: await Db.I.getSetting('theme_mode'),
    lightKey: await Db.I.getSetting('theme_light'),
    darkKey: await Db.I.getSetting('theme_dark'),
    fontKey: await Db.I.getSetting('font_choice'),
    topBlurKey: await Db.I.getSetting('top_blur'),
    centerLastKey: await Db.I.getSetting('center_last'),
    infinitumKey: await Db.I.getSetting('infinitum'),
    infinitumNewestFirstKey: await Db.I.getSetting('infinitum_newest_first'),
  );

  runApp(
    KirokuApp(
      controller: controller,
      initialBrightness:
          WidgetsBinding.instance.platformDispatcher.platformBrightness,
    ),
  );
}
