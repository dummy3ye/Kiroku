import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../data/db.dart';
import '../../model/checkin.dart';
import '../components/icons.dart';
import '../components/pressable.dart';
import '../components/timeline.dart';
import '../theme.dart';

class TodayScreen extends StatefulWidget {
  const TodayScreen({super.key, required this.onCheckIn, required this.onEdit});

  final VoidCallback onCheckIn;
  final ValueChanged<int> onEdit;

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  final ScrollController _scroll = ScrollController();
  final GlobalKey _lastEntryKey = GlobalKey();
  List<CheckIn>? _items;
  bool? _loadedInfinitum;
  bool? _requestedInfinitum;
  bool _animateLatestEntry = false;
  int _reloadGeneration = 0;

  @override
  void initState() {
    super.initState();
    Db.I.tick.addListener(_reload);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final infinitum = ThemeScope.of(context).notifier?.infinitum ?? false;
    if (_requestedInfinitum == infinitum) return;
    _requestedInfinitum = infinitum;
    unawaited(_loadItems(infinitum));
  }

  @override
  void dispose() {
    Db.I.tick.removeListener(_reload);
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    final infinitum = ThemeScope.of(context).notifier?.infinitum ?? false;
    await _loadItems(infinitum);
  }

  Future<void> _loadItems(bool infinitum) async {
    final generation = ++_reloadGeneration;
    final prevItems = _items;
    final items = infinitum
        ? await Db.I.getAll()
        : await Db.I.getDay(Db.I.dayKey());
    if (!mounted || generation != _reloadGeneration) return;
    final previousMode = _loadedInfinitum;
    final modeChanged = previousMode != null && previousMode != infinitum;
    final latestWasAdded =
        prevItems != null &&
        !modeChanged &&
        items.isNotEmpty &&
        !prevItems.any((item) => item.id == items.last.id);
    setState(() {
      _items = items;
      _loadedInfinitum = infinitum;
      if (latestWasAdded) _animateLatestEntry = true;
    });

    final centerLast = ThemeScope.of(context).notifier?.centerLast ?? true;
    final lastEntryChanged =
        prevItems != null &&
        prevItems.isNotEmpty &&
        items.isNotEmpty &&
        prevItems.last.id != items.last.id;
    final shouldCenterLatest =
        centerLast &&
        items.isNotEmpty &&
        (prevItems == null ||
            modeChanged ||
            lastEntryChanged ||
            latestWasAdded);
    final isNewEntry = prevItems != null && items.length > prevItems.length;

    if ((shouldCenterLatest || isNewEntry) && !latestWasAdded) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_scroll.hasClients) return;
        if (shouldCenterLatest) {
          _centerLatestEntry(
            duration: prevItems == null
                ? Duration.zero
                : const Duration(milliseconds: 360),
          );
          return;
        }
        if (prevItems == null) {
          _scroll.jumpTo(_scroll.position.maxScrollExtent);
        } else {
          _scroll.animateTo(
            _scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 360),
            curve: Curves.easeOutCubic,
          );
        }
      });
    }
  }

  void _centerLatestEntry({required Duration duration}) {
    if (!mounted || !_scroll.hasClients) return;
    final lastEntryContext = _lastEntryKey.currentContext;
    if (lastEntryContext == null) return;
    Scrollable.ensureVisible(
      lastEntryContext,
      alignment: 0.5,
      duration: duration,
      curve: Curves.easeOutCubic,
    );
  }

  void _onLatestEntryAnimationEnd() {
    if (!mounted) return;
    setState(() => _animateLatestEntry = false);
    final centerLast = ThemeScope.of(context).notifier?.centerLast ?? true;
    if (centerLast) {
      _centerLatestEntry(duration: const Duration(milliseconds: 360));
    } else if (_scroll.hasClients) {
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 360),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final scope = ThemeScope.of(context);
    final theme = scope.theme;
    final showTopBlur = scope.notifier?.topBlur ?? true;
    final centerLast = scope.notifier?.centerLast ?? true;
    final infinitum = scope.notifier?.infinitum ?? false;
    final titleFont = scope.notifier?.titleFont ?? serif;
    final items = _items;
    final centered =
        items != null && (centerLast ? items.length <= 1 : items.isEmpty);
    final topInset = MediaQuery.paddingOf(context).top;

    return ColoredBox(
      color: theme.bg,
      child: Stack(
        children: <Widget>[
          SafeArea(
            top: true,
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final bottomPad =
                      (centerLast && items != null && items.isNotEmpty)
                      ? math.max(120.0, constraints.maxHeight * 0.5)
                      : 120.0;
                  return SingleChildScrollView(
                    controller: _scroll,
                    physics: const BouncingScrollPhysics(
                      parent: AlwaysScrollableScrollPhysics(),
                    ),
                    padding: EdgeInsets.only(top: 24, bottom: bottomPad),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: math.max(
                          0,
                          constraints.maxHeight -
                              24 -
                              (centerLast && items != null && items.isNotEmpty
                                  ? 0
                                  : bottomPad),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisAlignment:
                            centered ||
                                (centerLast &&
                                    items != null &&
                                    items.isNotEmpty)
                            ? MainAxisAlignment.spaceBetween
                            : MainAxisAlignment.start,
                        children: <Widget>[
                          if (infinitum && items != null)
                            TimelineByDay(
                              items: items,
                              todayKey: Db.I.dayKey(),
                              newestFirst:
                                  scope.notifier?.infinitumNewestFirst ?? true,
                              now: DateTime.now(),
                              onEdit: widget.onEdit,
                              lastItemKey: _lastEntryKey,
                              animateLatest: _animateLatestEntry,
                              onLatestEntryAnimationEnd:
                                  _onLatestEntryAnimationEnd,
                            )
                          else ...<Widget>[
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: <Widget>[
                                Text(
                                  'Today',
                                  style: TextStyle(
                                    color: theme.sub,
                                    fontSize: 15,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Container(height: 1, color: theme.line),
                              ],
                            ),
                            if (!centered) const SizedBox(height: 22),
                            if (items != null)
                              items.isNotEmpty
                                  ? Timeline(
                                      items: items,
                                      onEdit: widget.onEdit,
                                      lastItemKey: _lastEntryKey,
                                      animateLatest: _animateLatestEntry,
                                      onLatestEntryAnimationEnd:
                                          _onLatestEntryAnimationEnd,
                                    )
                                  : Text(
                                      'What just happened?',
                                      style: TextStyle(
                                        color: theme.text,
                                        fontFamily: titleFont,
                                        fontSize: 30,
                                        height: 38 / 30,
                                      ),
                                    ),
                          ],
                          if (centered) const SizedBox(height: 32),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          if (showTopBlur)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: topInset + 116,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: <Color>[
                        theme.bg,
                        theme.bg.withValues(alpha: 0.90),
                        theme.bg.withValues(alpha: 0.48),
                        theme.bg.withValues(alpha: 0),
                      ],
                      stops: const <double>[0.0, 0.42, 0.78, 1.0],
                    ),
                  ),
                ),
              ),
            ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 20,
            child: Center(
              child: Pressable(
                pressedScale: 0.95,
                onTap: widget.onCheckIn,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 14,
                    horizontal: 24,
                  ),
                  decoration: BoxDecoration(
                    color: theme.fab,
                    borderRadius: BorderRadius.circular(28),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      PlusIcon(color: theme.fabText, size: 20),
                      const SizedBox(width: 10),
                      Text(
                        'Check in',
                        style: TextStyle(color: theme.fabText, fontSize: 17),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
