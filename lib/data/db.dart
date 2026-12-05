import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart' as mobile_sqflite;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../model/checkin.dart';
import '../model/mood.dart';
import '../model/task.dart';
import '../tasks/notifications.dart';

/// Local SQLite store for check-ins and settings.
///
/// All access goes through this class. Call [init] once before the UI starts;
/// screens listen to [tick] to know when to re-read their data.
class Db {
  Db._();

  static final Db I = Db._();

  static const String _name = 'kiroku.db';
  static const int _version = 4;

  Database? _db;

  /// Increments after every write so the UI can refresh.
  final ValueNotifier<int> tick = ValueNotifier<int>(0);

  Future<void> init() async {
    if (_db != null) return;
    late final String databasePath;
    late final DatabaseFactory factory;
    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      sqfliteFfiInit();
      factory = databaseFactoryFfi;
      final supportDirectory = await getApplicationSupportDirectory();
      final appDirectoryPath =
          p.basename(supportDirectory.path).toLowerCase() == 'com.kiroku.app'
          ? supportDirectory.path
          : p.join(supportDirectory.path, 'com.kiroku.app');
      final appDirectory = Directory(appDirectoryPath);
      await appDirectory.create(recursive: true);
      databasePath = p.join(appDirectory.path, _name);
    } else {
      factory = mobile_sqflite.databaseFactory;
      databasePath = p.join(await mobile_sqflite.getDatabasesPath(), _name);
    }
    _db = await factory.openDatabase(
      databasePath,
      options: OpenDatabaseOptions(
        version: _version,
        onCreate: (db, version) => _createSchema(db),
        onUpgrade: _upgrade,
      ),
    );
  }

  Database get _database {
    final db = _db;
    if (db == null) {
      throw StateError('Db.init() must complete before the database is used.');
    }
    return db;
  }

  void _bump() {
    tick.value = tick.value + 1;
  }

  String dayKey([DateTime? date]) {
    final day = date ?? DateTime.now();
    final year = day.year.toString().padLeft(4, '0');
    final month = day.month.toString().padLeft(2, '0');
    final dayOfMonth = day.day.toString().padLeft(2, '0');
    return '$year-$month-$dayOfMonth';
  }

  Future<void> addCheckIn(String text, Mood? mood) async {
    await _database.insert('checkins', <String, Object?>{
      'text': text.trim(),
      'mood': mood?.key,
      'created_at': DateTime.now().millisecondsSinceEpoch,
      'day': dayKey(),
    });
    _bump();
  }

  Future<void> updateCheckIn(int id, String text, Mood? mood) async {
    await _database.update(
      'checkins',
      <String, Object?>{'text': text.trim(), 'mood': mood?.key},
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
    _bump();
  }

  Future<void> deleteCheckIn(int id) async {
    await _database.delete(
      'checkins',
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
    _bump();
  }

  Future<CheckIn?> getCheckIn(int id) async {
    final rows = await _database.query(
      'checkins',
      where: 'id = ?',
      whereArgs: <Object?>[id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return _fromMap(rows.first);
  }

  Future<List<CheckIn>> getDay(String day) async {
    final rows = await _database.query(
      'checkins',
      where: 'day = ?',
      whereArgs: <Object?>[day],
      orderBy: 'created_at ASC',
    );
    return rows.map(_fromMap).toList();
  }

  Future<List<CheckIn>> getAll() async {
    final rows = await _database.query('checkins', orderBy: 'created_at ASC');
    return rows.map(_fromMap).toList();
  }

  Future<String?> getSetting(String key) async {
    final rows = await _database.query(
      'settings',
      columns: <String>['value'],
      where: 'key = ?',
      whereArgs: <Object?>[key],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['value'] as String?;
  }

  Future<void> setSetting(String key, String value) async {
    await _database.insert('settings', <String, Object?>{
      'key': key,
      'value': value,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
    _bump();
  }

  Future<List<TaskWithCount>> getTasksWithCount(String day) async {
    final taskRows = await _database.query(
      'tasks',
      where: 'archived = 0',
      orderBy: 'created_at ASC',
    );
    final reminderRows = await _database.query(
      'task_reminders',
      orderBy: 'id ASC',
    );
    final logRows = await _database.query(
      'task_logs',
      where: 'day = ?',
      whereArgs: <Object?>[day],
    );
    final counts = <int, int>{
      for (final row in logRows) row['task_id'] as int: row['count'] as int,
    };
    final remindersByTask = _remindersByTask(reminderRows);
    return taskRows.map((row) {
      final taskId = row['id'] as int;
      final task = _taskFromMap(
        row,
        remindersByTask[taskId] ?? const <TaskReminder>[],
      );
      return TaskWithCount(task: task, count: counts[task.id] ?? 0);
    }).toList();
  }

  Future<Task?> getTask(int id) async {
    final rows = await _database.query(
      'tasks',
      where: 'id = ?',
      whereArgs: <Object?>[id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final reminders = await _database.query(
      'task_reminders',
      where: 'task_id = ?',
      whereArgs: <Object?>[id],
      orderBy: 'id ASC',
    );
    return _taskFromMap(rows.first, reminders.map(_reminderFromMap).toList());
  }

  Future<void> addTask({
    required String title,
    required TaskSchedule schedule,
    required List<int> weekdays,
    required int targetPerDay,
    required List<TaskReminder> reminders,
    String? dueDay,
  }) async {
    _validateReminders(reminders);
    final effectiveDueDay = schedule == TaskSchedule.once
        ? (dueDay ?? dayKey())
        : null;
    final createdAt = DateTime.now().millisecondsSinceEpoch;
    final id = await _database.transaction((txn) async {
      final taskId = await txn.insert('tasks', <String, Object?>{
        'title': title.trim(),
        'schedule': schedule.key,
        'weekdays': weekdays.isEmpty ? null : weekdays.join(','),
        'target_per_day': targetPerDay < 1 ? 1 : targetPerDay,
        'due_day': effectiveDueDay,
        'created_at': createdAt,
        'archived': 0,
        'time_minutes': null,
        'remind_before': null,
      });
      await _insertReminders(txn, taskId, reminders);
      return taskId;
    });
    final task = await getTask(id);
    if (task != null) await TaskNotifications.syncTask(task);
    _bump();
  }

  Future<void> updateTask({
    required int id,
    required String title,
    required TaskSchedule schedule,
    required List<int> weekdays,
    required int targetPerDay,
    required List<TaskReminder> reminders,
    String? dueDay,
  }) async {
    _validateReminders(reminders);
    final existing = await getTask(id);
    final effectiveDueDay = schedule == TaskSchedule.once
        ? (dueDay ?? dayKey())
        : null;
    await _database.transaction((txn) async {
      await txn.update(
        'tasks',
        <String, Object?>{
          'title': title.trim(),
          'schedule': schedule.key,
          'weekdays': weekdays.isEmpty ? null : weekdays.join(','),
          'target_per_day': targetPerDay < 1 ? 1 : targetPerDay,
          'due_day': effectiveDueDay,
          'time_minutes': null,
          'remind_before': null,
        },
        where: 'id = ?',
        whereArgs: <Object?>[id],
      );
      await _replaceReminders(txn, id, reminders);
    });
    if (existing != null) {
      await TaskNotifications.cancelTask(id, task: existing);
    }
    final updated = await getTask(id);
    if (updated != null) {
      await TaskNotifications.syncTask(updated);
    }
    _bump();
  }

  Future<void> deleteTask(int id) async {
    await TaskNotifications.cancelTask(id, task: await getTask(id));
    await _database.transaction((txn) async {
      await txn.delete(
        'task_reminders',
        where: 'task_id = ?',
        whereArgs: <Object?>[id],
      );
      await txn.delete(
        'task_logs',
        where: 'task_id = ?',
        whereArgs: <Object?>[id],
      );
      await txn.delete('tasks', where: 'id = ?', whereArgs: <Object?>[id]);
    });
    _bump();
  }

  Future<void> setTaskCount(int taskId, String day, int count) async {
    final clamped = count < 0 ? 0 : count;
    await _database.insert('task_logs', <String, Object?>{
      'task_id': taskId,
      'day': day,
      'count': clamped,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
    if (day == dayKey()) {
      final task = await getTask(taskId);
      if (task != null) {
        await TaskNotifications.syncTask(task, completionCount: clamped);
      }
    }
    _bump();
  }

  Task _taskFromMap(Map<String, Object?> row, List<TaskReminder> reminders) {
    final rawWeekdays = row['weekdays'] as String?;
    final weekdays = (rawWeekdays == null || rawWeekdays.isEmpty)
        ? const <int>[]
        : rawWeekdays
              .split(',')
              .map((part) => int.tryParse(part.trim()))
              .whereType<int>()
              .toList();
    return Task(
      id: row['id'] as int,
      title: row['title'] as String,
      schedule: TaskSchedule.fromKey(row['schedule'] as String?),
      weekdays: weekdays,
      targetPerDay: (row['target_per_day'] as int?) ?? 1,
      dueDay: row['due_day'] as String?,
      createdAt: row['created_at'] as int,
      reminders: reminders,
    );
  }

  TaskReminder _reminderFromMap(Map<String, Object?> row) {
    return TaskReminder(
      id: row['id'] as int,
      timeMinutes: row['time_minutes'] as int,
      remindBefore: row['remind_before'] as int?,
    );
  }

  Map<int, List<TaskReminder>> _remindersByTask(
    List<Map<String, Object?>> rows,
  ) {
    final reminders = <int, List<TaskReminder>>{};
    for (final row in rows) {
      final taskId = row['task_id'] as int;
      reminders
          .putIfAbsent(taskId, () => <TaskReminder>[])
          .add(_reminderFromMap(row));
    }
    return reminders;
  }

  void _validateReminders(List<TaskReminder> reminders) {
    final times = <int>{};
    final ids = <int>{};
    for (final reminder in reminders) {
      if (reminder.id != null && !ids.add(reminder.id!)) {
        throw ArgumentError.value(
          reminder.id,
          'reminders',
          'A reminder cannot be included more than once.',
        );
      }
      if (reminder.timeMinutes < 0 || reminder.timeMinutes >= 24 * 60) {
        throw ArgumentError.value(
          reminder.timeMinutes,
          'timeMinutes',
          'Reminder time must be between 0 and 1439.',
        );
      }
      if (reminder.remindBefore != null &&
          reminder.remindBefore != 0 &&
          reminder.remindBefore != 15) {
        throw ArgumentError.value(
          reminder.remindBefore,
          'remindBefore',
          'Reminder offset must be 0, 15, or null.',
        );
      }
      if (!times.add(reminder.timeMinutes)) {
        throw ArgumentError.value(
          reminder.timeMinutes,
          'reminders',
          'A task cannot have duplicate reminder times.',
        );
      }
    }
  }

  Future<void> _insertReminders(
    DatabaseExecutor executor,
    int taskId,
    List<TaskReminder> reminders,
  ) async {
    for (final reminder in reminders) {
      await executor.insert('task_reminders', <String, Object?>{
        'task_id': taskId,
        'time_minutes': reminder.timeMinutes,
        'remind_before': reminder.remindBefore,
      });
    }
  }

  Future<void> _replaceReminders(
    Transaction txn,
    int taskId,
    List<TaskReminder> reminders,
  ) async {
    final existingRows = await txn.query(
      'task_reminders',
      columns: <String>['id'],
      where: 'task_id = ?',
      whereArgs: <Object?>[taskId],
    );
    final existingIds = existingRows.map((row) => row['id'] as int).toSet();
    final retainedIds = <int>{};
    for (final reminder in reminders) {
      final reminderId = reminder.id;
      if (reminderId != null) {
        if (!existingIds.contains(reminderId)) {
          throw ArgumentError.value(
            reminderId,
            'reminder.id',
            'Reminder does not belong to this task.',
          );
        }
        retainedIds.add(reminderId);
        await txn.update(
          'task_reminders',
          <String, Object?>{
            'time_minutes': reminder.timeMinutes,
            'remind_before': reminder.remindBefore,
          },
          where: 'id = ? AND task_id = ?',
          whereArgs: <Object?>[reminderId, taskId],
        );
      } else {
        await _insertReminders(txn, taskId, <TaskReminder>[reminder]);
      }
    }
    final removedIds = existingIds.difference(retainedIds);
    if (removedIds.isNotEmpty) {
      final placeholders = List<String>.filled(
        removedIds.length,
        '?',
      ).join(',');
      await txn.delete(
        'task_reminders',
        where: 'task_id = ? AND id IN ($placeholders)',
        whereArgs: <Object?>[taskId, ...removedIds],
      );
    }
  }

  CheckIn _fromMap(Map<String, Object?> row) {
    return CheckIn(
      id: row['id'] as int,
      text: row['text'] as String,
      mood: Mood.fromKey(row['mood'] as String?),
      createdAt: row['created_at'] as int,
      day: row['day'] as String,
    );
  }

  Future<void> _createSchema(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS checkins (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        text TEXT NOT NULL,
        mood TEXT,
        created_at INTEGER NOT NULL,
        day TEXT NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_checkins_day ON checkins(day)',
    );
    await db.execute(
      'CREATE TABLE IF NOT EXISTS settings (key TEXT PRIMARY KEY, value TEXT)',
    );
    await _createTaskTables(db);
  }

  Future<void> _createTaskTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS tasks (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        schedule TEXT NOT NULL,
        weekdays TEXT,
        target_per_day INTEGER NOT NULL DEFAULT 1,
        due_day TEXT,
        created_at INTEGER NOT NULL,
        archived INTEGER NOT NULL DEFAULT 0,
        time_minutes INTEGER,
        remind_before INTEGER
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS task_logs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        task_id INTEGER NOT NULL,
        day TEXT NOT NULL,
        count INTEGER NOT NULL DEFAULT 0,
        UNIQUE(task_id, day)
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_task_logs_day ON task_logs(day)',
    );
    await _createTaskReminderTables(db);
  }

  Future<void> _createTaskReminderTables(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS task_reminders (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        task_id INTEGER NOT NULL,
        time_minutes INTEGER NOT NULL,
        remind_before INTEGER
      )
    ''');
    await db.execute('''
      CREATE UNIQUE INDEX IF NOT EXISTS idx_task_reminders_unique_time
      ON task_reminders(task_id, time_minutes)
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_task_reminders_task ON task_reminders(task_id)',
    );
  }

  Future<void> _upgrade(Database db, int oldVersion, int newVersion) async {
    // Future migrations go here, guarded by oldVersion checks.
    // Never drop user data.
    if (oldVersion < 1) {
      await _createSchema(db);
    }
    if (oldVersion < 2) {
      await _createTaskTables(db);
    }
    if (oldVersion >= 2 && oldVersion < 3) {
      await db.execute('ALTER TABLE tasks ADD COLUMN time_minutes INTEGER');
      await db.execute('ALTER TABLE tasks ADD COLUMN remind_before INTEGER');
    }
    if (oldVersion < 4) {
      await _createTaskReminderTables(db);
      await db.execute('''
        INSERT OR IGNORE INTO task_reminders (
          task_id, time_minutes, remind_before
        )
        SELECT id, time_minutes, remind_before
        FROM tasks
        WHERE time_minutes BETWEEN 0 AND 1439
          AND (remind_before IS NULL OR remind_before IN (0, 15))
      ''');
    }
  }
}
