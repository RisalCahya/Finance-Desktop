import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_space/data/storage/app_storage_paths.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  test('copies and verifies legacy database without deleting it', () async {
    final temp = await Directory.systemTemp.createTemp(
      'my_personal_space_storage_migration_',
    );
    addTearDown(() => temp.delete(recursive: true));
    final legacyPath = p.join(temp.path, 'legacy.db');
    final legacy = await databaseFactoryFfi.openDatabase(legacyPath);
    await legacy.execute('''
      CREATE TABLE accounts (
        id INTEGER PRIMARY KEY,
        name TEXT NOT NULL,
        type TEXT NOT NULL,
        balance INTEGER NOT NULL
      )
    ''');
    await legacy.insert('accounts', {
      'id': 1,
      'name': 'Preserved',
      'type': 'Bank',
      'balance': 750000,
    });
    await legacy.close();

    final appDataPath = p.join(temp.path, 'appdata');
    final migrated = await AppStoragePaths.preparePersistentDatabase(
      databaseFactoryFfi,
      appDataDirectory: appDataPath,
      legacyPath: legacyPath,
    );

    expect(await File(legacyPath).exists(), isTrue);
    expect(
      migrated,
      AppStoragePaths.persistentDatabasePath(appDataDirectory: appDataPath),
    );
    final migratedDb = await databaseFactoryFfi.openDatabase(migrated);
    addTearDown(migratedDb.close);
    expect(
      (await migratedDb.query('accounts')).single['balance'],
      750000,
    );
    final backupRoot = Directory(
      p.join(
        p.dirname(migrated),
        '.migration-backups',
      ),
    );
    expect(await backupRoot.exists(), isTrue);
  });

  test('keeps old database and staging rollback when verification fails', () async {
    final temp = await Directory.systemTemp.createTemp(
      'my_personal_space_storage_failure_',
    );
    addTearDown(() => temp.delete(recursive: true));
    final legacyPath = p.join(temp.path, 'legacy-corrupt.db');
    await File(legacyPath).writeAsBytes(const [1, 2, 3, 4]);

    await expectLater(
      AppStoragePaths.preparePersistentDatabase(
        databaseFactoryFfi,
        appDataDirectory: p.join(temp.path, 'appdata'),
        legacyPath: legacyPath,
      ),
      throwsStateError,
    );

    expect(await File(legacyPath).exists(), isTrue);
    final target = File(
      AppStoragePaths.persistentDatabasePath(
        appDataDirectory: p.join(temp.path, 'appdata'),
      )!,
    );
    expect(await target.exists(), isFalse);
  });
}
