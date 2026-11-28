import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../database/app_database.dart';
import '../storage/local_file_storage.dart';

class BackupService {
  BackupService._(this._database, this._storage);

  BackupService.test({
    required AppDatabase database,
    required LocalFileStorage storage,
  }) : this._(database, storage);

  static final BackupService instance = BackupService._(
    AppDatabase.instance,
    LocalFileStorage(),
  );

  final AppDatabase _database;
  final LocalFileStorage _storage;

  Future<BackupResult> createBackup(String destinationPath) async {
    final destination = File(destinationPath);
    await destination.parent.create(recursive: true);
    final destinationExisted = await destination.exists();
    if (destinationExisted) {
      throw StateError('File backup tujuan sudah ada.');
    }
    final db = await _database.database;
    final staging = await Directory.systemTemp.createTemp(
      'my_personal_space_backup_',
    );
    try {
      final databaseDirectory = Directory(p.join(staging.path, 'database'));
      await databaseDirectory.create(recursive: true);
      final snapshotPath = p.join(
        databaseDirectory.path,
        AppDatabase.databaseName,
      );
      final escaped = snapshotPath.replaceAll("'", "''");
      await db.execute("VACUUM INTO '$escaped'");
      await _verifyDatabaseFile(snapshotPath);

      final filesDirectory = Directory(p.join(staging.path, 'files'));
      final memoriesSource = Directory(
        p.join(_storage.rootPath, 'memories'),
      );
      var photoCount = 0;
      if (await memoriesSource.exists()) {
        await _copyDirectory(
          memoriesSource,
          filesDirectory,
        );
        await for (final entity in filesDirectory.list(
          recursive: true,
          followLinks: false,
        )) {
          if (entity is File) {
            photoCount++;
          }
        }
      }

      final manifest = <String, Object?>{
        'format': 'my-personal-space-backup',
        'formatVersion': 1,
        'databaseVersion': await db.getVersion(),
        'createdAt': DateTime.now().toUtc().toIso8601String(),
        'database': 'database/${AppDatabase.databaseName}',
        'photoCount': photoCount,
      };
      await File(
        p.join(staging.path, 'manifest.json'),
      ).writeAsString(jsonEncode(manifest), flush: true);

      final encoder = ZipFileEncoder();
      await encoder.zipDirectory(
        staging,
        filename: destination.path,
        followLinks: false,
      );
      return BackupResult(
        path: destination.path,
        byteSize: await destination.length(),
        photoCount: photoCount,
      );
    } catch (_) {
      if (!destinationExisted && await destination.exists()) {
        await destination.delete();
      }
      rethrow;
    } finally {
      if (await staging.exists()) {
        await staging.delete(recursive: true);
      }
    }
  }

  Future<RestoreValidation> validateBackup(String backupPath) async {
    final backup = File(backupPath);
    if (!await backup.exists()) {
      throw StateError('File backup tidak ditemukan.');
    }
    final archive = ZipDecoder().decodeBytes(await backup.readAsBytes());
    if (archive.isEmpty) {
      throw StateError('File backup kosong.');
    }

    for (final file in archive.files) {
      final normalized = file.name.replaceAll('\\', '/');
      if (p.posix.isAbsolute(normalized) ||
          normalized.split('/').contains('..') ||
          file.isSymbolicLink) {
        throw StateError('Backup mengandung path tidak aman.');
      }
      if (file.isFile && file.size > 2 * 1024 * 1024 * 1024) {
        throw StateError('Backup mengandung file yang terlalu besar.');
      }
    }

    final manifestEntry = archive.findFile('manifest.json');
    if (manifestEntry == null || !manifestEntry.isFile) {
      throw StateError('Manifest backup tidak ditemukan.');
    }
    late final Map<String, Object?> manifest;
    try {
      manifest = jsonDecode(
            utf8.decode(manifestEntry.content),
          ) as Map<String, Object?>;
    } catch (error) {
      throw StateError('Manifest backup tidak valid: $error');
    }
    if (manifest['format'] != 'my-personal-space-backup' ||
        manifest['formatVersion'] != 1) {
      throw StateError('Format backup tidak dikenali.');
    }
    final databaseVersion = manifest['databaseVersion'];
    if (databaseVersion is! int ||
        databaseVersion < 4 ||
        databaseVersion > AppDatabase.latestVersion) {
      throw StateError('Versi database backup tidak didukung.');
    }
    final databaseEntry = archive.findFile(
      manifest['database'] as String? ?? '',
    );
    if (databaseEntry == null || !databaseEntry.isFile) {
      throw StateError('Database backup tidak ditemukan.');
    }

    return RestoreValidation(
      archive: archive,
      databaseVersion: databaseVersion,
      photoCount: (manifest['photoCount'] as int?) ?? 0,
    );
  }

