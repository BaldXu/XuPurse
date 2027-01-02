import 'dart:async';

import 'package:drift/drift.dart';

import '../../core/constants/enums.dart';
import '../../core/errors.dart';
import '../../core/utils/bill_extra.dart';
import '../../core/utils/ids.dart';
import '../../data/database/app_database.dart';
import '../../data/repositories/account_repository.dart';
import '../../data/repositories/bill_repository.dart';
import '../../data/repositories/book_stats_repository.dart';
import '../../data/repositories/category_repository.dart';
import '../../data/repositories/snapshot_repository.dart';
import '../../data/seed/default_categories.dart';

/// 账户业务：CRUD + 手动调账（docs/algorithms.md 算法二）。
///
/// 红线：余额变更只能经由本 Service（调账账单）或 BillService（账单联动）。
class AccountService {
  AccountService(this._db, {this.stats})
    : _accounts = AccountRepository(_db),
      _bills = BillRepository(_db),
      _categories = CategoryRepository(_db),
      _snapshots = SnapshotRepository(_db);

  final AppDatabase _db;

  /// 我的页统计缓存写入口（可选；测试与无全局库场景不传）。
  ///
  /// 调账会生成真实账单（[setBalance] 的 generateBill 分支），不写统计缓存
  /// 就会让「我的」页账单条数偏少，直到下次整算。
  final BookStatsSink? stats;

  /// 统计是派生数据：写失败不能影响记账本身（可整算修复）。
  Future<void> _recordStats(Future<void>? op) async {
    if (op == null) return;
    try {
      await op;
    } catch (_) {
      // 忽略：book_stats 可随时通过 BookStatsRepository.rebuild 重算。
    }
  }

  final AccountRepository _accounts;
  final BillRepository _bills;
  final CategoryRepository _categories;
  final SnapshotRepository _snapshots;

  Stream<List<Account>> watchAll() => _accounts.watchAll();

  Stream<List<Account>> watchAllIncludingDisabled() =>
      _accounts.watchAll(enabledOnly: false);

  Future<Account?> getById(String id) => _accounts.getById(id);

  /// 总资产流（口径对齐 cent-xyx：fund 恒计入；debt/record 仅 includeInAssets）
  ///
  /// **口径提醒**：与 [AccountRepository.totalAssets] 一样只做原始余额求和，
  /// 不折算汇率。UI 展示走 `totalAssetsProvider`（逐账户换算），本方法保留是
  /// 给单币种场景与测试用；多币种账本拿它当总资产会算错。
  Stream<int> watchTotalAssets() => _db
      .customSelect(
        'SELECT COALESCE(SUM(current_balance), 0) AS s FROM accounts '
        "WHERE enabled = 1 AND (category = 'fund' OR "
        "(category IN ('debt', 'record') AND include_in_assets = 1))",
        readsFrom: {_db.accounts},
      )
      .watchSingle()
      .map((row) => row.data['s'] as int);

  /// 创建账户；currentBalance 初始化为 initialBalance。
  Future<String> createAccount({
    required String name,
    required AccountCategory category,
    required AccountType type,
    String? icon,
    String? color,
    int initialBalance = 0,
    String currency = 'CNY',
    bool includeInAssets = true,
    int? creditLimit,
    String? cardCode,
    int? statementDate,
    int? repaymentDate,
    String? remark,
  }) async {
    if (name.trim().isEmpty) {
      throw const ValidationException('账户名称不能为空');
    }
    if (await _accounts.findByName(name.trim()) != null) {
      throw const ValidationException('已存在同名账户');
    }
    final id = genId();
    final now = nowMs();
    await _accounts.insert(
      AccountsCompanion.insert(
        id: id,
        name: name.trim(),
        category: category.name,
        type: type.name,
        icon: Value(icon),
        color: Value(color),
        initialBalance: Value(initialBalance),
        currentBalance: Value(initialBalance),
        currency: Value(currency),
        includeInAssets: Value(includeInAssets),
        creditLimit: Value(creditLimit),
        cardCode: Value(cardCode),
        statementDate: Value(statementDate),
        repaymentDate: Value(repaymentDate),
        remark: Value(remark),
        createdAt: now,
        updatedAt: now,
      ),
    );
    return id;
  }

