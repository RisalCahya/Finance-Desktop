import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_space/data/database/app_database.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  late Directory tempDirectory;
  late DatabaseFactory factory;

  setUp(() async {
    tempDirectory = await Directory.systemTemp.createTemp(
      'my_personal_space_database_test_',
    );
    factory = databaseFactoryFfi;
  });

  tearDown(() async {
    if (await tempDirectory.exists()) {
      await tempDirectory.delete(recursive: true);
    }
  });

  for (final oldVersion in [1, 2, 3, 4]) {
    test(
      'migrates version $oldVersion to 5 without losing Finance data',
      () async {
        final path = p.join(tempDirectory.path, 'v$oldVersion.db');
        await _createLegacyDatabase(factory, path, oldVersion);

        final appDatabase = AppDatabase.test(
          databaseFactory: factory,
          databasePath: path,
        );
        final db = await appDatabase.database;

        addTearDown(appDatabase.close);

        expect(await db.getVersion(), AppDatabase.latestVersion);
        expect(
          await db.query('accounts'),
          contains(
            isA<Map<String, Object?>>().having(
              (row) => row['balance'],
              'balance',
              125000,
            ),
          ),
        );

        final transactionCount =
            (await db.rawQuery('SELECT COUNT(*) AS count FROM transactions'))
                    .single['count']
                as int;
        final budgetCount =
            (await db.rawQuery('SELECT COUNT(*) AS count FROM budgets'))
                    .single['count']
                as int;
        expect(transactionCount, oldVersion >= 2 ? 1 : 0);
        expect(budgetCount, oldVersion >= 3 ? 1 : 0);

        if (oldVersion >= 2) {
          final transaction = (await db.query(
            'transactions',
            where: 'id = ?',
            whereArgs: [1],
          )).single;
          expect(transaction['type'], 'expense');
          expect(transaction['amount'], 25000);
          expect(transaction['account_id'], 1);
          expect(transaction['note'], 'Legacy transaction');
        }
        if (oldVersion >= 3) {
          final budget = (await db.query(
            'budgets',
            where: 'id = ?',
            whereArgs: [1],
          )).single;
          expect(budget['category'], 'Food');
          expect(budget['amount'], 500000);
          expect(budget['month'], 1);
          expect(budget['year'], 2026);
        }

        final migrationRows = await db.query(
          'schema_migrations',
          where: 'version IN (?, ?)',
          whereArgs: [4, 5],
        );
        expect(migrationRows, hasLength(2));
        expect(await appDatabase.verifyIntegrity(), 'ok');
      },
    );
  }

  test(
    'new databases create Finance schema and pass integrity checks',
    () async {
      final appDatabase = AppDatabase.test(
        databaseFactory: factory,
        databasePath: p.join(tempDirectory.path, 'new.db'),
      );
      final db = await appDatabase.database;

      addTearDown(appDatabase.close);

      expect(await db.getVersion(), AppDatabase.latestVersion);
      for (final table in [
        'accounts',
        'transactions',
        'budgets',
        'schema_migrations',
        'journal_entries',
        'journal_tags',
        'journal_entry_tags',
      ]) {
        final rows = await db.rawQuery(
          "SELECT 1 FROM sqlite_master WHERE type = 'table' AND name = ?",
          [table],
        );
        expect(rows, hasLength(1), reason: 'Missing table $table');
      }
      expect(await appDatabase.verifyIntegrity(), 'ok');
    },
  );

  test('database can close and reopen without losing data', () async {
    final path = p.join(tempDirectory.path, 'reopen.db');
    final appDatabase = AppDatabase.test(
      databaseFactory: factory,
      databasePath: path,
    );
    addTearDown(appDatabase.close);

    final db = await appDatabase.database;
    await db.insert('accounts', {
      'name': 'Primary',
      'type': 'Bank',
      'balance': 90000,
    });
    await appDatabase.close();

    final reopened = await appDatabase.database;
    final rows = await reopened.query('accounts');

    expect(rows.single['balance'], 90000);
    expect(await appDatabase.verifyIntegrity(), 'ok');
  });
}

Future<void> _createLegacyDatabase(
  DatabaseFactory factory,
  String path,
  int version,
) async {
  final db = await factory.openDatabase(path);
  await db.execute('''
    CREATE TABLE accounts (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL,
      type TEXT NOT NULL,
      balance INTEGER NOT NULL DEFAULT 0
    )
  ''');
  await db.insert('accounts', {
    'id': 1,
    'name': 'Main account',
    'type': 'Bank',
    'balance': 125000,
  });

  if (version >= 2) {
    await db.execute('''
      CREATE TABLE transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        type TEXT NOT NULL,
        amount INTEGER NOT NULL,
        category TEXT,
        account_id INTEGER NOT NULL,
        destination_account_id INTEGER,
        transaction_date TEXT NOT NULL,
        note TEXT
      )
    ''');
    await db.insert('transactions', {
      'id': 1,
      'type': 'expense',
      'amount': 25000,
      'category': 'Food',
      'account_id': 1,
      'transaction_date': '2026-01-05T00:00:00.000',
      'note': 'Legacy transaction',
    });
  }

  if (version >= 3) {
    await db.execute('''
      CREATE TABLE budgets (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        category TEXT NOT NULL,
        amount INTEGER NOT NULL,
        month INTEGER NOT NULL,
        year INTEGER NOT NULL,
        UNIQUE(category, month, year)
      )
    ''');
    await db.insert('budgets', {
      'id': 1,
      'category': 'Food',
      'amount': 500000,
      'month': 1,
      'year': 2026,
    });
  }

  if (version >= 4) {
    await db.execute('''
      CREATE TABLE schema_migrations (
        version INTEGER PRIMARY KEY,
        description TEXT NOT NULL,
        migrated_at TEXT NOT NULL
      )
    ''');
    await db.insert('schema_migrations', {
      'version': 4,
      'description': 'Legacy migration registry',
      'migrated_at': DateTime(2026, 1, 1).toUtc().toIso8601String(),
    });
  }

  await db.setVersion(version);
  await db.close();
}
