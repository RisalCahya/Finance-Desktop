import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../../data/database/app_database.dart';
import '../../../data/storage/local_file_storage.dart';
import '../models/memory_model.dart';

class MemoryService {
  MemoryService._(this._database, this._storage);

  MemoryService.test({
    required AppDatabase database,
    required LocalFileStorage storage,
  }) : this._(database, storage);

  static final MemoryService instance = MemoryService._(
    AppDatabase.instance,
    LocalFileStorage(),
  );

  final AppDatabase _database;
  final LocalFileStorage _storage;

  LocalFileStorage get storage => _storage;

  Future<List<MemoryAlbum>> getAlbums() async {
    final db = await _database.database;
    final rows = await db.query('memory_albums', orderBy: 'name COLLATE NOCASE');
    return rows.map(MemoryAlbum.fromMap).toList();
  }

  Future<int> saveAlbum(MemoryAlbum album) async {
    final name = album.name.trim();
    if (name.isEmpty) {
      throw ArgumentError('Nama album tidak boleh kosong.');
    }
    final db = await _database.database;
    final now = DateTime.now().toIso8601String();
    if (album.id == null) {
      return db.insert('memory_albums', {
        'name': name,
        'description': album.description?.trim(),
        'created_at': now,
        'updated_at': now,
      });
    }
    final updated = await db.update(
      'memory_albums',
      {
        'name': name,
        'description': album.description?.trim(),
        'updated_at': now,
      },
      where: 'id = ?',
      whereArgs: [album.id],
    );
    if (updated == 0) {
      throw StateError('Album tidak ditemukan.');
    }
    return album.id!;
  }

  Future<void> deleteAlbum(int id) async {
    final db = await _database.database;
    await db.transaction<void>((txn) async {
      await txn.update(
        'memories',
        {'album_id': null},
        where: 'album_id = ?',
        whereArgs: [id],
      );
      await txn.delete('memory_albums', where: 'id = ?', whereArgs: [id]);
    });
  }

  Future<List<PersonalMemory>> getMemories({
    MemoryFilter filter = const MemoryFilter(),
  }) async {
    final db = await _database.database;
    final where = <String>[];
    final args = <Object?>[];
    if (filter.query.trim().isNotEmpty) {
      final value = '%${filter.query.trim().toLowerCase()}%';
      where.add(
        '(LOWER(m.title) LIKE ? OR LOWER(m.story) LIKE ? OR '
        'LOWER(COALESCE(m.location, \'\')) LIKE ?)',
      );
      args.addAll([value, value, value]);
    }
    if (filter.category != null) {
      where.add('m.category = ?');
      args.add(filter.category);
    }
    if (filter.albumId != null) {
      where.add('m.album_id = ?');
      args.add(filter.albumId);
    }
    if (filter.favoritesOnly) {
      where.add('m.is_favorite = 1');
    }
    final rows = await db.rawQuery(
      '''
      SELECT m.*
      FROM memories m
      ${where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}'}
      ORDER BY m.memory_date DESC, m.id DESC
      ''',
      args,
    );
    return _withPhotos(db, rows);
  }

