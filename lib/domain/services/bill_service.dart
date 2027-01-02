import 'package:drift/drift.dart';

import '../../core/constants/enums.dart';
import '../../core/errors.dart';
import '../../core/utils/bill_extra.dart';
import '../../core/utils/ids.dart';
import '../../data/bill_photo/bill_photo_service.dart';
import '../../data/database/app_database.dart';
import '../../data/repositories/account_repository.dart';
import '../../data/repositories/bill_repository.dart';
import '../../data/repositories/book_stats_repository.dart';
import '../../data/repositories/refund_repository.dart';
import '../../data/repositories/snapshot_repository.dart';

/// 账单业务：新增/修改/删除的余额联动与快照（docs/algorithms.md 算法一），
/// 以及全量余额重算（算法三）。
///
/// 所有写操作在单事务内完成：账单 + 余额 + 快照同生共死（单一数据源红线）。
class BillService {
  BillService(this._db, {this.stats, this.photos})
    : _accounts = AccountRepository(_db),
      _bills = BillRepository(_db),
      _refunds = RefundRepository(_db),
      _snapshots = SnapshotRepository(_db);

  final AppDatabase _db;

  /// 明细照片服务（可选；测试 / 无账本上下文场景不传）。
  final BillPhotoService? photos;

  /// 我的页用户卡统计缓存（可选；测试与无全局库场景不传）。
  final BookStatsSink? stats;

  /// 统计是派生数据：写失败不能影响记账本身，静默忽略（可整算修复）。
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
  final RefundRepository _refunds;
  final SnapshotRepository _snapshots;

  Stream<List<Bill>> watchPage({
    int limit = 50,
    int offset = 0,
    BillType? type,
    String? accountId,
    String? categoryId,
    int? start,
    int? end,
  }) => _bills.watchPage(
    limit: limit,
    offset: offset,
    type: type,
    accountId: accountId,
    categoryId: categoryId,
    start: start,
    end: end,
  );

  Future<Bill?> getById(String id) => _bills.getById(id);

  /// 新增账单（算法一）：账单落库 + 余额联动 + 关联快照 + 标签，单事务。
  ///
  /// - expense：主账户 `-amount`，快照 type=1
  /// - income：主账户 `+amount`，快照 type=2
  /// - transfer：转出账户 `-amount`（快照 type=3）+ 转入账户 `+toAmount`
  ///   （快照 type=4，toAmount 缺省为 amount），并写 Transfers 扩展表
  ///   （手续费 fee = amount - toAmount）。
  ///
  /// [onBillInserted] 在账单及其余额/快照/转账/标签全部写入后、事务提交前执行；
  /// 回调抛错会回滚整笔账单（自动记账用它把候选状态更新与入账绑成原子操作）。
  Future<String> addBill({
    required BillType type,
    required String categoryId,
    required int amount,
    String? accountId,
    String? incomeAccountId,
    required int time,
    String? comment,
    List<String> tagIds = const [],
    BillExtra extra = const BillExtra(),
    String? currencyCode,
    int? currencyAmount,
    String? baseCurrency,
    int? transferToAmount,
    Future<void> Function(String billId)? onBillInserted,
  }) async {
    _validate(
      type: type,
      amount: amount,
      accountId: accountId,
      incomeAccountId: incomeAccountId,
    );
    final billId = genId();
    final now = nowMs();
    final toAmount = type == BillType.transfer
        ? (transferToAmount ?? amount)
        : amount;

    await _db.transaction(() async {
      await _bills.insert(
        BillsCompanion.insert(
          id: billId,
          type: type.name,
          categoryId: categoryId,
          amount: amount,
          accountId: Value(accountId),
          incomeAccountId: Value(incomeAccountId),
          time: time,
          comment: Value(comment),
          currencyCode: Value(currencyCode),
          currencyAmount: Value(currencyAmount),
          baseCurrency: Value(baseCurrency),
          extra: Value(extra.encode()),
          createdAt: now,
          updatedAt: now,
        ),
      );
      await _applyEffect(
        type: type,
        amount: amount,
        toAmount: toAmount,
        accountId: accountId,
        incomeAccountId: incomeAccountId,
        time: time,
        billId: billId,
        sign: 1,
      );
      if (type == BillType.transfer) {
        await _writeTransfer(
          billId: billId,
          fromAccountId: accountId!,
          toAccountId: incomeAccountId!,
          amount: amount,
          toAmount: toAmount,
          fee: amount - toAmount,
          time: time,
          comment: comment,
        );
      }
      if (tagIds.isNotEmpty) await _bills.setBillTags(billId, tagIds);
      if (onBillInserted != null) await onBillInserted(billId);
    });
    await _recordStats(stats?.billAdded(time));
    return billId;
  }

