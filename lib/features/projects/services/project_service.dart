import '../../../data/database/app_database.dart';
import '../models/project_model.dart';

class ProjectService {
  ProjectService._(this._database);

  ProjectService.test({required AppDatabase database}) : this._(database);

  static final ProjectService instance = ProjectService._(AppDatabase.instance);

  final AppDatabase _database;

  Future<List<PersonalProject>> getProjects({
    String query = '',
    String? category,
    bool activeOnly = false,
  }) async {
    final db = await _database.database;
    final where = <String>[];
    final args = <Object?>[];
    if (query.trim().isNotEmpty) {
      where.add('(LOWER(p.name) LIKE ? OR LOWER(p.description) LIKE ?)');
      final value = '%${query.trim().toLowerCase()}%';
      args.addAll([value, value]);
    }
    if (category != null) {
      where.add('p.category = ?');
      args.add(category);
    }
    if (activeOnly) {
      where.add('''
        (EXISTS (
           SELECT 1 FROM project_tasks active_task
           WHERE active_task.project_id = p.id
             AND active_task.status != ?
         ) OR NOT EXISTS (
           SELECT 1 FROM project_tasks any_task
           WHERE any_task.project_id = p.id
         ))
      ''');
      args.add(TaskStatus.done);
    }
    final rows = await db.rawQuery(
      '''
      SELECT p.*,
             COUNT(t.id) AS task_count,
             COALESCE(SUM(CASE WHEN t.status = '${TaskStatus.done}' THEN 1 ELSE 0 END), 0)
               AS completed_task_count
      FROM projects p
      LEFT JOIN project_tasks t ON t.project_id = p.id
      ${where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}'}
      GROUP BY p.id
      ORDER BY p.created_at DESC, p.id DESC
      ''',
      args,
    );
    return rows.map(PersonalProject.fromMap).toList();
  }

  Future<PersonalProject?> getProject(int id) async {
    final db = await _database.database;
    final rows = await db.rawQuery(
      '''
      SELECT p.*,
             COUNT(t.id) AS task_count,
             COALESCE(SUM(CASE WHEN t.status = '${TaskStatus.done}' THEN 1 ELSE 0 END), 0)
               AS completed_task_count
      FROM projects p
      LEFT JOIN project_tasks t ON t.project_id = p.id
      WHERE p.id = ?
      GROUP BY p.id
      ''',
      [id],
    );
    return rows.isEmpty ? null : PersonalProject.fromMap(rows.single);
  }

  Future<int> saveProject(PersonalProject project) async {
    _validateProject(project);
    final db = await _database.database;
    final now = DateTime.now().toIso8601String();
    if (project.id == null) {
      return db.insert('projects', {
        'name': project.name.trim(),
        'description': _nullable(project.description),
        'category': project.category.trim(),
        'start_date': project.startDate.toIso8601String(),
        'deadline': project.deadline?.toIso8601String(),
        'created_at': now,
        'updated_at': now,
      });
    }
    final updated = await db.update(
      'projects',
      {
        'name': project.name.trim(),
        'description': _nullable(project.description),
        'category': project.category.trim(),
        'start_date': project.startDate.toIso8601String(),
        'deadline': project.deadline?.toIso8601String(),
        'updated_at': now,
      },
      where: 'id = ?',
      whereArgs: [project.id],
    );
    if (updated == 0) {
      throw StateError('Project tidak ditemukan.');
    }
    return project.id!;
  }

  Future<void> deleteProject(int id) async {
    final db = await _database.database;
    await db.transaction<void>((txn) async {
      final tasks = await txn.query(
        'project_tasks',
        columns: ['id'],
        where: 'project_id = ?',
        whereArgs: [id],
      );
      for (final task in tasks) {
        await txn.delete(
          'project_subtasks',
          where: 'task_id = ?',
          whereArgs: [task['id']],
        );
      }
      await txn.delete(
        'project_tasks',
        where: 'project_id = ?',
        whereArgs: [id],
      );
      final deleted = await txn.delete(
        'projects',
        where: 'id = ?',
        whereArgs: [id],
      );
      if (deleted == 0) {
        throw StateError('Project tidak ditemukan.');
      }
    });
  }

  Future<List<ProjectTask>> getTasks(
    int projectId, {
    String? status,
    String? priority,
    String query = '',
  }) async {
    final db = await _database.database;
    final where = <String>['project_id = ?'];
    final args = <Object?>[projectId];
    if (status != null) {
      where.add('status = ?');
      args.add(status);
    }
    if (priority != null) {
      where.add('priority = ?');
      args.add(priority);
    }
    if (query.trim().isNotEmpty) {
      where.add('(LOWER(title) LIKE ? OR LOWER(description) LIKE ?)');
      final value = '%${query.trim().toLowerCase()}%';
      args.addAll([value, value]);
    }
    final rows = await db.query(
      'project_tasks',
      where: where.join(' AND '),
      whereArgs: args,
      orderBy: 'status ASC, sort_order ASC, id ASC',
    );
    return rows.map(ProjectTask.fromMap).toList();
  }

