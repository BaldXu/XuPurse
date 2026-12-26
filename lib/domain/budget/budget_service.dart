import 'dart:math' as math;

import 'package:drift/drift.dart' show Value, Variable;

import '../../core/constants/enums.dart';
import '../../core/utils/ids.dart';
import '../../data/database/app_database.dart';
import '../../data/repositories/bill_repository.dart';
import '../../data/repositories/bill_sql.dart';
import '../../data/repositories/budget_plan_repository.dart';
import '../../data/repositories/refund_repository.dart';
import 'budget_category_tree.dart';
import 'budget_models.dart';
import 'budget_period.dart';

/// 月度预算业务：读取配置、计算周期进度、保存配置、提醒阈值同步。
class BudgetService {
  BudgetService(this._db)
    : _repo = BudgetPlanRepository(_db),
      _billRepo = BillRepository(_db),
      _refundRepo = RefundRepository(_db);

  final AppDatabase _db;
  final BudgetPlanRepository _repo;
  final BillRepository _billRepo;
  final RefundRepository _refundRepo;

  // ---------- 读取 ----------

  Future<BudgetPlanData?> loadPlanData() => _repo.loadPlanData();

  // ---------- 保存 ----------

  /// 保存默认月预算与分类分配。
  ///
  /// - 首次调用创建方案；
  /// - 默认预算改动从「当前月」生效：当前月已有版本就更新该版本，否则新开一版，
  ///   过往月份保持原版本（历史预算不回溯）；
  /// - 已单独设置的特殊月份不受影响。
  Future<String> saveDefaultBudget({
    String? name,
    required int amount,
    required List<BudgetAllocationInput> allocations,
    DateTime? effectiveDate,
  }) async {
    if (amount <= 0) {
      throw ArgumentError.value(amount, 'amount', '预算金额必须大于 0');
    }
    final now = DateTime.now();
    final effective = effectiveDate ?? now;
    final nowMs = now.millisecondsSinceEpoch;
    final nameInput = (name ?? '').trim();
    final inputs = _cleanAllocations(allocations);
    final totalAllocated = inputs.fold<int>(0, (sum, a) => sum + a.amount);
    if (totalAllocated > amount) {
      throw ArgumentError('分类预算合计不能超过月度总预算');
    }

    return _db.transaction(() async {
      final existing = await _repo.getPlan();
      final cleanName = nameInput.isEmpty
          ? (existing?.name ?? '月度生活预算')
          : nameInput;
      final String planId;
      if (existing == null) {
        planId = genId();
        await _repo.insertPlan(
          BudgetPlansCompanion.insert(
            id: planId,
            name: cleanName,
            defaultAmount: amount,
            createdAt: nowMs,
            updatedAt: nowMs,
          ),
        );
      } else {
        planId = existing.id;
        await _repo.updatePlan(
          planId,
          BudgetPlansCompanion(
            name: Value(cleanName),
            defaultAmount: Value(amount),
            updatedAt: Value(nowMs),
          ),
        );
      }

      final config = await _repo.getConfigForMonth(
        planId,
        effective.year,
        effective.month,
      );
      final String configId;
      if (config == null) {
        configId = genId();
        await _repo.insertConfig(
          BudgetConfigsCompanion.insert(
            id: configId,
            planId: planId,
            effectiveYear: effective.year,
            effectiveMonth: effective.month,
            amount: amount,
            createdAt: nowMs,
            updatedAt: nowMs,
          ),
        );
      } else {
        configId = config.id;
        await _repo.updateConfig(
          configId,
          BudgetConfigsCompanion(
            amount: Value(amount),
            updatedAt: Value(nowMs),
          ),
        );
      }
      await _repo.replaceAllocations(
        planId: planId,
        ownerType: 'config',
        ownerId: configId,
        inputs: inputs,
        now: nowMs,
      );
      return planId;
    });
  }

