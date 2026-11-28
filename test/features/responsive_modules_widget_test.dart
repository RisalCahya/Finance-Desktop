import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_space/data/database/app_database.dart';
import 'package:my_space/features/goals/models/goal_model.dart';
import 'package:my_space/features/goals/screens/goals_overview.dart';
import 'package:my_space/features/goals/services/goal_service.dart';
import 'package:my_space/features/projects/models/project_model.dart';
import 'package:my_space/features/projects/screens/projects_overview.dart';
import 'package:my_space/features/projects/services/project_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  testWidgets('Goals and Projects fit a compact desktop viewport', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(640, 480));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final database = AppDatabase.test(
      databaseFactory: databaseFactoryFfi,
      databasePath: 'build/test/responsive-modules.db',
    );
    addTearDown(database.close);

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(),
        home: Scaffold(body: GoalsOverview(service: _GoalFixture(database))),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text('Goals'), findsWidgets);
    expect(find.text('Belum ada goal'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(),
        home: Scaffold(
          body: ProjectsOverview(service: _ProjectFixture(database)),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text('Projects'), findsOneWidget);
    expect(find.text('Belum ada project'), findsOneWidget);
  });
}

class _GoalFixture extends GoalService {
  _GoalFixture(AppDatabase database) : super.test(database: database);

  @override
  Future<List<PersonalGoal>> getGoals({
    String? status,
    String query = '',
  }) async => const [];

  @override
  Future<List<Habit>> getHabits() async => const [];
}

class _ProjectFixture extends ProjectService {
  _ProjectFixture(AppDatabase database) : super.test(database: database);

  @override
  Future<List<PersonalProject>> getProjects({
    String query = '',
    String? category,
    bool activeOnly = false,
  }) async => const [];
}