  /// 修改账单：旧账单影响反向应用 → 更新 → 新账单影响正向应用（算法一）。
  ///
  /// [clearCurrency]：编辑外币账单时用户改回「跟随账户币种」后显式清空
  /// currencyCode/currencyAmount/baseCurrency（否则 `?? old` 会静默保留
  /// 旧外币标记，导致无法撤销外币记账）。
  ///
  /// [clearComment]：编辑时把备注删空后显式置空（`comment == null` 本身表示
  /// 「不改这个字段」，否则 `?? old.comment` 会把旧备注写回来，用户删不掉）。
  Future<void> updateBill(
    String id, {
    BillType? type,
    String? categoryId,
    int? amount,
    String? accountId,
    String? incomeAccountId,
    int? time,
    String? comment,
    List<String>? tagIds,
    BillExtra? extra,
    int? transferToAmount,
    String? currencyCode,
    int? currencyAmount,
    String? baseCurrency,
    bool clearCurrency = false,
    bool clearComment = false,
  }) async {
    final old = await _bills.getById(id);
    if (old == null) throw NotFoundException('账单不存在: $id');

    final oldType = _typeOf(old.type);
    final newType = type ?? oldType;
    if (newType == null) {
      throw const ValidationException('账单类型无法识别，无法保存（可直接删除这笔账单）');
    }
    final newAmount = amount ?? old.amount;
    final newAccountId = accountId ?? old.accountId;
    final newIncomeAccountId = incomeAccountId ?? old.incomeAccountId;
    _validate(
      type: newType,
      amount: newAmount,
      accountId: newAccountId,
      incomeAccountId: newIncomeAccountId,
    );
    final newTime = time ?? old.time;
    // 备注：null 且未显式清空 = 保持原值；clearComment = 用户删空了输入框。
    final newComment = clearComment ? null : (comment ?? old.comment);
    final newToAmount = newType == BillType.transfer
        ? (transferToAmount ?? newAmount)
        : newAmount;
    // 旧转账到账金额（撤销时回滚转入端余额用）
    final oldToAmount = oldType == BillType.transfer
        ? await _transferToAmountOf(id)
        : null;

    await _db.transaction(() async {
      // 旧账单反向 + 旧快照失效
      // 旧 type 是脏值（无法识别）时没有可回滚的余额语义，跳过反向、仍然
      // 允许写入新值，避免这类账单永远编辑失败。
      if (oldType != null) {
        await _applyEffect(
          type: oldType,
          amount: old.amount,
          toAmount: oldToAmount ?? old.amount,
          accountId: old.accountId,
          incomeAccountId: old.incomeAccountId,
          time: old.time,
          billId: id,
          sign: -1,
        );
      }
      // 退款回补也随账单走：先撤掉旧账户的回补（不写快照，退款快照交由
      // invalidateByBill 失效），新账单应用后再补到（可能已变更的）账户。
      // 无账户的导入账单旧账户为空：没有可撤的回补，跳过（allowMissing）。
      final refundTotal = oldType == BillType.expense
          ? await _refunds.totalOf(id)
          : 0;
      if (refundTotal != 0) {
        await _shiftBalance(
          old.accountId,
          -refundTotal,
          old.time,
          SnapshotType.refund,
          id,
          writeSnapshot: false,
          allowMissing: true,
        );
      }
      await _snapshots.invalidateByBill(id);

      await _bills.update(
        id,
        BillsCompanion(
          type: Value(newType.name),
          categoryId: Value(categoryId ?? old.categoryId),
          amount: Value(newAmount),
          accountId: Value(newAccountId),
          incomeAccountId: Value(newIncomeAccountId),
          time: Value(newTime),
          comment: Value(newComment),
          currencyCode: Value(
            clearCurrency ? null : (currencyCode ?? old.currencyCode),
          ),
          currencyAmount: Value(
            clearCurrency ? null : (currencyAmount ?? old.currencyAmount),
          ),
          baseCurrency: Value(
            clearCurrency ? null : (baseCurrency ?? old.baseCurrency),
          ),
          extra: Value(extra?.encode() ?? old.extra),
          updatedAt: Value(nowMs()),
        ),
      );
      await _applyEffect(
        type: newType,
        amount: newAmount,
        toAmount: newToAmount,
        accountId: newAccountId,
        incomeAccountId: newIncomeAccountId,
        time: newTime,
        billId: id,
        sign: 1,
      );
      // 退款回补落回新的账户 / 时间；改成收入或转账后退款不再成立 → 清掉
      // 退款记录（净值等于原金额，不该再扣减统计）。
      if (refundTotal != 0) {
        if (newType == BillType.expense) {
          await _shiftBalance(
            newAccountId,
            refundTotal,
            newTime,
            SnapshotType.refund,
            id,
          );
          await (_db.update(
            _db.refunds,
          )..where((t) => t.billId.equals(id))).write(
            RefundsCompanion(time: Value(newTime), updatedAt: Value(nowMs())),
          );
        } else {
          await (_db.delete(
            _db.refunds,
          )..where((t) => t.billId.equals(id))).go();
        }
      }
      if (newType == BillType.transfer) {
        await _writeTransfer(
          billId: id,
          fromAccountId: newAccountId!,
          toAccountId: newIncomeAccountId!,
          amount: newAmount,
          toAmount: newToAmount,
          fee: newAmount - newToAmount,
          time: newTime,
          comment: newComment,
        );
      } else {
        await (_db.delete(
          _db.transfers,
        )..where((t) => t.billId.equals(id))).go();
      }
      if (tagIds != null) await _bills.setBillTags(id, tagIds);
    });
    await _recordStats(stats?.billTimeChanged(old.time, newTime));
  }

