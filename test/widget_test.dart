import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_space/data/database/app_database.dart';
import 'package:my_space/features/dashboard/models/dashboard_model.dart';
import 'package:my_space/features/dashboard/services/dashboard_service.dart';
import 'package:my_space/main.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  testWidgets('My Personal Space dashboard renders', (
    WidgetTester tester,
  ) async {
    final service = _DashboardFixture(
      database: AppDatabase.test(
        databaseFactory: databaseFactoryFfi,
        databasePath: 'build/test/unused-dashboard.db',
      ),
    );
    await tester.pumpWidget(MyPersonalSpace(dashboardService: service));
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('MY SPACE'), findsOneWidget);
    expect(find.text('Good morning 👋'), findsOneWidget);
    expect(find.text('Tulis Jurnal'), findsOneWidget);
  });

  testWidgets('dashboard layout fits a compact desktop viewport', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(640, 480));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final service = _DashboardFixture(
      database: AppDatabase.test(
        databaseFactory: databaseFactoryFfi,
        databasePath: 'build/test/unused-dashboard-compact.db',
      ),
    );
    await tester.pumpWidget(MyPersonalSpace(dashboardService: service));
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('MY SPACE'), findsOneWidget);
    expect(find.text('Good morning 👋'), findsOneWidget);
    expect(find.text('Personal Workspace'), findsOneWidget);
  });
}

class _DashboardFixture extends DashboardService {
  _DashboardFixture({required super.database}) : super.test();

  @override
  Future<DashboardData> load() async {
    return const DashboardData(
      totalBalance: 0,
      monthlyIncome: 0,
      monthlyExpense: 0,
      todayJournalTitle: null,
      activeGoals: [],
      activeProjects: [],
      recentMemories: [],
      recentActivities: [],
    );
  }
}
