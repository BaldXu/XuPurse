import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

import 'package:xupurse/core/constants/enums.dart';
import 'package:xupurse/data/database/database_manager.dart';
import 'package:xupurse/data/import/import_models.dart';
import 'package:xupurse/data/import/import_service.dart';

/// 构造第三方 .db 文件字节流。
Uint8List _buildDb(void Function(Database db) build) {
  final vfs = InMemoryFileSystem(
    name: 'test_src_${DateTime.now().microsecondsSinceEpoch}',
  );
  sqlite3.registerVirtualFileSystem(vfs);
  final db = sqlite3.open('/src.db', vfs: vfs.name);
  try {
    build(db);
    return Uint8List.fromList(vfs.fileData['/src.db']!);
  } finally {
    db.dispose();
  }
}

/// 按钱迹真实库（long-used 样本报告）构造：根/二级分类同名不同父，
/// TYPE=20 退款单（EXTRA.refundsid 为 19 位原单 billid）。
Uint8List _friendLikeDb() {
  return _buildDb((db) {
    db.execute('''
      CREATE TABLE category (
        _id INTEGER PRIMARY KEY, NAME TEXT, TYPE INTEGER NOT NULL,
        SORT INTEGER NOT NULL, PARENT_ID INTEGER NOT NULL, LEVEL INTEGER NOT NULL
      );
      CREATE TABLE user_bill (
        _id INTEGER PRIMARY KEY, billid INTEGER NOT NULL, TIME INTEGER NOT NULL,
        TYPE INTEGER NOT NULL, REMARK TEXT, MONEY REAL NOT NULL,
        CATEGORY_ID INTEGER NOT NULL, ASSETID INTEGER NOT NULL,
        FROMID INTEGER NOT NULL, TARGETID INTEGER NOT NULL,
        EXTRA TEXT, DESCINFO TEXT
      );
    ''');
    db.execute('''
      INSERT INTO category VALUES
        (10404083, '三餐', 0, 0, -1, 1),
        (12694508, '早餐', 0, 500, 10404083, 2),
        (12694511, '水果', 0, 500, 10404083, 2),
        (174847612, '旅行', 0, 500, -1, 1),
        (176088308, '交通', 0, 502, 174847612, 2),
        (176088310, '三餐', 0, 504, 174847612, 2),
        (10404108, '外快', 1, 4, -1, 1),
        (105065976, '二手置换', 1, 500, 10404108, 2);
    ''');
    db.execute('''
      INSERT INTO user_bill VALUES
        (1, 1709464284752176303, 1709464272, 0, '原单', 100.0, 12694508,
         -1, -1, -1,
         '{"baoxiaov":-1.0,"bxsid":-1,"rfds":{"17614497321939488":30.0},"refundsid":-1}',
         NULL),
        (2, 17614497321939488, 1761449725, 20, '退款备注', 30.0, 12694508,
         -1, -1, -1, '{"refundsid":1709464284752176303}', NULL),
        (3, 17614497321939489, 1761449726, 20, NULL, 20.0, 12694508,
         -1, -1, -1, '{"refundsid":1709464284752176303}', NULL),
        (4, 1700000000000000004, 1700000000, 0, '旅行交通', 5.0, 176088308,
         -1, -1, -1, NULL, NULL),
        (5, 1700000000000000005, 1700000001, 1, '二手出掉', 12.0, 105065976,
         -1, -1, -1, NULL, NULL),
        (6, 1700000000000000006, 1700000002, 20, '孤儿退款', 1.0, 12694508,
         -1, -1, -1, '{"refundsid":1700000000000000099}', NULL);
    ''');
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('钱迹 TYPE=20 退款与二级分类层级导入', () async {
    final mgr = DatabaseManager.inMemory();
    await mgr.createBook(name: '测试账本');
    final db = mgr.current;
    final service = ImportService(db);
    final preview = await service.preview(
      source: ImportSource.qianji,
      bytes: _friendLikeDb(),
    );
    final mapped = preview.mapped;

    // 孤儿退款跳过并告警；两笔退款挂在同一原单上
    expect(
      mapped.warnings.any((w) => w.contains('退款账单') && w.contains('找不到原账单')),
      isTrue,
    );
    expect(mapped.bills, hasLength(3));
    expect(mapped.refunds, hasLength(2));

    // 种子分类 id（库内已由 seedBook 写入）
    final existing = await db.select(db.categories).get();
    final seedFood = existing.firstWhere((c) => c.seedKey == 'food');
    final seedEntertainment = existing.firstWhere(
      (c) => c.seedKey == 'entertainment',
    );
    final seedIncome = existing.firstWhere((c) => c.seedKey == 'income');
    final seedBreakfast = existing.firstWhere((c) => c.seedKey == 'breakfast');

    // 根分类挂种子；二级分类只在同一顶层父分类下复用同名种子分类，
    // 跨父同名（旅行→三餐、旅行→交通）按身份新建，不按名称跨父归并。
    expect(mapped.categories, hasLength(4));
    final fruit = mapped.categories.firstWhere((c) => c.name.value == '水果');
    expect(fruit.parentId.value, seedFood.id);
    final travelTraffic = mapped.categories.firstWhere(
      (c) => c.name.value == '交通',
    );
    expect(travelTraffic.parentId.value, seedEntertainment.id);
    final travelMeal = mapped.categories.firstWhere(
      (c) => c.name.value == '三餐',
    );
    expect(travelMeal.parentId.value, seedEntertainment.id);
    final secondHand = mapped.categories.firstWhere(
      (c) => c.name.value == '二手置换',
    );
    expect(
      secondHand.parentId.value,
      seedIncome.id,
      reason: '父「外快」映射到种子二级「兼职外快」，子分类必须挂到顶层「收入」下',
    );

    // 账单：二级分类直接引最终映射 id；早餐复用种子早餐
    final original = mapped.bills.firstWhere((b) => b.comment.value == '原单');
    expect(original.categoryId.value, seedBreakfast.id);
    final travelBill = mapped.bills.firstWhere(
      (b) => b.comment.value == '旅行交通',
    );
    expect(travelBill.categoryId.value, travelTraffic.id.value);
    final incomeBill = mapped.bills.firstWhere(
      (b) => b.comment.value == '二手出掉',
    );
    expect(incomeBill.categoryId.value, secondHand.id.value);

    // 落库：TYPE=20 不生成账单；refunds 关联到原单 bill 的 XuPurse id
    final result = await service.write(preview);
    expect(result.created, greaterThan(0));
    final bills = await db.select(db.bills).get();
    expect(bills, hasLength(3));
    final refunds = await db.select(db.refunds).get();
    expect(refunds, hasLength(2));
    final originalId = bills.firstWhere((b) => b.comment == '原单').id;
    expect(refunds.every((r) => r.billId == originalId), isTrue);
    expect(refunds.fold<int>(0, (s, r) => s + r.amount), 500000);
    expect(refunds.any((r) => r.comment == '退款备注'), isTrue);

    // 幂等：增量再导入不重复生成账单/退款/分类
    final preview2 = await service.preview(
      source: ImportSource.qianji,
      bytes: _friendLikeDb(),
    );
    await service.write(preview2, mode: ImportMode.incremental);
    expect(await db.select(db.bills).get(), hasLength(3));
    expect(await db.select(db.refunds).get(), hasLength(2));
    expect(
      (await db.select(db.categories).get())
          .where((c) => c.parentId == seedFood.id)
          .length,
      greaterThanOrEqualTo(1),
    );
  });
}
