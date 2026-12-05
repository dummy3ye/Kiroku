import 'package:material_ui/material_ui.dart';

import '../../data/db.dart';
import '../../model/checkin.dart';
import '../../model/mood.dart';
import '../components/dayreview.dart';
import '../components/pressable.dart';
import '../components/screen.dart';
import '../format.dart';
import '../theme.dart';

class _DayGroup {
  const _DayGroup(this.day, this.items);

  final String day;
  final List<CheckIn> items;
}

class JournalScreen extends StatefulWidget {
  const JournalScreen({super.key, required this.onOpenDay});

  final ValueChanged<String> onOpenDay;

  @override
  State<JournalScreen> createState() => _JournalScreenState();
}

class _JournalScreenState extends State<JournalScreen> {
  List<_DayGroup>? _days;

  @override
  void initState() {
    super.initState();
    Db.I.tick.addListener(_reload);
    _reload();
  }

  @override
  void dispose() {
    Db.I.tick.removeListener(_reload);
    super.dispose();
  }

  Future<void> _reload() async {
    final all = await Db.I.getAll();
    final grouped = <String, List<CheckIn>>{};
    for (final checkIn in all) {
      grouped.putIfAbsent(checkIn.day, () => <CheckIn>[]).add(checkIn);
    }
    final days = grouped.entries
        .map((entry) => _DayGroup(entry.key, entry.value))
        .toList()
      ..sort((a, b) => b.day.compareTo(a.day));
    if (!mounted) return;
    setState(() => _days = days);
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeScope.of(context).theme;
    final titleFont = ThemeScope.of(context).notifier?.titleFont ?? serif;
    final days = _days;
    final now = DateTime.now();
    final today = Db.I.dayKey(now);
    final yesterday = Db.I.dayKey(DateTime(now.year, now.month, now.day - 1));

    return Screen(
      child: SingleChildScrollView(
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
              ..._groups(theme, days, today, yesterday),
          ],
        ),
      ),
    );
  }

  List<Widget> _groups(
    KirokuTheme theme,
    List<_DayGroup> days,
    String today,
    String yesterday,
  ) {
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
          onTap: () => widget.onOpenDay(group.day),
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
    required this.onTap,
  });

  final _DayGroup group;
  final String label;
  final KirokuTheme theme;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final moods =
        group.items.where((item) => item.mood != null).map((item) => item.mood!);
    final count = group.items.length;

    return Pressable(
      pressedScale: 0.985,
      pressedAlpha: 0.72,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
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
    );
  }
}
