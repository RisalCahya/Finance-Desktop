import '../../../data/database/app_database.dart';
import '../models/budget_model.dart';

import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class BudgetService {
  BudgetService._();

  static final BudgetService instance = BudgetService._();

  Future<List<FinanceBudget>> getBudgets({
    required int month,
    required int year,
  }) async {
    final db = await AppDatabase.instance.database;

    final result = await db.query(
      'budgets',
      where: 'month = ? AND year = ?',
      whereArgs: [month, year],
      orderBy: 'category ASC',
    );

    return result.map(FinanceBudget.fromMap).toList();
  }

  Future<void> saveBudget(FinanceBudget budget) async {
    if (budget.category.trim().isEmpty || budget.amount <= 0) {
      throw ArgumentError('Kategori dan nominal budget harus valid.');
    }

    final db = await AppDatabase.instance.database;

    await db.insert(
      'budgets',
      budget.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteBudget(int id) async {
    final db = await AppDatabase.instance.database;

    await db.delete('budgets', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> getUsedAmount({
    required String category,
    required int month,
    required int year,
  }) async {
    final db = await AppDatabase.instance.database;

    final result = await db.rawQuery(
      '''
      SELECT COALESCE(SUM(amount), 0) AS total
      FROM transactions
      WHERE type = 'expense'
        AND category = ?
        AND strftime('%m', transaction_date) = ?
        AND strftime('%Y', transaction_date) = ?
      ''',
      [category, month.toString().padLeft(2, '0'), year.toString()],
    );

    return (result.first['total'] as int?) ?? 0;
  }
}
