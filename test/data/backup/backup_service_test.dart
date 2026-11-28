import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_space/data/backup/backup_service.dart';
import 'package:my_space/data/database/app_database.dart';
import 'package:my_space/data/storage/local_file_storage.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  test(
    'backup and restore preserve Finance, Journal, and Memory photos',
    () async {
      final temp = await Directory.systemTemp.createTemp(
        'my_personal_space_backup_test_',
      );
      addTearDown(() => temp.delete(recursive: true));
      final activeRoot = p.join(temp.path, 'active');
      final database = AppDatabase.test(
        databaseFactory: databaseFactoryFfi,
        databasePath: p.join(activeRoot, AppDatabase.databaseName),
      );
      addTearDown(database.close);
      final storage = LocalFileStorage(rootPath: activeRoot);
      final service = BackupService.test(database: database, storage: storage);
      final db = await database.database;
      final accountId = await db.insert('accounts', {
        'name': 'Backup account',
        'type': 'Bank',
        'balance': 900000,
      });
      await db.insert('transactions', {
        'type': 'income',
        'amount': 900000,
        'category': 'Salary',
        'account_id': accountId,
        'transaction_date': DateTime(2026, 1, 1).toIso8601String(),
      });
      await db.insert('journal_entries', {
        'title': 'Backup journal',
        'content': 'Offline content.',
        'entry_at': DateTime(2026, 1, 2).toIso8601String(),
        'mood': 'happy',
        'category': 'personal',
        'created_at': DateTime(2026, 1, 2).toIso8601String(),
        'updated_at': DateTime(2026, 1, 2).toIso8601String(),
      });
      final memoryId = await db.insert('memories', {
        'title': 'Backup memory',
        'story': 'A photo story.',
        'memory_date': DateTime(2026, 1, 3).toIso8601String(),
        'category': 'family',
        'is_favorite': 0,
        'created_at': DateTime(2026, 1, 3).toIso8601String(),
        'updated_at': DateTime(2026, 1, 3).toIso8601String(),
      });
      final photo = File(p.join(activeRoot, 'memories', 'photos', 'photo.jpg'));
      await photo.parent.create(recursive: true);
      await photo.writeAsBytes(const [10, 20, 30, 40], flush: true);
      await db.insert('memory_photos', {
        'memory_id': memoryId,
        'relative_path': p.relative(photo.path, from: activeRoot),
        'original_name': 'photo.jpg',
        'sort_order': 0,
        'created_at': DateTime(2026, 1, 3).toIso8601String(),
      });

      final backupPath = p.join(temp.path, 'portable-backup.zip');
      final backup = await service.createBackup(backupPath);
      expect(backup.photoCount, 1);
      expect(
        await service.validateBackup(backupPath),
        isA<RestoreValidation>(),
      );

      await db.update(
        'accounts',
        {'balance': 1},
        where: 'id = ?',
        whereArgs: [accountId],
      );
      await photo.delete();
      final restore = await service.restoreFromBackup(backupPath);
      expect(restore.rollbackPath, isNotNull);

      final restoredDb = await database.database;
      expect((await restoredDb.query('accounts')).single['balance'], 900000);
      expect((await restoredDb.query('transactions')).single['amount'], 900000);
      expect(
        (await restoredDb.query('journal_entries')).single['title'],
        'Backup journal',
      );
      expect(await photo.exists(), isTrue);
      expect(await Directory(restore.rollbackPath!).exists(), isTrue);
      expect(await database.verifyIntegrity(), 'ok');
    },
  );

  test('refuses restore when a referenced photo is missing', () async {
    final temp = await Directory.systemTemp.createTemp(
      'my_personal_space_invalid_restore_',
    );
    addTearDown(() => temp.delete(recursive: true));
    final activeRoot = p.join(temp.path, 'active');
    final database = AppDatabase.test(
      databaseFactory: databaseFactoryFfi,
      databasePath: p.join(activeRoot, AppDatabase.databaseName),
    );
    addTearDown(database.close);
    final storage = LocalFileStorage(rootPath: activeRoot);
    final service = BackupService.test(database: database, storage: storage);
    final db = await database.database;
    final memoryId = await db.insert('memories', {
      'title': 'Missing',
      'story': 'No photo.',
      'memory_date': DateTime(2026, 1, 1).toIso8601String(),
      'category': 'other',
      'is_favorite': 0,
      'created_at': DateTime(2026, 1, 1).toIso8601String(),
      'updated_at': DateTime(2026, 1, 1).toIso8601String(),
    });
    await db.insert('memory_photos', {
      'memory_id': memoryId,
      'relative_path': p.join('memories', 'photos', 'missing.jpg'),
      'original_name': 'missing.jpg',
      'sort_order': 0,
      'created_at': DateTime(2026, 1, 1).toIso8601String(),
    });
    final backupPath = p.join(temp.path, 'invalid.zip');
    await service.createBackup(backupPath);

    await expectLater(service.restoreFromBackup(backupPath), throwsStateError);
    expect((await database.database).isOpen, isTrue);
  });
}
