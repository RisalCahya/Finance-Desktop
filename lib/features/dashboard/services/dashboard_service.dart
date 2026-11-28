import '../../../data/database/app_database.dart';
import '../models/dashboard_model.dart';

class DashboardService {
  DashboardService._(this._database);

  DashboardService.test({required AppDatabase database}) : this._(database);

  static final DashboardService instance = DashboardService._(
    AppDatabase.instance,
  );

  final AppDatabase _database;

  Future<DashboardData> load() async {
    final db = await _database.database;
    final now = DateTime.now();
    final monthStart = DateTime(now.year, now.month, 1);
    final nextMonth = DateTime(now.year, now.month + 1, 1);
    final todayStart = DateTime(now.year, now.month, now.day);
    final tomorrow = todayStart.add(const Duration(days: 1));

    final balanceRows = await db.rawQuery(
      'SELECT COALESCE(SUM(balance), 0) AS total FROM accounts',
    );
    final financeRows = await db.rawQuery(
      '''
      SELECT
        COALESCE(SUM(CASE WHEN type = 'income' THEN amount ELSE 0 END), 0)
          AS income,
        COALESCE(SUM(CASE WHEN type = 'expense' THEN amount ELSE 0 END), 0)
          AS expense
      FROM transactions
      WHERE transaction_date >= ? AND transaction_date < ?
      ''',
      [monthStart.toIso8601String(), nextMonth.toIso8601String()],
    );
    final journalRows = await db.query(
      'journal_entries',
      columns: ['title'],
      where: 'entry_at >= ? AND entry_at < ?',
      whereArgs: [todayStart.toIso8601String(), tomorrow.toIso8601String()],
      orderBy: 'entry_at DESC',
      limit: 1,
    );
    final goalRows = await db.query(
      'goals',
      columns: ['title', 'progress'],
      where: 'status != ?',
      whereArgs: ['completed'],
      orderBy: 'updated_at DESC',
      limit: 4,
    );
    final projectRows = await db.rawQuery(
      '''
      SELECT p.name,
             COUNT(t.id) AS task_count,
             COALESCE(SUM(CASE WHEN t.status = 'done' THEN 1 ELSE 0 END), 0)
               AS completed_count
      FROM projects p
      LEFT JOIN project_tasks t ON t.project_id = p.id
      GROUP BY p.id
      HAVING task_count = 0 OR completed_count < task_count
      ORDER BY p.updated_at DESC
      LIMIT 4
      ''',
    );
    final memoryRows = await db.query(
      'memories',
      columns: ['title', 'memory_date', 'location'],
      orderBy: 'memory_date DESC, id DESC',
      limit: 4,
    );
    final activityRows = await db.rawQuery(
      '''
      SELECT 'Finance' AS module, category AS title, transaction_date AS occurred_at
        FROM transactions
      UNION ALL
      SELECT 'Journal', title, created_at FROM journal_entries
      UNION ALL
      SELECT 'Memories', title, created_at FROM memories
      UNION ALL
      SELECT 'Goals', title, updated_at FROM goals
      UNION ALL
      SELECT 'Projects', name, updated_at FROM projects
      ORDER BY occurred_at DESC
      LIMIT 8
      ''',
    );

    return DashboardData(
      totalBalance: (balanceRows.single['total'] as int?) ?? 0,
      monthlyIncome: (financeRows.single['income'] as int?) ?? 0,
      monthlyExpense: (financeRows.single['expense'] as int?) ?? 0,
      todayJournalTitle: journalRows.isEmpty
          ? null
          : journalRows.single['title'] as String,
      activeGoals: goalRows
          .map(
            (row) => DashboardGoal(
              title: row['title'] as String,
              progress: row['progress'] as int,
            ),
          )
          .toList(),
      activeProjects: projectRows.map((row) {
        final count = row['task_count'] as int;
        final completed = row['completed_count'] as int;
        return DashboardProject(
          name: row['name'] as String,
          progress: count == 0 ? 0 : completed / count * 100,
        );
      }).toList(),
      recentMemories: memoryRows
          .map(
            (row) => DashboardMemory(
              title: row['title'] as String,
              memoryDate: DateTime.parse(row['memory_date'] as String),
              location: row['location'] as String?,
            ),
          )
          .toList(),
      recentActivities: activityRows
          .where((row) => row['occurred_at'] != null)
          .map(
            (row) => RecentActivityItem(
              module: row['module'] as String,
              title: (row['title'] as String?) ?? 'Aktivitas',
              occurredAt: DateTime.parse(row['occurred_at'] as String),
            ),
          )
          .toList(),
    );
  }
}
