import 'package:drift/drift.dart';

import '../../core/constants/enums.dart';
import '../../core/utils/bill_extra.dart';
import '../../core/utils/ids.dart';
import '../../data/database/app_database.dart';
import '../../data/repositories/account_repository.dart';
import '../../data/repositories/category_repository.dart';
import '../../data/repositories/recurring_repository.dart';
import '../recurring/recurrence.dart';
import '../recurring/recurring_rule_x.dart';
import '../recurring/recurring_types.dart';
import 'bill_service.dart';
import 'currency_service.dart';

/// 规则表单提交的完整输入（新建/编辑共用）。
class RecurringRuleInput {
  const RecurringRuleInput({
    required this.type,
    required this.amount,
    required this.currencyCode,
    required this.accountId,
    required this.spec,
    required this.startAt,
    required this.timeOfDay,
    this.categoryId,
    this.toAccountId,
    this.comment,
    this.endAt,
  });

  final BillType type;

  /// 规则币种金额（万分之元）
  final int amount;
  final String currencyCode;
  final String? categoryId;
  final String accountId;
  final String? toAccountId;
  final String? comment;
  final RecurrenceSpec spec;
  final DateTime startAt;
  final DateTime? endAt;

  /// 执行时刻（分钟数）
  final int timeOfDay;
}

/// 一次到期检查的结果。
class RecurringRunResult {
  const RecurringRunResult({
    this.generated = 0,
    this.backfilled = 0,
    this.failed = 0,
  });

  final int generated;
  final int backfilled;
  final int failed;

  bool get isEmpty => generated == 0 && backfilled == 0 && failed == 0;

  RecurringRunResult merge(RecurringRunResult other) => RecurringRunResult(
    generated: generated + other.generated,
    backfilled: backfilled + other.backfilled,
    failed: failed + other.failed,
  );
}

class _AlreadyExecuted implements Exception {
  const _AlreadyExecuted();
}

/// 周期记账业务：规则 CRUD + 到期补记 + 幂等执行。
///
/// 所有生成都走 [BillService.addBill]，与手动记账完全同口径（余额、快照、转账
/// 扩展表、统计缓存）。执行记录与账单在同一个事务里，失败一起回滚。
class RecurringService {
  RecurringService(
    this._db,
    this._repo,
    this._bills, {
    required AccountRepository accounts,
    required CategoryRepository categories,
    required Map<String, double> rates,
    required String baseCurrency,
  }) : _accounts = accounts,
       _categories = categories,
       _rates = rates,
       _baseCurrency = baseCurrency;

  final AppDatabase _db;
  final RecurringRepository _repo;
  final BillService _bills;
  final AccountRepository _accounts;
  final CategoryRepository _categories;
  final Map<String, double> _rates;
  final String _baseCurrency;

  // ---------- 规则 CRUD ----------

  Future<String> createRule(RecurringRuleInput input) async {
    _validateInput(input);
    final id = genId();
    final now = nowMs();
    final spec = input.spec.normalized();
    final start = dateOnly(input.startAt);
    final end = input.endAt == null ? null : dateOnly(input.endAt!);
    final first = spec.nextOnOrAfter(start, start: start, end: end);
    if (first == null) {
      throw const RecurringException('结束日期早于第一次执行日期');
    }
    await _repo.insertRule(
      RecurringRulesCompanion.insert(
        id: id,
        type: input.type.name,
        amount: input.amount,
        currencyCode: input.currencyCode,
        categoryId: Value(input.categoryId),
        accountId: input.accountId,
        toAccountId: Value(input.toAccountId),
        comment: Value(
          input.comment?.trim().isEmpty == true ? null : input.comment,
        ),
        freq: spec.freq.name,
        intervalDays: Value(spec.intervalDays),
        weekdays: Value(spec.weekdays.isEmpty ? null : spec.weekdays.join(',')),
        dayOfMonth: Value(spec.dayOfMonth),
        monthOfYear: Value(spec.monthOfYear),
        timeOfDay: Value(input.timeOfDay),
        startAt: start.millisecondsSinceEpoch,
        endAt: Value(end?.millisecondsSinceEpoch),
        nextRunAt: Value(
          atMinuteOfDay(first, input.timeOfDay).millisecondsSinceEpoch,
        ),
        status: const Value('active'),
        createdAt: now,
        updatedAt: now,
      ),
    );
    return id;
  }

