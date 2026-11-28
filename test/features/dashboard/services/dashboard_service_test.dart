import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_space/data/database/app_database.dart';
import 'package:my_space/features/dashboard/services/dashboard_service.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  test(
    'loads Finance, Journal, Goals, Projects, and Memories summary',
    () async {
      final tempDirectory = await Directory.systemTemp.createTemp(
        'my_personal_space_dashboard_test_',
      );
      addTearDown(() async {
        if (await tempDirectory.exists()) {
          await tempDirectory.delete(recursive: true);
        }
      });
      final database = AppDatabase.test(
        databaseFactory: databaseFactoryFfi,
        databasePath: p.join(tempDirectory.path, 'dashboard.db'),
      );
      addTearDown(database.close);
      final db = await database.database;
      final now = DateTime.now();
      final timestamp = now.toIso8601String();
      await db.insert('accounts', {
        'name': 'Main',
        'type': 'Bank',
        'balance': 350000,
      });
      final accountId = (await db.query('accounts')).single['id'] as int;
      await db.insert('transactions', {
        'type': 'income',
        'amount': 1000000,
        'category': 'Salary',
        'account_id': accountId,
        'transaction_date': DateTime(now.year, now.month, 2).toIso8601String(),
      });
      await db.insert('transactions', {
        'type': 'expense',
        'amount': 200000,
        'category': 'Food',
        'account_id': accountId,
        'transaction_date': DateTime(now.year, now.month, 3).toIso8601String(),
      });
      await db.insert('journal_entries', {
        'title': 'Today reflection',
        'content': 'A good day.',
        'entry_at': DateTime(now.year, now.month, now.day, 9).toIso8601String(),
        'mood': 'calm',
        'category': 'personal',
        'created_at': timestamp,
        'updated_at': timestamp,
      });
      await db.insert('goals', {
        'title': 'Read more',
        'category': 'learning',
        'status': 'in_progress',
        'progress': 40,
        'created_at': timestamp,
        'updated_at': timestamp,
      });
      final projectId = await db.insert('projects', {
        'name': 'Website',
        'category': 'Personal',
        'start_date': timestamp,
        'created_at': timestamp,
        'updated_at': timestamp,
      });
      await db.insert('project_tasks', {
        'project_id': projectId,
        'title': 'Design',
        'status': 'done',
        'priority': 'high',
        'sort_order': 0,
        'completed_at': timestamp,
        'created_at': timestamp,
        'updated_at': timestamp,
      });
      await db.insert('project_tasks', {
        'project_id': projectId,
        'title': 'Build',
        'status': 'in_progress',
        'priority': 'high',
        'sort_order': 1,
        'created_at': timestamp,
        'updated_at': timestamp,
      });
      await db.insert('memories', {
        'title': 'Family lunch',
        'story': 'A nice day.',
        'memory_date': DateTime(now.year, now.month, now.day).toIso8601String(),
        'location': 'Home',
        'category': 'family',
        'is_favorite': 0,
        'created_at': timestamp,
        'updated_at': timestamp,
      });

      final data = await DashboardService.test(database: database).load();

      expect(data.totalBalance, 350000);
      expect(data.monthlyIncome, 1000000);
      expect(data.monthlyExpense, 200000);
      expect(data.todayJournalTitle, 'Today reflection');
      expect(data.activeGoals.single.progress, 40);
      expect(data.activeProjects.single.progress, 50);
      expect(data.recentMemories.single.title, 'Family lunch');
      expect(data.recentActivities, isNotEmpty);
    },
  );
}
