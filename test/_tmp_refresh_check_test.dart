import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

import 'package:xupurse/core/constants/enums.dart';
import 'package:xupurse/data/database/database_manager.dart';
import 'package:xupurse/data/import/import_service.dart';
import 'package:xupurse/state/providers.dart';

Uint8List _buildQianjiNowDb() {
  final vfs = InMemoryFileSystem(name: 'tmp_${DateTime.now().microsecondsSinceEpoch}');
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
    db.execute("INSERT INTO user_asset VALUES (1, '现金测试', 100, 1, 0, 'CNY', 1700000000, 0, NULL)");
    db.execute("INSERT INTO user_bill VALUES (1, 1781667839602156210, ${DateTime.now().millisecondsSinceEpoch ~/ 1000}, 0, '新导入', 12.5, 0, 1, -1, -1, NULL)");
    return Uint8List.fromList(vfs.fileData['/src.db']!);
  } finally {
    db.dispose();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('import + clear refresh home billsProvider', () async {
    final mgr = DatabaseManager.inMemory();
    await mgr.createBook(name: '测试账本');
    final db = mgr.current;
    final container = ProviderContainer(
      overrides: [databaseManagerProvider.overrideWithValue(mgr)],
    );
    addTearDown(container.dispose);
    container.listen(billsProvider, (_, __) {});
    await Future<void>.delayed(const Duration(milliseconds: 100));
    print('INITIAL bills=${container.read(billsProvider).value?.length}');

    final service = ImportService(db);
    final bytes = _buildQianjiNowDb();
    final preview = await service.preview(source: ImportSource.qianji, bytes: bytes);
    print('preview bills=${preview.mapped.bills.length} warnings=${preview.mapped.warnings}');
    final res = await service.write(preview);
    print('write created=${res.created} updated=${res.updated}');
    for (var i = 0; i < 10; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
      final s = container.read(billsProvider);
      print('AFTER IMPORT t=${(i + 1) * 100}ms value=${s.value?.length} id=${s.value?.firstOrNull?.id} loading=${s.isLoading} err=${s.error}');
      if ((s.value?.length ?? 0) > 0) break;
    }
    print('db bills=${(await db.select(db.bills).get()).length}');

    // clear all via raw customStatement (same as data_manage)
    final tables = await db
        .customSelect("SELECT name FROM sqlite_master WHERE type = 'table' AND name NOT LIKE 'sqlite_%'")
        .get();
    await db.transaction(() async {
      for (final row in tables) {
        final name = row.data['name'] as String;
        await db.customStatement('DELETE FROM "$name"');
      }
      await mgr.seedBook(db);
    });
    for (var i = 0; i < 6; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
      final s = container.read(billsProvider);
      print('AFTER CLEAR t=${(i + 1) * 100}ms value=${s.value?.length} id=${s.value?.firstOrNull?.id} loading=${s.isLoading}');
    }
    print('db bills after clear=${(await db.select(db.bills).get()).length}');

    // Re-import right after clear: does billsProvider recover?
    final preview2 = await service.preview(source: ImportSource.qianji, bytes: bytes);
    await service.write(preview2);
    for (var i = 0; i < 6; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
      final s = container.read(billsProvider);
      print('AFTER REIMPORT t=${(i + 1) * 100}ms value=${s.value?.length} id=${s.value?.firstOrNull?.id} time=${s.value?.firstOrNull?.time}');
    }
  });
}
