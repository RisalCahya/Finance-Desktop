import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_space/data/database/app_database.dart';
import 'package:my_space/data/storage/local_file_storage.dart';
import 'package:my_space/features/memories/models/memory_model.dart';
import 'package:my_space/features/memories/services/memory_service.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  late Directory tempDirectory;
  late String databasePath;
  late AppDatabase database;
  late LocalFileStorage storage;
  late MemoryService service;

  setUp(() async {
    tempDirectory = await Directory.systemTemp.createTemp(
      'my_personal_space_memory_test_',
    );
    databasePath = p.join(tempDirectory.path, 'memories.db');
    database = AppDatabase.test(
      databaseFactory: databaseFactoryFfi,
      databasePath: databasePath,
    );
    storage = LocalFileStorage(rootPath: p.join(tempDirectory.path, 'app'));
    service = MemoryService.test(database: database, storage: storage);
  });

  tearDown(() async {
    await database.close();
    if (await tempDirectory.exists()) {
      await tempDirectory.delete(recursive: true);
    }
  });

  test('creates albums and memories with multiple copied photos', () async {
    final albumId = await service.saveAlbum(
      const MemoryAlbum(name: 'Family', description: 'Family moments'),
    );
    final first = await _photo(tempDirectory.path, 'first.jpg');
    final second = await _photo(tempDirectory.path, 'second.png');

    final memoryId = await service.saveMemory(
      _memory(
        albumId: albumId,
        title: 'Birthday',
        story: 'A wonderful family celebration.',
      ),
      newPhotoPaths: [first.path, second.path],
    );

    final memory = await service.getMemory(memoryId);
    expect(memory!.albumId, albumId);
    expect(memory.photos, hasLength(2));
    expect(
      memory.photos.first.relativePath,
      isNot(contains(tempDirectory.path)),
    );
    for (final photo in memory.photos) {
      expect(await File(storage.resolve(photo.relativePath)).exists(), isTrue);
    }
  });

  test('validates memory title, story, and category', () async {
    await expectLater(
      service.saveMemory(_memory(title: ' ')),
      throwsArgumentError,
    );
    await expectLater(
      service.saveMemory(_memory(story: '\n')),
      throwsArgumentError,
    );
    await expectLater(
      service.saveMemory(_memory(category: 'invalid')),
      throwsArgumentError,
    );
    expect(await service.getMemories(), isEmpty);
  });

  test('filters search, album, category, and favorites', () async {
    final albumId = await service.saveAlbum(
      const MemoryAlbum(name: 'Favorite'),
    );
    final favoriteId = await service.saveMemory(
      _memory(
        albumId: albumId,
        title: 'Beach day',
        story: 'Sunset by the ocean.',
        location: 'Bali',
        isFavorite: true,
      ),
    );
    await service.saveMemory(
      _memory(
        title: 'Office launch',
        category: MemoryCategory.achievement,
        story: 'Product launch.',
      ),
    );

    expect(
      (await service.getMemories(filter: const MemoryFilter(query: 'ocean')))
          .single
          .id,
      favoriteId,
    );
    expect(
      (await service.getMemories(
        filter: MemoryFilter(albumId: albumId, favoritesOnly: true),
      )).single.id,
      favoriteId,
    );
    await service.toggleFavorite(favoriteId, false);
    expect(
      await service.getMemories(
        filter: const MemoryFilter(favoritesOnly: true),
      ),
      isEmpty,
    );
  });

  test('deletes photo relations and copied files with the memory', () async {
    final source = await _photo(tempDirectory.path, 'delete.jpg');
    final id = await service.saveMemory(
      _memory(title: 'Delete me'),
      newPhotoPaths: [source.path],
    );
    final before = await service.getMemory(id);
    final copiedPath = storage.resolve(before!.photos.single.relativePath);

    await service.deleteMemory(id);

    expect(await service.getMemory(id), isNull);
    expect(await File(copiedPath).exists(), isFalse);
    final db = await database.database;
    expect(
      (await db.rawQuery('SELECT COUNT(*) AS count FROM memory_photos'))
          .single['count'],
      0,
    );
  });

  test(
    'missing source fails without leaving a memory or copied files',
    () async {
      await expectLater(
        service.saveMemory(
          _memory(title: 'Missing photo'),
          newPhotoPaths: [p.join(tempDirectory.path, 'missing.jpg')],
        ),
        throwsStateError,
      );
      expect(await service.getMemories(), isEmpty);
    },
  );

  test('persists relative photo paths after close and reopen', () async {
    final source = await _photo(tempDirectory.path, 'persistent.jpg');
    final id = await service.saveMemory(
      _memory(title: 'Persistent'),
      newPhotoPaths: [source.path],
    );
    await database.close();

    final reopened = AppDatabase.test(
      databaseFactory: databaseFactoryFfi,
      databasePath: databasePath,
    );
    final reopenedService = MemoryService.test(
      database: reopened,
      storage: storage,
    );
    addTearDown(reopened.close);

    final memory = await reopenedService.getMemory(id);
    expect(memory, isNotNull);
    expect(memory!.photos, hasLength(1));
    expect(
      await File(storage.resolve(memory.photos.single.relativePath)).exists(),
      isTrue,
    );
    expect(await reopened.verifyIntegrity(), 'ok');
  });
}

Future<File> _photo(String root, String name) async {
  final file = File(p.join(root, name));
  await file.writeAsBytes([1, 2, 3, 4, 5], flush: true);
  return file;
}

PersonalMemory _memory({
  int? albumId,
  String title = 'Memory',
  String story = 'A personal story.',
  String? location,
  String category = MemoryCategory.personal,
  bool isFavorite = false,
}) {
  return PersonalMemory(
    albumId: albumId,
    title: title,
    story: story,
    memoryDate: DateTime(2026, 6, 20),
    location: location,
    category: category,
    isFavorite: isFavorite,
  );
}
