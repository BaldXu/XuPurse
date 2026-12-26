/// 月度预算状态层：方案数据、周期进度、详情与提醒中心投影。
library;

import 'package:drift/drift.dart' show TableUpdateQuery;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/database/app_database.dart';
import '../domain/budget/budget_models.dart';
import '../domain/budget/budget_period.dart';
import '../domain/budget/budget_service.dart';
import 'providers.dart';

final budgetServiceProvider = Provider<BudgetService>(
  (ref) => BudgetService(ref.watch(dbProvider)),
);

/// 预算方案数据（方案 + 版本 + 特殊月份 + 分配）
final budgetPlanDataProvider = StreamProvider.autoDispose<BudgetPlanData?>((
  ref,
) {
  final db = ref.watch(dbProvider);
  final service = ref.watch(budgetServiceProvider);
  return _watchPlan(db, service);
});

Stream<BudgetPlanData?> _watchPlan(
  AppDatabase db,
  BudgetService service,
) async* {
  yield await service.loadPlanData();
  await for (final _ in db.tableUpdates(
    TableUpdateQuery.onAllTables([
      db.budgetPlans,
      db.budgetConfigs,
      db.budgetMonths,
      db.budgetAllocations,
      db.categories,
    ]),
  )) {
    yield await service.loadPlanData();
  }
}

/// 某周期（周/月/年）的总览；没有预算方案时返回 null。
final budgetPeriodProvider = StreamProvider.autoDispose
    .family<BudgetPeriodView?, (BudgetScope, DateTime)>((ref, request) {
      final db = ref.watch(dbProvider);
      final service = ref.watch(budgetServiceProvider);
      final (scope, anchor) = request;
      return _watchPeriod(db, service, scope, anchor);
    });

Stream<BudgetPeriodView?> _watchPeriod(
  AppDatabase db,
  BudgetService service,
  BudgetScope scope,
  DateTime anchor,
) async* {
  yield await service.buildPeriodView(scope, anchor);
  await for (final _ in db.tableUpdates(
    TableUpdateQuery.onAllTables([
      db.bills,
      db.refunds,
      db.budgetPlans,
      db.budgetConfigs,
      db.budgetMonths,
      db.budgetAllocations,
      db.categories,
    ]),
  )) {
    yield await service.buildPeriodView(scope, anchor);
  }
}

/// 某周期的预算详情（总览 + 趋势 + 账单）。
final budgetDetailProvider = StreamProvider.autoDispose
    .family<BudgetDetailData?, (BudgetScope, DateTime)>((ref, request) {
      final db = ref.watch(dbProvider);
      final service = ref.watch(budgetServiceProvider);
      final (scope, anchor) = request;
      return _watchDetail(db, service, scope, anchor);
    });

Stream<BudgetDetailData?> _watchDetail(
  AppDatabase db,
  BudgetService service,
  BudgetScope scope,
  DateTime anchor,
) async* {
  yield await service.buildDetail(scope, anchor);
  await for (final _ in db.tableUpdates(
    TableUpdateQuery.onAllTables([
      db.bills,
      db.refunds,
      db.budgetPlans,
      db.budgetConfigs,
      db.budgetMonths,
      db.budgetAllocations,
      db.categories,
    ]),
  )) {
    yield await service.buildDetail(scope, anchor);
  }
}

/// 动态中心预算提醒：数据变化时重新评估阈值并返回当前事件 + 免打扰。
///
/// 非 autoDispose：主导航壳常驻监听未读数，保证 App 运行期间阈值同步不中断。
final budgetReminderCenterProvider = StreamProvider<BudgetReminderCenterData>((
  ref,
) {
  final db = ref.watch(dbProvider);
  final service = ref.watch(budgetServiceProvider);
  return _watchReminders(db, service);
});

Stream<BudgetReminderCenterData> _watchReminders(
  AppDatabase db,
  BudgetService service,
) async* {
  yield await service.syncAndLoadReminders(DateTime.now());
  await for (final _ in db.tableUpdates(
    TableUpdateQuery.onAllTables([
      db.bills,
      db.refunds,
      db.budgetPlans,
      db.budgetConfigs,
      db.budgetMonths,
      db.budgetAllocations,
      db.budgetMutes,
      db.categories,
    ]),
  )) {
    yield await service.syncAndLoadReminders(DateTime.now());
  }
}
