import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_space/data/database/app_database.dart';
import 'package:my_space/features/goals/models/goal_model.dart';
import 'package:my_space/features/goals/services/goal_service.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  late Directory tempDirectory;
  late AppDatabase database;
  late GoalService service;

  setUp(() async {
    tempDirectory = await Directory.systemTemp.createTemp(
      'my_personal_space_goals_test_',
    );
    database = AppDatabase.test(
      databaseFactory: databaseFactoryFfi,
      databasePath: p.join(tempDirectory.path, 'goals.db'),
    );
    service = GoalService.test(database: database);
  });

  tearDown(() async {
    await database.close();
    if (await tempDirectory.exists()) {
      await tempDirectory.delete(recursive: true);
    }
  });

  test(
    'creates, updates, and completes a goal with progress history',
    () async {
      final id = await service.saveGoal(_goal(progress: 0));
      expect((await service.getGoal(id))!.status, GoalStatus.notStarted);

      await service.updateProgress(id, 40, note: 'First milestone reached');
      var goal = (await service.getGoal(id))!;
      expect(goal.progress, 40);
      expect(goal.status, GoalStatus.inProgress);

      await service.updateProgress(id, 100, note: 'Achieved');
      goal = (await service.getGoal(id))!;
      expect(goal.status, GoalStatus.completed);
      expect((await service.getProgressHistory(id)).length, 3);
    },
  );

  test('validates goal inputs and progress ranges', () async {
    await expectLater(service.saveGoal(_goal(title: ' ')), throwsArgumentError);
    await expectLater(
      service.saveGoal(_goal(category: 'invalid')),
      throwsArgumentError,
    );
    await expectLater(
      service.saveGoal(_goal(status: 'invalid')),
      throwsArgumentError,
    );
    await expectLater(
      service.saveGoal(_goal(progress: 101)),
      throwsArgumentError,
    );
    final id = await service.saveGoal(_goal());
    await expectLater(service.updateProgress(id, -1), throwsArgumentError);
  });

  test('manages milestones and keeps completion state', () async {
    final goalId = await service.saveGoal(_goal());
    final milestoneId = await service.saveMilestone(
      GoalMilestone(
        goalId: goalId,
        title: 'Prepare plan',
        dueDate: DateTime(2026, 7, 1),
      ),
    );
    await service.setMilestoneCompleted(milestoneId, true);

    final milestone = (await service.getMilestones(goalId)).single;
    expect(milestone.isCompleted, isTrue);
    expect(milestone.completedAt, isNotNull);
    await service.deleteMilestone(milestoneId);
    expect(await service.getMilestones(goalId), isEmpty);
  });

  test('logs each habit once per date and toggles the daily record', () async {
    final habitId = await service.saveHabit(
      const Habit(title: 'Read', description: 'Read for 20 minutes'),
    );
    final date = DateTime(2026, 7, 10);
    await service.toggleHabitLog(habitId: habitId, date: date);
    expect(await service.isHabitLogged(habitId, date), isTrue);
    expect(await service.getHabitLogs(habitId), hasLength(1));

    await service.toggleHabitLog(habitId: habitId, date: date);
    expect(await service.isHabitLogged(habitId, date), isFalse);
    expect(await service.getHabitLogs(habitId), isEmpty);
  });

  test(
    'deleting a goal preserves linked habits and removes goal history',
    () async {
      final goalId = await service.saveGoal(_goal());
      final habitId = await service.saveHabit(
        Habit(goalId: goalId, title: 'Practice daily'),
      );
      await service.saveMilestone(
        GoalMilestone(goalId: goalId, title: 'First week'),
      );

      await service.deleteGoal(goalId);

      expect(await service.getGoal(goalId), isNull);
      expect((await service.getHabits()).single.id, habitId);
      expect((await service.getHabits()).single.goalId, isNull);
      expect(await service.getProgressHistory(goalId), isEmpty);
      expect(await service.getMilestones(goalId), isEmpty);
    },
  );
}

PersonalGoal _goal({
  String title = 'Build a routine',
  String category = GoalCategory.personal,
  String status = GoalStatus.notStarted,
  int progress = 0,
}) {
  return PersonalGoal(
    title: title,
    description: 'A consistent personal target.',
    category: category,
    targetDate: DateTime(2026, 12, 1),
    status: status,
    progress: progress,
  );
}
