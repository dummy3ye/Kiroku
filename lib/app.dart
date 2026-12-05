import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'ui/components/icons.dart';
import 'ui/components/pressable.dart';
import 'ui/breakpoints.dart';
import 'ui/keyboard_shortcuts.dart';
import 'ui/screens/checkinscreen.dart';
import 'ui/screens/dayscreen.dart';
import 'ui/screens/journalscreen.dart';
import 'ui/screens/settingsscreen.dart';
import 'ui/screens/taskeditorscreen.dart';
import 'ui/screens/tasksscreen.dart';
import 'ui/screens/todayscreen.dart';
import 'ui/theme.dart';

class KirokuApp extends StatefulWidget {
  const KirokuApp({
    super.key,
    required this.controller,
    required this.initialBrightness,
  });

  final ThemeController controller;
  final Brightness initialBrightness;

  @override
  State<KirokuApp> createState() => _KirokuAppState();
}

class _KirokuAppState extends State<KirokuApp> with WidgetsBindingObserver {
  final GlobalKey<_RootShellState> _rootShellKey = GlobalKey<_RootShellState>();
  late Brightness _brightness = widget.initialBrightness;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangePlatformBrightness() {
    setState(() {
      _brightness =
          WidgetsBinding.instance.platformDispatcher.platformBrightness;
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, child) {
        final theme = widget.controller.resolveFor(
          _brightness == Brightness.dark,
        );
        final brightness = theme.dark ? Brightness.dark : Brightness.light;
        final overlay =
            (theme.dark
                    ? SystemUiOverlayStyle.light
                    : SystemUiOverlayStyle.dark)
                .copyWith(
                  statusBarColor: Colors.transparent,
                  systemNavigationBarColor: theme.bg,
                  systemNavigationBarIconBrightness: theme.dark
                      ? Brightness.light
                      : Brightness.dark,
                );

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: overlay,
          child: ThemeScope(
            controller: widget.controller,
            theme: theme,
            child: MaterialApp(
              title: 'Kiroku',
              debugShowCheckedModeBanner: false,
              theme: ThemeData(
                useMaterial3: true,
                brightness: brightness,
                fontFamily: widget.controller.bodyFont,
                scaffoldBackgroundColor: theme.bg,
                colorScheme: ColorScheme.fromSeed(
                  seedColor: theme.accent,
                  brightness: brightness,
                ),
                splashFactory: NoSplash.splashFactory,
                highlightColor: Colors.transparent,
                splashColor: Colors.transparent,
              ),
              home: defaultTargetPlatform == TargetPlatform.macOS
                  ? PlatformMenuBar(
                      menus: <PlatformMenuItem>[
                        PlatformMenu(
                          label: 'Kiroku',
                          menus: <PlatformMenuItem>[
                            PlatformMenuItem(
                              label: 'About Kiroku',
                              onSelected: () =>
                                  _rootShellKey.currentState?._showAbout(),
                            ),
                          ],
                        ),
                        PlatformMenu(
                          label: 'File',
                          menus: <PlatformMenuItem>[
                            PlatformMenuItem(
                              label: 'New Check-in',
                              shortcut: primaryShortcut(
                                LogicalKeyboardKey.keyN,
                              ),
                              onSelected: () =>
                                  _rootShellKey.currentState?._openCheckIn(),
                            ),
                          ],
                        ),
                        PlatformMenu(
                          label: 'View',
                          menus: <PlatformMenuItem>[
                            for (var index = 0; index < 4; index++)
                              PlatformMenuItem(
                                label: <String>[
                                  'Today',
                                  'Tasks',
                                  'Journal',
                                  'Settings',
                                ][index],
                                shortcut: primaryShortcut(
                                  <LogicalKeyboardKey>[
                                    LogicalKeyboardKey.digit1,
                                    LogicalKeyboardKey.digit2,
                                    LogicalKeyboardKey.digit3,
                                    LogicalKeyboardKey.digit4,
                                  ][index],
                                ),
                                onSelected: () => _rootShellKey.currentState
                                    ?._selectTab(index),
                              ),
                          ],
                        ),
                      ],
                      child: RootShell(key: _rootShellKey),
                    )
                  : RootShell(key: _rootShellKey),
            ),
          ),
        );
      },
    );
  }
}

