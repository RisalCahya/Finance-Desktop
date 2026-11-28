import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_space/data/database/app_database.dart';
import 'package:my_space/features/projects/models/project_model.dart';
import 'package:my_space/features/projects/services/project_service.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  late Directory tempDirectory;
  late AppDatabase database;
  late ProjectService service;

  setUp(() async {
    tempDirectory = await Directory.systemTemp.createTemp(
      'my_personal_space_projects_test_',
    );
    database = AppDatabase.test(
      databaseFactory: databaseFactoryFfi,
      databasePath: p.join(tempDirectory.path, 'projects.db'),
    );
    service = ProjectService.test(database: database);
  });

  tearDown(() async {
    await database.close();
    if (await tempDirectory.exists()) {
      await tempDirectory.delete(recursive: true);
    }
  });

  test('creates project and computes progress from completed tasks', () async {
    final projectId = await service.saveProject(_project());
    final first = await service.saveTask(_task(projectId, title: 'Design'));
    await service.saveTask(
      _task(projectId, title: 'Build', status: TaskStatus.inProgress),
    );
    expect((await service.getProject(projectId))!.progress, 0);

    await service.updateTaskStatus(first, TaskStatus.done);
    expect((await service.getProject(projectId))!.progress, 50);
    await service.updateTaskStatus(first, TaskStatus.todo);
    expect((await service.getProject(projectId))!.progress, 0);
  });

  test('validates project dates and task status/priority', () async {
    await expectLater(
      service.saveProject(_project(name: ' ')),
      throwsArgumentError,
    );
    await expectLater(
      service.saveProject(
        _project(
          startDate: DateTime(2026, 8, 2),
          deadline: DateTime(2026, 8, 1),
        ),
      ),
      throwsArgumentError,
    );
    final projectId = await service.saveProject(_project());
    await expectLater(
      service.saveTask(_task(projectId, status: 'invalid')),
      throwsArgumentError,
    );
    await expectLater(
      service.saveTask(_task(projectId, priority: 'invalid')),
      throwsArgumentError,
    );
  });

  test('searches and filters projects and tasks', () async {
    final workId = await service.saveProject(
      _project(name: 'Website redesign', category: 'Work'),
    );
    final hobbyId = await service.saveProject(
      _project(name: 'Garden', category: 'Home'),
    );
    await service.saveTask(
      _task(workId, title: 'Design homepage', priority: TaskPriority.high),
    );
    await service.saveTask(
      _task(
        hobbyId,
        title: 'Buy seeds',
        status: TaskStatus.done,
        priority: TaskPriority.low,
      ),
    );

    expect(
      (await service.getProjects(query: 'website', category: 'Work')).single.id,
      workId,
    );
    expect(
      (await service.getTasks(
        workId,
        query: 'homepage',
        priority: TaskPriority.high,
      )).single.title,
      'Design homepage',
    );
    expect(
      (await service.getProjects(activeOnly: true))
          .map((project) => project.id),
      contains(workId),
    );
  });

  test('creates, completes, and deletes subtasks', () async {
    final projectId = await service.saveProject(_project());
    final taskId = await service.saveTask(_task(projectId));
    final subtaskId = await service.saveSubtask(
      ProjectSubtask(taskId: taskId, title: 'Draft copy'),
    );
    await service.setSubtaskCompleted(subtaskId, true);
    expect((await service.getSubtasks(taskId)).single.isCompleted, isTrue);

    await service.deleteTask(taskId);
    expect(await service.getSubtasks(taskId), isEmpty);
  });

  test('deletes project tasks and subtasks transactionally', () async {
    final projectId = await service.saveProject(_project());
    final taskId = await service.saveTask(_task(projectId));
    await service.saveSubtask(
      ProjectSubtask(taskId: taskId, title: 'Child item'),
    );
    await service.deleteProject(projectId);

    expect(await service.getProject(projectId), isNull);
    expect(await service.getTasks(projectId), isEmpty);
    expect(await service.getSubtasks(taskId), isEmpty);
  });
}

PersonalProject _project({
  String name = 'Personal project',
  String category = 'Personal',
  DateTime? startDate,
  DateTime? deadline,
}) {
  return PersonalProject(
    name: name,
    description: 'Project description.',
    category: category,
    startDate: startDate ?? DateTime(2026, 8, 1),
    deadline: deadline ?? DateTime(2026, 10, 1),
  );
}

ProjectTask _task(
  int projectId, {
  String title = 'Task',
  String status = TaskStatus.todo,
  String priority = TaskPriority.medium,
}) {
  return ProjectTask(
    projectId: projectId,
    title: title,
    description: 'Task details.',
    status: status,
    priority: priority,
  );
}