  /// 更新账户信息（不含余额字段；余额变更走 [setBalance]）。
  ///
  /// 红线用 throw 而不是 assert：release 构建会剥离 assert，传入
  /// currentBalance 就会绕过快照直接改余额（余额与快照从此不自洽）。
  Future<void> updateAccount(String id, AccountsCompanion entry) async {
    if (entry.currentBalance.present || entry.initialBalance.present) {
      throw const ValidationException('余额变更必须走 setBalance / BillService');
    }
    await _accounts.update(id, entry.copyWith(updatedAt: Value(nowMs())));
  }

  /// 删除账户（有关联账单则拒绝；关联快照一并清理）。
  Future<void> deleteAccount(String id) async {
    final billCount = await _bills.countByAccountId(id);
    if (billCount > 0) {
      throw ValidationException('该账户还有 $billCount 笔关联账单，无法删除');
    }
    final ruleRows = await _db
        .customSelect(
          'SELECT COUNT(*) AS c FROM recurring_rules '
          'WHERE account_id = ? OR to_account_id = ?',
          variables: [Variable(id), Variable(id)],
        )
        .getSingle();
    final ruleCount = ruleRows.data['c'] as int? ?? 0;
    if (ruleCount > 0) {
      throw ValidationException('该账户被 $ruleCount 条周期记账规则使用，请先修改规则');
    }
    await _db.transaction(() async {
      await _accounts.delete(id);
      // 手动快照等残留清理（无账单关联的快照）
      await _db.customStatement(
        'DELETE FROM balance_snapshots WHERE account_id = ?',
        [id],
      );
    });
  }

  /// 合并账户：把 [sourceIds] 全部并入 [targetId]（docs/algorithms.md 算法八）。
  ///
  /// - 所有账单 / 快照 / 转账 / 借贷 / 报销 / 分期中的账户引用替换为 target。
  /// - 导入映射表（import_mappings）中指向被合并账户的记录重定向到 target，
  ///   保证再次导入同一第三方文件不产生重复账户（幂等）。
  /// - 可选 [newName]：合并后重命名 target。
  /// - 单事务；被合并账户物理删除。
  /// - 合并后余额 = 保留账户 + 全部被合并账户的当前余额；并反推 initialBalance，
  ///   保证之后全量重算不会把合并后的余额又算回保留账户原值。
  Future<void> mergeAccounts({
    required String targetId,
    required List<String> sourceIds,
    String? newName,
  }) async {
    final ids = sourceIds.where((id) => id != targetId).toSet();
    if (ids.isEmpty) return;

    await _db.transaction(() async {
      // 读取放进同一个事务：避免读余额之后、合并落库之前又有账单/调账改账户，
      // 导致 mergedBalance 基于过期值。
      final accounts = await _db.select(_db.accounts).get();
      final byId = {for (final a in accounts) a.id: a};
      final target = byId[targetId];
      if (target == null) throw NotFoundException('账户不存在: $targetId');
      var mergedBalance = target.currentBalance;
      for (final sourceId in ids) {
        final source = byId[sourceId];
        if (source == null) continue;
        if (source.currency != target.currency) {
          throw const ValidationException('只能合并币种相同的账户，请先「批量改币种」后再合并');
        }
        mergedBalance += source.currentBalance;
      }

      for (final sourceId in ids) {
        await _redirectReferences(sourceId, targetId);
      }
      if (newName != null && newName.trim().isNotEmpty) {
        await _accounts.update(
          targetId,
          AccountsCompanion(
            name: Value(newName.trim()),
            updatedAt: Value(nowMs()),
          ),
        );
      }
      for (final sourceId in ids) {
        await _accounts.delete(sourceId);
      }

      final now = nowMs();
      final delta = await _billDeltaForAccount(targetId);
      await _accounts.update(
        targetId,
        AccountsCompanion(
          currentBalance: Value(mergedBalance),
          // 之后若执行全量重算，initialBalance + 参与重算的账单变化 仍等于
          // mergedBalance（skipInRecalculate 的调账/导入账单不参与 delta）。
          initialBalance: Value(mergedBalance - delta),
          updatedAt: Value(now),
        ),
      );
      await _snapshots.insert(
        BalanceSnapshotsCompanion.insert(
          id: genId(),
          accountId: targetId,
          balance: mergedBalance,
          timestamp: now,
          type: SnapshotType.manual,
          note: const Value('账户合并'),
        ),
      );
    });
  }

