import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_space/data/database/app_database.dart';
import 'package:my_space/features/journal/screens/journal_overview.dart';
import 'package:my_space/features/journal/services/journal_service.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  late Directory tempDirectory;
  late AppDatabase appDatabase;
  late JournalService service;

  setUp(() async {
    tempDirectory = await Directory.systemTemp.createTemp(
      'my_personal_space_journal_widget_test_',
    );
    appDatabase = AppDatabase.test(
      databaseFactory: databaseFactoryFfi,
      databasePath: p.join(tempDirectory.path, 'journal_widget.db'),
    );
    service = JournalService.test(database: appDatabase);
  });

  tearDown(() async {
    await appDatabase.close();
    if (await tempDirectory.exists()) {
      await tempDirectory.delete(recursive: true);
    }
  });

  testWidgets('Journal renders empty state in a compact viewport', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(640, 480));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(),
        home: Scaffold(body: JournalOverview(service: service)),
      ),
    );
    await tester.runAsync(() async {
      await service.getEntries();
    });
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(tester.takeException(), isNull);
    expect(find.text('Journal'), findsOneWidget);
    expect(find.text('Belum ada jurnal'), findsOneWidget);
    expect(find.text('Tulis Jurnal Pertama'), findsOneWidget);
  });
}
