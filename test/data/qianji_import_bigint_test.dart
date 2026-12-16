import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

import 'package:xupurse/core/constants/enums.dart';
import 'package:xupurse/data/database/database_manager.dart';
import 'package:xupurse/data/import/db_reader.dart';
import 'package:xupurse/data/import/id_mapping.dart';
import 'package:xupurse/data/import/import_models.dart';
import 'package:xupurse/data/import/import_service.dart';
import 'package:xupurse/data/import/qianji_mapper.dart';
import 'package:xupurse/data/import/qianji_parser.dart';

/// 钱迹 billid 是 19 位毫秒级 ID（epochMs*1e6+随机），超出 JS 安全整数 2^53。
/// Web 端 sqlite3 WASM 对这类 INTEGER 返回 BigInt，原生端返回 int；这里锁定
/// 两种形态下都不丢单、幂等 key 不丢低位。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('钱迹导入大整数 ID 适配', () {
    test('db_reader 支持 BigInt 与精确 ID 文本', () {
      const raw = '1781667839602156210';
      final big = BigInt.parse(raw);
      expect(asInt(big), big.toInt());
      expect(asDouble(big), big.toDouble());
      expect(asIdString(big), raw);
      expect(asIdString(raw), raw);
      expect(asIdString(12345), '12345');
      expect(asIdString(null), '');
    });

    test('mapper 支持 BigInt billid，幂等映射保留完整 19 位', () async {
      final mgr = DatabaseManager.inMemory();
      await mgr.createBook(name: '测试账本');
      final db = mgr.current;
      const raw = '1781667839602156210';
      final idMapper = IdMapper(db, ImportSource.qianji);
      await idMapper.loadAll();
      final ctx = MapperContext(
        accounts: await db.select(db.accounts).get(),
        categories: await db.select(db.categories).get(),
      );
      final data = QianjiParsedData(
        accountBooks: const [],
        accounts: const [],
        categories: const [],
        bills: [
          {
            'billid': BigInt.parse(raw),
            'time': 1700000000,
            'type': 0,
            'money': 12.34,
            'categoryid': 0,
            'assetid': -1,
            'extra': null,
          },
        ],
      );

      final mapped = mapQianjiToXuPurse(data, idMapper, ctx);

      expect(
        mapped.bills,
        hasLength(1),
        reason: '超 2^53 的 billid 不能被当成 null 跳过',
      );
      expect(mapped.bills.single.amount.value, 123400);
      expect(mapped.bills.single.id.value, idMapper.find('bill', raw));
    });

    test('真实列名 + 19 位 billid + STATUS=2 账单能正常导入并落映射', () async {
      final vfs = InMemoryFileSystem(
        name: 'qianji_big_${DateTime.now().microsecondsSinceEpoch}',
      );
      sqlite3.registerVirtualFileSystem(vfs);
      final src = sqlite3.open('/src.db', vfs: vfs.name);
      late Uint8List bytes;
      try {
        // 列名/列序照抄钱迹真实库 user_bill。
        src.execute('''
          CREATE TABLE user_bill (
            _id INTEGER PRIMARY KEY AUTOINCREMENT, billid INTEGER NOT NULL,
            USERID TEXT, TIME INTEGER NOT NULL, TYPE INTEGER NOT NULL,
            REMARK TEXT, MONEY REAL NOT NULL, STATUS INTEGER NOT NULL,
            CATEGORY_ID INTEGER NOT NULL, IMAGES TEXT, PAYTYPE INTEGER NOT NULL,
            updatetime INTEGER NOT NULL, createtime INTEGER NOT NULL,
            PLATFORM INTEGER NOT NULL, ASSETID INTEGER NOT NULL,
            FROMID INTEGER NOT NULL, TARGETID INTEGER NOT NULL, EXTRA TEXT,
            DESCINFO TEXT, bookid INTEGER NOT NULL, USERNAME TEXT,
            FROMACT TEXT, TARGETACT TEXT, IMPORT_PACK_ID INTEGER NOT NULL,
            BOOK_NAME TEXT
          );
        ''');
        src.execute(
          'INSERT INTO user_bill VALUES '
          "(1, 1781667839602156210, 'u', 1700000000, 1, '', 88.5, 2, 0, "
          'NULL, 0, 0, 1700000000, 0, -1, -1, -1, NULL, NULL, -1, NULL, NULL, '
          'NULL, 0, NULL)',
        );
        bytes = Uint8List.fromList(vfs.fileData['/src.db']!);
      } finally {
        src.dispose();
      }

      final mgr = DatabaseManager.inMemory();
      await mgr.createBook(name: '测试账本');
      final service = ImportService(mgr.current);
      final preview = await service.preview(
        source: ImportSource.qianji,
        bytes: bytes,
        fileName: 'qianjiapp',
      );

      expect(
        preview.mapped.bills,
        hasLength(1),
        reason: 'STATUS=2 是新增/编辑态，应照常导入',
      );
      expect(preview.mapped.bills.single.type.value, 'income');
      expect(preview.mapped.bills.single.amount.value, 885000);

      await service.write(preview);
      final mappings = await mgr.current
          .select(mgr.current.importMappings)
          .get();
      expect(
        mappings.any(
          (m) => m.entityType == 'bill' && m.sourceId == '1781667839602156210',
        ),
        isTrue,
        reason: '幂等映射 key 必须是完整 19 位 billid',
      );
    });
  });
}
