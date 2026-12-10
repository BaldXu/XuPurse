import 'package:drift/drift.dart';

import '../../core/utils/ids.dart';
import '../database/app_database.dart';
import '../database/database_manager.dart';
import '../database/global_database.dart';

/// 我的页用户卡展示的跨账本统计（派生数据）。
class UserStats {
  const UserStats({required this.billCount, this.firstBillTime});

  const UserStats.empty() : billCount = 0, firstBillTime = null;

  /// 全部账本账单总条数（含转账、调账账单：按 bills 表行数计）。
  final int billCount;

  /// 全部账本中最早一条账单的时间（毫秒）；无账单为 null。
  final int? firstBillTime;

  /// 坚持记账的第 N 天：首条账单所在日 → 今天的天数差 + 1。
  ///
  /// 只按日历差算，中间断记不影响天数（不是连续打卡）；还没有账单时按第 1
  /// 天展示，作为「今天就开始」的引导。
  int get keepDays {
    final first = firstBillTime;
    if (first == null) return 1;
    final start = DateTime.fromMillisecondsSinceEpoch(first);
    final now = DateTime.now();
    final days = DateTime(
      now.year,
      now.month,
      now.day,
    ).difference(DateTime(start.year, start.month, start.day)).inDays;
    return days < 0 ? 1 : days + 1;
  }
}

/// 每账本账单统计的读写（全局库 book_stats 表）。
///
/// 读：一次 SUM/MIN（账本行数，通常个位数），与账单量无关。
/// 写：记账时 O(1) 单行更新；只有批量变化（导入/恢复/清空）才整算一次。
class BookStatsRepository {
  BookStatsRepository(this._mgr);

  final DatabaseManager _mgr;

  /// 聚合流：账本增删或任一账本计数变化都会推送。
  Stream<UserStats> watchUserStats() async* {
    final global = await _mgr.global();
    await for (final rows in global.select(global.bookStats).watch()) {
      yield _aggregate(rows);
    }
  }

  UserStats _aggregate(List<BookStat> rows) {
    var count = 0;
    int? first;
    for (final r in rows) {
      count += r.billCount;
      final t = r.firstBillTime;
      if (t != null && (first == null || t < first)) first = t;
    }
    return UserStats(billCount: count, firstBillTime: first);
  }

  /// 回填：给已登记但还没有统计行的账本整算一次。
  ///
  /// 只在全局库从 v1 升级上来、老账本首次与我页「碰面」时发生；正常路径
  /// 下每本账都有行，这个循环不会打开任何数据库。
  ///
  /// 容错：账本库可能结构损坏（例如旧版本遗留的半截库，缺 `bills` 表）。
  /// 那种情况下整算会抛异常，**不能让它把「我的」页的跨账本统计整页带崩**——
  /// 记录一次、本次进程内跳过，其它账本照常统计。
  Future<void> ensureReady() async {
    final global = await _mgr.global();
    final books = await global.select(global.books).get();
    final rows = await global.select(global.bookStats).get();
    final known = {for (final r in rows) r.bookId};
    for (final b in books) {
      if (known.contains(b.id)) continue;
      if (_brokenBooks.contains(b.id)) continue;
      final db = await _mgr.openBookReadOnly(b.id);
      try {
        await rebuild(db, b.id);
      } catch (_) {
        // 结构损坏的账本：跳过，不让它影响其它账本的统计与整页渲染。
        _brokenBooks.add(b.id);
      }
    }
  }

  /// 本次进程内已确认结构损坏的账本（避免每次进「我的」页都重复报错）。
  static final Set<String> _brokenBooks = <String>{};

  /// 整算一个账本（导入 / 恢复 / 清空 / 首条被删后的兜底）。
  Future<void> rebuild(AppDatabase db, String bookId) async {
    final row = await db
        .customSelect('SELECT COUNT(*) AS c, MIN(time) AS m FROM bills')
        .getSingle();
    final count = (row.data['c'] as int?) ?? 0;
    final first = row.data['m'] as int?;
    final global = await _mgr.global();
    await global
        .into(global.bookStats)
        .insertOnConflictUpdate(
          BookStatsCompanion.insert(
            bookId: bookId,
            billCount: Value(count),
            firstBillTime: Value(first),
            updatedAt: nowMs(),
          ),
        );
  }

