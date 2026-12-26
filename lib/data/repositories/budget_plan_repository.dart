import 'package:drift/drift.dart';

import '../../core/utils/ids.dart';
import '../../domain/budget/budget_models.dart';
import '../database/app_database.dart';

/// 月度预算 2.0 的数据访问（方案 / 配置版本 / 特殊月份 / 分类分配 / 提醒）。
class BudgetPlanRepository {
  BudgetPlanRepository(this._db);

  final AppDatabase _db;

  // ---------- 方案 ----------

  Future<BudgetPlan?> getPlan() async {
    final rows =
        await (_db.select(_db.budgetPlans)
              ..orderBy([(t) => OrderingTerm.asc(t.createdAt)])
              ..limit(1))
            .get();
    return rows.isEmpty ? null : rows.first;
  }

  Future<void> insertPlan(BudgetPlansCompanion entry) =>
      _db.into(_db.budgetPlans).insert(entry);

  Future<void> updatePlan(String id, BudgetPlansCompanion entry) =>
      (_db.update(_db.budgetPlans)..where((t) => t.id.equals(id))).write(entry);

  // ---------- 默认配置版本 ----------

  Future<List<BudgetConfig>> getConfigs(String planId) => (_db.select(
    _db.budgetConfigs,
  )..where((t) => t.planId.equals(planId))).get();

  Future<BudgetConfig?> getConfigForMonth(
    String planId,
    int year,
    int month,
  ) async {
    final rows =
        await (_db.select(_db.budgetConfigs)..where(
              (t) =>
                  t.planId.equals(planId) &
                  t.effectiveYear.equals(year) &
                  t.effectiveMonth.equals(month),
            ))
            .get();
    return rows.isEmpty ? null : rows.first;
  }

  Future<void> insertConfig(BudgetConfigsCompanion entry) =>
      _db.into(_db.budgetConfigs).insert(entry);

  Future<void> updateConfig(String id, BudgetConfigsCompanion entry) =>
      (_db.update(
        _db.budgetConfigs,
      )..where((t) => t.id.equals(id))).write(entry);

  // ---------- 特殊月份 ----------

  Future<List<BudgetMonth>> getSpecials(String planId) => (_db.select(
    _db.budgetMonths,
  )..where((t) => t.planId.equals(planId))).get();

  Future<BudgetMonth?> getSpecial(String planId, int year, int month) async {
    final rows =
        await (_db.select(_db.budgetMonths)..where(
              (t) =>
                  t.planId.equals(planId) &
                  t.year.equals(year) &
                  t.month.equals(month),
            ))
            .get();
    return rows.isEmpty ? null : rows.first;
  }

  Future<void> insertSpecial(BudgetMonthsCompanion entry) =>
      _db.into(_db.budgetMonths).insert(entry);

  Future<void> updateSpecial(String id, BudgetMonthsCompanion entry) =>
      (_db.update(
        _db.budgetMonths,
      )..where((t) => t.id.equals(id))).write(entry);

  Future<void> deleteSpecial(String id) =>
      (_db.delete(_db.budgetMonths)..where((t) => t.id.equals(id))).go();

  // ---------- 分类分配 ----------

  Future<List<BudgetAllocation>> getAllocations(String planId) => (_db.select(
    _db.budgetAllocations,
  )..where((t) => t.planId.equals(planId))).get();

  Future<void> deleteAllocationsOfOwner(String ownerId) => (_db.delete(
    _db.budgetAllocations,
  )..where((t) => t.ownerId.equals(ownerId))).go();

  Future<void> insertAllocation(BudgetAllocationsCompanion entry) =>
      _db.into(_db.budgetAllocations).insert(entry);

  /// 整体替换某个 owner（配置版本 / 特殊月份）的分类分配。
  Future<void> replaceAllocations({
    required String planId,
    required String ownerType,
    required String ownerId,
    required List<BudgetAllocationInput> inputs,
    required int now,
  }) async {
    await deleteAllocationsOfOwner(ownerId);
    for (final input in inputs) {
      await insertAllocation(
        BudgetAllocationsCompanion.insert(
          id: genId(),
          planId: planId,
          ownerType: ownerType,
          ownerId: ownerId,
          categoryId: input.categoryId,
          amount: input.amount,
          sort: Value(input.sort),
          createdAt: now,
          updatedAt: now,
        ),
      );
    }
  }

  // ---------- 提醒事件 / 免打扰 ----------

  Future<List<BudgetReminderEvent>> getReminderEvents(String planId) =>
      (_db.select(_db.budgetReminderEvents)
            ..where((t) => t.planId.equals(planId))
            ..orderBy([(t) => OrderingTerm.desc(t.triggeredAt)]))
          .get();

  Future<void> insertReminderEvents(List<BudgetReminderEventsCompanion> rows) {
    return _db.batch((batch) {
      batch.insertAll(_db.budgetReminderEvents, rows);
    });
  }

  Future<List<BudgetMute>> getMutes(String planId) => (_db.select(
    _db.budgetMutes,
  )..where((t) => t.planId.equals(planId))).get();

  Future<BudgetMute?> getMute(
    String planId,
    String scope,
    String periodKey,
  ) async {
    final rows =
        await (_db.select(_db.budgetMutes)..where(
              (t) =>
                  t.planId.equals(planId) &
                  t.scope.equals(scope) &
                  t.periodKey.equals(periodKey),
            ))
            .get();
    return rows.isEmpty ? null : rows.first;
  }

  Future<void> insertMute(BudgetMutesCompanion entry) =>
      _db.into(_db.budgetMutes).insert(entry);

  Future<void> updateMute(String id, BudgetMutesCompanion entry) =>
      (_db.update(_db.budgetMutes)..where((t) => t.id.equals(id))).write(entry);

  // ---------- 聚合读取 ----------

  Future<BudgetPlanData?> loadPlanData() async {
    final plan = await getPlan();
    if (plan == null) return null;
    final configs = await getConfigs(plan.id);
    final specials = await getSpecials(plan.id);
    final allocations = await getAllocations(plan.id);
    return BudgetPlanData(
      plan: plan,
      configs: configs,
      specials: specials,
      allocations: allocations,
    );
  }
}