  /// 保存/新增特殊月份预算（带独立的分类分配）。
  Future<void> saveSpecialMonth({
    required String planId,
    required int year,
    required int month,
    required int amount,
    required List<BudgetAllocationInput> allocations,
  }) async {
    if (month < 1 || month > 12) {
      throw ArgumentError.value(month, 'month', '月份必须在 1-12 之间');
    }
    if (amount <= 0) {
      throw ArgumentError.value(amount, 'amount', '预算金额必须大于 0');
    }
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final inputs = _cleanAllocations(allocations);
    final totalAllocated = inputs.fold<int>(0, (sum, a) => sum + a.amount);
    if (totalAllocated > amount) {
      throw ArgumentError('分类预算合计不能超过该月总预算');
    }
    await _db.transaction(() async {
      final existing = await _repo.getSpecial(planId, year, month);
      final String specialId;
      if (existing == null) {
        specialId = genId();
        await _repo.insertSpecial(
          BudgetMonthsCompanion.insert(
            id: specialId,
            planId: planId,
            year: year,
            month: month,
            amount: amount,
            createdAt: nowMs,
            updatedAt: nowMs,
          ),
        );
      } else {
        specialId = existing.id;
        await _repo.updateSpecial(
          specialId,
          BudgetMonthsCompanion(amount: Value(amount), updatedAt: Value(nowMs)),
        );
      }
      await _repo.replaceAllocations(
        planId: planId,
        ownerType: 'month',
        ownerId: specialId,
        inputs: inputs,
        now: nowMs,
      );
    });
  }

  /// 删除特殊月份：该月恢复使用默认月预算。
  Future<void> deleteSpecialMonth({
    required String planId,
    required int year,
    required int month,
  }) async {
    final existing = await _repo.getSpecial(planId, year, month);
    if (existing == null) return;
    await _db.transaction(() async {
      await _repo.deleteAllocationsOfOwner(existing.id);
      await _repo.deleteSpecial(existing.id);
    });
  }

  Future<void> setReminderPrefs({
    required String planId,
    bool? near,
    int? nearThreshold,
    bool? over,
  }) async {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    await _repo.updatePlan(
      planId,
      BudgetPlansCompanion(
        remindNear: near == null ? const Value.absent() : Value(near),
        nearThreshold: nearThreshold == null
            ? const Value.absent()
            : Value(nearThreshold.clamp(50, 95)),
        remindOver: over == null ? const Value.absent() : Value(over),
        updatedAt: Value(nowMs),
      ),
    );
  }

  List<BudgetAllocationInput> _cleanAllocations(
    List<BudgetAllocationInput> inputs,
  ) {
    final seen = <String>{};
    final result = <BudgetAllocationInput>[];
    var sort = 0;
    for (final a in inputs) {
      if (a.amount <= 0) continue;
      if (!seen.add(a.categoryId)) continue;
      result.add(
        BudgetAllocationInput(
          categoryId: a.categoryId,
          amount: a.amount,
          sort: a.sort == 0 ? sort : a.sort,
        ),
      );
      sort++;
    }
    return result;
  }

  // ---------- 周期计算 ----------