  /// 合并后目标账户上参与全量重算的账单/退款净变化。
  ///
  /// 必须与 [BillService.recalculateAllBalances] 同口径：跳过
  /// `extra.skipInRecalculate`（调账/第三方导入）的账单，转账转入取
  /// Transfers.toAmount，退款只回给原支出账单的账户。
  Future<int> _billDeltaForAccount(String accountId) async {
    final bills =
        await (_db.select(_db.bills)..where(
              (t) =>
                  t.accountId.equals(accountId) |
                  t.incomeAccountId.equals(accountId),
            ))
            .get();
    final transferToAmounts = {
      for (final t in await _db.select(_db.transfers).get())
        t.billId: t.toAmount ?? t.amount,
    };
    var delta = 0;
    for (final b in bills) {
      if (BillExtra.fromJson(b.extra).skipInRecalculate) continue;
      switch (b.type) {
        case 'expense':
          if (b.accountId == accountId) delta -= b.amount;
        case 'income':
          if (b.accountId == accountId) delta += b.amount;
        case 'transfer':
          if (b.accountId == accountId) delta -= b.amount;
          if (b.incomeAccountId == accountId) {
            delta += transferToAmounts[b.id] ?? b.amount;
          }
      }
    }
    final byId = {for (final b in bills) b.id: b};
    for (final r in await _db.select(_db.refunds).get()) {
      final b = byId[r.billId];
      if (b == null || b.type != 'expense') continue;
      if (BillExtra.fromJson(b.extra).skipInRecalculate) continue;
      if (b.accountId == accountId) delta += r.amount;
    }
    return delta;
  }

  /// 批量设置账户币种。
  Future<void> setCurrencies(List<String> ids, String currencyCode) async {
    if (ids.isEmpty) return;
    await _db.transaction(() async {
      await (_db.update(_db.accounts)..where((t) => t.id.isIn(ids))).write(
        AccountsCompanion(
          currency: Value(currencyCode),
          updatedAt: Value(nowMs()),
        ),
      );
    });
  }

  /// 批量设置账户「金额隐藏」开关（按账户单独给值，支持一次切换多个）。
  ///
  /// 只改开关本身，不动 updatedAt：合并账户的「最后活跃时间」按 updatedAt
  /// 判断保留方，隐私开关不该影响这个判断。
  Future<void> setHideAmounts(Map<String, bool> values) async {
    if (values.isEmpty) return;
    await _db.transaction(() async {
      for (final entry in values.entries) {
        await _accounts.update(
          entry.key,
          AccountsCompanion(hideAmount: Value(entry.value)),
        );
      }
    });
  }

