import 'package:material_ui/material_ui.dart';

import '../data/db.dart';

/// The generic serif family used for titles. Android resolves "serif" to the
/// platform serif; other platforms fall back to their default serif face.
const String serif = 'serif';

enum FontChoice {
  editorial('editorial', 'Serif', 'serif', null),
  sans('sans', 'Sans', 'sans-serif', 'sans-serif'),
  mono('mono', 'Mono', 'monospace', 'monospace');

  const FontChoice(this.key, this.label, this.titleFamily, this.bodyFamily);

  final String key;
  final String label;
  final String? titleFamily;
  final String? bodyFamily;

  static FontChoice fromKey(String? key) {
    for (final choice in values) {
      if (choice.key == key) return choice;
    }
    return FontChoice.editorial;
  }
}

class KirokuTheme {
  const KirokuTheme(
    this.key,
    this.name,
    this.dark,
    this.bg,
    this.surface,
    this.text,
    this.sub,
    this.accent,
    this.line,
    this.fab,
    this.fabText,
  );

  final String key;
  final String name;
  final bool dark;
  final Color bg;
  final Color surface;
  final Color text;
  final Color sub;
  final Color accent;
  final Color line;
  final Color fab;
  final Color fabText;
}

const List<KirokuTheme> _themeList = <KirokuTheme>[
  KirokuTheme(
    'sage',
    'Sage',
    false,
    Color(0xFFE9EEE8),
    Color(0xFFF6F8F5),
    Color(0xFF1F2A22),
    Color(0xFF6B7A6E),
    Color(0xFF4F8A6A),
    Color(0xFFCDD8CF),
    Color(0xFF4F8A6A),
    Color(0xFFFFFFFF),
  ),
  KirokuTheme(
    'blush',
    'Blush',
    false,
    Color(0xFFF6F0F1),
    Color(0xFFFFFAFA),
    Color(0xFF2D2326),
    Color(0xFF7A6A6E),
    Color(0xFFD07A8C),
    Color(0xFFE7D9DC),
    Color(0xFFD07A8C),
    Color(0xFFFFFFFF),
  ),
  KirokuTheme(
    'latte',
    'Latte',
    false,
    Color(0xFFF5F1EA),
    Color(0xFFFCFAF6),
    Color(0xFF2B2621),
    Color(0xFF7A7368),
    Color(0xFFB07A52),
    Color(0xFFE3DACE),
    Color(0xFF2B2621),
    Color(0xFFF9F4EC),
  ),
  KirokuTheme(
    'linen',
    'Linen',
    false,
    Color(0xFFEFEEEA),
    Color(0xFFFAF9F7),
    Color(0xFF1A1A18),
    Color(0xFF6F6E6A),
    Color(0xFF3D6B8F),
    Color(0xFFDCDAD4),
    Color(0xFF1A1A18),
    Color(0xFFF7F6F3),
  ),
  KirokuTheme(
    'mist',
    'Mist',
    false,
    Color(0xFFEBF0F5),
    Color(0xFFF6F9FC),
    Color(0xFF1D2630),
    Color(0xFF687684),
    Color(0xFF4E7FA8),
    Color(0xFFD2DCE6),
    Color(0xFF4E7FA8),
    Color(0xFFFFFFFF),
  ),
  KirokuTheme(
    'honey',
    'Honey',
    false,
    Color(0xFFF6F1E4),
    Color(0xFFFCF9F2),
    Color(0xFF2B2518),
    Color(0xFF7C725D),
    Color(0xFFC88A36),
    Color(0xFFE5DCC7),
    Color(0xFF2B2518),
    Color(0xFFFAF6EC),
  ),
  KirokuTheme(
    'plum',
    'Plum',
    true,
    Color(0xFF1A1423),
    Color(0xFF241C30),
    Color(0xFFF3EEF8),
    Color(0xFF9A8FA8),
    Color(0xFFF08CB5),
    Color(0xFF3A3048),
    Color(0xFF3A2D5C),
    Color(0xFFF3EEF8),
  ),
  KirokuTheme(
    'dusk',
    'Dusk',
    true,
    Color(0xFF1B1C27),
    Color(0xFF252633),
    Color(0xFFF1F0F6),
    Color(0xFF9493A6),
    Color(0xFFF2A97E),
    Color(0xFF38394A),
    Color(0xFFF2A97E),
    Color(0xFF1B1C27),
  ),
  KirokuTheme(
    'forest',
    'Forest',
    true,
    Color(0xFF141A17),
    Color(0xFF1C2521),
    Color(0xFFEDF2EE),
    Color(0xFF8A9A90),
    Color(0xFF8FC7A0),
    Color(0xFF2C3A33),
    Color(0xFF2E5A42),
    Color(0xFFEDF7F1),
  ),
  KirokuTheme(
    'midnight',
    'Midnight',
    true,
    Color(0xFF0F1115),
    Color(0xFF171A20),
    Color(0xFFF2F4F8),
    Color(0xFF8A909A),
    Color(0xFF7AA2FF),
    Color(0xFF2A2F3A),
    Color(0xFF24304A),
    Color(0xFFE8F0FF),
  ),
  KirokuTheme(
    'espresso',
    'Espresso',
    true,
    Color(0xFF191412),
    Color(0xFF241D1A),
    Color(0xFFF4ECE6),
    Color(0xFF9E8E84),
    Color(0xFFD89C6A),
    Color(0xFF3A2F2A),
    Color(0xFFD89C6A),
    Color(0xFF191412),
  ),
  KirokuTheme(
    'abyss',
    'Abyss',
    true,
    Color(0xFF10191E),
    Color(0xFF18242B),
    Color(0xFFEBF3F7),
    Color(0xFF8399A6),
    Color(0xFF5EC2C6),
    Color(0xFF283942),
    Color(0xFF22434F),
    Color(0xFFEBF3F7),
  ),
];