  /// 计算某周期的预算总览。没有方案时返回 null。
  Future<BudgetPeriodView?> buildPeriodView(
    BudgetScope scope,
    DateTime anchor, {
    BudgetPlanData? data,
    DateTime? now,
    List<Category>? expenseCategories,
  }) async {
    final planData = data ?? await loadPlanData();
    if (planData == null) return null;
    final current = now ?? DateTime.now();
    final basePeriod = BudgetPeriod.of(scope, anchor);
    var period = basePeriod;

    // 年度视图只统计有预算的月份：默认预算从第一个生效月开始、之后所有月份
    // 都会沿用，因此该年已配置预算的月份构成一个从 firstMonth 到 12 月的
    // 连续后缀；把年度周期裁到这段，支出/趋势/账单都不会把预算前的月份算进来。
    if (scope == BudgetScope.year) {
      final year = basePeriod.start.year;
      final firstMonth = planData.firstBudgetedMonth(year);
      if (firstMonth != null && firstMonth > 1) {
        period = BudgetPeriod(
          scope: BudgetScope.year,
          start: DateTime(year, firstMonth),
          end: DateTime(year + 1),
          key: basePeriod.key,
        );
      }
    }

    // 预算与分类额度
    final totalBudget = switch (scope) {
      BudgetScope.week => planData.weekBudget(period.start),
      BudgetScope.month => planData.monthBudget(
        period.start.year,
        period.start.month,
      ),
      BudgetScope.year => planData.yearBudget(period.start.year),
    };

    final categoryBudgets = <String, int>{};
    final categorySort = <String, int>{};
    void addEffective(EffectiveMonthBudget eff) {
      for (final a in eff.allocations) {
        categoryBudgets[a.categoryId] =
            (categoryBudgets[a.categoryId] ?? 0) + a.amount;
        final old = categorySort[a.categoryId];
        if (old == null || a.sort < old) categorySort[a.categoryId] = a.sort;
      }
    }

    switch (scope) {
      case BudgetScope.week:
        // 与周预算同口径：按每天所属月份均摊后累加，避免「月预算 ÷ 4」。
        final cats = planData.weekCategoryBudgets(period.start);
        cats.forEach((id, value) {
          categoryBudgets[id] = value.round();
        });
        for (var i = 0; i < 7; i++) {
          final d = DateTime(
            period.start.year,
            period.start.month,
            period.start.day + i,
          );
          final eff = planData.effectiveMonth(d.year, d.month);
          for (final a in eff.allocations) {
            final old = categorySort[a.categoryId];
            if (old == null || a.sort < old) {
              categorySort[a.categoryId] = a.sort;
            }
          }
        }
      case BudgetScope.month:
        addEffective(
          planData.effectiveMonth(period.start.year, period.start.month),
        );
      case BudgetScope.year:
        for (var m = 1; m <= 12; m++) {
          addEffective(planData.effectiveMonth(period.start.year, m));
        }
    }

    final exactSpent = await _spentByCategory(period.startMs, period.endMs);
    final totalSpent = exactSpent.values.fold<int>(0, (sum, v) => sum + v);

    // 预算可以落在一级分类：一级分类的支出要汇总其全部子分类的账单。
    final categoryTree = BudgetCategoryTree(
      expenseCategories ?? await _loadExpenseCategories(),
    );
    final categories = <BudgetCategoryProgress>[];
    final coveredCategoryIds = <String>{};
    categoryBudgets.forEach((id, budget) {
      if (budget <= 0) return;
      final subtree = categoryTree.subtreeOf(id);
      coveredCategoryIds.addAll(subtree);
      var spent = 0;
      for (final cid in subtree) {
        spent += exactSpent[cid] ?? 0;
      }
      categories.add(
        BudgetCategoryProgress(
          categoryId: id,
          budget: budget,
          spent: spent,
          sort: categorySort[id] ?? 0,
        ),
      );
    });
    categories.sort((a, b) {
      final s = a.sort.compareTo(b.sort);
      return s != 0 ? s : a.categoryId.compareTo(b.categoryId);
    });

    final includesSpecial = switch (scope) {
      BudgetScope.week => () {
        for (var i = 0; i < 7; i++) {
          final d = DateTime(
            period.start.year,
            period.start.month,
            period.start.day + i,
          );
          if (planData.specialFor(d.year, d.month) != null) return true;
        }
        return false;
      }(),
      BudgetScope.month =>
        planData.specialFor(period.start.year, period.start.month) != null,
      BudgetScope.year => planData.specials.any(
        (s) => s.year == period.start.year,
      ),
    };

    var unallocatedSpent = 0;
    for (final entry in exactSpent.entries) {
      if (!coveredCategoryIds.contains(entry.key)) {
        unallocatedSpent += entry.value;
      }
    }

    final allocatedTotal = categoryBudgets.values.fold<int>(
      0,
      (sum, v) => sum + v,
    );
    final unallocatedBudget = math.max(0, totalBudget - allocatedTotal);

    final nowMs = current.millisecondsSinceEpoch;
    final isFuture = nowMs < period.startMs;
    final isCurrent = nowMs >= period.startMs && nowMs < period.endMs;
    final span = math.max(1, period.endMs - period.startMs);
    final timeProgress = ((nowMs - period.startMs) / span).clamp(0.0, 1.0);
    final elapsedDays = isCurrent
        ? ((nowMs - period.startMs) / Duration.millisecondsPerDay).clamp(
            0.0,
            period.totalDays.toDouble(),
          )
        : 0.0;

    final today = DateTime(current.year, current.month, current.day);
    final endDate = DateTime(period.end.year, period.end.month, period.end.day);
    final daysLeft = isCurrent
        ? math.max(0, endDate.difference(today).inDays)
        : (isFuture ? period.totalDays : 0);

    final remaining = totalBudget - totalSpent;
    int? dailyAvailable;
    if (!isCurrent && !isFuture) {
      dailyAvailable = null;
    } else if (totalBudget > 0) {
      final daysForAverage = isFuture
          ? period.totalDays
          : math.max(1, daysLeft);
      dailyAvailable = (remaining / daysForAverage).round();
    }

    int? projectedSpend;
    if (isCurrent && totalBudget > 0 && elapsedDays >= 2) {
      projectedSpend = (totalSpent / elapsedDays * period.totalDays).round();
    }

    final usage = totalBudget > 0 ? totalSpent / totalBudget : 0.0;
    final paceWarning =
        isCurrent &&
        totalBudget > 0 &&
        usage > timeProgress + 0.15 &&
        totalSpent > 0;

    return BudgetPeriodView(
      scope: scope,
      period: period,
      budget: totalBudget,
      spent: totalSpent,
      categories: categories,
      unallocatedBudget: unallocatedBudget,
      unallocatedSpent: unallocatedSpent,
      timeProgress: timeProgress,
      isCurrent: isCurrent,
      isFuture: isFuture,
      totalDays: period.totalDays,
      daysLeft: daysLeft,
      dailyAvailable: dailyAvailable,
      projectedSpend: projectedSpend,
      paceWarning: paceWarning,
      health: BudgetHealthX.of(totalBudget, totalSpent),
      includesSpecial: includesSpecial,
      coveredCategoryIds: coveredCategoryIds,
    );
  }

