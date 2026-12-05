import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/db.dart';
import '../../model/checkin.dart';
import '../../model/mood.dart';
import '../breakpoints.dart';
import '../components/dayreview.dart';
import '../components/pressable.dart';
import '../components/screen.dart';
import '../components/timeline.dart';
import '../format.dart';
import '../theme.dart';

class _DayGroup {
  const _DayGroup(this.day, this.items);

  final String day;
  final List<CheckIn> items;
}

class JournalScreen extends StatefulWidget {
  const JournalScreen({
    super.key,
    required this.onOpenDay,
    required this.onEdit,
  });

  final ValueChanged<String> onOpenDay;
  final ValueChanged<int> onEdit;

  @override
  State<JournalScreen> createState() => _JournalScreenState();
}

class _JournalScreenState extends State<JournalScreen> {
  final ScrollController _historyScroll = ScrollController();
  final ScrollController _detailScroll = ScrollController();
  final FocusNode _historyFocus = FocusNode(debugLabel: 'Journal history');
  final FocusNode _detailFocus = FocusNode(debugLabel: 'Journal day detail');
  List<_DayGroup>? _days;
  late String _selectedDay = Db.I.dayKey();

  @override
  void initState() {
    super.initState();
    Db.I.tick.addListener(_reload);
    _reload();
  }

  @override
  void dispose() {
    Db.I.tick.removeListener(_reload);
    _historyScroll.dispose();
    _detailScroll.dispose();
    _historyFocus.dispose();
    _detailFocus.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    final all = await Db.I.getAll();
    final grouped = <String, List<CheckIn>>{};
    for (final checkIn in all) {
      grouped.putIfAbsent(checkIn.day, () => <CheckIn>[]).add(checkIn);
    }
    final days =
        grouped.entries
            .map((entry) => _DayGroup(entry.key, entry.value))
            .toList()
          ..sort((a, b) => b.day.compareTo(a.day));
    if (!mounted) return;
    setState(() => _days = days);
  }

  void _selectDay(String day) {
    if (_selectedDay == day) return;
    setState(() => _selectedDay = day);
    if (_detailScroll.hasClients) _detailScroll.jumpTo(0);
  }

  void _moveSelection(int offset) {
    final days = _days;
    if (days == null || days.isEmpty) return;
    var index = days.indexWhere((group) => group.day == _selectedDay);
    if (index < 0) {
      if (offset < 0) return;
      index = 0;
    } else {
      index += offset;
    }
    if (index < 0 || index >= days.length) return;
    _selectDay(days[index].day);
  }

