import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../../data/database/app_database.dart';
import '../models/goal_model.dart';

class GoalService {
  GoalService._(this._database);

  GoalService.test({required AppDatabase database}) : this._(database);

  static final GoalService instance = GoalService._(AppDatabase.instance);

  final AppDatabase _database;

  Future<List<PersonalGoal>> getGoals({
    String? status,
    String query = '',
  }) async {
    final db = await _database.database;
    final where = <String>[];
    final args = <Object?>[];
    if (status != null) {
      where.add('status = ?');
      args.add(status);
    }
    if (query.trim().isNotEmpty) {
      where.add('(LOWER(title) LIKE ? OR LOWER(description) LIKE ?)');
      final value = '%${query.trim().toLowerCase()}%';
      args.addAll([value, value]);
    }
    final rows = await db.query(
      'goals',
      where: where.isEmpty ? null : where.join(' AND '),
      whereArgs: args,
      orderBy: 'created_at DESC, id DESC',
    );
    return rows.map(PersonalGoal.fromMap).toList();
  }

  Future<PersonalGoal?> getGoal(int id) async {
    final db = await _database.database;
    final rows = await db.query(
      'goals',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : PersonalGoal.fromMap(rows.single);
  }

  Future<int> saveGoal(PersonalGoal goal) async {
    _validateGoal(goal);
    final db = await _database.database;
    final now = DateTime.now().toIso8601String();
    return db.transaction<int>((txn) async {
      int id;
      int? previousProgress;
      if (goal.id == null) {
        id = await txn.insert('goals', {
          'title': goal.title.trim(),
          'description': _nullable(goal.description),
          'category': goal.category,
          'target_date': goal.targetDate?.toIso8601String(),
          'status': goal.status,
          'progress': goal.progress,
          'created_at': now,
          'updated_at': now,
        });
      } else {
        id = goal.id!;
        final existing = await txn.query(
          'goals',
          columns: ['progress'],
          where: 'id = ?',
          whereArgs: [id],
          limit: 1,
        );
        if (existing.isEmpty) {
          throw StateError('Goal tidak ditemukan.');
        }
        previousProgress = existing.single['progress'] as int;
        await txn.update(
          'goals',
          {
            'title': goal.title.trim(),
            'description': _nullable(goal.description),
            'category': goal.category,
            'target_date': goal.targetDate?.toIso8601String(),
            'status': goal.progress == 100
                ? GoalStatus.completed
                : goal.status,
            'progress': goal.progress,
            'updated_at': now,
          },
          where: 'id = ?',
          whereArgs: [id],
        );
      }
      if (previousProgress == null || previousProgress != goal.progress) {
        await txn.insert('goal_progress_history', {
          'goal_id': id,
          'progress': goal.progress,
          'note': goal.id == null ? 'Goal dibuat' : null,
          'achieved_at': now,
        });
      }
      return id;
    });
  }

  Future<void> updateProgress(int goalId, int progress, {String? note}) async {
    if (progress < 0 || progress > 100) {
      throw ArgumentError('Progress harus berada antara 0 dan 100.');
    }
    final db = await _database.database;
    await db.transaction<void>((txn) async {
      final rows = await txn.query(
        'goals',
        where: 'id = ?',
        whereArgs: [goalId],
        limit: 1,
      );
      if (rows.isEmpty) {
        throw StateError('Goal tidak ditemukan.');
      }
      final goal = PersonalGoal.fromMap(rows.single);
      if (goal.progress == progress) {
        return;
      }
      final status = progress == 100
          ? GoalStatus.completed
          : goal.status == GoalStatus.completed
          ? GoalStatus.inProgress
          : progress > 0 && goal.status == GoalStatus.notStarted
          ? GoalStatus.inProgress
          : goal.status;
      await txn.update(
        'goals',
        {
          'progress': progress,
          'status': status,
          'updated_at': DateTime.now().toIso8601String(),
        },
        where: 'id = ?',
        whereArgs: [goalId],
      );
      await txn.insert('goal_progress_history', {
        'goal_id': goalId,
        'progress': progress,
        'note': _nullable(note),
        'achieved_at': DateTime.now().toIso8601String(),
      });
    });
  }

  Future<void> deleteGoal(int id) async {
    final db = await _database.database;
    await db.transaction<void>((txn) async {
      await txn.delete(
        'goal_milestones',
        where: 'goal_id = ?',
        whereArgs: [id],
      );
      await txn.delete(
        'goal_progress_history',
        where: 'goal_id = ?',
        whereArgs: [id],
      );
      await txn.update(
        'habits',
        {'goal_id': null},
        where: 'goal_id = ?',
        whereArgs: [id],
      );
      final deleted = await txn.delete(
        'goals',
        where: 'id = ?',
        whereArgs: [id],
      );
      if (deleted == 0) {
        throw StateError('Goal tidak ditemukan.');
      }
    });
  }

  Future<List<GoalMilestone>> getMilestones(int goalId) async {
    final db = await _database.database;
    final rows = await db.query(
      'goal_milestones',
      where: 'goal_id = ?',
      whereArgs: [goalId],
      orderBy: 'sort_order ASC, id ASC',
    );
    return rows.map(GoalMilestone.fromMap).toList();
  }

  Future<int> saveMilestone(GoalMilestone milestone) async {
    if (milestone.title.trim().isEmpty) {
      throw ArgumentError('Judul milestone tidak boleh kosong.');
    }
    final db = await _database.database;
    if (milestone.id == null) {
      final row = await db.rawQuery(
        'SELECT COALESCE(MAX(sort_order), -1) AS value '
        'FROM goal_milestones WHERE goal_id = ?',
        [milestone.goalId],
      );
      return db.insert('goal_milestones', {
        'goal_id': milestone.goalId,
        'title': milestone.title.trim(),
        'due_date': milestone.dueDate?.toIso8601String(),
        'is_completed': 0,
        'completed_at': null,
        'sort_order': (row.single['value'] as int) + 1,
      });
    }
    await db.update(
      'goal_milestones',
      {
        'title': milestone.title.trim(),
        'due_date': milestone.dueDate?.toIso8601String(),
      },
      where: 'id = ? AND goal_id = ?',
      whereArgs: [milestone.id, milestone.goalId],
    );
    return milestone.id!;
  }

  Future<void> setMilestoneCompleted(int id, bool completed) async {
    final db = await _database.database;
    await db.update(
      'goal_milestones',
      {
        'is_completed': completed ? 1 : 0,
        'completed_at': completed ? DateTime.now().toIso8601String() : null,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> deleteMilestone(int id) async {
    final db = await _database.database;
    await db.delete('goal_milestones', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<GoalProgressEntry>> getProgressHistory(int goalId) async {
    final db = await _database.database;
    final rows = await db.query(
      'goal_progress_history',
      where: 'goal_id = ?',
      whereArgs: [goalId],
      orderBy: 'achieved_at DESC, id DESC',
    );
    return rows.map(GoalProgressEntry.fromMap).toList();
  }

  Future<List<Habit>> getHabits() async {
    final db = await _database.database;
    final rows = await db.query('habits', orderBy: 'is_active DESC, title ASC');
    return rows.map(Habit.fromMap).toList();
  }

  Future<int> saveHabit(Habit habit) async {
    if (habit.title.trim().isEmpty) {
      throw ArgumentError('Judul habit tidak boleh kosong.');
    }
    final db = await _database.database;
    if (habit.id == null) {
      return db.insert('habits', {
        'goal_id': habit.goalId,
        'title': habit.title.trim(),
        'description': _nullable(habit.description),
        'is_active': habit.isActive ? 1 : 0,
        'created_at': DateTime.now().toIso8601String(),
      });
    }
    await db.update(
      'habits',
      {
        'goal_id': habit.goalId,
        'title': habit.title.trim(),
        'description': _nullable(habit.description),
        'is_active': habit.isActive ? 1 : 0,
      },
      where: 'id = ?',
      whereArgs: [habit.id],
    );
    return habit.id!;
  }

  Future<void> deleteHabit(int id) async {
    final db = await _database.database;
    await db.transaction<void>((txn) async {
      await txn.delete('habit_logs', where: 'habit_id = ?', whereArgs: [id]);
      await txn.delete('habits', where: 'id = ?', whereArgs: [id]);
    });
  }

  Future<void> toggleHabitLog({
    required int habitId,
    required DateTime date,
    String? note,
  }) async {
    final db = await _database.database;
    final key = _dateKey(date);
    await db.transaction<void>((txn) async {
      final existing = await txn.query(
        'habit_logs',
        columns: ['id'],
        where: 'habit_id = ? AND log_date = ?',
        whereArgs: [habitId, key],
        limit: 1,
      );
      if (existing.isEmpty) {
        await txn.insert('habit_logs', {
          'habit_id': habitId,
          'log_date': key,
          'note': _nullable(note),
          'created_at': DateTime.now().toIso8601String(),
        }, conflictAlgorithm: ConflictAlgorithm.ignore);
      } else {
        await txn.delete(
          'habit_logs',
          where: 'habit_id = ? AND log_date = ?',
          whereArgs: [habitId, key],
        );
      }
    });
  }

  Future<List<HabitLog>> getHabitLogs(
    int habitId, {
    int limit = 60,
  }) async {
    final db = await _database.database;
    final rows = await db.query(
      'habit_logs',
      where: 'habit_id = ?',
      whereArgs: [habitId],
      orderBy: 'log_date DESC',
      limit: limit,
    );
    return rows.map(HabitLog.fromMap).toList();
  }

  Future<bool> isHabitLogged(int habitId, DateTime date) async {
    final db = await _database.database;
    final rows = await db.query(
      'habit_logs',
      columns: ['id'],
      where: 'habit_id = ? AND log_date = ?',
      whereArgs: [habitId, _dateKey(date)],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  void _validateGoal(PersonalGoal goal) {
    if (goal.title.trim().isEmpty) {
      throw ArgumentError('Judul goal tidak boleh kosong.');
    }
    if (!GoalCategory.values.contains(goal.category)) {
      throw ArgumentError('Kategori goal tidak valid.');
    }
    if (!GoalStatus.values.contains(goal.status)) {
      throw ArgumentError('Status goal tidak valid.');
    }
    if (goal.progress < 0 || goal.progress > 100) {
      throw ArgumentError('Progress goal harus antara 0 dan 100.');
    }
  }

  String? _nullable(String? value) {
    final normalized = value?.trim();
    return normalized == null || normalized.isEmpty ? null : normalized;
  }

  String _dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}