Route<void> _fadeScaleRoute(WidgetBuilder builder) {
  return PageRouteBuilder<void>(
    transitionDuration: const Duration(milliseconds: 260),
    reverseTransitionDuration: const Duration(milliseconds: 220),
    pageBuilder: (context, animation, secondaryAnimation) => builder(context),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.98, end: 1).animate(curved),
          child: child,
        ),
      );
    },
  );
}

Route<void> _slideUpRoute(WidgetBuilder builder) {
  return PageRouteBuilder<void>(
    transitionDuration: const Duration(milliseconds: 300),
    reverseTransitionDuration: const Duration(milliseconds: 240),
    pageBuilder: (context, animation, secondaryAnimation) => builder(context),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 1 / 3),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}

class _TabDef {
  const _TabDef(this.label, this.icon);

  final String label;
  final Widget Function(Color color, double size) icon;
}

class RootShell extends StatefulWidget {
  const RootShell({super.key});

  @override
  State<RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<RootShell> {
  int _index = 0;

  Future<void> _openCheckIn({int? editId}) async {
    if (context.windowClass != WindowClass.compact) {
      final theme = ThemeScope.of(context).theme;
      final size = MediaQuery.sizeOf(context);
      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          final dialogSize = MediaQuery.sizeOf(dialogContext);
          return Dialog(
            backgroundColor: theme.surface,
            surfaceTintColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            insetPadding: const EdgeInsets.symmetric(
              horizontal: 32,
              vertical: 24,
            ),
            child: SizedBox(
              width: math.min(520, size.width - 64),
              height: math.min(680, dialogSize.height - 48),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: CheckInScreen(editId: editId, inDialog: true),
              ),
            ),
          );
        },
      );
      return;
    }

    await Navigator.of(context)
        .push<void>(_slideUpRoute((context) => CheckInScreen(editId: editId)));
  }

  Future<void> _openTaskEditor({int? editId}) async {
    await Navigator.of(
      context,
    ).push<void>(_slideUpRoute((context) => TaskEditorScreen(editId: editId)));
  }

  Future<void> _openDay(String day) async {
    await Navigator.of(context).push<void>(
      _fadeScaleRoute(
        (routeContext) => DayScreen(
          day: day,
          onBack: () => Navigator.of(routeContext).pop(),
          onEdit: (id) => _openCheckIn(editId: id),
        ),
      ),
    );
  }

  void _selectTab(int index) {
    setState(() => _index = index);
  }

  void _showAbout() {
    showAboutDialog(
      context: context,
      applicationName: 'Kiroku',
      applicationVersion: '0.2.0',
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeScope.of(context).theme;
    final windowClass = context.windowClass;
    final width = MediaQuery.sizeOf(context).width;
    final compact = windowClass == WindowClass.compact;
    final tabs = <_TabDef>[
      _TabDef('Today', (color, size) => TodayIcon(color: color, size: size)),
      _TabDef('Tasks', (color, size) => TasksIcon(color: color, size: size)),
      _TabDef(
        'Journal',
        (color, size) => HistoryIcon(color: color, size: size),
      ),
      _TabDef(
        'Settings',
        (color, size) => SettingsIcon(color: color, size: size),
      ),
    ];

    final screens = <Widget>[
      TodayScreen(
        onCheckIn: () => _openCheckIn(),
        onEdit: (id) => _openCheckIn(editId: id),
        showCheckInAction: compact,
        showSummary:
            windowClass == WindowClass.expanded &&
            width >= wideSummaryBreakpoint,
      ),
      TasksScreen(
        onNewTask: () => _openTaskEditor(),
        onEditTask: (id) => _openTaskEditor(editId: id),
        showBottomAction: compact,
      ),
      JournalScreen(
        onOpenDay: _openDay,
        onEdit: (id) => _openCheckIn(editId: id),
      ),
      const SettingsScreen(),
    ];

    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        primaryShortcut(LogicalKeyboardKey.keyN): () {
          _openCheckIn();
        },
        primaryShortcut(LogicalKeyboardKey.digit1): () => _selectTab(0),
        primaryShortcut(LogicalKeyboardKey.digit2): () => _selectTab(1),
        primaryShortcut(LogicalKeyboardKey.digit3): () => _selectTab(2),
        primaryShortcut(LogicalKeyboardKey.digit4): () => _selectTab(3),
        primaryShortcut(LogicalKeyboardKey.comma): () => _selectTab(3),
      },
      child: Scaffold(
        backgroundColor: theme.bg,
        body: Row(
          children: <Widget>[
            if (windowClass == WindowClass.medium) ...<Widget>[
              _MediumNavigation(
                index: _index,
                tabs: tabs,
                theme: theme,
                onSelect: _selectTab,
                onCheckIn: () => _openCheckIn(),
              ),
              Container(width: 1, color: theme.line),
            ],
            if (windowClass == WindowClass.expanded) ...<Widget>[
              _ExpandedNavigation(
                index: _index,
                tabs: tabs,
                theme: theme,
                onSelect: _selectTab,
                onCheckIn: () => _openCheckIn(),
              ),
              Container(width: 1, color: theme.line),
            ],
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  for (var i = 0; i < screens.length; i++)
                    Center(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: _contentMaxWidth(i, windowClass, width),
                        ),
                        child: SizedBox(
                          width: double.infinity,
                          child: ExcludeFocus(
                            excluding: _index != i,
                            child: IgnorePointer(
                              ignoring: _index != i,
                              child: ExcludeSemantics(
                                excluding: _index != i,
                                child: AnimatedOpacity(
                                  opacity: _index == i ? 1 : 0,
                                  duration: const Duration(milliseconds: 220),
                                  curve: Curves.easeOut,
                                  child: AnimatedScale(
                                    scale: _index == i ? 1 : 0.98,
                                    duration: const Duration(milliseconds: 220),
                                    curve: Curves.easeOut,
                                    child: TickerMode(
                                      enabled: _index == i,
                                      child: screens[i],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        bottomNavigationBar: compact
            ? ColoredBox(
                color: theme.bg,
                child: SafeArea(
                  top: false,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Container(height: 1, color: theme.line),
                      SizedBox(
                        height: 60,
                        child: Row(
                          children: <Widget>[
                            for (var i = 0; i < tabs.length; i++)
                              Expanded(
                                child: _TabButton(
                                  tab: tabs[i],
                                  selected: _index == i,
                                  onTap: () => _selectTab(i),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              )
            : null,
      ),
    );
  }

  double _contentMaxWidth(int index, WindowClass windowClass, double width) {
    if (windowClass == WindowClass.compact) return width;
    if (windowClass == WindowClass.medium) return 640;

    return switch (index) {
      0 => width >= wideSummaryBreakpoint ? 1040 : 640,
      1 => 720,
      2 => 1040,
      _ => 1440,
    };
  }
}

class _MediumNavigation extends StatelessWidget {
  const _MediumNavigation({
    required this.index,
    required this.tabs,
    required this.theme,
    required this.onSelect,
    required this.onCheckIn,
  });

  final int index;
  final List<_TabDef> tabs;
  final KirokuTheme theme;
  final ValueChanged<int> onSelect;
  final VoidCallback onCheckIn;

  @override
  Widget build(BuildContext context) {
    return NavigationRail(
      backgroundColor: theme.surface,
      selectedIndex: index,
      onDestinationSelected: onSelect,
      labelType: NavigationRailLabelType.all,
      minWidth: 76,
      indicatorColor: theme.accent.withValues(alpha: 0.12),
      selectedIconTheme: IconThemeData(color: theme.accent),
      unselectedIconTheme: IconThemeData(color: theme.sub),
      selectedLabelTextStyle: TextStyle(color: theme.text, fontSize: 11),
      unselectedLabelTextStyle: TextStyle(color: theme.sub, fontSize: 11),
      leading: Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: _CheckInAction(theme: theme, compact: true, onTap: onCheckIn),
      ),
      destinations: <NavigationRailDestination>[
        for (final tab in tabs)
          NavigationRailDestination(
            icon: tab.icon(theme.sub, 22),
            selectedIcon: tab.icon(theme.accent, 22),
            label: Text(tab.label),
          ),
      ],
    );
  }
}

class _ExpandedNavigation extends StatelessWidget {
  const _ExpandedNavigation({
    required this.index,
    required this.tabs,
    required this.theme,
    required this.onSelect,
    required this.onCheckIn,
  });

  final int index;
  final List<_TabDef> tabs;
  final KirokuTheme theme;
  final ValueChanged<int> onSelect;
  final VoidCallback onCheckIn;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 232,
      child: ColoredBox(
        color: theme.surface,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 22, 14, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.only(left: 12, bottom: 24),
                  child: Text(
                    'Kiroku',
                    style: TextStyle(
                      color: theme.text,
                      fontFamily: serif,
                      fontSize: 27,
                    ),
                  ),
                ),
                _CheckInAction(theme: theme, onTap: onCheckIn),
                const SizedBox(height: 24),
                for (var i = 0; i < tabs.length - 1; i++)
                  _SidebarItem(
                    tab: tabs[i],
                    selected: index == i,
                    theme: theme,
                    onTap: () => onSelect(i),
                  ),
                const Spacer(),
                _SidebarItem(
                  tab: tabs.last,
                  selected: index == tabs.length - 1,
                  theme: theme,
                  onTap: () => onSelect(tabs.length - 1),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CheckInAction extends StatelessWidget {
  const _CheckInAction({
    required this.theme,
    required this.onTap,
    this.compact = false,
  });

  final KirokuTheme theme;
  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (compact) {
      return Column(
        children: <Widget>[
          Pressable(
            semanticLabel: 'Check in',
            pressedScale: 0.94,
            onTap: onTap,
            child: Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: theme.fab,
                shape: BoxShape.circle,
              ),
              child: PlusIcon(color: theme.fabText, size: 22),
            ),
          ),
          const SizedBox(height: 5),
          Text('Check in', style: TextStyle(color: theme.sub, fontSize: 10)),
        ],
      );
    }

    return Pressable(
      semanticLabel: 'Check in',
      pressedScale: 0.98,
      onTap: onTap,
      child: Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: theme.fab,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            PlusIcon(color: theme.fabText, size: 20),
            const SizedBox(width: 10),
            Text(
              'Check in',
              style: TextStyle(color: theme.fabText, fontSize: 16),
            ),
          ],
        ),
      ),
    );
  }
}

class _SidebarItem extends StatelessWidget {
  const _SidebarItem({
    required this.tab,
    required this.selected,
    required this.theme,
    required this.onTap,
  });

  final _TabDef tab;
  final bool selected;
  final KirokuTheme theme;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? theme.accent : theme.sub;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Pressable(
        semanticLabel: tab.label,
        pressedScale: 0.99,
        onTap: onTap,
        child: Container(
          height: 46,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: selected
                ? theme.accent.withValues(alpha: 0.12)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(13),
          ),
          child: Row(
            children: <Widget>[
              tab.icon(color, 21),
              const SizedBox(width: 13),
              Text(
                tab.label,
                style: TextStyle(
                  color: selected ? theme.text : theme.sub,
                  fontSize: 15,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.tab,
    required this.selected,
    required this.onTap,
  });

  final _TabDef tab;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = ThemeScope.of(context).theme;
    final target = selected ? theme.text : theme.sub;

    return Semantics(
      selected: selected,
      child: Pressable(
        semanticLabel: tab.label,
        pressedScale: 1,
        onTap: onTap,
        child: TweenAnimationBuilder<Color?>(
          tween: ColorTween(end: target),
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          builder: (context, color, child) {
            final current = color ?? target;
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  tab.icon(current, 22),
                  const SizedBox(height: 4),
                  Text(
                    tab.label,
                    style: TextStyle(fontSize: 11, color: current),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