  List<CheckIn> _selectedItems(List<_DayGroup>? days) {
    if (days == null) return const <CheckIn>[];
    for (final group in days) {
      if (group.day == _selectedDay) return group.items;
    }
    return const <CheckIn>[];
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeScope.of(context).theme;
    final titleFont = ThemeScope.of(context).notifier?.titleFont ?? serif;
    final days = _days;
    final now = DateTime.now();
    final today = Db.I.dayKey(now);
    final yesterday = Db.I.dayKey(DateTime(now.year, now.month, now.day - 1));

    if (context.windowClass == WindowClass.expanded) {
      return _expandedLayout(
        theme: theme,
        titleFont: titleFont,
        days: days,
        today: today,
        yesterday: yesterday,
      );
    }

    return Screen(
      child: Scrollbar(
        controller: _historyScroll,
        thumbVisibility: false,
        child: SingleChildScrollView(
          controller: _historyScroll,
          padding: const EdgeInsets.only(bottom: 40),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              DayReview(day: today),
              const SizedBox(height: 28),
              Container(height: 1, color: theme.line),
              const SizedBox(height: 26),
              Text(
                'History',
                style: TextStyle(
                  color: theme.text,
                  fontFamily: titleFont,
                  fontSize: 26,
                ),
              ),
              const SizedBox(height: 12),
              if (days == null)
                const SizedBox.shrink()
              else if (days.isEmpty)
                Text(
                  'No check-ins yet.',
                  style: TextStyle(color: theme.sub, fontSize: 16),
                )
              else
                ..._groups(
                  theme,
                  days,
                  today,
                  yesterday,
                  selectedDay: null,
                  onSelect: widget.onOpenDay,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _expandedLayout({
    required KirokuTheme theme,
    required String titleFont,
    required List<_DayGroup>? days,
    required String today,
    required String yesterday,
  }) {
    final selectedItems = _selectedItems(days);
    return ColoredBox(
      color: theme.bg,
      child: SafeArea(
        child: Row(
          children: <Widget>[
            SizedBox(
              width: 360,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 22, 16, 20),
                child: CallbackShortcuts(
                  bindings: <ShortcutActivator, VoidCallback>{
                    const SingleActivator(LogicalKeyboardKey.arrowUp): () =>
                        _moveSelection(-1),
                    const SingleActivator(LogicalKeyboardKey.arrowDown): () =>
                        _moveSelection(1),
                    const SingleActivator(LogicalKeyboardKey.enter): () =>
                        _detailFocus.requestFocus(),
                  },
                  child: Focus(
                    focusNode: _historyFocus,
                    child: Scrollbar(
                      controller: _historyScroll,
                      thumbVisibility: false,
                      child: ListView(
                        controller: _historyScroll,
                        padding: const EdgeInsets.only(right: 12, bottom: 20),
                        children: <Widget>[
                          Text(
                            'History',
                            style: TextStyle(
                              color: theme.text,
                              fontFamily: titleFont,
                              fontSize: 26,
                            ),
                          ),
                          const SizedBox(height: 12),
                          if (days == null)
                            const SizedBox.shrink()
                          else if (days.isEmpty)
                            Text(
                              'No check-ins yet.',
                              style: TextStyle(color: theme.sub, fontSize: 16),
                            )
                          else
                            ..._groups(
                              theme,
                              days,
                              today,
                              yesterday,
                              selectedDay: _selectedDay,
                              onSelect: _selectDay,
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Container(width: 1, color: theme.line),
            Expanded(
              child: Focus(
                focusNode: _detailFocus,
                child: Scrollbar(
                  controller: _detailScroll,
                  thumbVisibility: false,
                  child: SingleChildScrollView(
                    controller: _detailScroll,
                    padding: const EdgeInsets.fromLTRB(28, 22, 28, 40),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Text(
                          'Timeline',
                          style: TextStyle(
                            color: theme.text,
                            fontFamily: titleFont,
                            fontSize: 28,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          fmtLongDate(_selectedDay),
                          style: TextStyle(color: theme.sub, fontSize: 15),
                        ),
                        const SizedBox(height: 22),
                        Timeline(items: selectedItems, onEdit: widget.onEdit),
                        const SizedBox(height: 12),
                        DayReview(
                          day: _selectedDay,
                          items: selectedItems,
                          showTitle: false,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _groups(
    KirokuTheme theme,
    List<_DayGroup> days,
    String today,
    String yesterday, {
    required String? selectedDay,
    required ValueChanged<String> onSelect,
  }) {
    final children = <Widget>[];
    var lastMonth = '';
    for (final group in days) {
      final month = fmtMonth(group.day);
      if (month != lastMonth) {
        lastMonth = month;
        children.add(
          Padding(
            padding: const EdgeInsets.only(top: 14, bottom: 10),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                month,
                style: TextStyle(color: theme.sub, fontSize: 14),
              ),
            ),
          ),
        );
        children.add(Container(height: 1, color: theme.line));
      }
      children.add(
        _HistoryRow(
          group: group,
          label: fmtDayShort(group.day, today, yesterday),
          theme: theme,
          selected: selectedDay == group.day,
          onTap: () => onSelect(group.day),
        ),
      );
    }
    return children;
  }
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow({
    required this.group,
    required this.label,
    required this.theme,
    required this.selected,
    required this.onTap,
  });

  final _DayGroup group;
  final String label;
  final KirokuTheme theme;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final moods = group.items
        .where((item) => item.mood != null)
        .map((item) => item.mood!);
    final count = group.items.length;

    return Semantics(
      selected: selected,
      child: Pressable(
        pressedScale: 0.985,
        pressedAlpha: 0.72,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
          decoration: BoxDecoration(
            color: selected
                ? theme.accent.withValues(alpha: 0.12)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(right: 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        label,
                        style: TextStyle(color: theme.text, fontSize: 17),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        group.items.first.text,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: theme.sub, fontSize: 14),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(
                width: 96,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: <Widget>[
                    Text(
                      '$count check-in${count == 1 ? '' : 's'}',
                      style: TextStyle(color: theme.sub, fontSize: 13),
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(2),
                      child: SizedBox(
                        height: 4,
                        child: ColoredBox(
                          color: theme.line,
                          child: Row(
                            children: <Widget>[
                              for (final mood in moods)
                                Expanded(
                                  child: ColoredBox(color: moodColor(mood)),
                                ),
                            ],
                          ),
                        ),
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
