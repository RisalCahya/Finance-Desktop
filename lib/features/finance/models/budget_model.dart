class FinanceBudget {
  final int? id;
  final String category;
  final int amount;
  final int month;
  final int year;

  const FinanceBudget({
    this.id,
    required this.category,
    required this.amount,
    required this.month,
    required this.year,
  });

  factory FinanceBudget.fromMap(Map<String, Object?> map) {
    return FinanceBudget(
      id: map['id'] as int?,
      category: map['category'] as String,
      amount: map['amount'] as int,
      month: map['month'] as int,
      year: map['year'] as int,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'category': category,
      'amount': amount,
      'month': month,
      'year': year,
    };
  }
}
