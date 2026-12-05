import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../data/db.dart';
import '../../model/task.dart';
import '../../tasks/notifications.dart';
import '../../tasks/tasklogic.dart';
import '../components/icons.dart';
import '../components/pressable.dart';
import '../theme.dart';

class TaskEditorScreen extends StatefulWidget {
  const TaskEditorScreen({super.key, this.editId});

  final int? editId;

  @override
  State<TaskEditorScreen> createState() => _TaskEditorScreenState();
}

class _TaskEditorScreenState extends State<TaskEditorScreen> {
  final TextEditingController _title = TextEditingController();
  TaskSchedule _schedule = TaskSchedule.daily;
  Set<int> _weekdays = <int>{1, 3, 5};
  int _targetPerDay = 1;
  bool _hasTime = false;
  final List<TaskReminder> _reminders = <TaskReminder>[];
  int? _activeReminderIndex;
  bool _saving = false;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final editId = widget.editId;
    if (editId == null) {
      _loaded = true;
      return;
    }
    final task = await Db.I.getTask(editId);
    if (!mounted) return;
    if (task != null) {
      _title.text = task.title;
      _schedule = task.schedule;
      if (task.weekdays.isNotEmpty) {
        _weekdays = task.weekdays.toSet();
      }
      _targetPerDay = task.targetPerDay;
      if (task.reminders.isNotEmpty) {
        _hasTime = true;
        _reminders.addAll(task.reminders);
        _activeReminderIndex = 0;
      }
    }
    setState(() => _loaded = true);
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final trimmed = _title.text.trim();
    if (trimmed.isEmpty || _saving) return;
    if (_schedule == TaskSchedule.weekly && _weekdays.isEmpty) return;

    setState(() => _saving = true);
    final sortedDays = _weekdays.toList()..sort();
    final reminders = _hasTime
        ? List<TaskReminder>.of(_reminders)
        : const <TaskReminder>[];
    final editId = widget.editId;

