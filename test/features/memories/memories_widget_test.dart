import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_space/data/database/app_database.dart';
import 'package:my_space/data/storage/local_file_storage.dart';
import 'package:my_space/features/memories/screens/memories_overview.dart';
import 'package:my_space/features/memories/models/memory_model.dart';
import 'package:my_space/features/memories/services/memory_service.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  testWidgets('Memories fits a compact desktop viewport', (tester) async {
    final database = AppDatabase.test(
      databaseFactory: databaseFactoryFfi,
      databasePath: p.join('build', 'test', 'memories-widget.db'),
    );
    final service = _ImmediateMemoryService(
      database: database,
      storage: LocalFileStorage(rootPath: p.join('build', 'test', 'memories')),
    );
    addTearDown(database.close);
    await tester.binding.setSurfaceSize(const Size(640, 480));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(),
        home: Scaffold(body: MemoriesOverview(service: service)),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('Memories'), findsOneWidget);
    expect(find.text('Belum ada kenangan'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });
}

class _ImmediateMemoryService extends MemoryService {
  _ImmediateMemoryService({required super.database, required super.storage})
    : super.test();

  @override
  Future<List<PersonalMemory>> getMemories({
    MemoryFilter filter = const MemoryFilter(),
  }) async {
    return const [];
  }

  @override
  Future<List<MemoryAlbum>> getAlbums() async {
    return const [];
  }
}