  Future<int> saveTask(ProjectTask task) async {
    _validateTask(task);
    final db = await _database.database;
    final now = DateTime.now().toIso8601String();
    if (task.id == null) {
      final rows = await db.rawQuery(
        'SELECT COALESCE(MAX(sort_order), -1) AS value '
        'FROM project_tasks WHERE project_id = ? AND status = ?',
        [task.projectId, task.status],
      );
      return db.insert('project_tasks', {
        'project_id': task.projectId,
        'title': task.title.trim(),
        'description': _nullable(task.description),
        'status': task.status,
        'priority': task.priority,
        'due_date': task.dueDate?.toIso8601String(),
        'sort_order': (rows.single['value'] as int) + 1,
        'completed_at': task.status == TaskStatus.done ? now : null,
        'created_at': now,
        'updated_at': now,
      });
    }
    await db.update(
      'project_tasks',
      {
        'title': task.title.trim(),
        'description': _nullable(task.description),
        'priority': task.priority,
        'due_date': task.dueDate?.toIso8601String(),
        'updated_at': now,
      },
      where: 'id = ? AND project_id = ?',
      whereArgs: [task.id, task.projectId],
    );
    return task.id!;
  }

  Future<void> updateTaskStatus(int taskId, String status) async {
    if (!TaskStatus.values.contains(status)) {
      throw ArgumentError('Status task tidak valid.');
    }
    final db = await _database.database;
    await db.transaction<void>((txn) async {
      final rows = await txn.query(
        'project_tasks',
        columns: ['project_id', 'status'],
        where: 'id = ?',
        whereArgs: [taskId],
        limit: 1,
      );
      if (rows.isEmpty) {
        throw StateError('Task tidak ditemukan.');
      }
      final orderRows = await txn.rawQuery(
        'SELECT COALESCE(MAX(sort_order), -1) AS value '
        'FROM project_tasks WHERE project_id = ? AND status = ?',
        [rows.single['project_id'], status],
      );
      await txn.update(
        'project_tasks',
        {
          'status': status,
          'sort_order': (orderRows.single['value'] as int) + 1,
          'completed_at': status == TaskStatus.done
              ? DateTime.now().toIso8601String()
              : null,
          'updated_at': DateTime.now().toIso8601String(),
        },
        where: 'id = ?',
        whereArgs: [taskId],
      );
    });
  }

  Future<void> deleteTask(int id) async {
    final db = await _database.database;
    await db.transaction<void>((txn) async {
      await txn.delete(
        'project_subtasks',
        where: 'task_id = ?',
        whereArgs: [id],
      );
      final deleted = await txn.delete(
        'project_tasks',
        where: 'id = ?',
        whereArgs: [id],
      );
      if (deleted == 0) {
        throw StateError('Task tidak ditemukan.');
      }
    });
  }

  Future<List<ProjectSubtask>> getSubtasks(int taskId) async {
    final db = await _database.database;
    final rows = await db.query(
      'project_subtasks',
      where: 'task_id = ?',
      whereArgs: [taskId],
      orderBy: 'sort_order ASC, id ASC',
    );
    return rows.map(ProjectSubtask.fromMap).toList();
  }

  Future<int> saveSubtask(ProjectSubtask subtask) async {
    if (subtask.title.trim().isEmpty) {
      throw ArgumentError('Judul subtask tidak boleh kosong.');
    }
    final db = await _database.database;
    if (subtask.id == null) {
      final rows = await db.rawQuery(
        'SELECT COALESCE(MAX(sort_order), -1) AS value '
        'FROM project_subtasks WHERE task_id = ?',
        [subtask.taskId],
      );
      return db.insert('project_subtasks', {
        'task_id': subtask.taskId,
        'title': subtask.title.trim(),
        'is_completed': 0,
        'sort_order': (rows.single['value'] as int) + 1,
      });
    }
    await db.update(
      'project_subtasks',
      {
        'title': subtask.title.trim(),
        'is_completed': subtask.isCompleted ? 1 : 0,
      },
      where: 'id = ? AND task_id = ?',
      whereArgs: [subtask.id, subtask.taskId],
    );
    return subtask.id!;
  }

  Future<void> setSubtaskCompleted(int id, bool completed) async {
    final db = await _database.database;
    await db.update(
      'project_subtasks',
      {'is_completed': completed ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> deleteSubtask(int id) async {
    final db = await _database.database;
    await db.delete('project_subtasks', where: 'id = ?', whereArgs: [id]);
  }

  void _validateProject(PersonalProject project) {
    if (project.name.trim().isEmpty || project.category.trim().isEmpty) {
      throw ArgumentError('Nama dan kategori project tidak boleh kosong.');
    }
    if (project.deadline != null &&
        project.deadline!.isBefore(project.startDate)) {
      throw ArgumentError('Deadline tidak boleh sebelum tanggal mulai.');
    }
  }

  void _validateTask(ProjectTask task) {
    if (task.title.trim().isEmpty) {
      throw ArgumentError('Judul task tidak boleh kosong.');
    }
    if (!TaskStatus.values.contains(task.status)) {
      throw ArgumentError('Status task tidak valid.');
    }
    if (!TaskPriority.values.contains(task.priority)) {
      throw ArgumentError('Prioritas task tidak valid.');
    }
  }

  String? _nullable(String? value) {
    final normalized = value?.trim();
    return normalized == null || normalized.isEmpty ? null : normalized;
  }
}