final Map<String, KirokuTheme> themes = <String, KirokuTheme>{
  for (final theme in _themeList) theme.key: theme,
};

final KirokuTheme defaultTheme = themes['plum']!;

enum AppearanceMode {
  system('system', 'System'),
  light('light', 'Light'),
  dark('dark', 'Dark');

  const AppearanceMode(this.key, this.label);

  final String key;
  final String label;

  static AppearanceMode fromKey(String? key) {
    for (final mode in values) {
      if (mode.key == key) return mode;
    }
    return AppearanceMode.system;
  }
}

KirokuTheme resolveTheme(
  AppearanceMode mode,
  String lightKey,
  String darkKey,
  bool systemDark,
) {
  final light = themes[lightKey]?.dark == false
      ? themes[lightKey]!
      : themes['sage']!;
  final dark = themes[darkKey]?.dark == true
      ? themes[darkKey]!
      : themes['plum']!;
  switch (mode) {
    case AppearanceMode.light:
      return light;
    case AppearanceMode.dark:
      return dark;
    case AppearanceMode.system:
      return systemDark ? dark : light;
  }
}

class ThemeController extends ChangeNotifier {
  ThemeController({
    String? modeKey,
    String? lightKey,
    String? darkKey,
    String? fontKey,
    String? topBlurKey,
    String? centerLastKey,
    String? infinitumKey,
    String? infinitumNewestFirstKey,
  }) : mode = AppearanceMode.fromKey(modeKey),
       lightKey = _validLight(lightKey),
       darkKey = _validDark(darkKey),
       fontChoice = FontChoice.fromKey(fontKey),
       topBlur = topBlurKey != '0',
       centerLast = centerLastKey != '0',
       infinitum = infinitumKey == '1',
       infinitumNewestFirst = infinitumNewestFirstKey != '0';

  AppearanceMode mode;
  String lightKey;
  String darkKey;
  FontChoice fontChoice;
  bool topBlur;
  bool centerLast;
  bool infinitum;
  bool infinitumNewestFirst;

  String? get titleFont => fontChoice.titleFamily;
  String? get bodyFont => fontChoice.bodyFamily;

  KirokuTheme resolveFor(bool systemDark) =>
      resolveTheme(mode, lightKey, darkKey, systemDark);

  Future<void> setMode(AppearanceMode value) async {
    if (mode == value) return;
    mode = value;
    notifyListeners();
    await Db.I.setSetting('theme_mode', value.key);
  }

  Future<void> setLightTheme(String key) async {
    if (themes[key]?.dark != false || lightKey == key) return;
    lightKey = key;
    notifyListeners();
    await Db.I.setSetting('theme_light', key);
  }

  Future<void> setDarkTheme(String key) async {
    if (themes[key]?.dark != true || darkKey == key) return;
    darkKey = key;
    notifyListeners();
    await Db.I.setSetting('theme_dark', key);
  }

  Future<void> setFontChoice(FontChoice value) async {
    if (fontChoice == value) return;
    fontChoice = value;
    notifyListeners();
    await Db.I.setSetting('font_choice', value.key);
  }

  Future<void> setTopBlur(bool value) async {
    if (topBlur == value) return;
    topBlur = value;
    notifyListeners();
    await Db.I.setSetting('top_blur', value ? '1' : '0');
  }

  Future<void> setCenterLast(bool value) async {
    if (centerLast == value) return;
    centerLast = value;
    notifyListeners();
    await Db.I.setSetting('center_last', value ? '1' : '0');
  }

  Future<void> setInfinitum(bool value) async {
    if (infinitum == value) return;
    infinitum = value;
    notifyListeners();
    await Db.I.setSetting('infinitum', value ? '1' : '0');
  }

  Future<void> setInfinitumNewestFirst(bool value) async {
    if (infinitumNewestFirst == value) return;
    infinitumNewestFirst = value;
    notifyListeners();
    await Db.I.setSetting('infinitum_newest_first', value ? '1' : '0');
  }

  static String _validLight(String? key) =>
      (key != null && themes[key]?.dark == false) ? key : 'sage';

  static String _validDark(String? key) =>
      (key != null && themes[key]?.dark == true) ? key : 'plum';
}

class ThemeScope extends InheritedNotifier<ThemeController> {
  const ThemeScope({
    super.key,
    required ThemeController controller,
    required this.theme,
    required super.child,
  }) : super(notifier: controller);

  final KirokuTheme theme;

  static ThemeScope of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<ThemeScope>();
    assert(scope != null, 'ThemeScope is missing above this widget.');
    return scope!;
  }

  @override
  bool updateShouldNotify(covariant ThemeScope oldWidget) =>
      theme != oldWidget.theme || super.updateShouldNotify(oldWidget);
}