  /// 编辑规则：只重算下次执行，**不动历史账单与执行记录**。
  Future<void> updateRule(String id, RecurringRuleInput input) async {
    _validateInput(input);
    final old = await _repo.getRule(id);
    if (old == null) throw const RecurringException('规则不存在');
    final spec = input.spec.normalized();
    final start = dateOnly(input.startAt);
    final end = input.endAt == null ? null : dateOnly(input.endAt!);

    final next = await _nextFreeOccurrence(id, spec, start, end);
    final nextMs = next == null
        ? null
        : atMinuteOfDay(next, input.timeOfDay).millisecondsSinceEpoch;
    final oldStatus = RecurringStatusX.parse(old.status);
    // 暂停中编辑规则不偷偷恢复；已结束的规则只有在改出未来日期时才重新启用。
    final nextStatus = oldStatus == RecurringStatus.paused
        ? RecurringStatus.paused
        : (nextMs == null ? RecurringStatus.ended : RecurringStatus.active);

    await _repo.updateRule(
      id,
      RecurringRulesCompanion(
        type: Value(input.type.name),
        amount: Value(input.amount),
        currencyCode: Value(input.currencyCode),
        categoryId: Value(input.categoryId),
        accountId: Value(input.accountId),
        toAccountId: Value(input.toAccountId),
        comment: Value(
          input.comment?.trim().isEmpty == true ? null : input.comment,
        ),
        freq: Value(spec.freq.name),
        intervalDays: Value(spec.intervalDays),
        weekdays: Value(spec.weekdays.isEmpty ? null : spec.weekdays.join(',')),
        dayOfMonth: Value(spec.dayOfMonth),
        monthOfYear: Value(spec.monthOfYear),
        timeOfDay: Value(input.timeOfDay),
        startAt: Value(start.millisecondsSinceEpoch),
        endAt: Value(end?.millisecondsSinceEpoch),
        nextRunAt: Value(nextMs),
        // 编辑后重新开始计数，避免历史失败次数把新规则直接打入「跳过」。
        failCount: const Value(0),
        lastError: const Value(null),
        status: Value(nextStatus.name),
        updatedAt: Value(nowMs()),
      ),
    );
  }

  Future<void> setPaused(String id, bool paused) async {
    if (paused) {
      await _repo.updateRule(
        id,
        RecurringRulesCompanion(
          status: const Value('paused'),
          updatedAt: Value(nowMs()),
        ),
      );
      return;
    }
    // 恢复：从「此刻」往后重新算，不补暂停期间的日期。
    final rule = await _repo.getRule(id);
    if (rule == null) return;
    final next = await _nextFreeOccurrence(
      id,
      rule.specOf,
      dateOnly(rule.startAtDate),
      rule.endAt == null ? null : dateOnly(rule.endAtDate!),
      from: DateTime.now(),
    );
    final nextMs = next == null
        ? null
        : atMinuteOfDay(next, rule.timeOfDay).millisecondsSinceEpoch;
    await _repo.updateRule(
      id,
      RecurringRulesCompanion(
        nextRunAt: Value(nextMs),
        status: Value(
          (nextMs == null ? RecurringStatus.ended : RecurringStatus.active)
              .name,
        ),
        failCount: const Value(0),
        lastError: const Value(null),
        updatedAt: Value(nowMs()),
      ),
    );
  }

  /// 删除规则：保留已生成的账单与执行记录（历史可追溯）。
  Future<void> deleteRule(String id) => _repo.deleteRule(id);

  // ---------- 到期执行 ----------

  Future<RecurringRunResult> runDue({DateTime? now}) async {
    final nowTime = now ?? DateTime.now();
    final rules = await _repo.getDueRules(nowTime);
    var result = const RecurringRunResult();
    for (final rule in rules) {
      result = result.merge(await _runRule(rule, nowTime));
    }
    return result;
  }

  Future<RecurringRunResult> _runRule(
    RecurringRule original,
    DateTime now,
  ) async {
    var rule = original;
    var generated = 0;
    var backfilled = 0;
    var failed = 0;
    var guard = 0;

    while (rule.nextRunAt != null &&
        rule.nextRunAt! <= now.millisecondsSinceEpoch &&
        guard < kRecurringMaxPerRun) {
      guard++;
      final dueMs = rule.nextRunAt!;
      final day = dateOnly(DateTime.fromMillisecondsSinceEpoch(dueMs));
      final dayKey = dayKeyOf(day);

      // 崩溃恢复/恢复备份：已有记录就直接推进，绝不重复生成。
      final existing = await _repo.findExecution(rule.id, dayKey);
      final nextDay = rule.specOf.nextAfter(
        day,
        start: dateOnly(rule.startAtDate),
        end: rule.endAt == null ? null : rule.endAtDate,
      );
      final nextMs = nextDay == null
          ? null
          : atMinuteOfDay(nextDay, rule.timeOfDay).millisecondsSinceEpoch;

      if (existing != null) {
        await _repo.updateRule(
          rule.id,
          RecurringRulesCompanion(
            nextRunAt: Value(nextMs),
            status: Value(
              (nextMs == null ? RecurringStatus.ended : RecurringStatus.active)
                  .name,
            ),
            updatedAt: Value(nowMs()),
          ),
        );
        final fresh = await _repo.getRule(rule.id);
        if (fresh == null) break;
        rule = fresh;
        continue;
      }

      final isBackfill = dayKey < dayKeyOf(dateOnly(now));
      try {
        await _generateOnce(rule, day, now, isBackfill: isBackfill);
        generated++;
        if (isBackfill) backfilled++;
      } catch (e) {
        if (e is _AlreadyExecuted) {
          // 并发/重复触发：按已执行推进即可。
          final fresh = await _repo.getRule(rule.id);
          if (fresh == null) break;
          rule = fresh;
          continue;
        }
        failed++;
        await _recordFailure(rule, day, dayKey, e, nextMs);
        break;
      }

      final fresh = await _repo.getRule(rule.id);
      if (fresh == null) break;
      rule = fresh;
    }

    return RecurringRunResult(
      generated: generated,
      backfilled: backfilled,
      failed: failed,
    );
  }

