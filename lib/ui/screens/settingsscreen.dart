import 'dart:io';
import 'dart:convert';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../data/db.dart';
import '../../model/checkin.dart';
import '../breakpoints.dart';
import '../components/icons.dart';
import '../components/pressable.dart';
import '../components/screen.dart';
import '../format.dart';
import '../theme.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final ScrollController _scroll = ScrollController();
  List<CheckIn>? _all;

  @override
  void initState() {
    super.initState();
    Db.I.tick.addListener(_reload);
    _reload();
  }

  @override
  void dispose() {
    Db.I.tick.removeListener(_reload);
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    final all = await Db.I.getAll();
    if (!mounted) return;
    setState(() => _all = all);
  }

  Future<void> _exportMarkdown(List<CheckIn> items) async {
    final byDay = <String, List<CheckIn>>{};
    for (final checkIn in items) {
      byDay.putIfAbsent(checkIn.day, () => <CheckIn>[]).add(checkIn);
    }

    final buffer = StringBuffer();
    buffer.writeln('# Kiroku Export');
    buffer.writeln();
    buffer.writeln(
      'Exported from Kiroku. ${items.length} '
      'check-in${items.length == 1 ? '' : 's'} across ${byDay.length} '
      'day${byDay.length == 1 ? '' : 's'}.',
    );

    final days = byDay.keys.toList()..sort((a, b) => b.compareTo(a));
    for (final day in days) {
      final dayItems = byDay[day]!
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
      buffer.writeln();
      buffer.writeln('## ${fmtLongDate(day)}');
      buffer.writeln();
      for (final checkIn in dayItems) {
        final mood = checkIn.mood == null ? '' : ' [${checkIn.mood!.label}]';
        buffer.writeln(
          '- **${fmtTime(checkIn.createdAt)}**$mood '
          '${checkIn.text.replaceAll('\n', ' ').trim()}',
        );
      }
    }

    await _share('${buffer.toString().trimRight()}\n', 'kiroku-export.md');
  }

  Future<void> _exportJson(List<CheckIn> items) async {
    final array = <Map<String, Object?>>[];
    for (final checkIn in items) {
      final entry = <String, Object?>{'id': checkIn.id, 'text': checkIn.text};
      // JSONObject.put(key, null) in the Kotlin app dropped the mood key.
      if (checkIn.mood != null) entry['mood'] = checkIn.mood!.key;
      entry['created_at'] = checkIn.createdAt;
      entry['day'] = checkIn.day;
      array.add(entry);
    }
    final text = const JsonEncoder.withIndent('  ').convert(array);
    await _share(text, 'kiroku-export.json');
  }

  Future<void> _share(String text, String subject) async {
    if (defaultTargetPlatform == TargetPlatform.windows ||
        defaultTargetPlatform == TargetPlatform.linux ||
        defaultTargetPlatform == TargetPlatform.macOS) {
      final extension = subject.split('.').last;
      final location = await getSaveLocation(
        suggestedName: subject,
        acceptedTypeGroups: <XTypeGroup>[
          XTypeGroup(
            label: extension.toUpperCase(),
            extensions: <String>[extension],
          ),
        ],
      );
      if (location == null) return;
      await File(location.path).writeAsString(text);
      return;
    }

    await Share.share(text, subject: subject);
  }

  @override
  Widget build(BuildContext context) {
    final scope = ThemeScope.of(context);
    final theme = scope.theme;
    final controller = scope.notifier!;
    final all = _all ?? const <CheckIn>[];
    final totalCheckins = all.length;
    final totalDays = all.map((checkIn) => checkIn.day).toSet().length;
    final ratedCount = all.where((checkIn) => checkIn.mood != null).length;

    Widget section(String title, Widget card) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _SectionLabel(title, theme: theme),
        card,
      ],
    );

    final appearanceSection = section(
      'Appearance',
      _SettingsCard(
        theme: theme,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text('Mode', style: TextStyle(color: theme.text, fontSize: 16)),
              const SizedBox(height: 4),
              Text(
                'Follow your device, or choose light or dark.',
                style: TextStyle(color: theme.sub, fontSize: 13),
              ),
              const SizedBox(height: 14),
              _ModeSelector(theme: theme, controller: controller),
              const SizedBox(height: 20),
              Container(height: 1, color: theme.line),
              const SizedBox(height: 18),
              if (controller.mode != AppearanceMode.dark) ...<Widget>[
                Text(
                  'Light theme',
                  style: TextStyle(color: theme.text, fontSize: 15),
                ),
                const SizedBox(height: 4),
                Text(
                  'For bright, easy mornings.',
                  style: TextStyle(color: theme.sub, fontSize: 13),
                ),
                const SizedBox(height: 12),
                _ThemeChoices(
                  theme: theme,
                  options: themes.values
                      .where((option) => !option.dark)
                      .toList(),
                  selectedKey: controller.lightKey,
                  onSelect: (key) => controller.setLightTheme(key),
                ),
              ],
              if (controller.mode == AppearanceMode.system)
                const SizedBox(height: 20),
              if (controller.mode != AppearanceMode.light) ...<Widget>[
                Text(
                  'Dark theme',
                  style: TextStyle(color: theme.text, fontSize: 15),
                ),
                const SizedBox(height: 4),
                Text(
                  'For quiet, low-light hours.',
                  style: TextStyle(color: theme.sub, fontSize: 13),
                ),
                const SizedBox(height: 12),
                _ThemeChoices(
                  theme: theme,
                  options: themes.values
                      .where((option) => option.dark)
                      .toList(),
                  selectedKey: controller.darkKey,
                  onSelect: (key) => controller.setDarkTheme(key),
                ),
              ],
              const SizedBox(height: 20),
              Container(height: 1, color: theme.line),
              const SizedBox(height: 18),
              Text('Font', style: TextStyle(color: theme.text, fontSize: 15)),
              const SizedBox(height: 4),
              Text(
                'Choose how titles and notes read.',
                style: TextStyle(color: theme.sub, fontSize: 13),
              ),
              const SizedBox(height: 12),
              _FontSelector(theme: theme, controller: controller),
              const SizedBox(height: 20),
              Container(height: 1, color: theme.line),
              const SizedBox(height: 16),
              _ToggleRow(
                title: 'Top fade',
                subtitle: 'Soft gradient over the Today timeline.',
                value: controller.topBlur,
                theme: theme,
                onChanged: controller.setTopBlur,
              ),
              const SizedBox(height: 16),
              _ToggleRow(
                title: 'Center latest',
                subtitle: 'Keep the newest check-in near the middle on Today.',
                value: controller.centerLast,
                theme: theme,
                onChanged: controller.setCenterLast,
              ),
              const SizedBox(height: 16),
              _ToggleRow(
                title: 'Infinitum',
                subtitle: 'Include every past check-in in the Today timeline.',
                value: controller.infinitum,
                theme: theme,
                onChanged: controller.setInfinitum,
              ),
              if (controller.infinitum) ...<Widget>[
                const SizedBox(height: 16),
                _ToggleRow(
                  title: 'Newest days first',
                  subtitle:
                      'Show today and recent check-ins first in Infinitum.',
                  value: controller.infinitumNewestFirst,
                  theme: theme,
                  onChanged: controller.setInfinitumNewestFirst,
                ),
              ],
            ],
          ),
        ),
      ),
    );

    final dataSection = section(
      'Your data',
      _SettingsCard(
        theme: theme,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: <Widget>[
              Expanded(
                child: _StatBlock(
                  label: 'Check-ins',
                  value: totalCheckins.toString(),
                  theme: theme,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatBlock(
                  label: 'Days',
                  value: totalDays.toString(),
                  theme: theme,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatBlock(
                  label: 'With mood',
                  value: ratedCount.toString(),
                  theme: theme,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    final exportSection = section(
      'Export',
      _SettingsCard(
        theme: theme,
        child: Column(
          children: <Widget>[
            _SettingsActionRow(
              title: 'Export as Markdown',
              subtitle: 'Easy to read and share.',
              theme: theme,
              onTap: () => _exportMarkdown(all),
            ),
            _RowDivider(theme: theme),
            _SettingsActionRow(
              title: 'Export as JSON',
              subtitle: 'Full data backup.',
              theme: theme,
              onTap: () => _exportJson(all),
            ),
          ],
        ),
      ),
    );

    final aboutSection = section(
      'About',
      _SettingsCard(
        theme: theme,
        child: Column(
          children: <Widget>[
            _SettingsInfoRow(title: 'App', value: 'Kiroku', theme: theme),
            _RowDivider(theme: theme),
            _SettingsInfoRow(title: 'Version', value: '0.2.0', theme: theme),
            _RowDivider(theme: theme),
            _SettingsInfoRow(
              title: 'Storage',
              value: 'On this device',
              theme: theme,
            ),
            _RowDivider(theme: theme),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Private by design',
                    style: TextStyle(color: theme.text, fontSize: 15),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Your check-ins stay on this device. '
                    'No accounts, no network, no tracking.',
                    style: TextStyle(
                      color: theme.sub,
                      fontSize: 13,
                      height: 19 / 13,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    return Screen(
      child: Scrollbar(
        controller: _scroll,
        thumbVisibility: false,
        child: SingleChildScrollView(
          controller: _scroll,
          padding: const EdgeInsets.only(top: 28, bottom: 40),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 1000;
              final sections = <Widget>[
                appearanceSection,
                dataSection,
                exportSection,
                aboutSection,
              ];

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(
                    'Settings',
                    style: TextStyle(
                      color: theme.text,
                      fontFamily: controller.titleFont,
                      fontSize: 30,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Make Kiroku feel like yours.',
                    style: TextStyle(color: theme.sub, fontSize: 14),
                  ),
                  if (wide)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: <Widget>[appearanceSection],
                            ),
                          ),
                          const SizedBox(width: 24),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: <Widget>[
                                dataSection,
                                exportSection,
                                aboutSection,
                              ],
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    ...sections,
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text, {required this.theme});

  final String text;
  final KirokuTheme theme;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 26, bottom: 10),
      child: Text(text, style: TextStyle(color: theme.sub, fontSize: 13)),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({required this.theme, required this.child});

  final KirokuTheme theme;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: BorderRadius.circular(18),
      ),
      child: child,
    );
  }
}

class _RowDivider extends StatelessWidget {
  const _RowDivider({required this.theme});

  final KirokuTheme theme;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(height: 1, color: theme.line),
    );
  }
}

class _SettingsActionRow extends StatelessWidget {
  const _SettingsActionRow({
    required this.title,
    required this.subtitle,
    required this.theme,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final KirokuTheme theme;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      pressedScale: 0.985,
      pressedAlpha: 0.7,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    title,
                    style: TextStyle(color: theme.text, fontSize: 15),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: theme.sub,
                      fontSize: 13,
                      height: 18 / 13,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            ChevronRight(color: theme.sub),
          ],
        ),
      ),
    );
  }
}

class _StatBlock extends StatelessWidget {
  const _StatBlock({
    required this.label,
    required this.value,
    required this.theme,
  });

  final String label;
  final String value;
  final KirokuTheme theme;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
      decoration: BoxDecoration(
        color: theme.bg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: <Widget>[
          Text(
            value,
            style: TextStyle(
              color: theme.text,
              fontFamily: ThemeScope.of(context).notifier?.titleFont ?? serif,
              fontSize: 24,
            ),
          ),
          const SizedBox(height: 4),
          Text(label, style: TextStyle(color: theme.sub, fontSize: 12)),
        ],
      ),
    );
  }
}

class _FontSelector extends StatelessWidget {
  const _FontSelector({required this.theme, required this.controller});

  final KirokuTheme theme;
  final ThemeController controller;

  @override
  Widget build(BuildContext context) {
    final choices = FontChoice.values;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: theme.bg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: <Widget>[
          for (var i = 0; i < choices.length; i++) ...<Widget>[
            if (i > 0) const SizedBox(width: 6),
            Expanded(
              child: _FontButton(
                choice: choices[i],
                theme: theme,
                controller: controller,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _FontButton extends StatelessWidget {
  const _FontButton({
    required this.choice,
    required this.theme,
    required this.controller,
  });

  final FontChoice choice;
  final KirokuTheme theme;
  final ThemeController controller;

  @override
  Widget build(BuildContext context) {
    final selected = controller.fontChoice == choice;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => controller.setFontChoice(choice),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        padding: const EdgeInsets.symmetric(vertical: 10),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? theme.surface : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: selected ? theme.line : Colors.transparent),
        ),
        child: TweenAnimationBuilder<Color?>(
          tween: ColorTween(end: selected ? theme.text : theme.sub),
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          builder: (context, color, child) => Text(
            choice.label,
            style: TextStyle(
              color: color ?? (selected ? theme.text : theme.sub),
              fontFamily: choice.titleFamily,
              fontSize: 14,
            ),
          ),
        ),
      ),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  const _ToggleRow({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.theme,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final bool value;
  final KirokuTheme theme;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onChanged(!value),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(title, style: TextStyle(color: theme.text, fontSize: 15)),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(color: theme.sub, fontSize: 13),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
            width: 46,
            height: 28,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: value ? theme.accent : theme.bg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: value ? theme.accent : theme.line),
            ),
            child: AnimatedAlign(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              alignment: value ? Alignment.centerRight : Alignment.centerLeft,
              child: Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: value ? Colors.white : theme.sub,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ModeSelector extends StatelessWidget {
  const _ModeSelector({required this.theme, required this.controller});

  final KirokuTheme theme;
  final ThemeController controller;

  @override
  Widget build(BuildContext context) {
    final modes = AppearanceMode.values;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: theme.bg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: <Widget>[
          for (var i = 0; i < modes.length; i++) ...<Widget>[
            if (i > 0) const SizedBox(width: 6),
            Expanded(
              child: _ModeButton(
                mode: modes[i],
                theme: theme,
                controller: controller,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ModeButton extends StatelessWidget {
  const _ModeButton({
    required this.mode,
    required this.theme,
    required this.controller,
  });

  final AppearanceMode mode;
  final KirokuTheme theme;
  final ThemeController controller;

  @override
  Widget build(BuildContext context) {
    final selected = controller.mode == mode;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => controller.setMode(mode),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        padding: const EdgeInsets.symmetric(vertical: 10),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? theme.surface : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: selected ? theme.line : Colors.transparent),
        ),
        child: TweenAnimationBuilder<Color?>(
          tween: ColorTween(end: selected ? theme.text : theme.sub),
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          builder: (context, color, child) => Text(
            mode.label,
            style: TextStyle(
              color: color ?? (selected ? theme.text : theme.sub),
              fontSize: 14,
            ),
          ),
        ),
      ),
    );
  }
}

class _ThemeChoices extends StatelessWidget {
  const _ThemeChoices({
    required this.options,
    required this.selectedKey,
    required this.onSelect,
    required this.theme,
  });

  final List<KirokuTheme> options;
  final String selectedKey;
  final ValueChanged<String> onSelect;
  final KirokuTheme theme;

  @override
  Widget build(BuildContext context) {
    final columns = context.windowClass == WindowClass.compact ? 2 : 3;
    final rows = <List<KirokuTheme>>[];
    for (var i = 0; i < options.length; i += columns) {
      final end = i + columns < options.length ? i + columns : options.length;
      rows.add(options.sublist(i, end));
    }

    return Column(
      children: <Widget>[
        for (var r = 0; r < rows.length; r++) ...<Widget>[
          if (r > 0) const SizedBox(height: 8),
          Row(
            children: <Widget>[
              for (var i = 0; i < columns; i++) ...<Widget>[
                if (i > 0) const SizedBox(width: 8),
                Expanded(
                  child: i < rows[r].length
                      ? _ThemePill(
                          option: rows[r][i],
                          selected: rows[r][i].key == selectedKey,
                          theme: theme,
                          onTap: () => onSelect(rows[r][i].key),
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }
}

class _ThemePill extends StatelessWidget {
  const _ThemePill({
    required this.option,
    required this.selected,
    required this.theme,
    required this.onTap,
  });

  final KirokuTheme option;
  final bool selected;
  final KirokuTheme theme;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      pressedScale: 0.97,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: option.bg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? option.accent : option.line,
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          children: <Widget>[
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: option.accent,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                option.name,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: option.text,
                  fontSize: 14,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingsInfoRow extends StatelessWidget {
  const _SettingsInfoRow({
    required this.title,
    required this.value,
    required this.theme,
  });

  final String title;
  final String value;
  final KirokuTheme theme;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              title,
              style: TextStyle(color: theme.text, fontSize: 15),
            ),
          ),
          const SizedBox(width: 12),
          Text(value, style: TextStyle(color: theme.sub, fontSize: 14)),
        ],
      ),
    );
  }
}
