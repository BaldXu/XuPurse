import '../../core/constants/enums.dart';
import '../../core/utils/bill_extra.dart';
import '../../data/database/app_database.dart';
import 'currency_service.dart';
import 'refund_service.dart';

/// 资产模块的派生统计（只读计算，不改任何账单/账户数据）。
///
/// 口径约定：
/// - 参与资产统计的账户 = `totalAssetsProvider` 同一口径（fund 恒计入，
///   debt/record 仅在 includeInAssets 时计入）；
/// - 净资产 = 计入资产账户的折算余额之和（即现有 `totalAssetsProvider`）；
/// - 总资产 = 计入资产账户正余额之和；
/// - 总负债 = 计入资产账户负余额绝对值之和；
/// - 净资产 = 总资产 - 总负债（两种拆分相加恒等于现有总资产口径）；
/// - 多币种按当前生效汇率折算到账本本位币，与总资产 provider 一致。

/// 是否参与资产统计（与 `totalAssetsProvider` / 趋势页口径一致）。
bool isAssetAccount(Account a) =>
    a.enabled &&
    (a.category == 'fund' ||
        ((a.category == 'debt' || a.category == 'record') &&
            a.includeInAssets));

/// 资产负债拆分结果（均为本位币、万分之元）。
class AssetTotals {
  const AssetTotals({
    required this.net,
    required this.totalAssets,
    required this.liabilities,
  });

  final int net;
  final int totalAssets;
  final int liabilities;

  bool get hasLiabilities => liabilities > 0;
}

/// 按总资产 provider 同口径计算净资产 / 总资产 / 总负债。
AssetTotals computeAssetTotals({
  required List<Account> accounts,
  required String baseCurrency,
  required Map<String, double> rates,
}) {
  var totalAssets = 0;
  var liabilities = 0;
  for (final a in accounts) {
    if (!isAssetAccount(a)) continue;
    final balance = convertAmount(
      a.currentBalance,
      a.currency,
      baseCurrency,
      rates,
    );
    if (balance > 0) {
      totalAssets += balance;
    } else if (balance < 0) {
      // 负余额（债务账户欠款、透支的资金账户）计入负债。
      liabilities += -balance;
    }
  }
  return AssetTotals(
    net: totalAssets - liabilities,
    totalAssets: totalAssets,
    liabilities: liabilities,
  );
}

/// 资产结构分组维度。
enum AssetAllocationDimension { type, account }

/// 资产类型分组（以项目现有 AccountType 为准，不新增虚构分类）。
enum AssetGroup { cash, savings, investment, other }

/// 把账户 type 映射到资产结构分组。
AssetGroup assetGroupOfType(String type) => switch (type) {
  'cash' => AssetGroup.cash,
  'bank' || 'alipay' || 'wechat' => AssetGroup.savings,
  'investment' => AssetGroup.investment,
  _ => AssetGroup.other,
};

extension AssetGroupLabel on AssetGroup {
  String get label => switch (this) {
    AssetGroup.cash => '现金',
    AssetGroup.savings => '储蓄',
    AssetGroup.investment => '投资',
    AssetGroup.other => '其他',
  };
}

/// 资产结构中的一段（金额为本位币、万分之元；ratio 为 0~1）。
class AssetAllocationItem {
  const AssetAllocationItem({
    required this.id,
    required this.label,
    required this.amount,
    required this.ratio,
  });

  /// 类型分组用 enum.name；账户维度用 account.id（超出 8 个账户的归并项为
  /// `__others__`）。
  final String id;
  final String label;
  final int amount;
  final double ratio;
}

/// 资产结构汇总（只统计余额为正的资产账户，环形图无法表示负值）。
class AssetAllocation {
  const AssetAllocation({required this.total, required this.items});

  final int total;
  final List<AssetAllocationItem> items;

  bool get isEmpty => items.isEmpty;
}

/// 环形图最多单独展示的账户数，其余并入「其他 N 个账户」。
const int kAssetAllocationMaxAccounts = 8;