  Future<PersonalMemory?> getMemory(int id) async {
    final db = await _database.database;
    final rows = await db.query(
      'memories',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return (await _withPhotos(db, rows)).single;
  }

  Future<int> saveMemory(
    PersonalMemory memory, {
    List<String> newPhotoPaths = const [],
    List<int> deletePhotoIds = const [],
  }) async {
    _validate(memory);
    final db = await _database.database;
    final now = DateTime.now().toIso8601String();
    final copiedFiles = <StoredFile>[];
    final filesToDelete = <String>[];

    try {
      final id = await db.transaction<int>((txn) async {
        late final int memoryId;
        if (memory.id == null) {
          memoryId = await txn.insert('memories', {
            'album_id': memory.albumId,
            'title': memory.title.trim(),
            'story': memory.story.trim(),
            'memory_date': memory.memoryDate.toIso8601String(),
            'location': _nullable(memory.location),
            'category': memory.category,
            'is_favorite': memory.isFavorite ? 1 : 0,
            'created_at': now,
            'updated_at': now,
          });
        } else {
          memoryId = memory.id!;
          final updated = await txn.update(
            'memories',
            {
              'album_id': memory.albumId,
              'title': memory.title.trim(),
              'story': memory.story.trim(),
              'memory_date': memory.memoryDate.toIso8601String(),
              'location': _nullable(memory.location),
              'category': memory.category,
              'is_favorite': memory.isFavorite ? 1 : 0,
              'updated_at': now,
            },
            where: 'id = ?',
            whereArgs: [memoryId],
          );
          if (updated == 0) {
            throw StateError('Kenangan tidak ditemukan.');
          }
        }

        if (deletePhotoIds.isNotEmpty) {
          final photoRows = await txn.query(
            'memory_photos',
            columns: ['relative_path'],
            where:
                'memory_id = ? AND id IN (${List.filled(deletePhotoIds.length, '?').join(',')})',
            whereArgs: [memoryId, ...deletePhotoIds],
          );
          filesToDelete.addAll(
            photoRows.map((row) => row['relative_path'] as String),
          );
          await txn.delete(
            'memory_photos',
            where:
                'memory_id = ? AND id IN (${List.filled(deletePhotoIds.length, '?').join(',')})',
            whereArgs: [memoryId, ...deletePhotoIds],
          );
        }

        final countRows = await txn.rawQuery(
          'SELECT COALESCE(MAX(sort_order), -1) AS max_order '
          'FROM memory_photos WHERE memory_id = ?',
          [memoryId],
        );
        var order = ((countRows.single['max_order'] as int?) ?? -1) + 1;
        for (final path in newPhotoPaths) {
          final stored = await _storage.copyMemoryPhoto(path, memoryId);
          copiedFiles.add(stored);
          await txn.insert('memory_photos', {
            'memory_id': memoryId,
            'relative_path': stored.relativePath,
            'original_name': stored.originalName,
            'sort_order': order++,
            'created_at': now,
          });
        }
        return memoryId;
      });

      for (final relativePath in filesToDelete) {
        await _storage.delete(relativePath);
      }
      return id;
    } catch (_) {
      for (final file in copiedFiles) {
        await _storage.delete(file.relativePath);
      }
      rethrow;
    }
  }

  Future<void> toggleFavorite(int id, bool isFavorite) async {
    final db = await _database.database;
    final updated = await db.update(
      'memories',
      {
        'is_favorite': isFavorite ? 1 : 0,
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
    if (updated == 0) {
      throw StateError('Kenangan tidak ditemukan.');
    }
  }

  Future<void> deleteMemory(int id) async {
    final db = await _database.database;
    final relativePaths = await db.transaction<List<String>>((txn) async {
      final rows = await txn.query(
        'memory_photos',
        columns: ['relative_path'],
        where: 'memory_id = ?',
        whereArgs: [id],
      );
      await txn.delete(
        'memory_photos',
        where: 'memory_id = ?',
        whereArgs: [id],
      );
      final deleted = await txn.delete(
        'memories',
        where: 'id = ?',
        whereArgs: [id],
      );
      if (deleted == 0) {
        throw StateError('Kenangan tidak ditemukan.');
      }
      return rows.map((row) => row['relative_path'] as String).toList();
    });
    for (final path in relativePaths) {
      await _storage.delete(path);
    }
  }

  Future<List<PersonalMemory>> _withPhotos(
    DatabaseExecutor db,
    List<Map<String, Object?>> rows,
  ) async {
    final result = <PersonalMemory>[];
    for (final row in rows) {
      final photoRows = await db.query(
        'memory_photos',
        where: 'memory_id = ?',
        whereArgs: [row['id']],
        orderBy: 'sort_order ASC, id ASC',
      );
      result.add(
        PersonalMemory.fromMap(
          row,
          photos: photoRows.map<MemoryPhoto>(MemoryPhoto.fromMap).toList(),
        ),
      );
    }
    return result;
  }

  void _validate(PersonalMemory memory) {
    if (memory.title.trim().isEmpty || memory.story.trim().isEmpty) {
      throw ArgumentError('Judul dan cerita kenangan tidak boleh kosong.');
    }
    if (!MemoryCategory.values.contains(memory.category)) {
      throw ArgumentError('Kategori kenangan tidak valid.');
    }
  }

  String? _nullable(String? value) {
    final normalized = value?.trim();
    return normalized == null || normalized.isEmpty ? null : normalized;
  }
}
