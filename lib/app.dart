import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'ui/components/icons.dart';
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
      _brightness = WidgetsBinding.instance.platformDispatcher.platformBrightness;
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
        final brightness =
            theme.dark ? Brightness.dark : Brightness.light;
        final overlay = (theme.dark
                ? SystemUiOverlayStyle.light
                : SystemUiOverlayStyle.dark)
            .copyWith(
          statusBarColor: Colors.transparent,
          systemNavigationBarColor: theme.bg,
          systemNavigationBarIconBrightness:
              theme.dark ? Brightness.light : Brightness.dark,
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
              home: const RootShell(),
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
    await Navigator.of(context).push<void>(
      _slideUpRoute((context) => CheckInScreen(editId: editId)),
    );
  }

  Future<void> _openTaskEditor({int? editId}) async {
    await Navigator.of(context).push<void>(
      _slideUpRoute((context) => TaskEditorScreen(editId: editId)),
    );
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

  @override
  Widget build(BuildContext context) {
    final theme = ThemeScope.of(context).theme;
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
      ),
      TasksScreen(
        onNewTask: () => _openTaskEditor(),
        onEditTask: (id) => _openTaskEditor(editId: id),
      ),
      JournalScreen(onOpenDay: _openDay),
      const SettingsScreen(),
    ];

    return Scaffold(
      backgroundColor: theme.bg,
      body: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          for (var i = 0; i < screens.length; i++)
            IgnorePointer(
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
        ],
      ),
      bottomNavigationBar: ColoredBox(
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
                          onTap: () => setState(() => _index = i),
                        ),
                      ),
                  ],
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

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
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
    );
  }
}