  /// 删除账单：反向恢复余额 + 快照失效 + 删除账单/转账扩展/标签关联，单事务。
  Future<void> deleteBill(String id) async {
    final old = await _bills.getById(id);
    if (old == null) return; // 幂等删除
    final oldType = _typeOf(old.type);
    final oldToAmount = oldType == BillType.transfer
        ? await _transferToAmountOf(id)
        : null;

    await _db.transaction(() async {
      // type 是脏值（无法识别）时没有可回滚的余额语义，跳过反向但仍允许删。
      if (oldType != null) {
        await _applyEffect(
          type: oldType,
          amount: old.amount,
          toAmount: oldToAmount ?? old.amount,
          accountId: old.accountId,
          incomeAccountId: old.incomeAccountId,
          time: old.time,
          billId: id,
          sign: -1,
        );
      }
      await _snapshots.invalidateByBill(id);
      // 退款回补反向：钱不再退回，退款记录随账单一起删除。
      // 无账户的导入账单旧账户为空：没有可撤的回补，跳过（allowMissing）。
      final refundTotal = oldType == BillType.expense
          ? await _refunds.totalOf(id)
          : 0;
      if (refundTotal != 0) {
        await _shiftBalance(
          old.accountId,
          -refundTotal,
          old.time,
          SnapshotType.refund,
          id,
          writeSnapshot: false,
          allowMissing: true,
        );
      }
      await (_db.delete(_db.billTags)..where((t) => t.billId.equals(id))).go();
      await (_db.delete(_db.transfers)..where((t) => t.billId.equals(id))).go();
      await (_db.delete(_db.refunds)..where((t) => t.billId.equals(id))).go();
      // 一木导入的报销/分期子记录挂在账单上：账单删除后一并清掉，避免孤儿行。
      await (_db.delete(
        _db.reimbursements,
      )..where((t) => t.billId.equals(id))).go();
      await (_db.delete(
        _db.instalments,
      )..where((t) => t.billId.equals(id))).go();
      // 借贷记录本身是独立业务数据，只解除对已删账单的关联引用。
      await _db.customUpdate(
        'UPDATE lends SET bill_id = NULL WHERE bill_id = ?',
        variables: [Variable(id)],
        updates: {_db.lends},
        updateKind: UpdateKind.update,
      );
      await _bills.delete(id);
    });
    // 数据库关联行已随 bills 外键级联删除；再清理照片目录，避免遗留无用文件。
    // 清理失败不影响删除结果（照片服务内部已吞掉异常）。
    await photos?.deleteBillDirectory(id);
    await _recordStats(stats?.billRemoved(old.time));
  }

