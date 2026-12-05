import 'package:material_ui/material_ui.dart';

import '../../data/db.dart';
import '../../model/checkin.dart';
import '../../model/mood.dart';
import '../format.dart';
import '../theme.dart';
import 'pressable.dart';

class Timeline extends StatefulWidget {
  const Timeline({
    super.key,
    required this.items,
    this.onEdit,
    this.lastItemKey,
    this.animateLatest,
    this.onLatestEntryAnimationEnd,
  });

  final List<CheckIn> items;
  final ValueChanged<int>? onEdit;
  final GlobalKey? lastItemKey;
  final bool? animateLatest;
  final VoidCallback? onLatestEntryAnimationEnd;

  @override
  State<Timeline> createState() => _TimelineState();
}

class _TimelineState extends State<Timeline> {
  int? _activeId;
  late Set<int> _seenIds;
  final Set<int> _enteringIds = <int>{};

  @override
  void initState() {
    super.initState();
    _seenIds = widget.items.map((item) => item.id).toSet();
    if (widget.animateLatest == true && widget.items.isNotEmpty) {
      _enteringIds.add(widget.items.last.id);
    }
  }

  @override
  void didUpdateWidget(covariant Timeline oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextIds = widget.items.map((item) => item.id).toSet();
    if (widget.items.isNotEmpty) {
      final latestId = widget.items.last.id;
      final shouldAnimate =
          widget.animateLatest ?? !_seenIds.contains(latestId);
      if (shouldAnimate) {
        _enteringIds.add(latestId);
      } else {
        _enteringIds.remove(latestId);
      }
    }
    _seenIds = nextIds;
    _enteringIds.removeWhere((id) => !nextIds.contains(id));
  }

  void _onEntryAnimationEnd(int id) {
    if (!mounted) return;
    setState(() => _enteringIds.remove(id));
    if (widget.items.isNotEmpty && widget.items.last.id == id) {
      widget.onLatestEntryAnimationEnd?.call();
    }
  }

  Future<void> _openActions(BuildContext context, CheckIn item) async {
    setState(() => _activeId = item.id);
    try {
      await _showActions(context, item, widget.onEdit);
    } finally {
      if (mounted) setState(() => _activeId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        for (var i = 0; i < widget.items.length; i++)
          _TimelineRow(
            key: i == widget.items.length - 1 && widget.lastItemKey != null
                ? widget.lastItemKey
                : ValueKey<int>(widget.items[i].id),
            item: widget.items[i],
            last: i == widget.items.length - 1,
            active: _activeId == widget.items[i].id,
            animateIn: _enteringIds.contains(widget.items[i].id),
            timeLabel: fmtTime(widget.items[i].createdAt),
            onEntryAnimationEnd: _enteringIds.contains(widget.items[i].id)
                ? () => _onEntryAnimationEnd(widget.items[i].id)
                : null,
            onTap: () => _openActions(context, widget.items[i]),
          ),
      ],
    );
  }
}

class TimelineByDay extends StatelessWidget {
  const TimelineByDay({
    super.key,
    required this.items,
    required this.todayKey,
    this.newestFirst = true,
    this.now,
    this.onEdit,
    this.lastItemKey,
    this.animateLatest = false,
    this.onLatestEntryAnimationEnd,
  });

  final List<CheckIn> items;
  final String todayKey;
  final bool newestFirst;
  final DateTime? now;
  final ValueChanged<int>? onEdit;
  final GlobalKey? lastItemKey;
  final bool animateLatest;
  final VoidCallback? onLatestEntryAnimationEnd;

  @override
  Widget build(BuildContext context) {
    final grouped = <String, List<CheckIn>>{};
    for (final item in items) {
      grouped.putIfAbsent(item.day, () => <CheckIn>[]).add(item);
    }
    grouped.putIfAbsent(todayKey, () => <CheckIn>[]);
    final days = grouped.keys.toList()
      ..sort((a, b) => newestFirst ? b.compareTo(a) : a.compareTo(b));
    final latestDay = items.isEmpty ? null : items.last.day;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (final day in days) ...<Widget>[
          _TimelineDaySection(
            key: ValueKey<String>(day),
            day: day,
            now: now,
            items: grouped[day]!,
            onEdit: onEdit,
            lastItemKey: day == latestDay ? lastItemKey : null,
            animateLatest: day == latestDay && animateLatest,
            onLatestEntryAnimationEnd: day == latestDay
                ? onLatestEntryAnimationEnd
                : null,
          ),
          if (day != days.last) const SizedBox(height: 22),
        ],
      ],
    );
  }
}

class _TimelineDaySection extends StatelessWidget {
  const _TimelineDaySection({
    super.key,
    required this.day,
    required this.now,
    required this.items,
    required this.onEdit,
    required this.lastItemKey,
    required this.animateLatest,
    required this.onLatestEntryAnimationEnd,
  });

  final String day;
  final DateTime? now;
  final List<CheckIn> items;
  final ValueChanged<int>? onEdit;
  final GlobalKey? lastItemKey;
  final bool animateLatest;
  final VoidCallback? onLatestEntryAnimationEnd;

