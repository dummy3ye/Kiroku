import 'package:material_ui/material_ui.dart';

import '../../data/db.dart';
import '../../model/checkin.dart';
import '../components/dayreview.dart';
import '../components/icons.dart';
import '../components/pressable.dart';
import '../components/screen.dart';
import '../components/timeline.dart';
import '../theme.dart';

class DayScreen extends StatefulWidget {
  const DayScreen({
    super.key,
    required this.day,
    required this.onBack,
    required this.onEdit,
  });

  final String day;
  final VoidCallback onBack;
  final ValueChanged<int> onEdit;

  @override
  State<DayScreen> createState() => _DayScreenState();
}

class _DayScreenState extends State<DayScreen> {
  final ScrollController _scroll = ScrollController();
  List<CheckIn>? _items;

  @override
  void initState() {
    super.initState();
    Db.I.tick.addListener(_reload);
    _reload();
  }

  @override
  void didUpdateWidget(covariant DayScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.day != widget.day) {
      _items = null;
      _reload();
    }
  }

  @override
  void dispose() {
    Db.I.tick.removeListener(_reload);
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    final items = await Db.I.getDay(widget.day);
    if (!mounted) return;
    setState(() => _items = items);
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeScope.of(context).theme;

    return Screen(
      child: Scrollbar(
        controller: _scroll,
        thumbVisibility: false,
        child: SingleChildScrollView(
          controller: _scroll,
          padding: const EdgeInsets.only(top: 20, bottom: 48),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Align(
                alignment: Alignment.centerLeft,
                child: Pressable(
                  pressedScale: 0.94,
                  pressedAlpha: 0.65,
                  onTap: widget.onBack,
                  child: Container(
                    width: 40,
                    height: 40,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(shape: BoxShape.circle),
                    child: BackIcon(color: theme.text, size: 22),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 16, bottom: 20),
                child: Text(
                  'Timeline',
                  style: TextStyle(
                    color: theme.text,
                    fontFamily:
                        ThemeScope.of(context).notifier?.titleFont ?? serif,
                    fontSize: 28,
                  ),
                ),
              ),
              Timeline(
                items: _items ?? const <CheckIn>[],
                onEdit: widget.onEdit,
              ),
              const SizedBox(height: 8),
              DayReview(day: widget.day, showTitle: false),
            ],
          ),
        ),
      ),
    );
  }
}
