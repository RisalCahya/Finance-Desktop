import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class AppStoragePaths {
  AppStoragePaths._();

  static const databaseName = 'my_personal_space.db';
  static const applicationDirectoryName = 'My Personal Space';

  static Future<String> legacyDatabasePath(DatabaseFactory factory) async {
    final databaseDirectory = await factory.getDatabasesPath();
    return p.join(databaseDirectory, databaseName);
  }

  static Future<String> preparePersistentDatabase(
    DatabaseFactory factory, {
    String? appDataDirectory,
    String? legacyPath,
  }) async {
    final persistentPath = persistentDatabasePath(
      appDataDirectory: appDataDirectory,
    );
    final sourcePath =
        legacyPath ?? await legacyDatabasePath(factory);
    if (persistentPath == null) {
      return sourcePath;
    }
    final target = File(persistentPath);
    if (await target.exists()) {
      return persistentPath;
    }

    final source = File(sourcePath);
    if (!await source.exists()) {
      await target.parent.create(recursive: true);
      return persistentPath;
    }

    final timestamp = DateTime.now().toUtc().toIso8601String().replaceAll(
      RegExp(r'[:.]'),
      '-',
    );
    final backupDirectory = Directory(
      p.join(target.parent.path, '.migration-backups', timestamp),
    );
    await backupDirectory.create(recursive: true);
    final backup = await source.copy(p.join(backupDirectory.path, databaseName));
    final sourceWal = File('$sourcePath-wal');
    if (await sourceWal.exists()) {
      await sourceWal.copy(p.join(backupDirectory.path, '$databaseName-wal'));
    }

    final staging = File('$persistentPath.migrating');
    if (await staging.exists()) {
      await staging.delete();
    }
    await source.copy(staging.path);
    if (await sourceWal.exists()) {
      await sourceWal.copy('${staging.path}-wal');
    }

    Database? verificationDatabase;
    try {
      verificationDatabase = await factory.openDatabase(staging.path);
      final result = await verificationDatabase.rawQuery(
        'PRAGMA integrity_check',
      );
      if (result.length != 1 || result.first.values.first != 'ok') {
        throw StateError('Salinan database gagal verifikasi integritas.');
      }
      await verificationDatabase.close();
      verificationDatabase = null;

      if (await target.exists()) {
        throw StateError(
          'Database persistent muncul selama migrasi; data lama tidak diganti.',
        );
      }
      await staging.rename(persistentPath);
      return persistentPath;
    } catch (error) {
      if (verificationDatabase != null) {
        await verificationDatabase.close();
      }
      if (await staging.exists()) {
        await staging.delete();
      }
      final wal = File('${staging.path}-wal');
      if (await wal.exists()) {
        await wal.delete();
      }
      throw StateError(
        'Migrasi database gagal. Database lama tetap tersedia di $sourcePath; '
        'backup tersimpan di ${backup.path}. Penyebab: $error',
      );
    }
  }

  static String? persistentApplicationDataDirectory({
    String? appDataDirectory,
  }) {
    final root =
        appDataDirectory ??
        Platform.environment['LOCALAPPDATA'] ??
        Platform.environment['APPDATA'];
    if (root == null || root.trim().isEmpty) {
      return null;
    }
    return p.join(root, applicationDirectoryName);
  }

  static String? persistentDatabasePath({String? appDataDirectory}) {
    final root = persistentApplicationDataDirectory(
      appDataDirectory: appDataDirectory,
    );
    return root == null ? null : p.join(root, databaseName);
  }

  static Future<StorageMigrationAssessment> assessMigration({
    required DatabaseFactory factory,
    String? appDataDirectory,
  }) async {
    final legacyPath = await legacyDatabasePath(factory);
    final persistentPath = persistentDatabasePath(
      appDataDirectory: appDataDirectory,
    );

    return StorageMigrationAssessment(
      legacyDatabasePath: legacyPath,
      persistentDatabasePath: persistentPath,
      legacyDatabaseExists: File(legacyPath).existsSync(),
      persistentDatabaseExists: persistentPath == null
          ? false
          : File(persistentPath).existsSync(),
    );
  }
}

class StorageMigrationAssessment {
  final String legacyDatabasePath;
  final String? persistentDatabasePath;
  final bool legacyDatabaseExists;
  final bool persistentDatabaseExists;

  const StorageMigrationAssessment({
    required this.legacyDatabasePath,
    required this.persistentDatabasePath,
    required this.legacyDatabaseExists,
    required this.persistentDatabaseExists,
  });

  bool get canPrepareCopy =>
      persistentDatabasePath != null &&
      legacyDatabaseExists &&
      !persistentDatabaseExists;

  bool get requiresManualConflictResolution =>
      persistentDatabasePath != null &&
      legacyDatabaseExists &&
      persistentDatabaseExists;
}
