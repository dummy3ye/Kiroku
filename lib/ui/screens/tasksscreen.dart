import 'package:material_ui/material_ui.dart';

import '../../data/db.dart';
import '../../model/task.dart';
import '../../tasks/tasklogic.dart';
import '../components/icons.dart';
import '../components/pressable.dart';
import '../components/screen.dart';
import '../theme.dart';

class TasksScreen extends StatefulWidget {
  const TasksScreen({
    super.key,
    required this.onNewTask,
    required this.onEditTask,
    this.showBottomAction = true,
  });

  final VoidCallback onNewTask;
  final ValueChanged<int> onEditTask;
  final bool showBottomAction;

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  final ScrollController _scroll = ScrollController();
  List<TaskWithCount>? _items;

  @override
  void initState() {
    super.initState();
    Db.I.tick.addListener(_reload);
    _reload();
  }

  @override
  void dispose() {
    Db.I.tick.removeListener(_reload);
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    final today = Db.I.dayKey();
    final items = await Db.I.getTasksWithCount(today);
    if (!mounted) return;
    setState(() => _items = items);
  }

  Future<void> _tick(TaskWithCount entry) async {
    final next = nextTickCount(entry.task, entry.count);
    await Db.I.setTaskCount(entry.task.id, Db.I.dayKey(), next);
  }