  /// 预算详情（含趋势与实际账单）。
  Future<BudgetDetailData?> buildDetail(
    BudgetScope scope,
    DateTime anchor, {
    DateTime? now,
  }) async {
    final data = await loadPlanData();
    if (data == null) return null;
    final view = await buildPeriodView(scope, anchor, data: data, now: now);
    if (view == null) return null;
    final trend = await _buildTrend(data, view.period);
    final bills = await _loadBills(view.period);
    return BudgetDetailData(view: view, trend: trend, bills: bills);
  }

  Future<List<BudgetTrendPoint>> _buildTrend(
    BudgetPlanData data,
    BudgetPeriod period,
  ) async {
    final buckets = <({int startMs, int endMs, int planned, String label})>[];
    // 年度趋势的桶只包含有预算的月份，需要 month -> bucket 的映射（不再是 month-1）。
    final yearMonthToBucket = <int, int>{};
    switch (period.scope) {
      case BudgetScope.week:
        const names = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];
        for (var i = 0; i < 7; i++) {
          final d = DateTime(
            period.start.year,
            period.start.month,
            period.start.day + i,
          );
          final eff = data.effectiveMonth(d.year, d.month);
          final planned = eff.amount / daysInMonth(d.year, d.month);
          buckets.add((
            startMs: d.millisecondsSinceEpoch,
            endMs: DateTime(d.year, d.month, d.day + 1).millisecondsSinceEpoch,
            planned: planned.round(),
            label: names[i],
          ));
        }
      case BudgetScope.month:
        final dim = daysInMonth(period.start.year, period.start.month);
        final eff = data.effectiveMonth(period.start.year, period.start.month);
        final planned = eff.amount / dim;
        for (var day = 1; day <= dim; day++) {
          final d = DateTime(period.start.year, period.start.month, day);
          buckets.add((
            startMs: d.millisecondsSinceEpoch,
            endMs: DateTime(d.year, d.month, d.day + 1).millisecondsSinceEpoch,
            planned: planned.round(),
            label: '$day',
          ));
        }
      case BudgetScope.year:
        for (var m = 1; m <= 12; m++) {
          if (!data.hasBudgetInMonth(period.start.year, m)) continue;
          final eff = data.effectiveMonth(period.start.year, m);
          final d = DateTime(period.start.year, m);
          yearMonthToBucket[m] = buckets.length;
          buckets.add((
            startMs: d.millisecondsSinceEpoch,
            endMs: DateTime(d.year, m + 1).millisecondsSinceEpoch,
            planned: eff.amount,
            label: '$m月',
          ));
        }
    }
    if (buckets.isEmpty) return const [];