  @override
  Widget build(BuildContext context) {
    final scope = ThemeScope.of(context);
    final theme = scope.theme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          fmtTimelineDay(day, now: now),
          style: TextStyle(color: theme.sub, fontSize: 15),
        ),
        const SizedBox(height: 10),
        Container(height: 1, color: theme.line),
        const SizedBox(height: 10),
        if (items.isEmpty)
          Text(
            'What just happened?',
            style: TextStyle(
              color: theme.text,
              fontFamily: scope.notifier?.titleFont ?? serif,
              fontSize: 30,
              height: 38 / 30,
            ),
          )
        else
          Timeline(
            items: items,
            onEdit: onEdit,
            lastItemKey: lastItemKey,
            animateLatest: animateLatest,
            onLatestEntryAnimationEnd: onLatestEntryAnimationEnd,
          ),
      ],
    );
  }
}

Future<void> _showActions(
  BuildContext context,
  CheckIn item,
  ValueChanged<int>? onEdit,
) async {
  final theme = ThemeScope.of(context).theme;
  final action = await showModalBottomSheet<String>(
    context: context,
    backgroundColor: theme.surface,
    barrierColor: Colors.black54,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (sheetContext) => _ActionsSheet(item: item, theme: theme),
  );
  if (!context.mounted) return;
  if (action == 'edit') {
    onEdit?.call(item.id);
    return;
  }
  if (action != 'delete') return;

  final confirmed = await showModalBottomSheet<bool>(
    context: context,
    backgroundColor: theme.surface,
    barrierColor: Colors.black54,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (sheetContext) => _ConfirmSheet(theme: theme),
  );
  if (confirmed == true) {
    await Db.I.deleteCheckIn(item.id);
  }
}

class _DragHandle extends StatelessWidget {
  const _DragHandle({required this.theme});

  final KirokuTheme theme;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 36,
      height: 4,
      margin: const EdgeInsets.only(top: 12, bottom: 4),
      decoration: BoxDecoration(
        color: theme.line,
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }
}

class _ActionsSheet extends StatelessWidget {
  const _ActionsSheet({required this.item, required this.theme});

  final CheckIn item;
  final KirokuTheme theme;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          _DragHandle(theme: theme),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  fmtTime(item.createdAt),
                  style: TextStyle(color: theme.sub, fontSize: 13),
                ),
                const SizedBox(height: 6),
                Text(
                  item.text,
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: theme.text,
                    fontSize: 18,
                    height: 26 / 18,
                  ),
                ),
                const SizedBox(height: 20),
                _ActionRow(
                  label: 'Edit check-in',
                  color: theme.text,
                  theme: theme,
                  onTap: () => Navigator.of(context).pop('edit'),
                ),
                const SizedBox(height: 10),
                _ActionRow(
                  label: 'Delete',
                  color: Mood.angry.color,
                  theme: theme,
                  onTap: () => Navigator.of(context).pop('delete'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.label,
    required this.color,
    required this.theme,
    required this.onTap,
  });

  final String label;
  final Color color;
  final KirokuTheme theme;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      pressedScale: 0.985,
      pressedAlpha: 0.72,
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        decoration: BoxDecoration(
          color: theme.bg,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(label, style: TextStyle(color: color, fontSize: 15)),
      ),
    );
  }
}

class _ConfirmSheet extends StatelessWidget {
  const _ConfirmSheet({required this.theme});

  final KirokuTheme theme;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          _DragHandle(theme: theme),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Delete this check-in?',
                  style: TextStyle(color: theme.text, fontSize: 20),
                ),
                const SizedBox(height: 8),
                Text(
                  "This can't be undone.",
                  style: TextStyle(
                    color: theme.sub,
                    fontSize: 14,
                    height: 20 / 14,
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Pressable(
                        pressedScale: 0.97,
                        onTap: () => Navigator.of(context).pop(false),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: theme.bg,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            'Keep',
                            style: TextStyle(color: theme.text, fontSize: 15),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Pressable(
                        pressedScale: 0.97,
                        onTap: () => Navigator.of(context).pop(true),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: Mood.angry.color.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            'Delete',
                            style: TextStyle(
                              color: Mood.angry.color,
                              fontSize: 15,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TimelineRow extends StatefulWidget {
  const _TimelineRow({
    super.key,
    required this.item,
    required this.last,
    required this.active,
    required this.animateIn,
    required this.timeLabel,
    this.onEntryAnimationEnd,
    required this.onTap,
  });

  final CheckIn item;
  final bool last;
  final bool active;
  final bool animateIn;
  final String timeLabel;
  final VoidCallback? onEntryAnimationEnd;
  final VoidCallback onTap;

  @override
  State<_TimelineRow> createState() => _TimelineRowState();
}

class _TimelineRowState extends State<_TimelineRow> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = ThemeScope.of(context).theme;
    final color = moodColor(widget.item.mood, fallback: theme.sub);

    final row = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      onLongPress: widget.onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOut,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          color: _pressed || widget.active ? theme.surface : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
        ),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              SizedBox(
                width: 20,
                child: Column(
                  children: <Widget>[
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: widget.last ? Colors.transparent : color,
                          border: widget.last
                              ? Border.all(color: color, width: 2)
                              : null,
                        ),
                      ),
                    ),
                    if (!widget.last)
                      Expanded(child: Container(width: 1.5, color: theme.line)),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(left: 12, top: 2, bottom: 22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        widget.timeLabel,
                        style: TextStyle(color: theme.accent, fontSize: 13),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        widget.item.text,
                        style: TextStyle(
                          color: theme.text,
                          fontSize: 17,
                          height: 25 / 17,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (!widget.animateIn) return row;

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) {
        return ClipRect(
          child: Align(
            alignment: Alignment.topCenter,
            heightFactor: t,
            child: Opacity(opacity: t, child: child),
          ),
        );
      },
      onEnd: widget.onEntryAnimationEnd,
      child: row,
    );
  }
}
