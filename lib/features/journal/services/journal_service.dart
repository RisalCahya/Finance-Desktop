import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../../data/database/app_database.dart';
import '../models/journal_entry.dart';

class JournalService {
  JournalService._(this._database);

  JournalService.test({required AppDatabase database}) : this._(database);

  static final JournalService instance = JournalService._(AppDatabase.instance);

  final AppDatabase _database;

  Future<List<JournalEntry>> getEntries({
    JournalFilter filter = const JournalFilter(),
  }) async {
    final db = await _database.database;
    final where = <String>[];
    final args = <Object?>[];

    if (filter.query.trim().isNotEmpty) {
      where.add('(LOWER(je.title) LIKE ? OR LOWER(je.content) LIKE ?)');
      final query = '%${filter.query.trim().toLowerCase()}%';
      args.addAll([query, query]);
    }
    if (filter.date != null) {
      where.add('substr(je.entry_at, 1, 10) = ?');
      args.add(_dateKey(filter.date!));
    }
    if (filter.mood != null) {
      where.add('je.mood = ?');
      args.add(filter.mood);
    }
    if (filter.category != null) {
      where.add('je.category = ?');
      args.add(filter.category);
    }
    if (filter.tag != null) {
      where.add('''
        EXISTS (
          SELECT 1
          FROM journal_entry_tags jet
          INNER JOIN journal_tags jt
            ON jt.id = jet.journal_tag_id
          WHERE jet.journal_entry_id = je.id
            AND jt.normalized_name = ?
        )
      ''');
      args.add(_normalizeTag(filter.tag!));
    }

    final rows = await db.rawQuery(
      '''
      SELECT je.*
      FROM journal_entries je
      ${where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}'}
      ORDER BY je.entry_at DESC, je.id DESC
      ''',
      args,
    );

    return _withTags(db, rows);
  }

  Future<JournalEntry?> getEntry(int id) async {
    final db = await _database.database;
    final rows = await db.query(
      'journal_entries',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return (await _withTags(db, rows)).single;
  }

  Future<List<String>> getTags() async {
    final db = await _database.database;
    final rows = await db.query(
      'journal_tags',
      columns: ['name'],
      orderBy: 'name COLLATE NOCASE ASC',
    );
    return rows.map((row) => row['name'] as String).toList();
  }

  Future<Map<DateTime, int>> getCalendarCounts({
    required int year,
    required int month,
  }) async {
    final db = await _database.database;
    final start = DateTime(year, month, 1);
    final end = DateTime(year, month + 1, 1);
    final rows = await db.rawQuery(
      '''
      SELECT substr(entry_at, 1, 10) AS entry_date, COUNT(*) AS count
      FROM journal_entries
      WHERE entry_at >= ? AND entry_at < ?
      GROUP BY entry_date
      ORDER BY entry_date
      ''',
      [start.toIso8601String(), end.toIso8601String()],
    );

    return {
      for (final row in rows)
        DateTime.parse(row['entry_date'] as String): row['count'] as int,
    };
  }

  Future<int> saveEntry(JournalEntry entry) async {
    _validate(entry);
    final db = await _database.database;
    final now = DateTime.now();
    final normalizedTags = _uniqueTags(entry.tags);

    return db.transaction<int>((txn) async {
      late final int id;
      if (entry.id == null) {
        id = await txn.insert('journal_entries', {
          'title': entry.title.trim(),
          'content': entry.content.trim(),
          'entry_at': entry.entryAt.toIso8601String(),
          'mood': entry.mood,
          'category': entry.category,
          'created_at': now.toIso8601String(),
          'updated_at': now.toIso8601String(),
        });
      } else {
        id = entry.id!;
        final updated = await txn.update(
          'journal_entries',
          {
            'title': entry.title.trim(),
            'content': entry.content.trim(),
            'entry_at': entry.entryAt.toIso8601String(),
            'mood': entry.mood,
            'category': entry.category,
            'updated_at': now.toIso8601String(),
          },
          where: 'id = ?',
          whereArgs: [id],
        );
        if (updated == 0) {
          throw StateError('Jurnal tidak ditemukan.');
        }
        await txn.delete(
          'journal_entry_tags',
          where: 'journal_entry_id = ?',
          whereArgs: [id],
        );
      }

      for (final tag in normalizedTags) {
        final tagRows = await txn.query(
          'journal_tags',
          columns: ['id'],
          where: 'normalized_name = ?',
          whereArgs: [_normalizeTag(tag)],
          limit: 1,
        );
        late final int tagId;
        if (tagRows.isEmpty) {
          tagId = await txn.insert('journal_tags', {
            'name': tag,
            'normalized_name': _normalizeTag(tag),
            'created_at': now.toIso8601String(),
          });
        } else {
          tagId = tagRows.single['id'] as int;
        }
        await txn.insert('journal_entry_tags', {
          'journal_entry_id': id,
          'journal_tag_id': tagId,
        });
      }

      return id;
    });
  }

  Future<void> deleteEntry(int id) async {
    final db = await _database.database;
    await db.transaction<void>((txn) async {
      final existing = await txn.query(
        'journal_entries',
        columns: ['id'],
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );
      if (existing.isEmpty) {
        throw StateError('Jurnal tidak ditemukan.');
      }
      await txn.delete(
        'journal_entry_tags',
        where: 'journal_entry_id = ?',
        whereArgs: [id],
      );
      await txn.delete('journal_entries', where: 'id = ?', whereArgs: [id]);
    });
  }

  Future<List<JournalEntry>> _withTags(
    DatabaseExecutor db,
    List<Map<String, Object?>> rows,
  ) async {
    final result = <JournalEntry>[];
    for (final row in rows) {
      final tagRows = await db.rawQuery(
        '''
        SELECT jt.name
        FROM journal_entry_tags jet
        INNER JOIN journal_tags jt ON jt.id = jet.journal_tag_id
        WHERE jet.journal_entry_id = ?
        ORDER BY jt.name COLLATE NOCASE ASC
        ''',
        [row['id']],
      );
      result.add(
        JournalEntry.fromMap(
          row,
          tags: tagRows.map((tag) => tag['name'] as String).toList(),
        ),
      );
    }
    return result;
  }

  void _validate(JournalEntry entry) {
    if (entry.title.trim().isEmpty || entry.content.trim().isEmpty) {
      throw ArgumentError('Judul dan isi jurnal tidak boleh kosong.');
    }
    if (!JournalMood.values.contains(entry.mood)) {
      throw ArgumentError('Mood jurnal tidak valid.');
    }
    if (!JournalCategory.values.contains(entry.category)) {
      throw ArgumentError('Kategori jurnal tidak valid.');
    }
  }

  List<String> _uniqueTags(List<String> tags) {
    final result = <String, String>{};
    for (final rawTag in tags) {
      final tag = rawTag.trim().replaceAll(RegExp(r'\s+'), ' ');
      if (tag.isEmpty) {
        continue;
      }
      result.putIfAbsent(_normalizeTag(tag), () => tag);
    }
    return result.values.toList();
  }

  String _normalizeTag(String tag) =>
      tag.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();

  String _dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}
