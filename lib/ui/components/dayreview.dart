import 'package:material_ui/material_ui.dart';

import '../../data/db.dart';
import '../../model/checkin.dart';
import '../../review/review.dart';
import '../format.dart';
import '../theme.dart';
import 'icons.dart';

class DayReview extends StatefulWidget {
  const DayReview({
    super.key,
    required this.day,
    this.items,
    this.showTitle = true,
  });

  final String day;
  final List<CheckIn>? items;
  final bool showTitle;

  @override
  State<DayReview> createState() => _DayReviewState();
}

class _DayReviewState extends State<DayReview> {
  List<CheckIn>? _items;
  bool _listeningToDb = false;

  @override
  void initState() {
    super.initState();
    if (widget.items != null) {
      _items = widget.items;
    } else {
      Db.I.tick.addListener(_reload);
      _listeningToDb = true;
      _reload();
    }
  }

  @override
  void didUpdateWidget(covariant DayReview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.items != null) {
      if (_listeningToDb) {
        Db.I.tick.removeListener(_reload);
        _listeningToDb = false;
      }
      _items = widget.items;
    } else if (oldWidget.day != widget.day || oldWidget.items != null) {
      if (!_listeningToDb) {
        Db.I.tick.addListener(_reload);
        _listeningToDb = true;
      }
      _items = null;
      _reload();
    }
  }

  @override
  void dispose() {
    if (_listeningToDb) Db.I.tick.removeListener(_reload);
    super.dispose();
  }

  Future<void> _reload() async {
    if (widget.items != null) return;
    final items = await Db.I.getDay(widget.day);
    if (!mounted) return;
    setState(() => _items = items);
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeScope.of(context).theme;
    final items = _items;
    if (items == null) {
      return const SizedBox.shrink();
    }

    final isToday = widget.day == Db.I.dayKey();
    final lastCreatedAt = items.isEmpty ? 0 : items.last.createdAt;
    final end = isToday
        ? DateTime.now().millisecondsSinceEpoch
        : lastCreatedAt + 30 * 60 * 1000;
    final review = buildReview(items, end);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (widget.showTitle)
          Padding(
            padding: const EdgeInsets.only(top: 28),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Your day',
                style: TextStyle(
                  color: theme.text,
                  fontFamily:
                      ThemeScope.of(context).notifier?.titleFont ?? serif,
                  fontSize: 30,
                ),
              ),
            ),
          ),
        Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 18),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              fmtLongDate(widget.day),
              style: TextStyle(color: theme.sub, fontSize: 15),
            ),
          ),
        ),
        if (review.rows.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Text(
              'Add a mood to your check-ins to see your day as a map.',
              style: TextStyle(color: theme.sub, fontSize: 15, height: 22 / 15),
            ),
          )
        else ...<Widget>[
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Column(
              children: <Widget>[
                for (final row in review.rows)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    child: Row(
                      children: <Widget>[
                        SizedBox(
                          width: 72,
                          child: Text(
                            fmtHour(row.hourStart),
                            style: TextStyle(color: theme.sub, fontSize: 13),
                          ),
                        ),
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(3),
                            child: SizedBox(
                              height: 6,
                              child: ColoredBox(
                                color: theme.line,
                                child: Row(
                                  children: <Widget>[
                                    for (final part in row.parts)
                                      if (part.flex > 0)
                                        Expanded(
                                          flex: part.flex,
                                          child: ColoredBox(
                                            color:
                                                part.mood?.color ??
                                                Colors.transparent,
                                          ),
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
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 24),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(5),
              child: SizedBox(
                height: 10,
                child: Row(
                  children: <Widget>[
                    for (final pct in review.pct)
                      Expanded(
                        flex: pct.pct < 1 ? 1 : pct.pct,
                        child: ColoredBox(color: pct.mood.color),
                      ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Column(
              children: <Widget>[
                for (final pct in review.pct)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: <Widget>[
                        MoodIcon(
                          mood: pct.mood,
                          color: pct.mood.color,
                          size: 24,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            pct.mood.label,
                            style: TextStyle(color: theme.text, fontSize: 17),
                          ),
                        ),
                        Text(
                          '${pct.pct}%',
                          style: TextStyle(color: theme.sub, fontSize: 17),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
        Padding(
          padding: const EdgeInsets.only(top: 18),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              '${review.total} check-in${review.total == 1 ? '' : 's'}',
              style: TextStyle(color: theme.sub, fontSize: 14),
            ),
          ),
        ),
      ],
    );
  }
}
