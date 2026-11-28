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