  /// 每个账户的「最后活跃时间」＝ max(账户 updatedAt, 最近账单 time, 最近快照
  /// timestamp)。合并账户时用它按「数据时间戳」判断谁是最新状态的保留方。
  Future<Map<String, int>> lastActiveTimes(Iterable<String> ids) async {
    final idList = ids.toSet().toList();
    if (idList.isEmpty) return const {};
    final result = <String, int>{};
    for (final a in await (_db.select(
      _db.accounts,
    )..where((t) => t.id.isIn(idList))).get()) {
      result[a.id] = a.updatedAt;
    }
    final placeholders = List.filled(idList.length, '?').join(',');
    final rows = await _db
        .customSelect(
          '''
      SELECT id, MAX(t) AS t FROM (
        SELECT account_id AS id, time AS t FROM bills
          WHERE account_id IN ($placeholders)
        UNION ALL
        SELECT income_account_id AS id, time AS t FROM bills
          WHERE income_account_id IN ($placeholders)
        UNION ALL
        SELECT account_id AS id, timestamp AS t FROM balance_snapshots
          WHERE account_id IN ($placeholders)
      ) GROUP BY id
      ''',
          variables: [
            for (final id in idList) Variable(id),
            for (final id in idList) Variable(id),
            for (final id in idList) Variable(id),
          ],
          readsFrom: {_db.bills, _db.balanceSnapshots},
        )
        .get();
    for (final r in rows) {
      final id = r.data['id'] as String?;
      final t = r.data['t'] as int?;
      if (id == null || t == null) continue;
      if (t > (result[id] ?? 0)) result[id] = t;
    }
    return result;
  }

  /// 把某账户的全部引用重定向到另一账户（合并内部步骤）。
  Future<void> _redirectReferences(String fromId, String toId) async {
    // 周期记账规则：扣款账户 / 转入账户
    await _db.customUpdate(
      'UPDATE recurring_rules SET account_id = ? WHERE account_id = ?',
      variables: [Variable(toId), Variable(fromId)],
      updates: {_db.recurringRules},
      updateKind: UpdateKind.update,
    );
    await _db.customUpdate(
      'UPDATE recurring_rules SET to_account_id = ? WHERE to_account_id = ?',
      variables: [Variable(toId), Variable(fromId)],
      updates: {_db.recurringRules},
      updateKind: UpdateKind.update,
    );
    // 合并后转出/转入变成同一账户的转账规则无法执行：直接暂停并写明原因。
    await _db.customUpdate(
      "UPDATE recurring_rules SET status = 'paused', "
      "last_error = '转出与转入账户已合并为同一账户，请修改规则' "
      "WHERE account_id = to_account_id AND status = 'active'",
      updates: {_db.recurringRules},
      updateKind: UpdateKind.update,
    );
    // 账单主账户 / 转入账户
    await _db.customUpdate(
      'UPDATE bills SET account_id = ? WHERE account_id = ?',
      variables: [Variable(toId), Variable(fromId)],
      updates: {_db.bills},
      updateKind: UpdateKind.update,
    );
    await _db.customUpdate(
      'UPDATE bills SET income_account_id = ? WHERE income_account_id = ?',
      variables: [Variable(toId), Variable(fromId)],
      updates: {_db.bills},
      updateKind: UpdateKind.update,
    );
    // 快照
    await _db.customUpdate(
      'UPDATE balance_snapshots SET account_id = ? WHERE account_id = ?',
      variables: [Variable(toId), Variable(fromId)],
      updates: {_db.balanceSnapshots},
      updateKind: UpdateKind.update,
    );
    // 转账扩展
    await _db.customUpdate(
      'UPDATE transfers SET from_account_id = ? WHERE from_account_id = ?',
      variables: [Variable(toId), Variable(fromId)],
      updates: {_db.transfers},
      updateKind: UpdateKind.update,
    );
    await _db.customUpdate(
      'UPDATE transfers SET to_account_id = ? WHERE to_account_id = ?',
      variables: [Variable(toId), Variable(fromId)],
      updates: {_db.transfers},
      updateKind: UpdateKind.update,
    );
    // 借贷
    await _db.customUpdate(
      'UPDATE lends SET account_id = ? WHERE account_id = ?',
      variables: [Variable(toId), Variable(fromId)],
      updates: {_db.lends},
      updateKind: UpdateKind.update,
    );
    await _db.customUpdate(
      'UPDATE lends SET repayment_account_id = ? WHERE repayment_account_id = ?',
      variables: [Variable(toId), Variable(fromId)],
      updates: {_db.lends},
      updateKind: UpdateKind.update,
    );
    // 报销
    await _db.customUpdate(
      'UPDATE reimbursements SET account_id = ? WHERE account_id = ?',
      variables: [Variable(toId), Variable(fromId)],
      updates: {_db.reimbursements},
      updateKind: UpdateKind.update,
    );
    await _db.customUpdate(
      'UPDATE reimbursements SET reimbursement_account_id = ? '
      'WHERE reimbursement_account_id = ?',
      variables: [Variable(toId), Variable(fromId)],
      updates: {_db.reimbursements},
      updateKind: UpdateKind.update,
    );
    // 分期
    await _db.customUpdate(
      'UPDATE instalments SET account_id = ? WHERE account_id = ?',
      variables: [Variable(toId), Variable(fromId)],
      updates: {_db.instalments},
      updateKind: UpdateKind.update,
    );
    // 导入映射重定向（保证再次导入不产生重复账户）
    await _db.customUpdate(
      'UPDATE import_mappings SET target_id = ? WHERE target_id = ?',
      variables: [Variable(toId), Variable(fromId)],
      updates: {_db.importMappings},
      updateKind: UpdateKind.update,
    );
  }

