import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/db.dart';
import '../../model/mood.dart';
import '../components/icons.dart';
import '../components/pressable.dart';
import '../keyboard_shortcuts.dart';
import '../theme.dart';

class CheckInScreen extends StatefulWidget {
  const CheckInScreen({super.key, this.editId, this.inDialog = false});

  final int? editId;
  final bool inDialog;

  @override
  State<CheckInScreen> createState() => _CheckInScreenState();
}

class _CheckInScreenState extends State<CheckInScreen> {
  final TextEditingController _controller = TextEditingController();
  Mood? _mood;
  bool _loaded = false;
  bool _saving = false;

  bool get _isEditing => widget.editId != null;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onTextChanged);
    if (_isEditing) {
      _loadExisting();
    } else {
      _loaded = true;
    }
  }

  void _onTextChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _loadExisting() async {
    final existing = await Db.I.getCheckIn(widget.editId!);
    if (!mounted) return;
    if (existing != null) {
      _controller.text = existing.text;
      _mood = existing.mood;
    }
    setState(() => _loaded = true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _close() {
    FocusScope.of(context).unfocus();
    Navigator.of(context).pop();
  }

  Future<void> _save() async {
    final trimmed = _controller.text.trim();
    if (trimmed.isEmpty || _saving) return;
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    if (widget.editId != null) {
      await Db.I.updateCheckIn(widget.editId!, trimmed, _mood);
    } else {
      await Db.I.addCheckIn(trimmed, _mood);
    }
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeScope.of(context).theme;
    final canSave = _controller.text.trim().isNotEmpty && !_saving;

    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        primaryShortcut(LogicalKeyboardKey.enter): () {
          _save();
        },
        const SingleActivator(LogicalKeyboardKey.escape): _close,
      },
      child: Scaffold(
        backgroundColor: widget.inDialog ? theme.surface : theme.bg,
        body: SafeArea(
          child: Column(
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20)
                    .copyWith(top: 10, bottom: 6),
                child: Row(
                  children: <Widget>[
                    Pressable(
                      pressedScale: 0.96,
                      pressedAlpha: 0.65,
                      onTap: _close,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 8,
                          horizontal: 2,
                        ),
                        child: Text(
                          'Cancel',
                          style: TextStyle(color: theme.sub, fontSize: 16),
                        ),
                      ),
                    ),
                    Expanded(
                      child: Center(
                        child: Text(
                          _isEditing ? 'Edit check-in' : 'Check in',
                          style: TextStyle(color: theme.text, fontSize: 16),
                        ),
                      ),
                    ),
                    Opacity(
                      opacity: 0,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 8,
                          horizontal: 2,
                        ),
                        child: Text(
                          'Cancel',
                          style: TextStyle(color: theme.sub, fontSize: 16),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const SizedBox(height: 20),
                      Text(
                        'What just happened?',
                        style: TextStyle(
                          color: theme.text,
                          fontFamily:
                              ThemeScope.of(context).notifier?.titleFont ??
                              serif,
                          fontSize: 30,
                          height: 38 / 30,
                        ),
                      ),
                      const SizedBox(height: 24),
                      if (_loaded)
                        TextField(
                          controller: _controller,
                          autofocus: !_isEditing,
                          maxLines: null,
                          minLines: 4,
                          textCapitalization: TextCapitalization.sentences,
                          cursorColor: theme.accent,
                          style: TextStyle(
                            color: theme.text,
                            fontSize: 18,
                            height: 28 / 18,
                          ),
                          decoration: InputDecoration.collapsed(
                            hintText: 'How it went.',
                            hintStyle: TextStyle(
                              color: theme.sub.withValues(alpha: 0.7),
                              fontSize: 18,
                              height: 28 / 18,
                            ),
                          ),
                        ),
                      if (widget.inDialog) ...<Widget>[
                        const SizedBox(height: 12),
                        Text(
                          '$primaryModifierLabel+Enter to save',
                          style: TextStyle(color: theme.sub, fontSize: 12),
                        ),
                      ],
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20)
                    .copyWith(top: 8, bottom: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Mood',
                      style: TextStyle(color: theme.sub, fontSize: 14),
                    ),
                    const SizedBox(height: 12),
                    ..._moodGrid(theme),
                    const SizedBox(height: 16),
                    _saveButton(theme, canSave),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _moodGrid(KirokuTheme theme) {
    final moods = Mood.all;
    final rows = <List<Mood>>[];
    for (var i = 0; i < moods.length; i += 4) {
      final end = i + 4 < moods.length ? i + 4 : moods.length;
      rows.add(moods.sublist(i, end));
    }

    final children = <Widget>[];
    for (var r = 0; r < rows.length; r++) {
      if (r > 0) children.add(const SizedBox(height: 6));
      final row = rows[r];
      children.add(
        Row(
          children: <Widget>[
            for (var i = 0; i < 4; i++)
              Expanded(
                child: i < row.length
                    ? Tooltip(
                        message: row[i].label,
                        child: _MoodChoice(
                          mood: row[i],
                          selected: _mood == row[i],
                          dimmed: _mood != null && _mood != row[i],
                          labelColor: _labelColor(theme, _mood == row[i]),
                          onColor: theme.bg,
                          onTap: () => setState(
                            () => _mood = _mood == row[i] ? null : row[i],
                          ),
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
          ],
        ),
      );
    }
    return children;
  }

  Color _labelColor(KirokuTheme theme, bool selected) {
    if (selected) return theme.text;
    if (_mood != null) return theme.sub.withValues(alpha: 0.45);
    return theme.sub;
  }

  Widget _saveButton(KirokuTheme theme, bool canSave) {
    return TweenAnimationBuilder<Color?>(
      tween: ColorTween(end: canSave ? theme.fab : theme.line),
      duration: const Duration(milliseconds: 220),
      builder: (context, background, child) {
        return Pressable(
          pressedScale: 0.97,
          enabled: canSave,
          onTap: _save,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 16),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: background ?? theme.line,
              borderRadius: BorderRadius.circular(16),
            ),
            child: TweenAnimationBuilder<Color?>(
              tween: ColorTween(end: canSave ? theme.fabText : theme.sub),
              duration: const Duration(milliseconds: 220),
              builder: (context, foreground, child) {
                return Text(
                  _isEditing ? 'Save changes' : 'Save check-in',
                  style: TextStyle(
                    color: foreground ?? theme.sub,
                    fontSize: 16,
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }
}

class _MoodChoice extends StatelessWidget {
  const _MoodChoice({
    required this.mood,
    required this.selected,
    required this.dimmed,
    required this.labelColor,
    required this.onColor,
    required this.onTap,
  });

  final Mood mood;
  final bool selected;
  final bool dimmed;
  final Color labelColor;
  final Color onColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 1, end: selected ? 1.1 : 1),
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        builder: (context, scale, child) {
          return Transform.scale(scale: scale, child: child);
        },
        child: AnimatedOpacity(
          opacity: dimmed ? 0.35 : 1,
          duration: const Duration(milliseconds: 220),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                MoodIcon(
                  mood: mood,
                  color: mood.color,
                  size: 32,
                  selected: selected,
                  onColor: onColor,
                ),
                const SizedBox(height: 6),
                TweenAnimationBuilder<Color?>(
                  tween: ColorTween(end: labelColor),
                  duration: const Duration(milliseconds: 220),
                  builder: (context, color, child) {
                    return Text(
                      mood.label,
                      style: TextStyle(
                        color: color ?? labelColor,
                        fontSize: 11,
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