/// 按资产类型汇总当前余额（正余额资产账户，多币种折算）。
AssetAllocation buildAssetAllocationByType({
  required List<Account> accounts,
  required String baseCurrency,
  required Map<String, double> rates,
}) {
  final sums = <AssetGroup, int>{};
  for (final a in accounts) {
    if (!isAssetAccount(a)) continue;
    final balance = convertAmount(
      a.currentBalance,
      a.currency,
      baseCurrency,
      rates,
    );
    if (balance <= 0) continue;
    final group = assetGroupOfType(a.type);
    sums[group] = (sums[group] ?? 0) + balance;
  }
  final total = sums.values.fold<int>(0, (s, v) => s + v);
  if (total <= 0) {
    return const AssetAllocation(total: 0, items: []);
  }
  final items = [
    for (final e in sums.entries)
      if (e.value > 0)
        AssetAllocationItem(
          id: e.key.name,
          label: e.key.label,
          amount: e.value,
          ratio: e.value / total,
        ),
  ]..sort((a, b) => b.amount.compareTo(a.amount));
  return AssetAllocation(total: total, items: items);
}

/// 按账户汇总当前余额（正余额资产账户，多币种折算）。
AssetAllocation buildAssetAllocationByAccount({
  required List<Account> accounts,
  required String baseCurrency,
  required Map<String, double> rates,
}) {
  final positive = <({Account account, int balance})>[];
  for (final a in accounts) {
    if (!isAssetAccount(a)) continue;
    final balance = convertAmount(
      a.currentBalance,
      a.currency,
      baseCurrency,
      rates,
    );
    if (balance <= 0) continue;
    positive.add((account: a, balance: balance));
  }
  positive.sort((a, b) => b.balance.compareTo(a.balance));
  final total = positive.fold<int>(0, (s, e) => s + e.balance);
  if (total <= 0) {
    return const AssetAllocation(total: 0, items: []);
  }
  final items = <AssetAllocationItem>[];
  final head = positive.length > kAssetAllocationMaxAccounts
      ? positive.sublist(0, kAssetAllocationMaxAccounts)
      : positive;
  for (final e in head) {
    items.add(
      AssetAllocationItem(
        id: e.account.id,
        label: e.account.name,
        amount: e.balance,
        ratio: e.balance / total,
      ),
    );
  }
  if (positive.length > kAssetAllocationMaxAccounts) {
    final rest = positive.sublist(kAssetAllocationMaxAccounts);
    final restSum = rest.fold<int>(0, (s, e) => s + e.balance);
    items.add(
      AssetAllocationItem(
        id: '__others__',
        label: '其他 ${rest.length} 个账户',
        amount: restSum,
        ratio: restSum / total,
      ),
    );
  }
  return AssetAllocation(total: total, items: items);
}

/// 资产变动来源（瀑布图条目）。
enum AssetChangeKind {
  opening,
  income,
  expense,
  adjustment,
  other,
  closing,
  investment,
}

/// 瀑布图中的一项。
class AssetChangeItem {
  const AssetChangeItem({
    required this.kind,
    required this.label,
    required this.amount,
    required this.isLevel,
    this.bills = const [],
    this.note,
  });

  final AssetChangeKind kind;
  final String label;

  /// 合计/期初期末项为余额（正数），变动项为带符号的贡献（正=增加，负=减少）。
  final int amount;

  /// true = 余额水平项（期初/期末），用于瀑布图从基线画整条。
  final bool isLevel;

  /// 可下钻的原始账单（收入/支出/余额调整）。
  final List<Bill> bills;

  /// 无法下钻时的说明（如「其他变动」）。
  final String? note;
}

/// 一段时间内的资产变动分析（瀑布图数据）。
class AssetChangeAnalysis {
  const AssetChangeAnalysis({
    required this.opening,
    required this.closing,
    required this.income,
    required this.expense,
    required this.adjustment,
    required this.residual,
    required this.items,
    required this.hasMissingAccountHistory,
  });

  final int opening;
  final int closing;

  /// 收入带来的增加（正数）。
  final int income;

  /// 日常支出带来的减少（正数）。
  final int expense;

  /// 余额调整（调账账单）净贡献（正=增加，负=减少）。
  final int adjustment;

  /// 不可识别项残差 = 期末 - 期初 - 可识别贡献之和。
  final int residual;

  final List<AssetChangeItem> items;

  /// 是否存在「完全没有快照」的资产账户（其当前余额被当作全程平直值）。
  final bool hasMissingAccountHistory;