  /// 手动调账：把账户余额直接设为 [newBalance]（算法二）。
  ///
  /// [generateBill] 为 true 时产生一笔调账账单（extra.isAdjustment=true）+
  /// MANUAL 快照，流水完整可追溯；为 false 时只更新余额 + MANUAL 快照
  /// （快照 billId 为空，账单列表无记录，统计/报表口径不变）。
  /// diff == 0 时不产生任何记录。
  Future<void> setBalance(
    String accountId,
    int newBalance, {
    String? note,
    int? time,
    bool generateBill = true,
  }) async {
    final account = await _accounts.getById(accountId);
    if (account == null) {
      throw NotFoundException('账户不存在: $accountId');
    }
    final diff = newBalance - account.currentBalance;
    if (diff == 0) return;

    final isIncome = diff > 0;
    final category = generateBill
        ? await _categories.findBySeedKey(
            isIncome
                ? AdjustmentCategoryKeys.income
                : AdjustmentCategoryKeys.expense,
          )
        : null;
    if (generateBill && category == null) {
      throw const NotFoundException('缺少调账分类种子（balance_adjustment_*）');
    }

    final billId = genId();
    final ts = time ?? nowMs();

    await _db.transaction(() async {
      if (generateBill) {
        await _bills.insert(
          BillsCompanion.insert(
            id: billId,
            type: isIncome ? BillType.income.name : BillType.expense.name,
            categoryId: category!.id,
            amount: diff.abs(),
            accountId: Value(accountId),
            time: ts,
            comment: Value(note ?? '余额调整'),
            extra: const Value('{"isAdjustment":true}'),
            createdAt: nowMs(),
            updatedAt: nowMs(),
          ),
        );
      }
      await _accounts.setBalance(accountId, newBalance);
      await _snapshots.insert(
        BalanceSnapshotsCompanion.insert(
          id: genId(),
          accountId: accountId,
          balance: newBalance,
          timestamp: ts,
          type: SnapshotType.manual,
          billId: generateBill ? Value(billId) : const Value(null),
          note: Value(note),
        ),
      );
    });
    // 调账账单也是真实账单：同步我的页统计（条数 + 首条时间）。
    if (generateBill) {
      await _recordStats(stats?.billAdded(ts));
    }
  }

  /// 手动添加历史快照（模块 2.4「历史快照」）：在指定时间点记录该账户的余额，
  /// 供趋势图回溯。**不改变当前余额**，仅新增一条 type=HISTORICAL 快照。
  Future<void> addHistoricalSnapshot({
    required String accountId,
    required int balance,
    required int timestamp,
    String? note,
  }) async {
    final account = await _accounts.getById(accountId);
    if (account == null) {
      throw NotFoundException('账户不存在: $accountId');
    }
    await _snapshots.insert(
      BalanceSnapshotsCompanion.insert(
        id: genId(),
        accountId: accountId,
        balance: balance,
        timestamp: timestamp,
        type: SnapshotType.historical,
        note: Value(note),
      ),
    );
  }
}
