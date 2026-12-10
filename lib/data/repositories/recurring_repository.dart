import 'package:drift/drift.dart';

import '../database/app_database.dart';

/// 周期记账数据访问（规则 + 执行记录）。
///
/// 不做业务判断（补记/幂等/汇率都在 RecurringService），只提供读写与 watch。
class RecurringRepository {
  RecurringRepository(this._db);

  final AppDatabase _db;

  // ---------- 规则 ----------

  Stream<List<RecurringRule>> watchRules() =>
      (_db.select(_db.recurringRules)..orderBy([
            (t) => OrderingTerm.asc(t.status),
            (t) => OrderingTerm.asc(t.createdAt),
          ]))
          .watch();

  Future<List<RecurringRule>> getAll() => (_db.select(
    _db.recurringRules,
  )..orderBy([(t) => OrderingTerm.asc(t.createdAt)])).get();

  /// 需要检查到期的规则：状态 active 且游标不为空。
  Future<List<RecurringRule>> getDueRules(DateTime now) {
    final ms = now.millisecondsSinceEpoch;
    return (_db.select(_db.recurringRules)..where(
          (t) =>
              t.status.equals('active') &
              t.nextRunAt.isNotNull() &
              t.nextRunAt.isSmallerOrEqualValue(ms),
        ))
        .get();
  }

  Future<List<RecurringRule>> getActive() => (_db.select(
    _db.recurringRules,
  )..where((t) => t.status.equals('active'))).get();

  Future<RecurringRule?> getRule(String id) => (_db.select(
    _db.recurringRules,
  )..where((t) => t.id.equals(id))).getSingleOrNull();

  Stream<RecurringRule?> watchRule(String id) => (_db.select(
    _db.recurringRules,
  )..where((t) => t.id.equals(id))).watchSingleOrNull();

  Future<void> insertRule(RecurringRulesCompanion entry) =>
      _db.into(_db.recurringRules).insert(entry);

  Future<void> updateRule(String id, RecurringRulesCompanion entry) =>
      (_db.update(
        _db.recurringRules,
      )..where((t) => t.id.equals(id))).write(entry);

  Future<void> deleteRule(String id) =>
      (_db.delete(_db.recurringRules)..where((t) => t.id.equals(id))).go();

  // ---------- 执行记录 ----------

  static const int recentLimit = 80;

  Stream<List<RecurringExecution>> watchRecentExecutions({
    int limit = recentLimit,
  }) =>
      (_db.select(_db.recurringExecutions)
            ..orderBy([(t) => OrderingTerm.desc(t.generatedAt)])
            ..limit(limit))
          .watch();

  Future<List<RecurringExecution>> recentExecutions({
    int limit = recentLimit,
  }) =>
      (_db.select(_db.recurringExecutions)
            ..orderBy([(t) => OrderingTerm.desc(t.generatedAt)])
            ..limit(limit))
          .get();

  Stream<List<RecurringExecution>> watchExecutionsOf(
    String ruleId, {
    int limit = 60,
  }) =>
      (_db.select(_db.recurringExecutions)
            ..where((t) => t.ruleId.equals(ruleId))
            ..orderBy([(t) => OrderingTerm.desc(t.scheduledAt)])
            ..limit(limit))
          .watch();

  Future<RecurringExecution?> findExecution(String ruleId, int scheduledDay) =>
      (_db.select(_db.recurringExecutions)..where(
            (t) =>
                t.ruleId.equals(ruleId) & t.scheduledDay.equals(scheduledDay),
          ))
          .getSingleOrNull();

  Future<RecurringExecution?> getExecution(String id) => (_db.select(
    _db.recurringExecutions,
  )..where((t) => t.id.equals(id))).getSingleOrNull();

  /// 尝试占位一条执行记录；命中唯一键时返回 false（幂等）。
  ///
  /// 必须先占位再建账单：占位与账单在同一事务里，失败一起回滚。
  Future<bool> tryInsertExecution(RecurringExecutionsCompanion entry) async {
    await _db
        .into(_db.recurringExecutions)
        .insert(entry, mode: InsertMode.insertOrIgnore);
    // insertOrIgnore 无返回值语义，回查确认本次是否真的写进去了。
    final row = await findExecution(
      entry.ruleId.value,
      entry.scheduledDay.value,
    );
    return row?.id == entry.id.value;
  }

  Future<void> updateExecution(String id, RecurringExecutionsCompanion entry) =>
      (_db.update(
        _db.recurringExecutions,
      )..where((t) => t.id.equals(id))).write(entry);

  /// 本月已成功生成的笔数（撤销的不算），用于列表页 Hero 汇总。
  Future<int> countGeneratedInRange(int startMs, int endMs) async {
    final count = _db.recurringExecutions.id.count();
    final row =
        await (_db.selectOnly(_db.recurringExecutions)
              ..addColumns([count])
              ..where(
                _db.recurringExecutions.generatedAt.isBiggerOrEqualValue(
                      startMs,
                    ) &
                    _db.recurringExecutions.generatedAt.isSmallerThanValue(
                      endMs,
                    ) &
                    _db.recurringExecutions.status.equals('ok'),
              ))
            .getSingle();
    return row.read(count) ?? 0;
  }
}