  /// 全量余额重算（算法三，危险操作）。
  ///
  /// 所有账户重置为 initialBalance 后按账单累加；调账账单与第三方导入账单
  /// （extra.skipInRecalculate）跳过。用于刚导入大量历史数据或数据异常修复。
  ///
  /// 三处易错点（2026-12-10 修）：
  /// - 转账的**转入端必须用 transfers.to_amount**（到账金额），用 bill.amount
  ///   会把手续费算丢，有手续费的转账重算后总额对不上；
  /// - 余额变了，历史快照就与余额不自洽。这里给每个账户补一条「现在」的
  ///   MANUAL 快照，让趋势/年报告的**当前值**立刻正确（历史曲线无法凭账单
  ///   反推，故不删旧快照，避免把用户历史冲掉）；
  /// - 重算后必须刷新 book_stats（我的页条数/首条时间），否则卡片数字不动。
  Future<void> recalculateAllBalances() async {
    await _db.transaction(() async {
      final accounts = await _accounts.getAll();
      final allBills = await _bills.getAll();
      final balance = {for (final a in accounts) a.id: a.initialBalance};

      // 转账扩展表的到账金额（含手续费差异），billId → toAmount
      final transferRows = await _db.select(_db.transfers).get();
      final toAmountOf = {
        for (final t in transferRows) t.billId: t.toAmount ?? t.amount,
      };

      for (final bill in allBills) {
        final extra = BillExtra.fromJson(bill.extra);
        if (extra.skipInRecalculate) continue;
        final type = _typeOf(bill.type);
        // 脏 type 无法判断影响方向：跳过这笔，不中断整批重算。
        if (type == null) continue;
        final amount = bill.amount;
        if (type == BillType.expense) {
          _addTo(balance, bill.accountId, -amount);
        } else if (type == BillType.income) {
          _addTo(balance, bill.accountId, amount);
        } else if (type == BillType.transfer) {
          _addTo(balance, bill.accountId, -amount);
          _addTo(balance, bill.incomeAccountId, toAmountOf[bill.id] ?? amount);
        }
      }

      // 退款回补：退款的钱退回原账单账户（跳过的账单同样跳过其退款）
      final byId = {for (final b in allBills) b.id: b};
      final refundRows = await _db.select(_db.refunds).get();
      for (final r in refundRows) {
        final bill = byId[r.billId];
        if (bill == null) continue;
        if (bill.type != BillType.expense.name) continue;
        if (BillExtra.fromJson(bill.extra).skipInRecalculate) continue;
        _addTo(balance, bill.accountId, r.amount);
      }

      final now = nowMs();
      for (final entry in balance.entries) {
        await _accounts.setBalance(entry.key, entry.value);
        // 补一条当前时点快照：趋势页/年报告读快照，不补则显示的还是旧余额。
        await _snapshots.insert(
          BalanceSnapshotsCompanion.insert(
            id: genId(),
            accountId: entry.key,
            balance: entry.value,
            timestamp: now,
            type: SnapshotType.manual,
            note: const Value('余额重算'),
          ),
        );
      }
    });
    await _recordStats(stats?.rebuild());
  }

  // ---------- 私有 ----------

  /// 解析账单类型字符串；未知/脏值返回 null。
  ///
  /// 撤销路径（删除/修改/重算）用它而不是 `BillType.values.byName`——
  /// 脏 type 不该把整个事务回滚掉（与无账户账单同一类失败模式）。
  static BillType? _typeOf(String name) {
    for (final t in BillType.values) {
      if (t.name == name) return t;
    }
    return null;
  }

  void _validate({
    required BillType type,
    required int amount,
    String? accountId,
    String? incomeAccountId,
  }) {
    if (amount <= 0) throw const ValidationException('金额必须大于 0');
    if (type == BillType.transfer) {
      if (accountId == null || incomeAccountId == null) {
        throw const ValidationException('转账必须指定转出与转入账户');
      }
      if (accountId == incomeAccountId) {
        throw const ValidationException('转出与转入账户不能相同');
      }
    } else if (accountId == null) {
      throw const ValidationException('必须指定账户');
    }
  }