  /// 生成单笔账单。执行记录占位 + 账单 + 规则推进在同一个事务里。
  Future<String> _generateOnce(
    RecurringRule rule,
    DateTime day,
    DateTime now, {
    required bool isBackfill,
  }) async {
    final type = BillType.values.firstWhere(
      (t) => t.name == rule.type,
      orElse: () => BillType.expense,
    );
    final account = await _accounts.getById(rule.accountId);
    if (account == null) {
      throw const RecurringException('扣款账户已删除，请编辑规则');
    }
    Account? toAccount;
    if (type == BillType.transfer) {
      final toId = rule.toAccountId;
      toAccount = toId == null ? null : await _accounts.getById(toId);
      if (toAccount == null) {
        throw const RecurringException('转入账户已删除，请编辑规则');
      }
      if (toAccount.id == account.id) {
        throw const RecurringException('转出与转入账户不能相同');
      }
    }
    final category = await _resolveCategory(rule, type);
    final scheduled = atMinuteOfDay(day, rule.timeOfDay);
    final execId = genId();

    // 多币种：规则币种 → 账户币种；转账再到账币种。
    var billAmount = rule.amount;
    int? toAmount;
    String? currencyCode;
    int? currencyAmount;
    if (type == BillType.transfer) {
      billAmount = convertAmount(
        rule.amount,
        rule.currencyCode,
        account.currency,
        _rates,
      );
      toAmount = convertAmount(
        billAmount,
        account.currency,
        toAccount!.currency,
        _rates,
      );
      if (rule.currencyCode != account.currency) {
        currencyCode = rule.currencyCode;
        currencyAmount = rule.amount;
      }
    } else {
      billAmount = convertAmount(
        rule.amount,
        rule.currencyCode,
        account.currency,
        _rates,
      );
      if (rule.currencyCode != account.currency) {
        currencyCode = rule.currencyCode;
        currencyAmount = rule.amount;
      }
    }
    if (billAmount <= 0) {
      throw const RecurringException('按当前汇率换算后金额为 0，请调整规则');
    }

    final nextDay = rule.specOf.nextAfter(
      day,
      start: dateOnly(rule.startAtDate),
      end: rule.endAt == null ? null : rule.endAtDate,
    );
    final nextMs = nextDay == null
        ? null
        : atMinuteOfDay(nextDay, rule.timeOfDay).millisecondsSinceEpoch;

    late String billId;
    await _db.transaction(() async {
      final inserted = await _repo.tryInsertExecution(
        RecurringExecutionsCompanion.insert(
          id: execId,
          ruleId: rule.id,
          title: category.name,
          type: rule.type,
          amount: rule.amount,
          currencyCode: rule.currencyCode,
          settledAmount: Value(billAmount),
          settledCurrencyCode: Value(account.currency),
          accountName: Value(account.name),
          scheduledDay: dayKeyOf(day),
          scheduledAt: scheduled.millisecondsSinceEpoch,
          generatedAt: nowMs(),
          status: const Value('ok'),
          isBackfill: Value(isBackfill),
        ),
      );
      if (!inserted) throw const _AlreadyExecuted();

      billId = await _bills.addBill(
        type: type,
        categoryId: category.id,
        amount: billAmount,
        accountId: rule.accountId,
        incomeAccountId: type == BillType.transfer ? rule.toAccountId : null,
        time: scheduled.millisecondsSinceEpoch,
        comment: rule.comment,
        extra: BillExtra(
          other: {
            kExtraRecurringRuleId: rule.id,
            kExtraRecurringExecutionId: execId,
          },
        ),
        currencyCode: currencyCode,
        currencyAmount: currencyAmount,
        baseCurrency: currencyCode == null ? null : _baseCurrency,
        transferToAmount: toAmount,
      );
      await _repo.updateExecution(
        execId,
        RecurringExecutionsCompanion(billId: Value(billId)),
      );
      await _repo.updateRule(
        rule.id,
        RecurringRulesCompanion(
          nextRunAt: Value(nextMs),
          lastRunAt: Value(scheduled.millisecondsSinceEpoch),
          status: Value(
            (nextMs == null ? RecurringStatus.ended : RecurringStatus.active)
                .name,
          ),
          failCount: const Value(0),
          lastError: const Value(null),
          updatedAt: Value(nowMs()),
        ),
      );
    });
    return billId;
  }

