import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/database/app_database.dart';
import '../domain/services/recurring_service.dart';
import 'activity_provider.dart';
import 'providers.dart';
import 'recurring_streams.dart';

export 'recurring_streams.dart';

/// 周期记账业务（随汇率表 / 本位币变化重建，保证扣款用当前汇率）。
final recurringServiceProvider = Provider<RecurringService>((ref) {
  final db = ref.watch(dbProvider);
  return RecurringService(
    db,
    ref.watch(recurringRepoProvider),
    ref.watch(billServiceProvider),
    accounts: ref.watch(accountRepoProvider),
    categories: ref.watch(categoryRepoProvider),
    rates: ref.watch(currencyServiceProvider),
    baseCurrency: ref.watch(baseCurrencyProvider).value ?? 'CNY',
  );
});

/// 周期记账动作入口（检查到期、CRUD、撤销本次）。
final recurringControllerProvider = Provider<RecurringController>(
  (ref) => RecurringController(ref),
);

class RecurringController {
  RecurringController(this._ref);

  final Ref _ref;
  bool _running = false;
  DateTime? _lastRunAt;

  /// 检查到期并补记。默认 30 秒节流，防止切前台/定时器叠加重复触发。
  Future<RecurringRunResult> runDue({bool force = false}) async {
    if (_running) return const RecurringRunResult();
    final now = DateTime.now();
    if (!force &&
        _lastRunAt != null &&
        now.difference(_lastRunAt!) < const Duration(seconds: 30)) {
      return const RecurringRunResult();
    }
    _running = true;
    try {
      final result = await _ref.read(recurringServiceProvider).runDue();
      _lastRunAt = DateTime.now();
      if (result.generated > 0) {
        await _ref
            .read(activityPushControllerProvider)
            .notifyRecurringGenerated(
              count: result.generated,
              backfilled: result.backfilled,
            );
      }
      return result;
    } finally {
      _running = false;
    }
  }

  Future<String> createRule(RecurringRuleInput input) async {
    final id = await _ref.read(recurringServiceProvider).createRule(input);
    await runDue(force: true);
    return id;
  }

  Future<void> updateRule(String id, RecurringRuleInput input) async {
    await _ref.read(recurringServiceProvider).updateRule(id, input);
    await runDue(force: true);
  }

  Future<void> setPaused(String id, bool paused) =>
      _ref.read(recurringServiceProvider).setPaused(id, paused);

  Future<void> deleteRule(String id) =>
      _ref.read(recurringServiceProvider).deleteRule(id);

  /// 撤销「本次」自动记账：删掉账单（余额/快照一起回滚），执行记录置 reverted。
  ///
  /// 不会回头改规则；该日期也不会再自动生成（唯一键仍在）。
  Future<void> revertExecution(RecurringExecution execution) async {
    final billId = execution.billId;
    if (billId != null) {
      await _ref.read(billServiceProvider).deleteBill(billId);
    }
    await _ref
        .read(recurringRepoProvider)
        .updateExecution(
          execution.id,
          RecurringExecutionsCompanion(
            status: const Value('reverted'),
            billId: const Value(null),
          ),
        );
    await _ref
        .read(activityPushControllerProvider)
        .dismissSystemNotification('recurring:${execution.id}');
  }
}
