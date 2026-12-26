import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';

import 'package:xupurse/core/constants/enums.dart';
import 'package:xupurse/data/database/app_database.dart';
import 'package:xupurse/data/database/database_manager.dart';
import 'package:xupurse/data/repositories/bill_explore_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late DatabaseManager mgr;
  late BillExploreRepository repo;

  Future<void> insertBill({
    required String id,
    required String type,
    required String categoryId,
    required int amount,
    required int time,
    String? comment,
    String? accountId,
    String? incomeAccountId,
    String? extra,
  }) async {
    final db = mgr.current;
    await db
        .into(db.bills)
        .insert(
          BillsCompanion.insert(
            id: id,
            type: type,
            categoryId: categoryId,
            amount: amount,
            accountId: Value(accountId),
            incomeAccountId: Value(incomeAccountId),
            time: time,
            comment: Value(comment),
            extra: Value(extra),
            createdAt: time,
            updatedAt: time,
          ),
        );
  }

  setUp(() async {
    mgr = DatabaseManager.inMemory();
    await mgr.createBook(name: '测试账本');
    final db = mgr.current;
    repo = BillExploreRepository(db);
    await db.delete(db.bills).go();
    await db.delete(db.billTags).go();
    await db.delete(db.tags).go();
    await db.delete(db.categories).go();
    await db.delete(db.refunds).go();
    await db
        .into(db.categories)
        .insert(
          CategoriesCompanion.insert(
            id: 'cat-parent',
            type: 'expense',
            name: '餐饮',
            createdAt: 1,
            updatedAt: 1,
          ),
        );
    await db
        .into(db.categories)
        .insert(
          CategoriesCompanion.insert(
            id: 'cat-child',
            type: 'expense',
            name: '咖啡',
            parentId: const Value('cat-parent'),
            createdAt: 1,
            updatedAt: 1,
          ),
        );
    await db
        .into(db.categories)
        .insert(
          CategoriesCompanion.insert(
            id: 'cat-income',
            type: 'income',
            name: '工资',
            createdAt: 1,
            updatedAt: 1,
          ),
        );
    await db
        .into(db.tags)
        .insert(
          TagsCompanion.insert(
            id: 'tag-a',
            name: '日常',
            createdAt: 1,
            updatedAt: 1,
          ),
        );
    await db
        .into(db.tags)
        .insert(
          TagsCompanion.insert(
            id: 'tag-b',
            name: '咖啡相关',
            createdAt: 1,
            updatedAt: 1,
          ),
        );

    final t1 = DateTime(2026, 12, 1, 10).millisecondsSinceEpoch;
    final t2 = DateTime(2026, 12, 2, 10).millisecondsSinceEpoch;
    final t3 = DateTime(2026, 12, 3, 10).millisecondsSinceEpoch;
    final t4 = DateTime(2026, 12, 4, 10).millisecondsSinceEpoch;
    await insertBill(
      id: 'b1',
      type: 'expense',
      categoryId: 'cat-child',
      amount: 1000000,
      time: t1,
      comment: '咖啡',
      accountId: 'a',
    );
    await insertBill(
      id: 'b2',
      type: 'expense',
      categoryId: 'cat-child',
      amount: 2000000,
      time: t2,
      comment: '咖啡豆',
      accountId: 'a',
    );
    await insertBill(
      id: 'b3',
      type: 'income',
      categoryId: 'cat-income',
      amount: 5000000,
      time: t3,
      comment: '工资',
      accountId: 'a',
    );
    await insertBill(
      id: 'b4',
      type: 'transfer',
      categoryId: 'cat-transfer',
      amount: 300000,
      time: t4,
      accountId: 'a',
      incomeAccountId: 'b',
    );
    await insertBill(
      id: 'b5',
      type: 'expense',
      categoryId: 'cat-child',
      amount: 999000,
      time: t1,
      comment: '不计入',
      accountId: 'a',
      extra: '{"excludeFromStats":true}',
    );
    await db
        .into(db.billTags)
        .insert(BillTagsCompanion.insert(billId: 'b1', tagId: 'tag-a'));
    await db
        .into(db.billTags)
        .insert(BillTagsCompanion.insert(billId: 'b2', tagId: 'tag-b'));
    await db
        .into(db.refunds)
        .insert(
          RefundsCompanion.insert(
            id: 'r1',
            billId: 'b2',
            amount: 500000,
            time: t2,
            createdAt: t2,
            updatedAt: t2,
          ),
        );
  });

  test('列表总数与统计口径分离', () async {
    const all = BillQuery();
    expect(await repo.countList(all), 5);

    final s = await repo.summary(all);
    expect(s.expense, 2500000, reason: '100 + (200 - 50)');
    expect(s.expenseCount, 2);
    expect(s.income, 5000000);
    expect(s.incomeCount, 1);
    expect(s.transferCount, 1);
    expect(s.transferAmount, 300000);
  });

  test('关键词、标签 AND/OR、分类过滤走 SQL', () async {
    final keyword = await repo.searchPage(
      const BillQuery(keyword: '咖啡'),
      sort: BillSort.timeDesc,
    );
    expect(keyword.map((b) => b.id).toSet(), {'b1', 'b2', 'b5'});

    final byTag = await repo.searchPage(
      const BillQuery(tagIds: {'tag-a', 'tag-b'}, tagMatch: BillTagMatchMode.any),
      sort: BillSort.timeDesc,
    );
    expect(byTag.map((b) => b.id).toSet(), {'b1', 'b2'});

    final allTags = await repo.searchPage(
      const BillQuery(tagIds: {'tag-a', 'tag-b'}, tagMatch: BillTagMatchMode.all),
      sort: BillSort.timeDesc,
    );
    expect(allTags, isEmpty);

    final byParent = await repo.searchPage(
      const BillQuery(categoryIds: {'cat-parent', 'cat-child'}),
      sort: BillSort.timeDesc,
    );
    expect(byParent.map((b) => b.id).toSet(), {'b1', 'b2', 'b5'});
  });

  test('排序、聚合、趋势、金额分布', () async {
    final sorted = await repo.searchPage(
      const BillQuery(type: BillType.expense),
      sort: BillSort.amountDesc,
    );
    expect(sorted.first.id, 'b2');

    final cats = await repo.categorySums(
      const BillQuery(type: BillType.expense),
      BillType.expense,
    );
    expect(cats.single.categoryId, 'cat-child');
    expect(cats.single.amount, 2500000);

    final tags = await repo.tagSums(const BillQuery(type: BillType.expense));
    expect({for (final t in tags) t.tagId: t.count}, {'tag-a': 1, 'tag-b': 1});

    final trend = await repo.trendAndDays(const BillQuery(), 'day');
    expect(trend.dayTotals.length, 4);
    expect(trend.points.length, 4);

    final bins = await repo.amountDistribution(
      const BillQuery(type: BillType.expense),
      BillType.expense,
    );
    expect(bins.fold<int>(0, (s, b) => s + b.count), 2);
  });
}