  /// 新增一条账单：条数 +1，首条时间取更早者（单条 SQL 原子完成）。
  ///
  /// 用 [customUpdate] 而不是 customStatement：前者带 `updates` 表集合，
  /// 能让 drift 的 watch 流发出变更通知（我的页用户卡即时刷新）。
  Future<void> billAdded(AppDatabase db, String bookId, int time) async {
    final global = await _mgr.global();
    final now = nowMs();
    await global.customUpdate(
      'INSERT INTO book_stats (book_id, bill_count, first_bill_time, updated_at) '
      'VALUES (?, 1, ?, ?) '
      'ON CONFLICT(book_id) DO UPDATE SET '
      'bill_count = bill_count + 1, '
      'first_bill_time = CASE '
      'WHEN first_bill_time IS NULL OR ? < first_bill_time THEN ? '
      'ELSE first_bill_time END, '
      'updated_at = ?',
      variables: [
        Variable(bookId),
        Variable(time),
        Variable(now),
        Variable(time),
        Variable(time),
        Variable(now),
      ],
      updates: {global.bookStats},
    );
  }

  /// 删除一条账单：条数 -1；删的正好是首条时整算一次（罕见路径）。
  Future<void> billRemoved(AppDatabase db, String bookId, int time) async {
    final global = await _mgr.global();
    final row = await (global.select(
      global.bookStats,
    )..where((t) => t.bookId.equals(bookId))).getSingleOrNull();
    if (row == null) return;
    final first = row.firstBillTime;
    if (first == null || time <= first) {
      await rebuild(db, bookId);
      return;
    }
    await (global.update(
      global.bookStats,
    )..where((t) => t.bookId.equals(bookId))).write(
      BookStatsCompanion(
        billCount: Value(row.billCount > 0 ? row.billCount - 1 : 0),
        updatedAt: Value(nowMs()),
      ),
    );
  }

  /// 改账单时间：条数不变，首条时间可能变早**也可能变晚**。
  ///
  /// 必须同时看旧时间：改的正好是首条账单时，只把 first 往前推会让首条时间
  /// 永远停在旧值（坚持天数越算越大）。命中首条就整算一次（罕见路径）。
  Future<void> billTimeChanged(
    AppDatabase db,
    String bookId,
    int oldTime,
    int newTime,
  ) async {
    final global = await _mgr.global();
    final row = await (global.select(
      global.bookStats,
    )..where((t) => t.bookId.equals(bookId))).getSingleOrNull();
    if (row == null) return;
    final first = row.firstBillTime;
    if (first == null || oldTime <= first) {
      // 改的可能是首条：整算一次（也顺手修好历史遗留的偏差）。
      await rebuild(db, bookId);
      return;
    }
    if (newTime >= first) return; // 既不是首条、也没有更早，无需变动
    await global.customUpdate(
      'UPDATE book_stats SET first_bill_time = ?, updated_at = ? '
      'WHERE book_id = ?',
      variables: [Variable(newTime), Variable(nowMs()), Variable(bookId)],
      updates: {global.bookStats},
    );
  }

  /// 账本被删除：连带清掉统计行（跨账本聚合自动减掉）。
  Future<void> forgetBook(String bookId) async {
    final global = await _mgr.global();
    await (global.delete(
      global.bookStats,
    )..where((t) => t.bookId.equals(bookId))).go();
  }
}

/// 绑定到「某个账本」的统计写入口，供 BillService / ImportService 调用。
///
/// 可选注入：测试里构造服务时不传，统计逻辑完全不执行。
class BookStatsSink {
  BookStatsSink(this._repo, this._db, this._bookId);

  final BookStatsRepository _repo;
  final AppDatabase _db;
  final String _bookId;

  Future<void> billAdded(int time) => _repo.billAdded(_db, _bookId, time);

  Future<void> billRemoved(int time) => _repo.billRemoved(_db, _bookId, time);

  Future<void> billTimeChanged(int oldTime, int newTime) =>
      _repo.billTimeChanged(_db, _bookId, oldTime, newTime);

  Future<void> rebuild() => _repo.rebuild(_db, _bookId);
}
