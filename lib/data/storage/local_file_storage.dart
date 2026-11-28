import 'dart:io';

import 'package:path/path.dart' as p;

import 'app_storage_paths.dart';

class LocalFileStorage {
  LocalFileStorage({String? rootPath})
    : _rootPath =
          rootPath ??
          AppStoragePaths.persistentApplicationDataDirectory() ??
          Directory.systemTemp.path;

  final String _rootPath;

  String get rootPath => _rootPath;
  String get memoriesDirectory =>
      p.join(_rootPath, 'memories', 'photos');

  Future<Directory> ensureMemoriesDirectory() async {
    final directory = Directory(memoriesDirectory);
    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }
    return directory;
  }

  Future<StoredFile> copyMemoryPhoto(String sourcePath, int memoryId) async {
    final source = File(sourcePath);
    if (!await source.exists()) {
      throw StateError('Foto sumber tidak ditemukan: $sourcePath');
    }
    await ensureMemoriesDirectory();
    final timestamp = DateTime.now().microsecondsSinceEpoch;
    final extension = p.extension(source.path).toLowerCase();
    final safeExtension = extension.length <= 10 ? extension : '';
    final filename =
        '${memoryId}_$timestamp${safeExtension.isEmpty ? '.img' : safeExtension}';
    final destination = File(p.join(memoriesDirectory, filename));
    await source.copy(destination.path);
    return StoredFile(
      absolutePath: destination.path,
      relativePath: p.relative(destination.path, from: _rootPath),
      originalName: p.basename(source.path),
    );
  }

  String resolve(String relativePath) {
    final resolved = p.normalize(p.join(_rootPath, relativePath));
    final root = p.normalize(_rootPath);
    if (!p.isWithin(root, resolved) && resolved != root) {
      throw StateError('Path file berada di luar direktori aplikasi.');
    }
    return resolved;
  }

  Future<bool> delete(String relativePath) async {
    final file = File(resolve(relativePath));
    if (!await file.exists()) {
      return false;
    }
    await file.delete();
    return true;
  }

  Future<int> directorySize() async {
    var size = 0;
    final root = Directory(_rootPath);
    if (!await root.exists()) {
      return 0;
    }
    await for (final entity in root.list(recursive: true, followLinks: false)) {
      if (entity is File) {
        size += await entity.length();
      }
    }
    return size;
  }
}

class StoredFile {
  final String absolutePath;
  final String relativePath;
  final String originalName;

  const StoredFile({
    required this.absolutePath,
    required this.relativePath,
    required this.originalName,
  });
}
