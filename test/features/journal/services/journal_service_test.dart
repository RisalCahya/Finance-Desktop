import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_space/data/database/app_database.dart';
import 'package:my_space/features/journal/models/journal_entry.dart';
import 'package:my_space/features/journal/services/journal_service.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  late Directory tempDirectory;
  late String databasePath;
  late AppDatabase appDatabase;
  late JournalService service;

  setUp(() async {
    tempDirectory = await Directory.systemTemp.createTemp(
      'my_personal_space_journal_test_',
    );
    databasePath = p.join(tempDirectory.path, 'journal.db');
    appDatabase = AppDatabase.test(
      databaseFactory: databaseFactoryFfi,
      databasePath: databasePath,
    );
    service = JournalService.test(database: appDatabase);
  });

  tearDown(() async {
    await appDatabase.close();
    if (await tempDirectory.exists()) {
      await tempDirectory.delete(recursive: true);
    }
  });

  test('creates, reads, and updates an entry with timestamps', () async {
    final entryAt = DateTime(2026, 2, 10, 19, 30);
    final id = await service.saveEntry(
      _entry(
        title: 'A productive day',
        content: 'Finished important work.',
        entryAt: entryAt,
        tags: const ['Work', 'Win'],
      ),
    );

    final created = await service.getEntry(id);
    expect(created, isNotNull);
    expect(created!.title, 'A productive day');
    expect(created.content, 'Finished important work.');
    expect(created.entryAt, entryAt);
    expect(created.tags, ['Win', 'Work']);
    expect(created.createdAt, isNotNull);
    expect(created.updatedAt, isNotNull);

    await service.saveEntry(
      JournalEntry(
        id: id,
        title: 'A very productive day',
        content: 'Finished important work and relaxed.',
        entryAt: entryAt,
        mood: JournalMood.excited,
        category: JournalCategory.work,
        tags: const ['Growth'],
      ),
    );

    final updated = await service.getEntry(id);
    expect(updated!.title, 'A very productive day');
    expect(updated.mood, JournalMood.excited);
    expect(updated.tags, ['Growth']);
    expect(updated.updatedAt!.isBefore(updated.createdAt!), isFalse);
  });

  test('validates empty title/content, mood, and category', () async {
    expect(service.saveEntry(_entry(title: '   ')), throwsArgumentError);
    expect(service.saveEntry(_entry(content: '\n')), throwsArgumentError);
    expect(service.saveEntry(_entry(mood: 'unknown')), throwsArgumentError);
    expect(service.saveEntry(_entry(category: 'unknown')), throwsArgumentError);

    expect(await service.getEntries(), isEmpty);
  });

  test('normalizes and reuses tags with many-to-many relations', () async {
    final firstId = await service.saveEntry(
      _entry(
        title: 'First',
        tags: const ['Morning   routine', 'morning routine', 'Health'],
      ),
    );
    final secondId = await service.saveEntry(
      _entry(title: 'Second', tags: const ['Morning routine']),
    );

    final tags = await service.getTags();
    expect(tags, ['Health', 'Morning routine']);

    final db = await appDatabase.database;
    final tagCount = (await db.rawQuery(
      'SELECT COUNT(*) AS count FROM journal_tags',
    )).single['count'];
    expect(tagCount, 2);
    expect(
      (await service.getEntries(
        filter: const JournalFilter(tag: '  MORNING ROUTINE '),
      )).map((entry) => entry.id).toSet(),
      {firstId, secondId},
    );
  });

  test(
    'searches title/content and filters date, mood, category, and tag',
    () async {
      await service.saveEntry(
        _entry(
          title: 'Project reflection',
          content: 'A difficult design decision.',
          entryAt: DateTime(2026, 3, 10, 12),
          mood: JournalMood.stressed,
          category: JournalCategory.work,
          tags: const ['Project'],
        ),
      );
      await service.saveEntry(
        _entry(
          title: 'Weekend walk',
          content: 'A peaceful morning outside.',
          entryAt: DateTime(2026, 3, 11, 8),
          mood: JournalMood.calm,
          category: JournalCategory.health,
          tags: const ['Wellness'],
        ),
      );

      expect(
        (await service.getEntries(
          filter: const JournalFilter(query: 'DECISION'),
        )).single.title,
        'Project reflection',
      );
      expect(
        (await service.getEntries(
          filter: JournalFilter(
            date: DateTime(2026, 3, 11),
            mood: JournalMood.calm,
            category: JournalCategory.health,
            tag: 'wellness',
          ),
        )).single.title,
        'Weekend walk',
      );
      expect(
        await service.getEntries(
          filter: const JournalFilter(
            mood: JournalMood.happy,
            category: JournalCategory.work,
          ),
        ),
        isEmpty,
      );
    },
  );

  test('groups calendar entry counts by local date', () async {
    await service.saveEntry(
      _entry(title: 'Morning', entryAt: DateTime(2026, 4, 2, 8)),
    );
    await service.saveEntry(
      _entry(title: 'Evening', entryAt: DateTime(2026, 4, 2, 20)),
    );
    await service.saveEntry(
      _entry(title: 'Next day', entryAt: DateTime(2026, 4, 3, 8)),
    );
    await service.saveEntry(
      _entry(title: 'Next month', entryAt: DateTime(2026, 5, 1)),
    );

    final counts = await service.getCalendarCounts(year: 2026, month: 4);
    expect(counts[DateTime(2026, 4, 2)], 2);
    expect(counts[DateTime(2026, 4, 3)], 1);
    expect(counts, hasLength(2));
  });

  test(
    'deleting an entry removes tag relations and keeps reusable tags',
    () async {
      final id = await service.saveEntry(
        _entry(title: 'Temporary', tags: const ['Reusable']),
      );
      await service.deleteEntry(id);

      expect(await service.getEntry(id), isNull);
      expect(await service.getTags(), ['Reusable']);
      final db = await appDatabase.database;
      expect(
        (await db.rawQuery('SELECT COUNT(*) AS count FROM journal_entry_tags'))
            .single['count'],
        0,
      );
    },
  );

  test('persists entries and relations after close and reopen', () async {
    final id = await service.saveEntry(
      _entry(
        title: 'Persistent',
        content: 'Still available after restart.',
        tags: const ['Local', 'Offline'],
      ),
    );
    await appDatabase.close();

    final reopenedDatabase = AppDatabase.test(
      databaseFactory: databaseFactoryFfi,
      databasePath: databasePath,
    );
    final reopenedService = JournalService.test(database: reopenedDatabase);
    addTearDown(reopenedDatabase.close);

    final entry = await reopenedService.getEntry(id);
    expect(entry!.title, 'Persistent');
    expect(entry.tags, ['Local', 'Offline']);
    expect(await appDatabase.verifyIntegrity(), 'ok');
  });
}

JournalEntry _entry({
  String title = 'Journal title',
  String content = 'Journal content',
  DateTime? entryAt,
  String mood = JournalMood.neutral,
  String category = JournalCategory.personal,
  List<String> tags = const [],
}) {
  return JournalEntry(
    title: title,
    content: content,
    entryAt: entryAt ?? DateTime(2026, 1, 1, 12),
    mood: mood,
    category: category,
    tags: tags,
  );
}
