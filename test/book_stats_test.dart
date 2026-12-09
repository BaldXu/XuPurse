import 'package:flutter_test/flutter_test.dart';
import 'package:xupurse/data/database/app_database.dart';
import 'package:xupurse/data/database/database_manager.dart';
import 'package:xupurse/data/repositories/book_stats_repository.dart';

/// 我的页用户卡统计缓存：增量维护 + 首条被删后整算 + 跨账本聚合。
void main() {
  Future<({DatabaseManager mgr, String bookId, AppDatabase db})> openBook() async {
    final mgr = DatabaseManager.inMemory();
    final bookId = await mgr.createBook(name: '测试账本');
    final db = await mgr.openBook(bookId);
    return (mgr: mgr, bookId: bookId, db: db);
  }

  Future<void> insertBill(AppDatabase db, String id, int time) async {
    await db
        .into(db.bills)
        .insert(
          BillsCompanion.insert(
            id: id,
            type: 'expense',
            categoryId: 'c1',
            amount: 100,
            time: time,
            createdAt: time,
            updatedAt: time,
          ),
        );
  }

  test('增量：条数累加、首条取更早', () async {
    final b = await openBook();
    final repo = BookStatsRepository(b.mgr);

    await insertBill(b.db, 'b1', 5000);
    await repo.billAdded(b.db, b.bookId, 5000);
    var s = await repo.watchUserStats().first;
    expect(s.billCount, 1);
    expect(s.firstBillTime, 5000);

    await insertBill(b.db, 'b2', 3000);
    await repo.billAdded(b.db, b.bookId, 3000);
    s = await repo.watchUserStats().first;
    expect(s.billCount, 2);
    expect(s.firstBillTime, 3000, reason: '更早的账单要顶掉首条时间');
  });

  test('删除非首条：只减条数；删除首条：整算回填', () async {
    final b = await openBook();
    final repo = BookStatsRepository(b.mgr);

    await insertBill(b.db, 'b1', 1000);
    await insertBill(b.db, 'b2', 2000);
    await insertBill(b.db, 'b3', 3000);
    await repo.billAdded(b.db, b.bookId, 1000);
    await repo.billAdded(b.db, b.bookId, 2000);
    await repo.billAdded(b.db, b.bookId, 3000);

    // 删末尾一条：只 -1
    await (b.db.delete(b.db.bills)..where((t) => t.id.equals('b3'))).go();
    await repo.billRemoved(b.db, b.bookId, 3000);
    var s = await repo.watchUserStats().first;
    expect(s.billCount, 2);
    expect(s.firstBillTime, 1000);

    // 删首条：整算后首条变成 2000
    await (b.db.delete(b.db.bills)..where((t) => t.id.equals('b1'))).go();
    await repo.billRemoved(b.db, b.bookId, 1000);
    s = await repo.watchUserStats().first;
    expect(s.billCount, 1);
    expect(s.firstBillTime, 2000);
  });

  test('跨账本聚合：SUM 条数、MIN 首条', () async {
    final b = await openBook();
    final repo = BookStatsRepository(b.mgr);
    await insertBill(b.db, 'b1', 8000);
    await repo.billAdded(b.db, b.bookId, 8000);

    final second = await b.mgr.createBook(name: '第二本');
    final db2 = await b.mgr.openBook(second);
    await insertBill(db2, 'c1', 2000);
    await insertBill(db2, 'c2', 9000);
    await repo.billAdded(db2, second, 2000);
    await repo.billAdded(db2, second, 9000);

    final s = await repo.watchUserStats().first;
    expect(s.billCount, 3);
    expect(s.firstBillTime, 2000);

    // 删账本：统计行随账本清掉
    await b.mgr.deleteBook(second);
    final after = await repo.watchUserStats().first;
    expect(after.billCount, 1);
    expect(after.firstBillTime, 8000);
  });

  test('坚持天数：按日历差 +1，首日算第 1 天', () {
    expect(const UserStats(billCount: 0).keepDays, 1);
    final today = DateTime.now();
    final tenDaysAgo = DateTime(
      today.year,
      today.month,
      today.day,
    ).subtract(const Duration(days: 9));
    final stats = UserStats(
      billCount: 5,
      firstBillTime: tenDaysAgo.millisecondsSinceEpoch,
    );
    expect(stats.keepDays, 10);
  });
}
