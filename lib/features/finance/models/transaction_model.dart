class FinanceTransaction {
  final int? id;
  final String type;
  final int amount;
  final String? category;
  final int accountId;
  final int? destinationAccountId;
  final DateTime transactionDate;
  final String? note;

  const FinanceTransaction({
    this.id,
    required this.type,
    required this.amount,
    this.category,
    required this.accountId,
    this.destinationAccountId,
    required this.transactionDate,
    this.note,
  });

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'type': type,
      'amount': amount,
      'category': category,
      'account_id': accountId,
      'destination_account_id': destinationAccountId,
      'transaction_date': transactionDate.toIso8601String(),
      'note': note,
    };
  }

  factory FinanceTransaction.fromMap(Map<String, Object?> map) {
    return FinanceTransaction(
      id: map['id'] as int?,
      type: map['type'] as String,
      amount: map['amount'] as int,
      category: map['category'] as String?,
      accountId: map['account_id'] as int,
      destinationAccountId: map['destination_account_id'] as int?,
      transactionDate: DateTime.parse(map['transaction_date'] as String),
      note: map['note'] as String?,
    );
  }
}