    try {
      if (reminders.any((reminder) => reminder.remindBefore != null) &&
          !await TaskNotifications.requestPermission()) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Allow notifications to save this reminder.'),
            ),
          );
        }
        return;
      }

      if (editId == null) {
        await Db.I.addTask(
          title: trimmed,
          schedule: _schedule,
          weekdays: _schedule == TaskSchedule.weekly
              ? sortedDays
              : const <int>[],
          targetPerDay: _targetPerDay,
          reminders: reminders,
        );
      } else {
        await Db.I.updateTask(
          id: editId,
          title: trimmed,
          schedule: _schedule,
          weekdays: _schedule == TaskSchedule.weekly
              ? sortedDays
              : const <int>[],
          targetPerDay: _targetPerDay,
          reminders: reminders,
        );
      }
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _toggleReminderTimes(bool enabled) {
    FocusScope.of(context).unfocus();
    setState(() {
      _hasTime = enabled;
      if (enabled && _reminders.isEmpty) {
        _reminders.add(
          const TaskReminder(timeMinutes: 9 * 60, remindBefore: 0),
        );
        _activeReminderIndex = 0;
      } else if (enabled && _activeReminderIndex == null) {
        _activeReminderIndex = 0;
      } else if (!enabled) {
        _activeReminderIndex = null;
      }
    });
  }

  void _addReminder() {
    int? timeMinutes;
    for (var attempt = 0; attempt < 24 * 60; attempt++) {
      final candidate = (9 * 60 + attempt) % (24 * 60);
      if (_reminders.every((reminder) => reminder.timeMinutes != candidate)) {
        timeMinutes = candidate;
        break;
      }
    }
    if (timeMinutes == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No unused reminder times remain.')),
      );
      return;
    }
    final chosenTime = timeMinutes;

    setState(() {
      _reminders.add(TaskReminder(timeMinutes: chosenTime, remindBefore: 0));
      _activeReminderIndex = _reminders.length - 1;
      _hasTime = true;
    });
  }

  void _removeReminder(int index) {
    setState(() {
      _reminders.removeAt(index);
      if (_reminders.isEmpty) {
        _activeReminderIndex = null;
      } else if (_activeReminderIndex == index) {
        _activeReminderIndex = index.clamp(0, _reminders.length - 1).toInt();
      } else if (_activeReminderIndex != null &&
          _activeReminderIndex! > index) {
        _activeReminderIndex = _activeReminderIndex! - 1;
      }
    });
  }

  void _setReminderTime(int index, int timeMinutes) {
    if (_reminders.asMap().entries.any(
      (entry) => entry.key != index && entry.value.timeMinutes == timeMinutes,
    )) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('That reminder time is already added.')),
      );
      return;
    }
    setState(() {
      final old = _reminders[index];
      _reminders[index] = TaskReminder(
        id: old.id,
        timeMinutes: timeMinutes,
        remindBefore: old.remindBefore,
      );
    });
  }

  void _setReminderMode(int index, int? remindBefore) {
    setState(() {
      final old = _reminders[index];
      _reminders[index] = TaskReminder(
        id: old.id,
        timeMinutes: old.timeMinutes,
        remindBefore: remindBefore,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final scope = ThemeScope.of(context);
    final theme = scope.theme;
    final titleFont = scope.notifier?.titleFont ?? serif;
    final colors = Theme.of(context).colorScheme;
    final canSave =
        _title.text.trim().isNotEmpty &&
        !_saving &&
        (_schedule != TaskSchedule.weekly || _weekdays.isNotEmpty);
    final media = MediaQuery.of(context);
    final bottomBarPadding = math.max(
      media.padding.bottom + 16,
      media.viewInsets.bottom + 12,
    );

    return Scaffold(
      backgroundColor: theme.bg,
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        bottom: false,
        child: Stack(
          children: <Widget>[
            Column(
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 8),
                  child: Row(
                    children: <Widget>[
                      Pressable(
                        onTap: () => Navigator.of(context).pop(),
                        pressedScale: 0.96,
                        pressedAlpha: 0.65,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: BackIcon(color: theme.text, size: 22),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Text(
                        widget.editId == null ? 'New task' : 'Edit task',
                        style: TextStyle(
                          color: theme.text,
                          fontFamily: titleFont,
                          fontSize: 30,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(
                      20,
                      12,
                      20,
                      media.padding.bottom + 104,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        if (_loaded)
                          TextField(
                            controller: _title,
                            autofocus: widget.editId == null,
                            textInputAction: TextInputAction.done,
                            onTapOutside: (_) =>
                                FocusScope.of(context).unfocus(),
                            onChanged: (_) => setState(() {}),
                            style: TextStyle(
                              color: theme.text,
                              fontSize: 18,
                              height: 28 / 18,
                            ),
                            cursorColor: colors.primary,
                            decoration: InputDecoration.collapsed(
                              hintText: 'e.g. Drink water, Shower, Cleaning...',
                              hintStyle: TextStyle(
                                color: theme.sub.withValues(alpha: 0.7),
                                fontSize: 18,
                                height: 28 / 18,
                              ),
                            ),
                          ),
                        const SizedBox(height: 8),
                        Container(height: 1, color: theme.line),
                        const SizedBox(height: 24),
                        _SectionLabel('Schedule', theme: theme),
                        const SizedBox(height: 12),
                        _SegmentedControl(
                          options: TaskSchedule.values
                              .map((schedule) => schedule.label)
                              .toList(),
                          selectedIndex: TaskSchedule.values.indexOf(_schedule),
                          theme: theme,
                          onSelected: (index) {
                            FocusScope.of(context).unfocus();
                            setState(
                              () => _schedule = TaskSchedule.values[index],
                            );
                          },
                        ),
                        if (_schedule == TaskSchedule.weekly) ...<Widget>[
                          const SizedBox(height: 16),
                          Row(
                            children: <Widget>[
                              for (var day = 1; day <= 7; day++)
                                Expanded(
                                  child: _WeekdayOption(
                                    day: day,
                                    selected: _weekdays.contains(day),
                                    theme: theme,
                                    selectedColor: colors.primary,
                                    onTap: () {
                                      FocusScope.of(context).unfocus();
                                      setState(() {
                                        if (_weekdays.contains(day)) {
                                          _weekdays.remove(day);
                                        } else {
                                          _weekdays.add(day);
                                        }
                                      });
                                    },
                                  ),
                                ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 20),
                        Container(height: 1, color: theme.line),
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          child: Row(
                            children: <Widget>[
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      'Times per day',
                                      style: TextStyle(
                                        color: theme.text,
                                        fontSize: 15,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      _targetPerDay == 1
                                          ? 'Single completion tick'
                                          : '$_targetPerDay completions per day',
                                      style: TextStyle(
                                        color: theme.sub,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              _StepButton(
                                label: '−',
                                enabled: _targetPerDay > 1,
                                color: colors.onSurface,
                                disabledColor: colors.outline,
                                onTap: () {
                                  FocusScope.of(context).unfocus();
                                  setState(() => _targetPerDay--);
                                },
                              ),
                              SizedBox(
                                width: 34,
                                child: Center(
                                  child: Text(
                                    '$_targetPerDay',
                                    style: TextStyle(
                                      color: theme.text,
                                      fontSize: 15,
                                    ),
                                  ),
                                ),
                              ),
                              _StepButton(
                                label: '+',
                                enabled: _targetPerDay < 10,
                                color: colors.onSurface,
                                disabledColor: colors.outline,
                                onTap: () {
                                  FocusScope.of(context).unfocus();
                                  setState(() => _targetPerDay++);
                                },
                              ),
                            ],
                          ),
                        ),
                        Container(height: 1, color: theme.line),
                        const SizedBox(height: 24),
                        if (TaskNotifications.supportsReminders) ...<Widget>[
                          _SectionLabel('Reminder', theme: theme),
                          const SizedBox(height: 10),
                          if (TaskNotifications.reminderCapabilityNote
                              case final note?)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Text(
                                note,
                                style: TextStyle(
                                  color: theme.sub,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          Row(
                            children: <Widget>[
                              Expanded(
                                child: GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () => _toggleReminderTimes(!_hasTime),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: <Widget>[
                                      Text(
                                        'Set time',
                                        style: TextStyle(
                                          color: theme.text,
                                          fontSize: 15,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        !_hasTime
                                            ? 'Optional reminder times'
                                            : _reminders.isEmpty
                                            ? 'Add a reminder time'
                                            : '${_reminders.length} ${_reminders.length == 1 ? 'time' : 'times'} selected',
                                        style: TextStyle(
                                          color: theme.sub,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              Switch(
                                value: _hasTime,
                                activeTrackColor: colors.primary,
                                activeThumbColor: colors.onPrimary,
                                inactiveTrackColor: theme.line,
                                inactiveThumbColor: colors.outline,
                                onChanged: _toggleReminderTimes,
                              ),
                            ],
                          ),
                          if (_hasTime) ...<Widget>[
                            const SizedBox(height: 14),
                            for (
                              var index = 0;
                              index < _reminders.length;
                              index++
                            ) ...<Widget>[
                              if (index > 0)
                                Container(height: 1, color: theme.line),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 10,
                                ),
                                child: Row(
                                  children: <Widget>[
                                    Expanded(
                                      child: GestureDetector(
                                        behavior: HitTestBehavior.opaque,
                                        onTap: () => setState(
                                          () => _activeReminderIndex = index,
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: <Widget>[
                                            Text(
                                              formatTimeMinutes(
                                                _reminders[index].timeMinutes,
                                              ),
                                              style: TextStyle(
                                                color:
                                                    _activeReminderIndex ==
                                                        index
                                                    ? theme.text
                                                    : theme.sub,
                                                fontSize: 15,
                                              ),
                                            ),
                                            const SizedBox(height: 3),
                                            Text(
                                              switch (_reminders[index]
                                                  .remindBefore) {
                                                null => 'Notifications off',
                                                0 => 'At this time',
                                                15 => '15 minutes before',
                                                _ => 'Notifications off',
                                              },
                                              style: TextStyle(
                                                color: theme.sub,
                                                fontSize: 13,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    Pressable(
                                      pressedScale: 1,
                                      pressedAlpha: 0.65,
                                      onTap: () => _removeReminder(index),
                                      child: Padding(
                                        padding: const EdgeInsets.all(8),
                                        child: Text(
                                          'Remove',
                                          style: TextStyle(
                                            color: theme.sub,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (_activeReminderIndex == index) ...<Widget>[
                                _RotatingClockPicker(
                                  key: ValueKey<int>(
                                    _reminders[index].id ?? -index - 1,
                                  ),
                                  minutes: _reminders[index].timeMinutes,
                                  theme: theme,
                                  onChanged: (value) =>
                                      _setReminderTime(index, value),
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'Notification',
                                  style: TextStyle(
                                    color: theme.sub,
                                    fontSize: 13,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                _SegmentedControl(
                                  options: const <String>[
                                    'Off',
                                    'At time',
                                    '15m before',
                                  ],
                                  selectedIndex:
                                      switch (_reminders[index].remindBefore) {
                                        null => 0,
                                        0 => 1,
                                        15 => 2,
                                        _ => 0,
                                      },
                                  theme: theme,
                                  onSelected: (option) =>
                                      _setReminderMode(index, switch (option) {
                                        0 => null,
                                        1 => 0,
                                        _ => 15,
                                      }),
                                ),
                                const SizedBox(height: 14),
                              ],
                            ],
                            Pressable(
                              pressedScale: 1,
                              pressedAlpha: 0.72,
                              onTap: _addReminder,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    PlusIcon(color: colors.primary, size: 18),
                                    const SizedBox(width: 8),
                                    Text(
                                      'Add reminder time',
                                      style: TextStyle(
                                        color: colors.primary,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: AnimatedPadding(
                duration: const Duration(milliseconds: 160),
                curve: Curves.easeOut,
                padding: EdgeInsets.fromLTRB(24, 10, 24, bottomBarPadding),
                child: Center(
                  child: Pressable(
                    enabled: canSave,
                    pressedScale: 0.95,
                    onTap: _save,
                    child: AnimatedOpacity(
                      opacity: canSave ? 1 : 0.45,
                      duration: const Duration(milliseconds: 180),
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
                              widget.editId == null
                                  ? 'Add task'
                                  : 'Save changes',
                              style: TextStyle(
                                color: theme.fabText,
                                fontSize: 17,
                              ),
                            ),
                          ],
                        ),
                      ),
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
}

class _RotatingClockPicker extends StatefulWidget {
  const _RotatingClockPicker({
    super.key,
    required this.minutes,
    required this.theme,
    required this.onChanged,
  });

  final int minutes;
  final KirokuTheme theme;
  final ValueChanged<int> onChanged;

  @override
  State<_RotatingClockPicker> createState() => _RotatingClockPickerState();
}

class _RotatingClockPickerState extends State<_RotatingClockPicker> {
  late final FixedExtentScrollController _hourController;
  late final FixedExtentScrollController _minuteController;
  late final FixedExtentScrollController _periodController;

  late int _hourIndex; // 0..11 (1..12)
  late int _minute; // 0..59
  late int _period; // 0 = AM, 1 = PM

  @override
  void initState() {
    super.initState();
    _syncFromMinutes(widget.minutes);
    _hourController = FixedExtentScrollController(initialItem: _hourIndex);
    _minuteController = FixedExtentScrollController(initialItem: _minute);
    _periodController = FixedExtentScrollController(initialItem: _period);
  }

  void _syncFromMinutes(int total) {
    final h24 = (total ~/ 60) % 24;
    _period = h24 >= 12 ? 1 : 0;
    final h12 = h24 % 12 == 0 ? 12 : h24 % 12;
    _hourIndex = h12 - 1;
    _minute = total % 60;
  }

  void _emit() {
    final h12 = _hourIndex + 1;
    final h24 = _period == 0
        ? (h12 == 12 ? 0 : h12)
        : (h12 == 12 ? 12 : h12 + 12);
    widget.onChanged(h24 * 60 + _minute);
  }

  @override
  void dispose() {
    _hourController.dispose();
    _minuteController.dispose();
    _periodController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;
    return SizedBox(
      height: 140,
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          Positioned(
            top: 50,
            left: 0,
            right: 0,
            child: Container(height: 1, color: theme.line),
          ),
          Positioned(
            bottom: 50,
            left: 0,
            right: 0,
            child: Container(height: 1, color: theme.line),
          ),
          Row(
            children: <Widget>[
              Expanded(
                child: _wheel(
                  controller: _hourController,
                  count: 12,
                  looping: true,
                  selectedIndex: _hourIndex,
                  labelBuilder: (i) => '${i + 1}',
                  onChanged: (i) {
                    _hourIndex = i % 12;
                    _emit();
                  },
                ),
              ),
              Text(':', style: TextStyle(color: theme.sub, fontSize: 20)),
              Expanded(
                child: _wheel(
                  controller: _minuteController,
                  count: 60,
                  looping: true,
                  selectedIndex: _minute,
                  labelBuilder: (i) => i.toString().padLeft(2, '0'),
                  onChanged: (i) {
                    _minute = i % 60;
                    _emit();
                  },
                ),
              ),
              Expanded(
                child: _wheel(
                  controller: _periodController,
                  count: 2,
                  looping: false,
                  selectedIndex: _period,
                  labelBuilder: (i) => i == 0 ? 'AM' : 'PM',
                  onChanged: (i) {
                    _period = i;
                    _emit();
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _wheel({
    required FixedExtentScrollController controller,
    required int count,
    required bool looping,
    required int selectedIndex,
    required String Function(int index) labelBuilder,
    required ValueChanged<int> onChanged,
  }) {
    final theme = widget.theme;
    return ListWheelScrollView.useDelegate(
      controller: controller,
      itemExtent: 40,
      perspective: 0.004,
      diameterRatio: 1.5,
      physics: const FixedExtentScrollPhysics(),
      onSelectedItemChanged: onChanged,
      childDelegate: looping
          ? ListWheelChildLoopingListDelegate(
              children: <Widget>[
                for (var i = 0; i < count; i++)
                  Center(
                    child: Text(
                      labelBuilder(i),
                      style: TextStyle(
                        color: i == selectedIndex ? theme.text : theme.sub,
                        fontSize: 16,
                      ),
                    ),
                  ),
              ],
            )
          : ListWheelChildListDelegate(
              children: <Widget>[
                for (var i = 0; i < count; i++)
                  Center(
                    child: Text(
                      labelBuilder(i),
                      style: TextStyle(
                        color: i == selectedIndex ? theme.text : theme.sub,
                        fontSize: 16,
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.title, {required this.theme});

  final String title;
  final KirokuTheme theme;

  @override
  Widget build(BuildContext context) {
    return Text(title, style: TextStyle(color: theme.sub, fontSize: 13));
  }
}

class _SegmentedControl extends StatelessWidget {
  const _SegmentedControl({
    required this.options,
    required this.selectedIndex,
    required this.theme,
    required this.onSelected,
  });

  final List<String> options;
  final int selectedIndex;
  final KirokuTheme theme;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: theme.bg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: <Widget>[
          for (var index = 0; index < options.length; index++) ...<Widget>[
            if (index > 0) const SizedBox(width: 6),
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onSelected(index),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOut,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: index == selectedIndex ? theme.surface : theme.bg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: index == selectedIndex ? theme.line : theme.bg,
                    ),
                  ),
                  child: Text(
                    options[index],
                    style: TextStyle(
                      color: index == selectedIndex ? theme.text : theme.sub,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _WeekdayOption extends StatelessWidget {
  const _WeekdayOption({
    required this.day,
    required this.selected,
    required this.theme,
    required this.selectedColor,
    required this.onTap,
  });

  final int day;
  final bool selected;
  final KirokuTheme theme;
  final Color selectedColor;
  final VoidCallback onTap;

  static const List<String> _labels = <String>[
    'M',
    'T',
    'W',
    'T',
    'F',
    'S',
    'S',
  ];

  @override
  Widget build(BuildContext context) {
    return Pressable(
      pressedScale: 1,
      pressedAlpha: 0.72,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          children: <Widget>[
            Text(
              _labels[day - 1],
              style: TextStyle(
                color: selected ? selectedColor : theme.sub,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 6),
            Container(height: 2, color: selected ? selectedColor : theme.bg),
          ],
        ),
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({
    required this.label,
    required this.enabled,
    required this.color,
    required this.disabledColor,
    required this.onTap,
  });

  final String label;
  final bool enabled;
  final Color color;
  final Color disabledColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      enabled: enabled,
      pressedScale: 1,
      pressedAlpha: 0.65,
      onTap: onTap,
      child: SizedBox(
        width: 34,
        height: 40,
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              color: enabled ? color : disabledColor,
              fontSize: 18,
            ),
          ),
        ),
      ),
    );
  }
}
