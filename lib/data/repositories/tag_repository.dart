import 'package:drift/drift.dart';

import '../database/app_database.dart';
import 'bill_sql.dart';

/// 单个标签的汇总统计（金额为账本本位币，万分之元）。
class TagStat {
  const TagStat({this.count = 0, this.expense = 0, this.income = 0});

  /// 关联账单数：所有关联该标签的有效账单行（不排除「不计入收支」、
  /// 不排除转账），只用于「使用次数」展示，不参与金额口径。
  final int count;

  /// 累计支出：支出净额（扣退款），排除「不计入收支」，不含转账。
  final int expense;

  /// 累计收入：收入合计，排除「不计入收支」，不含转账。
  final int income;

  static const TagStat empty = TagStat();
}

/// 标签详情页使用的账单点（按时间倒序）。
class TagBillPoint {
  const TagBillPoint({
    required this.time,
    required this.type,
    required this.amount,
    required this.included,
  });

  final int time;
  final String type;

  /// 净额（支出已扣退款；转账为原金额）。
  final int amount;

  /// 是否计入收支统计（排除 excludeFromStats / notInTotal）。
  final bool included;
}

/// 标签数据访问。
class TagRepository {
  TagRepository(this._db);

  final AppDatabase _db;

  Stream<List<Tag>> watchAll() =>
      (_db.select(_db.tags)..orderBy([
            (t) => OrderingTerm.asc(t.sort),
            (t) => OrderingTerm.asc(t.createdAt),
          ]))
          .watch();

  Future<List<Tag>> getAll() =>
      (_db.select(_db.tags)..orderBy([
            (t) => OrderingTerm.asc(t.sort),
            (t) => OrderingTerm.asc(t.createdAt),
          ]))
          .get();

  Future<Tag?> getById(String id) =>
      (_db.select(_db.tags)..where((t) => t.id.equals(id))).getSingleOrNull();

  /// 按名称查找（导入去重）。limit(1)：同名标签可能存在，多行会抛 StateError。
  Future<Tag?> findByName(String name) =>
      (_db.select(_db.tags)
            ..where((t) => t.name.equals(name))
            ..limit(1))
          .getSingleOrNull();

  Future<void> insert(TagsCompanion entry) => _db.into(_db.tags).insert(entry);

  Future<void> update(String id, TagsCompanion entry) =>
      (_db.update(_db.tags)..where((t) => t.id.equals(id))).write(entry);

  /// 删除标签：同一事务内先清理 bill_tags 关联，避免留下孤儿关联。
  Future<void> delete(String id) => _db.transaction(() async {
    await (_db.delete(_db.billTags)..where((t) => t.tagId.equals(id))).go();
    await (_db.delete(_db.tags)..where((t) => t.id.equals(id))).go();
  });

  // ---------- 标签分类（tag_groups） ----------

  Stream<List<TagGroup>> watchGroups() =>
      (_db.select(_db.tagGroups)..orderBy([
            (g) => OrderingTerm.asc(g.sort),
            (g) => OrderingTerm.asc(g.createdAt),
          ]))
          .watch();

  Future<void> insertGroup(TagGroupsCompanion entry) =>
      _db.into(_db.tagGroups).insert(entry);

  Future<void> updateGroup(String id, TagGroupsCompanion entry) =>
      (_db.update(_db.tagGroups)..where((g) => g.id.equals(id))).write(entry);

  /// 删除分类：该分类下的标签自动回到「未分类」（group_id 置空），
  /// 不删除标签、不影响账单关联。
  Future<void> deleteGroup(String id) => _db.transaction(() async {
    await (_db.update(_db.tags)..where((t) => t.groupId.equals(id))).write(
      const TagsCompanion(groupId: Value(null)),
    );
    await (_db.delete(_db.tagGroups)..where((g) => g.id.equals(id))).go();
  });

  // ---------- 标签统计 ----------

  /// 全部标签的汇总统计（全历史账单）。账单/关联/退款任意变化都会重发。
  Stream<Map<String, TagStat>> watchStats() =>
      _statsQuery().watch().map(_mapStats);

  Selectable<QueryRow> _statsQuery() => _db.customSelect(
    'SELECT bt.tag_id AS tid, COUNT(DISTINCT b.id) AS cnt, '
    "SUM(CASE WHEN b.type = 'expense'$kNotExcludedSqlB "
    "THEN $kBillNetSqlB ELSE 0 END) AS expense, "
    "SUM(CASE WHEN b.type = 'income'$kNotExcludedSqlB "
    'THEN b.amount ELSE 0 END) AS income '
    'FROM bill_tags bt JOIN bills b ON b.id = bt.bill_id '
    'GROUP BY bt.tag_id',
    readsFrom: {_db.bills, _db.billTags, _db.refunds},
  );

  Map<String, TagStat> _mapStats(List<QueryRow> rows) => {
    for (final r in rows)
      r.data['tid'] as String: TagStat(
        count: r.data['cnt'] as int? ?? 0,
        expense: r.data['expense'] as int? ?? 0,
        income: r.data['income'] as int? ?? 0,
      ),
  };

  /// 某个标签关联的全部账单点（时间倒序），详情页在 Dart 侧按周期筛选。
  Stream<List<TagBillPoint>> watchBillPoints(String tagId) =>
      _billPointsQuery(tagId).watch().map(
        (rows) => [
          for (final r in rows)
            TagBillPoint(
              time: r.data['t'] as int? ?? 0,
              type: r.data['ty'] as String? ?? 'expense',
              amount: r.data['amt'] as int? ?? 0,
              included: (r.data['included'] as int? ?? 0) == 1,
            ),
        ],
      );

  Selectable<QueryRow> _billPointsQuery(String tagId) => _db.customSelect(
    'SELECT b.time AS t, b.type AS ty, ($kBillNetSqlB) AS amt, '
    'CASE WHEN $kNotExcludedCondB THEN 1 ELSE 0 END AS included '
    'FROM bill_tags bt JOIN bills b ON b.id = bt.bill_id '
    'WHERE bt.tag_id = ? ORDER BY b.time DESC',
    variables: [Variable.withString(tagId)],
    readsFrom: {_db.bills, _db.billTags, _db.refunds},
  );
}