  /// 按算法一应用账单对余额的影响并写快照。[sign] 为 +1 正向 / -1 反向。
  ///
  /// 反向应用（撤销）只回滚余额，不写快照——中间态快照无追溯价值，
  /// 随后的 invalidateByBill 只应失效账单原本的正向快照。
  ///
  /// 撤销方向容错：第三方导入允许「无账户账单」（钱迹 ASSETID=-1、账户缺失
  /// 时 account_id 为空），这类账单没有可回滚的余额，跳过而不是抛错中断
  /// 删除/修改事务；正向记账仍严格校验账户。
  Future<void> _applyEffect({
    required BillType type,
    required int amount,
    int? toAmount,
    required String? accountId,
    required String? incomeAccountId,
    required int time,
    required String billId,
    required int sign,
  }) async {
    final writeSnapshot = sign > 0;
    final allowMissing = sign < 0;
    switch (type) {
      case BillType.expense:
        await _shiftBalance(
          accountId,
          -sign * amount,
          time,
          SnapshotType.expense,
          billId,
          writeSnapshot: writeSnapshot,
          allowMissing: allowMissing,
        );
      case BillType.income:
        await _shiftBalance(
          accountId,
          sign * amount,
          time,
          SnapshotType.income,
          billId,
          writeSnapshot: writeSnapshot,
          allowMissing: allowMissing,
        );
      case BillType.transfer:
        await _shiftBalance(
          accountId,
          -sign * amount,
          time,
          SnapshotType.transferOut,
          billId,
          writeSnapshot: writeSnapshot,
          allowMissing: allowMissing,
        );
        await _shiftBalance(
          incomeAccountId,
          sign * (toAmount ?? amount),
          time,
          SnapshotType.transferIn,
          billId,
          writeSnapshot: writeSnapshot,
          allowMissing: allowMissing,
        );
    }
  }

  /// 转账扩展落库（Transfers 表；幂等：同一 billId 先删后插）。
  Future<void> _writeTransfer({
    required String billId,
    required String fromAccountId,
    required String toAccountId,
    required int amount,
    required int toAmount,
    required int fee,
    required int time,
    String? comment,
  }) async {
    await (_db.delete(
      _db.transfers,
    )..where((t) => t.billId.equals(billId))).go();
    await _db
        .into(_db.transfers)
        .insert(
          TransfersCompanion.insert(
            id: genId(),
            billId: billId,
            fromAccountId: fromAccountId,
            toAccountId: toAccountId,
            amount: amount,
            toAmount: Value(toAmount),
            fee: Value(fee),
            time: time,
            comment: Value(comment),
            createdAt: nowMs(),
            updatedAt: nowMs(),
          ),
        );
  }

  /// 查询转账扩展的到账金额（不存在返回 null）。
  Future<int?> _transferToAmountOf(String billId) async {
    final row =
        await (_db.select(_db.transfers)
              ..where((t) => t.billId.equals(billId))
              ..limit(1))
            .getSingleOrNull();
    return row?.toAmount;
  }

  /// 余额增减并按需写入关联快照；返回新余额（[allowMissing] 跳过时返回 null）。
  Future<int?> _shiftBalance(
    String? accountId,
    int delta,
    int timestamp,
    int snapshotType,
    String billId, {
    bool writeSnapshot = true,
    bool allowMissing = false,
  }) async {
    if (accountId == null) {
      if (allowMissing) return null;
      throw const ValidationException('必须指定账户');
    }
    final account = await _accounts.getById(accountId);
    if (account == null) {
      if (allowMissing) return null;
      throw NotFoundException('账户不存在: $accountId');
    }
    final newBalance = account.currentBalance + delta;
    await _accounts.setBalance(accountId, newBalance);
    if (writeSnapshot) {
      await _snapshots.insert(
        BalanceSnapshotsCompanion.insert(
          id: genId(),
          accountId: accountId,
          balance: newBalance,
          timestamp: timestamp,
          type: snapshotType,
          billId: Value(billId),
        ),
      );
    }
    return newBalance;
  }

  static void _addTo(Map<String, int> map, String? id, int delta) {
    if (id == null) return;
    map[id] = (map[id] ?? 0) + delta;
  }
}