  int get netChange => closing - opening;
}

/// 由月度账单与期初/期末净资产推导资产变化来源。
///
/// 只拆「能算准的」：
/// - 收入/支出：来自真实账单，转账已排除，支出按退款净额；
/// - 余额调整：extra.isAdjustment 的调账账单；
/// - 投资盈亏：当前数据结构无法区分投资收益与资金转入 → 不生成该项；
/// - 其他变动：期末-期初扣除以上各项后的残差（仅当非 0 才展示，明确标注）。
///
/// [bills] 必须已排除「不计入收支」账单（`listByRange` 的口径）。
AssetChangeAnalysis buildAssetChangeAnalysis({
  required List<Bill> bills,
  required Map<String, int> refundTotals,
  required int opening,
  required int closing,
  bool hasMissingAccountHistory = false,
  List<Account> accounts = const [],
  String baseCurrency = 'CNY',
  Map<String, double> rates = const {},
}) {
  final accountsById = {for (final a in accounts) a.id: a};
  // 账单/退款金额是账户币种，必须按账户汇率折算到本位币后再与期初/期末比较。
  int toBase(Bill b, int amount) {
    final a = b.accountId == null ? null : accountsById[b.accountId];
    if (a == null) return amount;
    return convertAmount(amount, a.currency, baseCurrency, rates);
  }

  var income = 0;
  var expense = 0;
  var adjustment = 0;
  final incomeBills = <Bill>[];
  final expenseBills = <Bill>[];
  final adjustmentBills = <Bill>[];

  for (final b in bills) {
    if (b.type == BillType.transfer.name) continue;
    // 导入数据的 extra 可能是非严格 JSON；解析失败按非调账处理，
    // 不能让一条脏数据让整页资产变动报错。
    var isAdjustment = false;
    try {
      isAdjustment = BillExtra.fromJson(b.extra).isAdjustment;
    } catch (_) {
      isAdjustment = false;
    }
    if (isAdjustment) {
      final signed = b.type == BillType.income.name
          ? toBase(b, b.amount)
          : -toBase(b, netAmountOf(b, refundTotals));
      adjustment += signed;
      adjustmentBills.add(b);
      continue;
    }
    if (b.type == BillType.income.name) {
      income += toBase(b, b.amount);
      incomeBills.add(b);
    } else if (b.type == BillType.expense.name) {
      expense += toBase(b, netAmountOf(b, refundTotals));
      expenseBills.add(b);
    }
  }

  final residual = closing - opening - (income - expense + adjustment);

  final items = <AssetChangeItem>[];
  items.add(
    AssetChangeItem(
      kind: AssetChangeKind.opening,
      label: '期初净资产',
      amount: opening,
      isLevel: true,
    ),
  );
  if (income > 0) {
    items.add(
      AssetChangeItem(
        kind: AssetChangeKind.income,
        label: '收入',
        amount: income,
        isLevel: false,
        bills: incomeBills,
      ),
    );
  }
  if (expense > 0) {
    items.add(
      AssetChangeItem(
        kind: AssetChangeKind.expense,
        label: '日常支出',
        amount: -expense,
        isLevel: false,
        bills: expenseBills,
      ),
    );
  }
  if (adjustment != 0) {
    items.add(
      AssetChangeItem(
        kind: AssetChangeKind.adjustment,
        label: '余额调整',
        amount: adjustment,
        isLevel: false,
        bills: adjustmentBills,
      ),
    );
  }
  if (residual != 0) {
    items.add(
      AssetChangeItem(
        kind: AssetChangeKind.other,
        label: '其他变动',
        amount: residual,
        isLevel: false,
        note:
            '无法归入收入/支出/余额调整的差额，可能来自「不计入收支」的账单、'
            '缺失的历史快照、手动修改余额或导入数据的口径差异。',
      ),
    );
  }
  items.add(
    AssetChangeItem(
      kind: AssetChangeKind.closing,
      label: '期末净资产',
      amount: closing,
      isLevel: true,
    ),
  );

  return AssetChangeAnalysis(
    opening: opening,
    closing: closing,
    income: income,
    expense: expense,
    adjustment: adjustment,
    residual: residual,
    items: items,
    hasMissingAccountHistory: hasMissingAccountHistory,
  );
}
