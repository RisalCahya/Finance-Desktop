import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../storage/app_storage_paths.dart';

class AppDatabase {
  AppDatabase._()
    : _databaseFactory = null,
      _databasePathProvider = _defaultDatabasePath;

  AppDatabase.test({
    required DatabaseFactory databaseFactory,
    required String databasePath,
  }) : this._configured(databaseFactory, () async => databasePath);

  AppDatabase._configured(this._databaseFactory, this._databasePathProvider);

  static final AppDatabase instance = AppDatabase._();

  static const databaseName = AppStoragePaths.databaseName;
  static const latestVersion = 5;

  final DatabaseFactory? _databaseFactory;
  final Future<String> Function() _databasePathProvider;

  Database? _database;
  Future<Database>? _opening;

  Future<Database> get database {
    final database = _database;
    if (database != null) {
      return Future.value(database);
    }

    final opening = _opening;
    if (opening != null) {
      return opening;
    }

    return _opening = _openDatabase();
  }

  DatabaseFactory get databaseFactory {
    final injectedFactory = _databaseFactory;
    if (injectedFactory != null) {
      return injectedFactory;
    }

    sqfliteFfiInit();
    return databaseFactoryFfi;
  }

  Future<String> get databasePath => _databasePathProvider();

  Future<Database> _openDatabase() async {
    final factory = databaseFactory;
    try {
      final path = await databasePath;
      final database = await factory.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: latestVersion,
          onCreate: _onCreate,
          onUpgrade: _onUpgrade,
        ),
      );
      _database = database;
      return database;
    } finally {
      _opening = null;
    }
  }

  Future<void> _onCreate(Database db, int version) async {
    await _createFinanceSchema(db);
    await _migrateToVersion4(db);
    await _migrateToVersion5(db);
  }

  Future<void> _onUpgrade(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 2) {
      await _createTransactionsTable(db);
    }
    if (oldVersion < 3) {
      await _createBudgetsTable(db);
    }
    if (oldVersion < 4) {
      await _migrateToVersion4(db);
    }
    if (oldVersion < 5) {
      await _migrateToVersion5(db);
    }
  }

  Future<void> _createFinanceSchema(Database db) async {
    await _createAccountsTable(db);
    await _createTransactionsTable(db);
    await _createBudgetsTable(db);
  }

  Future<void> _createAccountsTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS accounts (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        type TEXT NOT NULL,
        balance INTEGER NOT NULL DEFAULT 0
      )
    ''');
  }

  Future<void> _createTransactionsTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS transactions (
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

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_transactions_date
      ON transactions(transaction_date)
    ''');
  }

  Future<void> _createBudgetsTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS budgets (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        category TEXT NOT NULL,
        amount INTEGER NOT NULL,
        month INTEGER NOT NULL,
        year INTEGER NOT NULL,
        UNIQUE(category, month, year)
      )
    ''');
  }

  Future<void> _migrateToVersion4(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS schema_migrations (
        version INTEGER PRIMARY KEY,
        description TEXT NOT NULL,
        migrated_at TEXT NOT NULL
      )
    ''');
    await db.insert(
      'schema_migrations',
      {
        'version': 4,
        'description': 'Database migration tracking foundation',
        'migrated_at': DateTime.now().toUtc().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> _migrateToVersion5(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS journal_entries (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        content TEXT NOT NULL,
        entry_at TEXT NOT NULL,
        mood TEXT NOT NULL,
        category TEXT NOT NULL,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_journal_entries_date
      ON journal_entries(entry_at)
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_journal_entries_mood
      ON journal_entries(mood)
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_journal_entries_category
      ON journal_entries(category)
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS journal_tags (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        normalized_name TEXT NOT NULL UNIQUE,
        created_at TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS journal_entry_tags (
        journal_entry_id INTEGER NOT NULL,
        journal_tag_id INTEGER NOT NULL,
        PRIMARY KEY (journal_entry_id, journal_tag_id)
      )
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_journal_entry_tags_tag
      ON journal_entry_tags(journal_tag_id)
    ''');
    await db.insert(
      'schema_migrations',
      {
        'version': 5,
        'description': 'Add Journal entries and reusable tags',
        'migrated_at': DateTime.now().toUtc().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<String> verifyIntegrity() async {
    final db = await database;
    final rows = await db.rawQuery('PRAGMA integrity_check');
    if (rows.length != 1 || rows.first.values.first != 'ok') {
      throw StateError('Database integrity check failed: $rows');
    }

    final requiredTables = [
      'accounts',
      'transactions',
      'budgets',
      'schema_migrations',
      'journal_entries',
      'journal_tags',
      'journal_entry_tags',
    ];
    for (final table in requiredTables) {
      final result = await db.rawQuery(
        "SELECT 1 FROM sqlite_master WHERE type = 'table' AND name = ?",
        [table],
      );
      if (result.isEmpty) {
        throw StateError('Required database table is missing: $table');
      }
    }

    return 'ok';
  }

  Future<void> close() async {
    final database = _database;
    if (database != null) {
      await database.close();
      _database = null;
    }
    _opening = null;
  }

  static Future<String> _defaultDatabasePath() async {
    sqfliteFfiInit();
    return AppStoragePaths.legacyDatabasePath(databaseFactoryFfi);
  }
}
