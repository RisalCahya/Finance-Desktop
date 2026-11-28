import '../../../data/database/app_database.dart';
import '../models/transaction_model.dart';

class FinanceTransactionService {
  FinanceTransactionService._(this._database);

  FinanceTransactionService.test({required AppDatabase database})
    : this._(database);

  static final FinanceTransactionService instance = FinanceTransactionService._(
    AppDatabase.instance,
  );

  final AppDatabase _database;

  Future<int> addTransaction(FinanceTransaction transaction) async {
    _validateTransaction(transaction);

    final db = await _database.database;

    return db.transaction<int>((txn) async {
      await _applyBalanceChange(txn, transaction);
      return txn.insert(
        'transactions',
        transaction.toMap()..remove('id'),
      );
    });
  }

  Future<void> editTransaction(
    int transactionId,
    FinanceTransaction updatedTransaction,
  ) async {
    _validateTransaction(updatedTransaction);

    final db = await _database.database;

    await db.transaction<void>((txn) async {
      final rows = await txn.query(
        'transactions',
        where: 'id = ?',
        whereArgs: [transactionId],
        limit: 1,
      );

      if (rows.isEmpty) {
        throw StateError('Transaksi tidak ditemukan.');
      }

      final oldTransaction = FinanceTransaction.fromMap(rows.first);

      // Batalkan dampak transaksi lama terlebih dahulu.
      await _applyBalanceChange(
        txn,
        oldTransaction,
        reverse: true,
      );

      // Terapkan dampak transaksi baru.
      await _applyBalanceChange(txn, updatedTransaction);

      await txn.update(
        'transactions',
        updatedTransaction.toMap()..remove('id'),
        where: 'id = ?',
        whereArgs: [transactionId],
      );
    });
  }

  Future<void> deleteTransaction(int transactionId) async {
    final db = await _database.database;

    await db.transaction<void>((txn) async {
      final rows = await txn.query(
        'transactions',
        where: 'id = ?',
        whereArgs: [transactionId],
        limit: 1,
      );

      if (rows.isEmpty) {
        throw StateError('Transaksi tidak ditemukan.');
      }

      final transaction = FinanceTransaction.fromMap(rows.first);

      // Kembalikan saldo seperti sebelum transaksi dibuat.
      await _applyBalanceChange(
        txn,
        transaction,
        reverse: true,
      );

      await txn.delete(
        'transactions',
        where: 'id = ?',
        whereArgs: [transactionId],
      );
    });
  }

  void _validateTransaction(FinanceTransaction transaction) {
    if (transaction.amount <= 0) {
      throw ArgumentError('Nominal transaksi harus lebih dari 0.');
    }

    const validTypes = {'income', 'expense', 'transfer'};
    if (!validTypes.contains(transaction.type)) {
      throw ArgumentError('Jenis transaksi tidak valid.');
    }

    if (transaction.type == 'transfer') {
      final destinationId = transaction.destinationAccountId;

      if (destinationId == null) {
        throw ArgumentError('Rekening tujuan transfer harus dipilih.');
      }

      if (destinationId == transaction.accountId) {
        throw ArgumentError('Rekening asal dan tujuan tidak boleh sama.');
      }
    }
  }

  Future<void> _applyBalanceChange(
    dynamic executor,
    FinanceTransaction transaction, {
    bool reverse = false,
  }) async {
    final sourceRows = await executor.query(
      'accounts',
      columns: ['id', 'balance'],
      where: 'id = ?',
      whereArgs: [transaction.accountId],
      limit: 1,
    );

    if (sourceRows.isEmpty) {
      throw StateError('Rekening sumber tidak ditemukan.');
    }

    final sourceBalance = sourceRows.first['balance'] as int;

    var sourceChange = 0;
    var destinationChange = 0;

    switch (transaction.type) {
      case 'income':
        sourceChange = reverse ? -transaction.amount : transaction.amount;
        break;
      case 'expense':
        sourceChange = reverse ? transaction.amount : -transaction.amount;
        break;
      case 'transfer':
        sourceChange = reverse ? transaction.amount : -transaction.amount;
        destinationChange =
            reverse ? -transaction.amount : transaction.amount;
        break;
    }

    final newSourceBalance = sourceBalance + sourceChange;
    if (newSourceBalance < 0) {
      throw StateError(
        'Saldo rekening ${reverse ? 'tidak cukup untuk membatalkan' : 'tidak mencukupi untuk'} transaksi.',
      );
    }

    int? destinationId;
    int? newDestinationBalance;

    if (transaction.type == 'transfer') {
      destinationId = transaction.destinationAccountId!;

      final destinationRows = await executor.query(
        'accounts',
        columns: ['id', 'balance'],
        where: 'id = ?',
        whereArgs: [destinationId],
        limit: 1,
      );

      if (destinationRows.isEmpty) {
        throw StateError('Rekening tujuan tidak ditemukan.');
      }

      final destinationBalance = destinationRows.first['balance'] as int;
      newDestinationBalance = destinationBalance + destinationChange;

      if (newDestinationBalance < 0) {
        throw StateError(
          'Saldo rekening tujuan tidak cukup untuk membatalkan transaksi.',
        );
      }
    }

    await executor.update(
      'accounts',
      {'balance': newSourceBalance},
      where: 'id = ?',
      whereArgs: [transaction.accountId],
    );

    if (destinationId != null && newDestinationBalance != null) {
      await executor.update(
        'accounts',
        {'balance': newDestinationBalance},
        where: 'id = ?',
        whereArgs: [destinationId],
      );
    }
  }
}