  Future<RestoreResult> restoreFromBackup(String backupPath) async {
    final validation = await validateBackup(backupPath);
    final extracted = await Directory.systemTemp.createTemp(
      'my_personal_space_restore_',
    );
    final install = Directory(p.join(extracted.path, 'install'));
    String? rollbackPath;
    var rootWasReplaced = false;

    try {
      await extractArchiveToDisk(validation.archive, extracted.path);
      final extractedDatabase = File(
        p.join(
          extracted.path,
          'database',
          AppDatabase.databaseName,
        ),
      );
      if (!await extractedDatabase.exists()) {
        throw StateError('Database hasil ekstraksi tidak ditemukan.');
      }
      await _verifyDatabaseFile(extractedDatabase.path);
      await _verifyReferencedPhotos(extractedDatabase.path, extracted.path);

      await install.create(recursive: true);
      await extractedDatabase.copy(
        p.join(install.path, AppDatabase.databaseName),
      );
      final extractedFiles = Directory(p.join(extracted.path, 'files'));
      if (await extractedFiles.exists()) {
        await _copyDirectory(
          extractedFiles,
          install,
          includeRoot: false,
        );
      }

      await _database.close();
      final databasePath = await _database.databasePath;
      final activeRoot = Directory(p.dirname(databasePath));
      await activeRoot.parent.create(recursive: true);
      if (await activeRoot.exists()) {
        rollbackPath = p.join(
          activeRoot.parent.path,
          '${p.basename(activeRoot.path)}.restore-rollback-'
              '${DateTime.now().microsecondsSinceEpoch}',
        );
        await activeRoot.rename(rollbackPath);
        rootWasReplaced = true;
      }
      await install.rename(activeRoot.path);
      rootWasReplaced = true;

      try {
        await _database.verifyIntegrity();
      } catch (error) {
        await _database.close();
        final failedRoot = Directory('${activeRoot.path}.failed-restore');
        if (await failedRoot.exists()) {
          await failedRoot.delete(recursive: true);
        }
        await activeRoot.rename(failedRoot.path);
        if (rollbackPath != null) {
          await Directory(rollbackPath).rename(activeRoot.path);
        } else {
          await activeRoot.create(recursive: true);
        }
        rootWasReplaced = false;
        await _database.verifyIntegrity();
        throw StateError(
          'Restore gagal setelah penggantian. Data sebelumnya dipulihkan. '
          'Penyebab: $error',
        );
      }

      return RestoreResult(
        rollbackPath: rollbackPath,
        databaseVersion: validation.databaseVersion,
        photoCount: validation.photoCount,
      );
    } catch (_) {
      if (rootWasReplaced && rollbackPath != null) {
        final databasePath = await _database.databasePath;
        final activeRoot = Directory(p.dirname(databasePath));
        await _database.close();
        if (await activeRoot.exists()) {
          await activeRoot.delete(recursive: true);
        }
        if (await Directory(rollbackPath).exists()) {
          await Directory(rollbackPath).rename(activeRoot.path);
        }
      }
      rethrow;
    } finally {
      if (await extracted.exists()) {
        await extracted.delete(recursive: true);
      }
    }
  }

  Future<StorageInfo> storageInfo() async {
    final databasePath = await _database.databasePath;
    final databaseFile = File(databasePath);
    final databaseBytes = await databaseFile.exists()
        ? await databaseFile.length()
        : 0;
    final totalBytes = await _storage.directorySize();
    return StorageInfo(
      databasePath: databasePath,
      fileRootPath: _storage.rootPath,
      databaseBytes: databaseBytes,
      totalBytes: databaseBytes > totalBytes
          ? databaseBytes
          : totalBytes,
    );
  }

  Future<void> _verifyDatabaseFile(String path) async {
    final verification = await _database.databaseFactory.openDatabase(path);
    try {
      final rows = await verification.rawQuery('PRAGMA integrity_check');
      if (rows.length != 1 || rows.first.values.first != 'ok') {
        throw StateError('Integritas database backup gagal.');
      }
    } finally {
      await verification.close();
    }
  }

  Future<void> _verifyReferencedPhotos(
    String databasePath,
    String extractedRoot,
  ) async {
    final database = await _database.databaseFactory.openDatabase(databasePath);
    try {
      final table = await database.rawQuery(
        "SELECT 1 FROM sqlite_master WHERE type = 'table' AND name = 'memory_photos'",
      );
      if (table.isEmpty) {
        return;
      }
      final rows = await database.query(
        'memory_photos',
        columns: ['relative_path'],
      );
      for (final row in rows) {
        final relativePath = row['relative_path'] as String;
        final normalized = p.normalize(relativePath);
        if (p.isAbsolute(normalized) || normalized.split(p.separator).contains('..')) {
          throw StateError('Backup memiliki path foto tidak aman.');
        }
        final file = File(
          p.join(extractedRoot, 'files', relativePath),
        );
        if (!await file.exists()) {
          throw StateError('Backup kehilangan foto: $relativePath');
        }
      }
    } finally {
      await database.close();
    }
  }
}

class BackupResult {
  final String path;
  final int byteSize;
  final int photoCount;

  const BackupResult({
    required this.path,
    required this.byteSize,
    required this.photoCount,
  });
}

class RestoreValidation {
  final Archive archive;
  final int databaseVersion;
  final int photoCount;

  const RestoreValidation({
    required this.archive,
    required this.databaseVersion,
    required this.photoCount,
  });
}

class RestoreResult {
  final String? rollbackPath;
  final int databaseVersion;
  final int photoCount;

  const RestoreResult({
    required this.rollbackPath,
    required this.databaseVersion,
    required this.photoCount,
  });
}

class StorageInfo {
  final String databasePath;
  final String fileRootPath;
  final int databaseBytes;
  final int totalBytes;

  const StorageInfo({
    required this.databasePath,
    required this.fileRootPath,
    required this.databaseBytes,
    required this.totalBytes,
  });
}

Future<void> _copyDirectory(
  Directory source,
  Directory destination, {
  bool includeRoot = true,
}) async {
  final rootDestination = includeRoot
      ? Directory(p.join(destination.path, p.basename(source.path)))
      : destination;
  await rootDestination.create(recursive: true);
  await for (final entity in source.list(
    recursive: true,
    followLinks: false,
  )) {
    final relative = p.relative(entity.path, from: source.path);
    final targetPath = p.join(rootDestination.path, relative);
    if (entity is Directory) {
      await Directory(targetPath).create(recursive: true);
    } else if (entity is File) {
      await File(targetPath).parent.create(recursive: true);
      await entity.copy(targetPath);
    }
  }
}
