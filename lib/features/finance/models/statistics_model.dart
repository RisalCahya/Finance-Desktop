class FinanceSummary {
  final int income;
  final int expense;

  const FinanceSummary({this.income = 0, this.expense = 0});

  static const empty = FinanceSummary();

  int get balance => income - expense;
}

class MonthlyFinanceSummary {
  final int month;
  final int year;
  final FinanceSummary summary;

  const MonthlyFinanceSummary({
    required this.month,
    required this.year,
    required this.summary,
  });

  int get income => summary.income;
  int get expense => summary.expense;
  int get balance => summary.balance;
}

class CategoryExpense {
  final String category;
  final int total;
  final int transactionCount;

  /// Persentase terhadap total pengeluaran periode (0-100).
  final double percentage;

  const CategoryExpense({
    required this.category,
    required this.total,
    required this.transactionCount,
    required this.percentage,
  });
}

class FinanceStatistics {
  final DateTime startDate;
  final DateTime endDate;
  final FinanceSummary summary;
  final List<CategoryExpense> expenseByCategory;

  const FinanceStatistics({
    required this.startDate,
    required this.endDate,
    required this.summary,
    required this.expenseByCategory,
  });

  int get income => summary.income;
  int get expense => summary.expense;
  int get balance => summary.balance;
}