  Future<void> _openActions(Task task) async {
    final theme = ThemeScope.of(context).theme;
    final colors = Theme.of(context).colorScheme;
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: theme.surface,
      barrierColor: colors.scrim,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) => _TaskActionsSheet(task: task, theme: theme),
    );
    if (!mounted) return;
    if (action == 'edit') {
      widget.onEditTask(task.id);
      return;
    }
    if (action != 'delete') return;

    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: theme.surface,
      barrierColor: colors.scrim,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) => _DeleteTaskSheet(theme: theme),
    );
    if (confirmed == true) {
      await Db.I.deleteTask(task.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scope = ThemeScope.of(context);
    final theme = scope.theme;
    final titleFont = scope.notifier?.titleFont ?? serif;
    final items = _items;
    final now = DateTime.now();
    final today = Db.I.dayKey(now);

    final dueToday = <TaskWithCount>[];
    final otherDays = <TaskWithCount>[];
    if (items != null) {
      for (final entry in items) {
        if (isTaskDueOn(entry.task, now, today)) {
          dueToday.add(entry);
        } else {
          otherDays.add(entry);
        }
      }
    }

    final doneCount = dueToday
        .where((entry) => isTaskDone(entry.task, entry.count))
        .length;

    return Screen(
      child: Stack(
        children: <Widget>[
          Scrollbar(
            controller: _scroll,
            thumbVisibility: false,
            child: SingleChildScrollView(
              controller: _scroll,
              padding: const EdgeInsets.only(top: 28, bottom: 120),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          'Tasks',
                          style: TextStyle(
                            color: theme.text,
                            fontFamily: titleFont,
                            fontSize: 30,
                          ),
                        ),
                      ),
                      if (!widget.showBottomAction)
                        Pressable(
                          semanticLabel: 'New task',
                          onTap: widget.onNewTask,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: theme.fab,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Row(
                              children: <Widget>[
                                PlusIcon(color: theme.fabText, size: 18),
                                const SizedBox(width: 8),
                                Text(
                                  'New task',
                                  style: TextStyle(
                                    color: theme.fabText,
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  if (items != null) ...<Widget>[
                    _TaskSectionHeading(
                      title: 'Today',
                      detail: '$doneCount of ${dueToday.length}',
                      theme: theme,
                    ),
                    const SizedBox(height: 10),
                    if (dueToday.isNotEmpty)
                      for (var i = 0; i < dueToday.length; i++)
                        _TaskRow(
                          entry: dueToday[i],
                          theme: theme,
                          dueToday: true,
                          last: i == dueToday.length - 1,
                          onTap: () => _tick(dueToday[i]),
                          onLongPress: () => _openActions(dueToday[i].task),
                          showEditAffordance: !widget.showBottomAction,
                          onEdit: () => widget.onEditTask(dueToday[i].task.id),
                        )
                    else
                      Padding(
                        padding: const EdgeInsets.fromLTRB(36, 12, 0, 4),
                        child: Text(
                          'Nothing planned for today.',
                          style: TextStyle(color: theme.sub, fontSize: 14),
                        ),
                      ),
                    if (otherDays.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 18),
                      _TaskSectionHeading(
                        title: 'Other days',
                        detail:
                            '${otherDays.length} ${otherDays.length == 1 ? 'task' : 'tasks'}',
                        theme: theme,
                      ),
                      const SizedBox(height: 10),
                      for (var i = 0; i < otherDays.length; i++)
                        _TaskRow(
                          entry: otherDays[i],
                          theme: theme,
                          dueToday: false,
                          last: i == otherDays.length - 1,
                          onTap: () => _openActions(otherDays[i].task),
                          onLongPress: () => _openActions(otherDays[i].task),
                          showEditAffordance: !widget.showBottomAction,
                          onEdit: () => widget.onEditTask(otherDays[i].task.id),
                        ),
                    ],
                  ],
                ],
              ),
            ),
          ),
          if (widget.showBottomAction)
            Positioned(
              left: 0,
              right: 0,
              bottom: 20,
              child: Center(
                child: Pressable(
                  pressedScale: 0.95,
                  onTap: widget.onNewTask,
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
                          'New task',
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

class _TaskSectionHeading extends StatelessWidget {
  const _TaskSectionHeading({
    required this.title,
    required this.detail,
    required this.theme,
  });

  final String title;
  final String detail;
  final KirokuTheme theme;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                title,
                style: TextStyle(color: theme.sub, fontSize: 15),
              ),
            ),
            Text(detail, style: TextStyle(color: theme.sub, fontSize: 13)),
          ],
        ),
        const SizedBox(height: 10),
        Container(height: 1, color: theme.line),
      ],
    );
  }
}

class _TaskRow extends StatelessWidget {
  const _TaskRow({
    required this.entry,
    required this.theme,
    required this.dueToday,
    required this.last,
    required this.onTap,
    required this.onLongPress,
    required this.showEditAffordance,
    required this.onEdit,
  });

  final TaskWithCount entry;
  final KirokuTheme theme;
  final bool dueToday;
  final bool last;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final bool showEditAffordance;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final task = entry.task;
    final done = dueToday && isTaskDone(task, entry.count);
    final colors = Theme.of(context).colorScheme;
    final scheduleText = formatTaskSchedule(task);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onLongPress: onLongPress,
      child: Pressable(
        pressedScale: 1,
        pressedAlpha: 0.72,
        onTap: onTap,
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
                      child: Tooltip(
                        message: done ? 'Mark incomplete' : 'Mark complete',
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          width: 14,
                          height: 14,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: done ? colors.onSurface : theme.bg,
                            border: Border.all(
                              color: colors.onSurface,
                              width: 1.5,
                            ),
                          ),
                          child: done
                              ? TaskCheckMark(color: theme.bg, size: 8)
                              : null,
                        ),
                      ),
                    ),
                    if (!last)
                      Expanded(child: Container(width: 1.5, color: theme.line)),
                  ],
                ),
              ),
              Expanded(
                child: Opacity(
                  opacity: done ? 0.58 : 1,
                  child: Padding(
                    padding: const EdgeInsets.only(
                      left: 12,
                      top: 2,
                      bottom: 22,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          task.title,
                          style: TextStyle(
                            color: theme.text,
                            fontSize: 17,
                            height: 25 / 17,
                            decoration: done
                                ? TextDecoration.lineThrough
                                : null,
                            decorationColor: theme.sub,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: Text(
                                scheduleText,
                                style: TextStyle(
                                  color: theme.accent,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                            if (dueToday && task.targetPerDay > 1)
                              Text(
                                '${entry.count}/${task.targetPerDay}',
                                style: TextStyle(
                                  color: theme.sub,
                                  fontSize: 13,
                                ),
                              ),
                            if (showEditAffordance)
                              Tooltip(
                                message: 'Edit task',
                                child: Pressable(
                                  semanticLabel: 'Edit task',
                                  onTap: onEdit,
                                  child: Padding(
                                    padding: const EdgeInsets.all(6),
                                    child: EditIcon(color: theme.sub, size: 17),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TaskActionsSheet extends StatelessWidget {
  const _TaskActionsSheet({required this.task, required this.theme});

  final Task task;
  final KirokuTheme theme;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 36,
            height: 4,
            margin: const EdgeInsets.only(top: 12, bottom: 8),
            decoration: BoxDecoration(
              color: theme.line,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  task.title,
                  style: TextStyle(color: theme.text, fontSize: 18),
                ),
                const SizedBox(height: 4),
                Text(
                  formatTaskSchedule(task),
                  style: TextStyle(color: theme.sub, fontSize: 13),
                ),
                const SizedBox(height: 20),
                _SheetButton(
                  label: 'Edit task',
                  color: theme.text,
                  bg: theme.bg,
                  onTap: () => Navigator.of(context).pop('edit'),
                ),
                const SizedBox(height: 10),
                _SheetButton(
                  label: 'Delete',
                  color: Theme.of(context).colorScheme.error,
                  bg: theme.bg,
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

class _DeleteTaskSheet extends StatelessWidget {
  const _DeleteTaskSheet({required this.theme});

  final KirokuTheme theme;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Delete this task?',
              style: TextStyle(color: theme.text, fontSize: 20),
            ),
            const SizedBox(height: 8),
            Text(
              "This removes the task and its completion history.",
              style: TextStyle(color: theme.sub, fontSize: 14),
            ),
            const SizedBox(height: 20),
            Row(
              children: <Widget>[
                Expanded(
                  child: _SheetButton(
                    label: 'Keep',
                    color: theme.text,
                    bg: theme.bg,
                    centered: true,
                    onTap: () => Navigator.of(context).pop(false),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _SheetButton(
                    label: 'Delete',
                    color: Theme.of(context).colorScheme.error,
                    bg: Theme.of(context).colorScheme.errorContainer,
                    centered: true,
                    onTap: () => Navigator.of(context).pop(true),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SheetButton extends StatelessWidget {
  const _SheetButton({
    required this.label,
    required this.color,
    required this.bg,
    required this.onTap,
    this.centered = false,
  });

  final String label;
  final Color color;
  final Color bg;
  final VoidCallback onTap;
  final bool centered;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      pressedScale: 0.98,
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        alignment: centered ? Alignment.center : Alignment.centerLeft,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(label, style: TextStyle(color: color, fontSize: 15)),
      ),
    );
  }
}
