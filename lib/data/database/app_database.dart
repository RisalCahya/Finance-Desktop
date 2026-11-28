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
  static const latestVersion = 9;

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
    await _migrateToVersion6(db);
    await _migrateToVersion7(db);
    await _migrateToVersion8(db);
    await _migrateToVersion9(db);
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
    if (oldVersion < 6) {
      await _migrateToVersion6(db);
    }
    if (oldVersion < 7) {
      await _migrateToVersion7(db);
    }
    if (oldVersion < 8) {
      await _migrateToVersion8(db);
    }
    if (oldVersion < 9) {
      await _migrateToVersion9(db);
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

  Future<void> _migrateToVersion6(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS memory_albums (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        description TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS memories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        album_id INTEGER,
        title TEXT NOT NULL,
        story TEXT NOT NULL,
        memory_date TEXT NOT NULL,
        location TEXT,
        category TEXT NOT NULL,
        is_favorite INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_memories_date
      ON memories(memory_date)
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_memories_album
      ON memories(album_id)
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS memory_photos (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        memory_id INTEGER NOT NULL,
        relative_path TEXT NOT NULL,
        original_name TEXT NOT NULL,
        sort_order INTEGER NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_memory_photos_memory
      ON memory_photos(memory_id, sort_order)
    ''');
    await db.insert(
      'schema_migrations',
      {
        'version': 6,
        'description': 'Add Memories albums and local photo metadata',
        'migrated_at': DateTime.now().toUtc().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> _migrateToVersion7(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS goals (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        description TEXT,
        category TEXT NOT NULL,
        target_date TEXT,
        status TEXT NOT NULL,
        progress INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_goals_status
      ON goals(status)
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS goal_milestones (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        goal_id INTEGER NOT NULL,
        title TEXT NOT NULL,
        due_date TEXT,
        is_completed INTEGER NOT NULL DEFAULT 0,
        completed_at TEXT,
        sort_order INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS goal_progress_history (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        goal_id INTEGER NOT NULL,
        progress INTEGER NOT NULL,
        note TEXT,
        achieved_at TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS habits (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        goal_id INTEGER,
        title TEXT NOT NULL,
        description TEXT,
        is_active INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS habit_logs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        habit_id INTEGER NOT NULL,
        log_date TEXT NOT NULL,
        note TEXT,
        created_at TEXT NOT NULL,
        UNIQUE(habit_id, log_date)
      )
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_habit_logs_date
      ON habit_logs(log_date)
    ''');
    await db.insert(
      'schema_migrations',
      {
        'version': 7,
        'description': 'Add Goals, milestones, progress, and habits',
        'migrated_at': DateTime.now().toUtc().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> _migrateToVersion8(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS projects (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        description TEXT,
        category TEXT NOT NULL,
        start_date TEXT NOT NULL,
        deadline TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS project_tasks (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        project_id INTEGER NOT NULL,
        title TEXT NOT NULL,
        description TEXT,
        status TEXT NOT NULL,
        priority TEXT NOT NULL,
        due_date TEXT,
        sort_order INTEGER NOT NULL,
        completed_at TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_project_tasks_project_status
      ON project_tasks(project_id, status, sort_order)
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS project_subtasks (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        task_id INTEGER NOT NULL,
        title TEXT NOT NULL,
        is_completed INTEGER NOT NULL DEFAULT 0,
        sort_order INTEGER NOT NULL
      )
    ''');
    await db.insert(
      'schema_migrations',
      {
        'version': 8,
        'description': 'Add Projects, Kanban tasks, and subtasks',
        'migrated_at': DateTime.now().toUtc().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> _migrateToVersion9(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS app_settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    await db.insert(
      'schema_migrations',
      {
        'version': 9,
        'description': 'Add local application settings',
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
      'memory_albums',
      'memories',
      'memory_photos',
      'goals',
      'goal_milestones',
      'goal_progress_history',
      'habits',
      'habit_logs',
      'projects',
      'project_tasks',
      'project_subtasks',
      'app_settings',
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
    return AppStoragePaths.preparePersistentDatabase(databaseFactoryFfi);
  }
}
