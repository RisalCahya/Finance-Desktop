import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_space/data/database/app_database.dart';
import 'package:my_space/features/finance/models/transaction_model.dart';
import 'package:my_space/features/finance/services/transaction_service.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  late Directory tempDirectory;
  late AppDatabase appDatabase;
  late FinanceTransactionService service;
  late int sourceAccountId;
  late int destinationAccountId;

  setUp(() async {
    tempDirectory = await Directory.systemTemp.createTemp(
      'my_personal_space_finance_test_',
    );
    appDatabase = AppDatabase.test(
      databaseFactory: databaseFactoryFfi,
      databasePath: p.join(tempDirectory.path, 'finance.db'),
    );
    service = FinanceTransactionService.test(database: appDatabase);

    final db = await appDatabase.database;
    sourceAccountId = await db.insert('accounts', {
      'name': 'Source',
      'type': 'Bank',
      'balance': 100000,
    });
    destinationAccountId = await db.insert('accounts', {
      'name': 'Destination',
      'type': 'Bank',
      'balance': 50000,
    });
  });

  tearDown(() async {
    await appDatabase.close();
    if (await tempDirectory.exists()) {
      await tempDirectory.delete(recursive: true);
    }
  });

  test('expense add, edit, and delete preserve the expected balance', () async {
    final id = await service.addTransaction(
      FinanceTransaction(
        type: 'expense',
        amount: 15000,
        category: 'Food',
        accountId: sourceAccountId,
        transactionDate: DateTime(2026, 1, 5),
      ),
    );
    expect(await _balance(appDatabase, sourceAccountId), 85000);

    await service.editTransaction(
      id,
      FinanceTransaction(
        type: 'expense',
        amount: 20000,
        category: 'Food',
        accountId: sourceAccountId,
        transactionDate: DateTime(2026, 1, 6),
      ),
    );
    expect(await _balance(appDatabase, sourceAccountId), 80000);

    await service.deleteTransaction(id);
    expect(await _balance(appDatabase, sourceAccountId), 100000);
  });

  test('transfer add and delete preserve balances on both accounts', () async {
    final id = await service.addTransaction(
      FinanceTransaction(
        type: 'transfer',
        amount: 25000,
        category: 'Transfer',
        accountId: sourceAccountId,
        destinationAccountId: destinationAccountId,
        transactionDate: DateTime(2026, 1, 8),
      ),
    );

    expect(await _balance(appDatabase, sourceAccountId), 75000);
    expect(await _balance(appDatabase, destinationAccountId), 75000);

    await service.deleteTransaction(id);

    expect(await _balance(appDatabase, sourceAccountId), 100000);
    expect(await _balance(appDatabase, destinationAccountId), 50000);
    expect(await appDatabase.verifyIntegrity(), 'ok');
  });

  test(
    'failed transaction does not partially change Finance balances',
    () async {
      await expectLater(
        service.addTransaction(
          FinanceTransaction(
            type: 'transfer',
            amount: 150000,
            category: 'Transfer',
            accountId: sourceAccountId,
            destinationAccountId: destinationAccountId,
            transactionDate: DateTime(2026, 1, 9),
          ),
        ),
        throwsStateError,
      );

      final db = await appDatabase.database;
      expect(await _balance(appDatabase, sourceAccountId), 100000);
      expect(await _balance(appDatabase, destinationAccountId), 50000);
      expect(
        (await db.rawQuery('SELECT COUNT(*) AS count FROM transactions'))
            .single['count'],
        0,
      );
    },
  );
}

Future<int> _balance(AppDatabase appDatabase, int accountId) async {
  final db = await appDatabase.database;
  final rows = await db.query(
    'accounts',
    columns: ['balance'],
    where: 'id = ?',
    whereArgs: [accountId],
    limit: 1,
  );
  return rows.single['balance'] as int;
}
