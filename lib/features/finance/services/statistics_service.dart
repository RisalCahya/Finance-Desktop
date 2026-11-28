import '../../../data/database/app_database.dart';
import '../models/statistics_model.dart';

class StatisticsService {
  StatisticsService._(this._database);

  StatisticsService.test({required AppDatabase database}) : this._(database);

  static final StatisticsService instance = StatisticsService._(
    AppDatabase.instance,
  );

  final AppDatabase _database;

  static const uncategorizedLabel = 'Tanpa Kategori';

  /// Total pemasukan dan pengeluaran pada satu bulan.
  Future<FinanceSummary> getMonthlySummary({
    required int month,
    required int year,
  }) {
    _validateMonth(month);
    return getSummaryByRange(
      startDate: DateTime(year, month, 1),
      endDate: DateTime(year, month + 1, 0),
    );
  }

  /// Total pemasukan dan pengeluaran pada satu tahun.
  Future<FinanceSummary> getYearlySummary({required int year}) {
    return getSummaryByRange(
      startDate: DateTime(year, 1, 1),
      endDate: DateTime(year, 12, 31),
    );
  }

  /// Ringkasan untuk setiap bulan (selalu 12 item, bulan kosong bernilai 0).
  Future<List<MonthlyFinanceSummary>> getMonthlySummaries({
    required int year,
  }) async {
    final db = await _database.database;

    final rows = await db.rawQuery(
      '''
      SELECT CAST(strftime('%m', transaction_date) AS INTEGER) AS month,
             $_incomeSum AS income,
             $_expenseSum AS expense
      FROM transactions
      WHERE type IN ('income', 'expense')
        AND transaction_date >= ?
        AND transaction_date < ?
      GROUP BY month
      ''',
      [
        _formatDate(DateTime(year, 1, 1)),
        _formatDate(DateTime(year + 1, 1, 1)),
      ],
    );

    final byMonth = {
      for (final row in rows) row['month'] as int: _summaryFromRow(row),
    };

    return List.generate(12, (index) {
      final month = index + 1;
      return MonthlyFinanceSummary(
        month: month,
        year: year,
        summary: byMonth[month] ?? FinanceSummary.empty,
      );
    });
  }

  /// Pengeluaran per kategori pada rentang tanggal (inklusif), terbesar dulu.
  Future<List<CategoryExpense>> getExpenseByCategory({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final db = await _database.database;
    final range = _range(startDate, endDate);

    final rows = await db.rawQuery(
      '''
      SELECT COALESCE(NULLIF(TRIM(category), ''), ?) AS category,
             COALESCE(SUM(amount), 0) AS total,
             COUNT(*) AS count
      FROM transactions
      WHERE type = 'expense'
        AND transaction_date >= ?
        AND transaction_date < ?
      GROUP BY 1
      ORDER BY total DESC, category ASC
      ''',
      [uncategorizedLabel, range.start, range.end],
    );

    final grandTotal = rows.fold<int>(
      0,
      (sum, row) => sum + ((row['total'] as int?) ?? 0),
    );

    return rows.map((row) {
      final total = (row['total'] as int?) ?? 0;
      return CategoryExpense(
        category: row['category'] as String,
        total: total,
        transactionCount: (row['count'] as int?) ?? 0,
        percentage: grandTotal == 0 ? 0 : total / grandTotal * 100,
      );
    }).toList();
  }

  /// Ringkasan pemasukan dan pengeluaran pada rentang tanggal (inklusif).
  Future<FinanceSummary> getSummaryByRange({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final db = await _database.database;
    final range = _range(startDate, endDate);

    final rows = await db.rawQuery(
      '''
      SELECT $_incomeSum AS income,
             $_expenseSum AS expense
      FROM transactions
      WHERE type IN ('income', 'expense')
        AND transaction_date >= ?
        AND transaction_date < ?
      ''',
      [range.start, range.end],
    );

    return rows.isEmpty ? FinanceSummary.empty : _summaryFromRow(rows.first);
  }

  /// Statistik lengkap (ringkasan + kategori) pada rentang tanggal.
  Future<FinanceStatistics> getStatisticsByRange({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final summary = await getSummaryByRange(
      startDate: startDate,
      endDate: endDate,
    );
    final categories = await getExpenseByCategory(
      startDate: startDate,
      endDate: endDate,
    );

    return FinanceStatistics(
      startDate: _dateOnly(startDate),
      endDate: _dateOnly(endDate),
      summary: summary,
      expenseByCategory: categories,
    );
  }

  Future<FinanceStatistics> getMonthlyStatistics({
    required int month,
    required int year,
  }) {
    _validateMonth(month);
    return getStatisticsByRange(
      startDate: DateTime(year, month, 1),
      endDate: DateTime(year, month + 1, 0),
    );
  }

  Future<FinanceStatistics> getYearlyStatistics({required int year}) {
    return getStatisticsByRange(
      startDate: DateTime(year, 1, 1),
      endDate: DateTime(year, 12, 31),
    );
  }

  // Transfer sengaja dikecualikan: hanya type income/expense yang dihitung.
  static const _incomeSum =
      "COALESCE(SUM(CASE WHEN type = 'income' THEN amount END), 0)";
  static const _expenseSum =
      "COALESCE(SUM(CASE WHEN type = 'expense' THEN amount END), 0)";

  FinanceSummary _summaryFromRow(Map<String, Object?> row) {
    return FinanceSummary(
      income: (row['income'] as int?) ?? 0,
      expense: (row['expense'] as int?) ?? 0,
    );
  }

  // Tanggal disimpan sebagai ISO-8601, sehingga perbandingan string valid.
  // Batas akhir eksklusif pada awal hari berikutnya agar seluruh hari akhir
  // ikut terhitung.
  ({String start, String end}) _range(DateTime startDate, DateTime endDate) {
    final start = _dateOnly(startDate);
    final end = _dateOnly(endDate);

    if (end.isBefore(start)) {
      throw ArgumentError('Tanggal akhir tidak boleh sebelum tanggal awal.');
    }

    return (
      start: _formatDate(start),
      end: _formatDate(DateTime(end.year, end.month, end.day + 1)),
    );
  }

  DateTime _dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  String _formatDate(DateTime date) => date.toIso8601String();

  void _validateMonth(int month) {
    if (month < 1 || month > 12) {
      throw ArgumentError('Bulan harus antara 1 dan 12.');
    }
  }
}
