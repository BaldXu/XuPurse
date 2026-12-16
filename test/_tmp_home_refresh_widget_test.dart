import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

import 'package:xupurse/core/constants/enums.dart';
import 'package:xupurse/data/database/database_manager.dart';
import 'package:xupurse/data/import/import_service.dart';
import 'package:xupurse/state/providers.dart';
import 'package:xupurse/ui/pages/home_page.dart';

Uint8List _buildQianjiNowDb() {
  final vfs = InMemoryFileSystem(
    name: 'tmp_${DateTime.now().microsecondsSinceEpoch}',
  );
  sqlite3.registerVirtualFileSystem(vfs);
  final db = sqlite3.open('/src.db', vfs: vfs.name);
  try {
    db.execute('''
      CREATE TABLE user_book (id INTEGER PRIMARY KEY, name TEXT, bookid INTEGER);
      CREATE TABLE user_asset (
        id INTEGER PRIMARY KEY, name TEXT, money REAL, type INTEGER, stype INTEGER,
        currency TEXT, createtime INTEGER, lastpaytime INTEGER, extra TEXT
      );
      CREATE TABLE category (
        id INTEGER PRIMARY KEY, name TEXT, type INTEGER, sort INTEGER, icon TEXT
      );
      CREATE TABLE user_bill (
        id INTEGER PRIMARY KEY, billid INTEGER, time INTEGER, type INTEGER,
        remark TEXT, money REAL, categoryid INTEGER, assetid INTEGER,
        fromid INTEGER, targetid INTEGER, extra TEXT
      );
    ''');
    db.execute(
      "INSERT INTO user_asset VALUES (1, '现金测试', 100, 1, 0, 'CNY', 1700000000, 0, NULL)",
    );
    db.execute(
      "INSERT INTO user_bill VALUES (1, 1781667839602156210, ${DateTime.now().millisecondsSinceEpoch ~/ 1000}, 0, '新导入', 12.5, 0, 1, -1, -1, NULL)",
    );
    return Uint8List.fromList(vfs.fileData['/src.db']!);
  } finally {
    db.dispose();
  }
}

void main() {
  testWidgets('home page refreshes after qianji import', (tester) async {
    late DatabaseManager mgr;
    await tester.runAsync(() async {
      mgr = DatabaseManager.inMemory();
      await mgr.createBook(name: '测试账本');
    });
    final container = ProviderContainer(
      overrides: [databaseManagerProvider.overrideWithValue(mgr)],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: HomePage()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('该范围内还没有账单'), findsOneWidget);

    await tester.runAsync(() async {
      final service = ImportService(mgr.current);
      final preview = await service.preview(
        source: ImportSource.qianji,
        bytes: _buildQianjiNowDb(),
      );
      await service.write(preview);
    });
    await tester.pumpAndSettle();
    expect(find.text('新导入'), findsOneWidget);

    // clear via raw customStatement (same as data_manage)
    await tester.runAsync(() async {
      final db = mgr.current;
      final tables = await db
          .customSelect(
            "SELECT name FROM sqlite_master WHERE type = 'table' AND name NOT LIKE 'sqlite_%'",
          )
          .get();
      await db.transaction(() async {
        for (final row in tables) {
          final name = row.data['name'] as String;
          await db.customStatement('DELETE FROM "$name"');
        }
        await mgr.seedBook(db);
      });
    });
    await tester.pumpAndSettle();
    print(
      'AFTER CLEAR STALE? new-import-found=${find.text('新导入').evaluate().isNotEmpty}',
    );
  });
}
