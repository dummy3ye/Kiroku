import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../data/db.dart';
import '../../model/checkin.dart';
import '../../review/next_action.dart';
import '../../review/review.dart';
import '../components/icons.dart';
import '../components/pressable.dart';
import '../components/timeline.dart';
import '../theme.dart';

class TodayScreen extends StatefulWidget {
  const TodayScreen({
    super.key,
    required this.onCheckIn,
    required this.onEdit,
    this.showCheckInAction = true,
    this.showSummary = false,
  });

  final VoidCallback onCheckIn;
  final ValueChanged<int> onEdit;
  final bool showCheckInAction;
  final bool showSummary;

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> with WidgetsBindingObserver {
  final ScrollController _scroll = ScrollController();
  final GlobalKey _lastEntryKey = GlobalKey();
  final GlobalKey _viewportKey = GlobalKey();
  List<CheckIn>? _items;
  bool? _loadedInfinitum;
  bool? _requestedInfinitum;
  bool _animateLatestEntry = false;
  int _reloadGeneration = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Db.I.tick.addListener(_reload);
  }

  @override
  void didChangeMetrics() {
    final alignment = _latestEntryAlignment();
    if (alignment == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _restoreLatestEntryAlignment(alignment);
    });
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
    WidgetsBinding.instance.removeObserver(this);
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

  double? _latestEntryAlignment() {
    final entry = _lastEntryKey.currentContext?.findRenderObject();
    final viewport = _viewportKey.currentContext?.findRenderObject();
    if (entry is! RenderBox ||
        viewport is! RenderBox ||
        !entry.hasSize ||
        !viewport.hasSize ||
        viewport.size.height == 0) {
      return null;
    }

    final center = entry.localToGlobal(entry.size.center(Offset.zero));
    return viewport.globalToLocal(center).dy / viewport.size.height;
  }

  void _restoreLatestEntryAlignment(double alignment) {
    if (!mounted || !_scroll.hasClients) return;
    final entry = _lastEntryKey.currentContext?.findRenderObject();
    final viewport = _viewportKey.currentContext?.findRenderObject();
    if (entry is! RenderBox ||
        viewport is! RenderBox ||
        !entry.hasSize ||
        !viewport.hasSize ||
        viewport.size.height == 0) {
      return;
    }

    final center = entry.localToGlobal(entry.size.center(Offset.zero));
    final currentAlignment =
        viewport.globalToLocal(center).dy / viewport.size.height;
    final adjustment = (currentAlignment - alignment) * viewport.size.height;
    if (adjustment.abs() < 0.5) return;

    final position = _scroll.position;
    final target = (position.pixels + adjustment)
        .clamp(position.minScrollExtent, position.maxScrollExtent)
        .toDouble();
    if (target != position.pixels) _scroll.jumpTo(target);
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
    final todayKey = Db.I.dayKey();
    final todayItems = (items ?? const <CheckIn>[])
        .where((item) => item.day == todayKey)
        .toList();

    final timeline = Stack(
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
                return Scrollbar(
                  controller: _scroll,
                  thumbVisibility: false,
                  child: SingleChildScrollView(
                    key: _viewportKey,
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
                              todayKey: todayKey,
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
        if (widget.showCheckInAction)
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
    );

    return ColoredBox(
      color: theme.bg,
      child: widget.showSummary
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Expanded(child: timeline),
                const SizedBox(width: 24),
                SizedBox(
                  width: 320,
                  child: _TodaySummaryPanel(
                    items: items ?? const <CheckIn>[],
                    todayItems: todayItems,
                    theme: theme,
                  ),
                ),
              ],
            )
          : timeline,
    );
  }
}

class _TodaySummaryPanel extends StatelessWidget {
  const _TodaySummaryPanel({
    required this.items,
    required this.todayItems,
    required this.theme,
  });

  final List<CheckIn> items;
  final List<CheckIn> todayItems;
  final KirokuTheme theme;

  @override
  Widget build(BuildContext context) {
    final nextAction = extractLatestNextAction(items);
    final now = DateTime.now();
    final review = buildReview(todayItems, now.millisecondsSinceEpoch);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(0, 28, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            _SummaryCard(
              theme: theme,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Up next',
                    style: TextStyle(color: theme.sub, fontSize: 13),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    nextAction ?? 'No next step noted.',
                    style: TextStyle(
                      color: nextAction == null ? theme.sub : theme.text,
                      fontSize: 17,
                      height: 24 / 17,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            _SummaryCard(
              theme: theme,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Your day',
                    style: TextStyle(color: theme.sub, fontSize: 13),
                  ),
                  const SizedBox(height: 16),
                  if (review.pct.isEmpty)
                    Text(
                      'Add a mood to see today as a map.',
                      style: TextStyle(
                        color: theme.sub,
                        fontSize: 14,
                        height: 21 / 14,
                      ),
                    )
                  else ...<Widget>[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: SizedBox(
                        height: 10,
                        child: Row(
                          children: <Widget>[
                            for (final part in review.pct)
                              Expanded(
                                flex: part.pct < 1 ? 1 : part.pct,
                                child: ColoredBox(color: part.mood.color),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    for (final part in review.pct.take(4))
                      Padding(
                        padding: const EdgeInsets.only(top: 7),
                        child: Row(
                          children: <Widget>[
                            Expanded(
                              child: Text(
                                part.mood.label,
                                style: TextStyle(
                                  color: theme.text,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                            Text(
                              '${part.pct}%',
                              style: TextStyle(color: theme.sub, fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),
            _SummaryCard(
              theme: theme,
              child: Row(
                children: <Widget>[
                  Text(
                    '${todayItems.length}',
                    style: TextStyle(
                      color: theme.text,
                      fontFamily: serif,
                      fontSize: 28,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'check-in${todayItems.length == 1 ? '' : 's'} today',
                    style: TextStyle(color: theme.sub, fontSize: 14),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.theme, required this.child});

  final KirokuTheme theme;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: BorderRadius.circular(18),
      ),
      child: child,
    );
  }
}