    final actualByBucket = List<int>.filled(buckets.length, 0);
    final rows = await _db
        .customSelect(
          'SELECT time, $kBillNetSql AS s FROM bills '
          "WHERE type = 'expense' AND time >= ? AND time < ?"
          '$kNotExcludedSql',
          variables: [Variable(period.startMs), Variable(period.endMs)],
        )
        .get();
    for (final row in rows) {
      final time = row.data['time'] as int;
      final spent = row.data['s'] as int? ?? 0;
      final dt = DateTime.fromMillisecondsSinceEpoch(time);
      final int index;
      switch (period.scope) {
        case BudgetScope.week:
        case BudgetScope.month:
          index = DateTime(
            dt.year,
            dt.month,
            dt.day,
          ).difference(period.start).inDays;
        case BudgetScope.year:
          index = yearMonthToBucket[dt.month] ?? -1;
      }
      if (index >= 0 && index < buckets.length) {
        actualByBucket[index] += spent;
      }
    }

    final result = <BudgetTrendPoint>[];
    var actualCum = 0;
    var plannedCum = 0;
    for (var i = 0; i < buckets.length; i++) {
      final b = buckets[i];
      actualCum += actualByBucket[i];
      plannedCum += b.planned;
      result.add(
        BudgetTrendPoint(
          label: b.label,
          actual: actualByBucket[i],
          planned: b.planned,
          actualCumulative: actualCum,
          plannedCumulative: plannedCum,
        ),
      );
    }
    return result;
  }

  Future<List<BudgetBillItem>> _loadBills(BudgetPeriod period) async {
    final bills = await _billRepo.listByRange(
      period.startMs,
      period.endMs,
      type: BillType.expense,
    );
    final refunds = await _refundRepo.totals();
    return [
      for (final b in bills)
        BudgetBillItem(bill: b, netAmount: b.amount - (refunds[b.id] ?? 0)),
    ];
  }

  Future<Map<String, int>> _spentByCategory(int startMs, int endMs) async {
    final rows = await _db
        .customSelect(
          'SELECT category_id AS cid, SUM($kBillNetSql) AS s FROM bills '
          "WHERE type = 'expense' AND time >= ? AND time < ?"
          '$kNotExcludedSql GROUP BY category_id',
          variables: [Variable(startMs), Variable(endMs)],
        )
        .get();
    return {
      for (final row in rows)
        row.data['cid'] as String? ?? '': row.data['s'] as int? ?? 0,
    };
  }

  // ---------- 提醒 ----------

  /// 评估当前周/月/年与各分类预算的阈值，给尚未提醒过的对象补记事件，
  /// 然后返回全部提醒事件与免打扰行供动态中心投影。
  Future<BudgetReminderCenterData> syncAndLoadReminders(DateTime now) async {
    final data = await _repo.loadPlanData();
    if (data == null) return const BudgetReminderCenterData.empty();
    final plan = data.plan;
    final existingEvents = await _repo.getReminderEvents(plan.id);
    final mutes = await _repo.getMutes(plan.id);
    // 去重键不带阈值数字：同一目标/周期只发一次「即将耗尽」，用户调整
    // 阈值后不会因为 id 变化在同一周期内重复提醒。
    final existingKeys = {
      for (final e in existingEvents)
        '${e.scope}|${e.periodKey}|'
            '${e.targetId.isEmpty ? 'total' : e.targetId}|'
            '${e.level >= 100 ? 'over' : 'near'}',
    };
    final nowMs = now.millisecondsSinceEpoch;
    final batchId = genId();
    final newRows = <BudgetReminderEventsCompanion>[];

    final categories = await _loadExpenseCategories();
    final categoryNames = {for (final c in categories) c.id: c.name};

    void consider({
      required BudgetScope scope,
      required BudgetPeriod period,
      required String targetType,
      required String targetId,
      required String targetName,
      required int budget,
      required int spent,
    }) {
      if (budget <= 0) return;
      final threshold = plan.nearThreshold.clamp(50, 95);
      final int level;
      // 用整数比较避免浮点误差：>=100% 或 >= 用户设置的即将耗尽阈值。
      if (spent >= budget) {
        level = 100;
      } else if (spent * 100 >= budget * threshold) {
        level = threshold;
      } else {
        return;
      }
      final enabled = level == 100 ? plan.remindOver : plan.remindNear;
      if (!enabled) return;
      final kind = level == 100 ? 'over' : 'near';
      final key =
          '${scope.name}|${period.key}|'
          '${targetId.isEmpty ? 'total' : targetId}|$kind';
      if (!existingKeys.add(key)) return;
      final id = '${plan.id}|$key';
      newRows.add(
        BudgetReminderEventsCompanion.insert(
          id: id,
          planId: plan.id,
          scope: scope.name,
          periodKey: period.key,
          targetType: targetType,
          targetId: targetId,
          targetName: targetName,
          level: level,
          budgetAmount: budget,
          spent: spent,
          ratioBp: budget > 0 ? (spent * 10000 / budget).round() : 0,
          batchId: batchId,
          triggeredAt: nowMs,
          createdAt: nowMs,
        ),
      );
    }

    for (final scope in BudgetScope.values) {
      final view = await buildPeriodView(
        scope,
        now,
        data: data,
        now: now,
        expenseCategories: categories,
      );
      if (view == null) continue;
      consider(
        scope: scope,
        period: view.period,
        targetType: 'total',
        targetId: '',
        targetName: '',
        budget: view.budget,
        spent: view.spent,
      );
      for (final c in view.categories) {
        consider(
          scope: scope,
          period: view.period,
          targetType: 'category',
          targetId: c.categoryId,
          targetName: categoryNames[c.categoryId] ?? '已删除分类',
          budget: c.budget,
          spent: c.spent,
        );
      }
    }

    if (newRows.isNotEmpty) {
      await _repo.insertReminderEvents(newRows);
    }
    final events = newRows.isEmpty
        ? existingEvents
        : await _repo.getReminderEvents(plan.id);
    return BudgetReminderCenterData(events: events, mutes: mutes);
  }

  Future<List<Category>> _loadExpenseCategories() async {
    return (_db.select(
      _db.categories,
    )..where((t) => t.type.equals(BillType.expense.name))).get();
  }

  /// 临时免打扰：按 scope + 当前周期屏蔽提醒，周期结束后自动失效。
  Future<void> mutePeriod(BudgetScope scope, String periodKey) async {
    final data = await _repo.loadPlanData();
    if (data == null) return;
    final period =
        BudgetPeriod.tryParse(scope, periodKey) ??
        BudgetPeriod.of(scope, DateTime.now());
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final existing = await _repo.getMute(data.plan.id, scope.name, periodKey);
    if (existing == null) {
      await _repo.insertMute(
        BudgetMutesCompanion.insert(
          id: genId(),
          planId: data.plan.id,
          scope: scope.name,
          periodKey: periodKey,
          until: period.endMs,
          createdAt: nowMs,
        ),
      );
    } else {
      await _repo.updateMute(
        existing.id,
        BudgetMutesCompanion(until: Value(period.endMs)),
      );
    }
  }
}