  /// 失败：前两次保留游标下次重试，第 3 次跳过该日期并落一条 failed 记录。
  Future<void> _recordFailure(
    RecurringRule rule,
    DateTime day,
    int dayKey,
    Object error,
    int? nextMs,
  ) async {
    final brief = _brief(error);
    final failCount = rule.failCount + 1;
    final skip = failCount >= kRecurringMaxFailures;
    final next = skip ? nextMs : rule.nextRunAt;
    await _db.transaction(() async {
      await _repo.updateRule(
        rule.id,
        RecurringRulesCompanion(
          failCount: Value(skip ? 0 : failCount),
          lastError: Value(brief),
          nextRunAt: Value(next),
          status: Value(
            (next == null ? RecurringStatus.ended : RecurringStatus.active)
                .name,
          ),
          updatedAt: Value(nowMs()),
        ),
      );
      if (skip) {
        await _repo.tryInsertExecution(
          RecurringExecutionsCompanion.insert(
            id: genId(),
            ruleId: rule.id,
            title: '周期记账执行失败',
            type: rule.type,
            amount: rule.amount,
            currencyCode: rule.currencyCode,
            settledAmount: const Value(0),
            settledCurrencyCode: const Value(null),
            accountName: const Value(null),
            scheduledDay: dayKey,
            scheduledAt: atMinuteOfDay(
              day,
              rule.timeOfDay,
            ).millisecondsSinceEpoch,
            generatedAt: nowMs(),
            status: const Value('failed'),
            isBackfill: const Value(false),
            error: Value(brief),
          ),
        );
      }
    });
  }

  /// 计算第一个「还没执行过」的计划日期（编辑/恢复时用）。
  Future<DateTime?> _nextFreeOccurrence(
    String ruleId,
    RecurrenceSpec spec,
    DateTime start,
    DateTime? end, {
    DateTime? from,
  }) async {
    var cursor = dateOnly(from ?? DateTime.now());
    for (var i = 0; i < 400; i++) {
      final next = spec.nextOnOrAfter(cursor, start: start, end: end);
      if (next == null) return null;
      final existing = await _repo.findExecution(ruleId, dayKeyOf(next));
      if (existing == null) return next;
      cursor = addDays(next, 1);
    }
    return null;
  }

  Future<Category> _resolveCategory(RecurringRule rule, BillType type) async {
    if (type == BillType.transfer) {
      final all = await _categories.getByType(BillType.transfer);
      final parents = all.where((c) => c.parentId == null).toList();
      if (parents.isEmpty) {
        throw const RecurringException('账本缺少转账分类');
      }
      return parents.first;
    }
    final id = rule.categoryId;
    if (id != null) {
      final found = await _categories.getById(id);
      if (found != null) return found;
    }
    // 分类被删（历史规则）：退回同类型一级分类，避免整条规则永久失败。
    final all = await _categories.getByType(type);
    if (all.isEmpty) {
      throw const RecurringException('账本缺少可用分类');
    }
    final other = all.where((c) => c.name.contains('其他'));
    if (other.isNotEmpty) return other.first;
    final parents = all.where((c) => c.parentId == null).toList();
    return parents.isNotEmpty ? parents.first : all.first;
  }

  void _validateInput(RecurringRuleInput input) {
    if (input.amount <= 0) throw const RecurringException('金额必须大于 0');
    if (input.currencyCode.isEmpty) {
      throw const RecurringException('请选择币种');
    }
    if (input.type == BillType.transfer) {
      if (input.toAccountId == null || input.toAccountId == input.accountId) {
        throw const RecurringException('转出与转入账户不能相同');
      }
    } else if (input.categoryId == null) {
      throw const RecurringException('请选择分类');
    }
    if (input.spec.freq == RecurrenceFreq.weekly &&
        input.spec.weekdays.isEmpty) {
      throw const RecurringException('请至少选择一个星期');
    }
    if (input.endAt != null &&
        dateOnly(input.endAt!).isBefore(dateOnly(input.startAt))) {
      throw const RecurringException('结束日期不能早于开始日期');
    }
  }

  static String _brief(Object error) {
    final text = error is RecurringException
        ? error.message
        : error.toString().replaceFirst('Exception: ', '');
    return text.length > 300 ? text.substring(0, 300) : text;
  }
}
