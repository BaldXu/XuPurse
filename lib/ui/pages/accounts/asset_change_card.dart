import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/enums.dart';
import '../../../data/database/app_database.dart';
import '../../../domain/services/asset_analytics.dart';
import '../../../domain/services/currency_service.dart';
import '../../../domain/services/refund_service.dart';
import '../../../domain/services/trend_service.dart';
import '../../../state/providers.dart';
import '../../tokens/design_tokens.dart';
import '../../widgets/xp_card.dart';
import '../../widgets/xp_empty_state.dart';
import '../../widgets/xp_sheet.dart';
import '../../widgets/xp_skeleton.dart';
import '../statistics/stats_shared.dart';
import 'asset_style.dart';
import 'asset_waterfall_chart.dart';

/// 资产变动分析卡片：按月展示期初 → 收入 / 支出 / 调整 / 其他 → 期末的
/// 瀑布图，并可点击条目下钻到相关账单明细。
class AssetChangeCard extends ConsumerStatefulWidget {
  const AssetChangeCard({super.key, this.respectAmountPrivacy = false});

  /// 是否套用全局金额打码；资产趋势页默认 false。
  final bool respectAmountPrivacy;

  @override
  ConsumerState<AssetChangeCard> createState() => _AssetChangeCardState();
}

class _AssetChangeCardState extends ConsumerState<AssetChangeCard> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  String? _loadedKey;
  Future<List<Bill>>? _billsFuture;

  bool get _isCurrentMonth {
    final now = DateTime.now();
    return _month.year == now.year && _month.month == now.month;
  }

  void _shiftMonth(int delta) {
    if (delta > 0 && _isCurrentMonth) return;
    setState(() => _month = DateTime(_month.year, _month.month + delta));
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final accounts = ref.watch(accountsProvider).value ?? const [];
    final snaps = ref.watch(snapshotsProvider).value ?? const [];
    final base = ref.watch(baseCurrencyProvider).value ?? 'CNY';
    final rates = ref.watch(currencyServiceProvider);
    final refundTotals = ref.watch(refundTotalsProvider).value ?? const {};
    // 资产趋势页不应用全局金额打码。
    final masked =
        widget.respectAmountPrivacy && accounts.any((a) => a.hideAmount);
    final version = ref.watch(statsDataVersionProvider).valueOrNull ?? -1;

    final monthStart = _month.millisecondsSinceEpoch;
    final nextMonth = DateTime(
      _month.year,
      _month.month + 1,
    ).millisecondsSinceEpoch;
    final now = DateTime.now();
    final tomorrow = DateTime(
      now.year,
      now.month,
      now.day + 1,
    ).millisecondsSinceEpoch;
    final endExclusive = nextMonth > tomorrow ? tomorrow : nextMonth;

    final assetIds = {
      for (final a in accounts)
        if (isAssetAccount(a)) a.id,
    };
    final relevantSnaps = [
      for (final s in snaps)
        if (assetIds.contains(s.accountId)) s,
    ];
    final hasHistoryBefore = relevantSnaps.any((s) => s.timestamp < monthStart);
    final snapAccountIdsBefore = {
      for (final s in relevantSnaps)
        if (s.timestamp < monthStart) s.accountId,
    };
    final snapAccountIdsAny = {for (final s in relevantSnaps) s.accountId};
    final hasMissingAccountHistory = accounts.any(
      (a) =>
          isAssetAccount(a) &&
          !snapAccountIdsBefore.contains(a.id) &&
          (a.currentBalance != 0 || snapAccountIdsAny.contains(a.id)),
    );

    final totals = computeAssetTotals(
      accounts: accounts,
      baseCurrency: base,
      rates: rates,
    );
    final series = hasHistoryBefore
        ? buildAssetTrendSeries(
            snaps: relevantSnaps,
            assetIds: assetIds,
            accounts: accounts,
            start: monthStart - 1,
            end: endExclusive - 1,
            baseCurrency: base,
            rates: rates,
          )
        : const <AssetTrendPoint>[];
    final opening = series.isNotEmpty ? series.first.net : totals.net;
    final closing = series.isNotEmpty ? series.last.net : totals.net;

    final key = '${_month.year}-${_month.month}-$version';
    if (_loadedKey != key && hasHistoryBefore && endExclusive > monthStart) {
      _loadedKey = key;
      _billsFuture = ref
          .read(billRepoProvider)
          .listByRange(monthStart, endExclusive);
    }

    return XpCard(
      padding: const EdgeInsets.all(XpSpacing.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                '资产变动',
                style: textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              _MonthStepper(
                month: _month,
                canGoNext: !_isCurrentMonth,
                onPrev: () => _shiftMonth(-1),
                onNext: () => _shiftMonth(1),
              ),
            ],
          ),
          const SizedBox(height: XpSpacing.s),
          if (!hasHistoryBefore)
            const SizedBox(
              height: 180,
              child: XpEmptyState(
                icon: Icons.waterfall_chart,
                title: '缺少历史快照',
                message: '所选月份之前没有余额快照，无法计算期初净资产，因此不拆分资产变化',
              ),
            )
          else
            FutureBuilder<List<Bill>>(
              future: _billsFuture,
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) {
                  return const SizedBox(
                    height: 200,
                    child: XpSkeletonList(
                      itemCount: 3,
                      padding: EdgeInsets.symmetric(vertical: XpSpacing.s),
                    ),
                  );
                }
                if (snap.hasError) {
                  return XpErrorState(
                    title: '资产变动加载失败',
                    message: '${snap.error}',
                    actionLabel: '重试',
                    onAction: () => setState(() => _loadedKey = null),
                  );
                }
                final analysis = buildAssetChangeAnalysis(
                  // 只统计落在「计入资产」账户上的账单：记账在未计入资产的
                  // 记录/债务账户上的收支不改变净资产，计入会让瀑布图出现
                  // 无法解释的偏差（那部分由期末-期初残差如实反映）。
                  bills: [
                    for (final b in snap.data ?? const <Bill>[])
                      if (b.accountId != null && assetIds.contains(b.accountId))
                        b,
                  ],
                  refundTotals: refundTotals,
                  opening: opening,
                  closing: closing,
                  hasMissingAccountHistory: hasMissingAccountHistory,
                  accounts: accounts,
                  baseCurrency: base,
                  rates: rates,
                );
                return _ChangeContent(
                  analysis: analysis,
                  masked: masked,
                  onTapItem: (item) => _showDetail(item, masked),
                );
              },
            ),
          const SizedBox(height: XpSpacing.s),
          Text(
            '投资盈亏未单独拆分：现有账单无法区分投资收益与资金转入'
            '（账户间转账不计入资产变化）。',
            style: textTheme.labelSmall?.copyWith(
              color: scheme.onSurfaceVariant.withValues(alpha: 0.8),
            ),
          ),
          if (hasMissingAccountHistory)
            Padding(
              padding: const EdgeInsets.only(top: XpSpacing.xs),
              child: Text(
                '部分资产账户没有历史快照，按当前余额平直处理，'
                '「其他变动」可能包含由此产生的口径差异。',
                style: textTheme.labelSmall?.copyWith(
                  color: XpSemanticColors.warning,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _showDetail(AssetChangeItem item, bool masked) {
    return showXpSheet<void>(
      context: context,
      heightFactor: item.bills.isEmpty ? 0.42 : 0.68,
      builder: (_) => _ChangeDetailSheet(item: item, masked: masked),
    );
  }
}

class _MonthStepper extends StatelessWidget {
  const _MonthStepper({
    required this.month,
    required this.canGoNext,
    required this.onPrev,
    required this.onNext,
  });

  final DateTime month;
  final bool canGoNext;
  final VoidCallback onPrev;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: '上个月',
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints.tightFor(width: 32, height: 32),
          iconSize: 20,
          icon: const Icon(Icons.chevron_left),
          onPressed: onPrev,
        ),
        Text(
          '${month.year}年${month.month}月',
          style: textTheme.labelMedium
              ?.copyWith(fontWeight: FontWeight.w600)
              .tabular,
        ),
        IconButton(
          tooltip: '下个月',
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints.tightFor(width: 32, height: 32),
          iconSize: 20,
          icon: Icon(
            Icons.chevron_right,
            color: canGoNext
                ? null
                : scheme.onSurfaceVariant.withValues(alpha: 0.3),
          ),
          onPressed: canGoNext ? onNext : null,
        ),
      ],
    );
  }
}

class _ChangeContent extends StatelessWidget {
  const _ChangeContent({
    required this.analysis,
    required this.masked,
    required this.onTapItem,
  });

  final AssetChangeAnalysis analysis;
  final bool masked;
  final ValueChanged<AssetChangeItem> onTapItem;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final change = analysis.netChange;
    final changeColor = assetChangeColor(context, change);
    final changeStyle = textTheme.titleLarge
        ?.copyWith(fontWeight: FontWeight.w700, color: changeColor)
        .tabular;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '本期净变化',
          style: textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 2),
        Text(masked ? '****' : formatSignedYuan(change), style: changeStyle),
        const SizedBox(height: XpSpacing.xs),
        Text(
          '期初 ${masked ? '****' : formatMoney(analysis.opening)}'
          ' · 期末 ${masked ? '****' : formatMoney(analysis.closing)}',
          style: textTheme.labelSmall
              ?.copyWith(color: scheme.onSurfaceVariant)
              .tabular,
        ),
        const SizedBox(height: XpSpacing.m),
        AssetWaterfallChart(
          items: analysis.items,
          masked: masked,
          onTap: (i) {
            if (i >= 0 && i < analysis.items.length) {
              onTapItem(analysis.items[i]);
            }
          },
        ),
        if (analysis.items.length == 2 && change == 0)
          Padding(
            padding: const EdgeInsets.only(bottom: XpSpacing.s),
            child: Text(
              '所选月份没有资产变动',
              style: textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        const SizedBox(height: XpSpacing.xs),
        for (var i = 0; i < analysis.items.length; i++)
          _ChangeItemRow(
            item: analysis.items[i],
            masked: masked,
            onTap: () => onTapItem(analysis.items[i]),
          ),
      ],
    );
  }
}

class _ChangeItemRow extends StatelessWidget {
  const _ChangeItemRow({
    required this.item,
    required this.masked,
    required this.onTap,
  });

  final AssetChangeItem item;
  final bool masked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isLevel =
        item.kind == AssetChangeKind.opening ||
        item.kind == AssetChangeKind.closing;
    final color = isLevel
        ? AssetChartColors.level
        : item.amount >= 0
        ? XpSemanticColors.income
        : XpSemanticColors.expense;
    final amountText = masked
        ? '****'
        : isLevel
        ? formatMoney(item.amount)
        : formatSignedYuan(item.amount);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(XpRadius.c),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: XpSpacing.s,
            vertical: XpSpacing.s,
          ),
          child: Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: XpSpacing.m),
              Expanded(
                child: Text(
                  item.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodyMedium,
                ),
              ),
              const SizedBox(width: XpSpacing.s),
              Text(
                amountText,
                style: textTheme.bodyMedium
                    ?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: isLevel
                          ? scheme.onSurface
                          : assetChangeColor(context, item.amount),
                    )
                    .tabular,
              ),
              const SizedBox(width: XpSpacing.xs),
              Icon(
                Icons.chevron_right,
                size: 16,
                color: scheme.onSurfaceVariant.withValues(alpha: 0.45),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 变动条目明细弹窗：收入/支出/调整列出相关账单，其他项给出口径说明。
class _ChangeDetailSheet extends ConsumerWidget {
  const _ChangeDetailSheet({required this.item, required this.masked});

  final AssetChangeItem item;
  final bool masked;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final categories = ref.watch(categoriesProvider).value ?? const [];
    final refundTotals = ref.watch(refundTotalsProvider).value ?? const {};
    final accounts = ref.watch(accountsProvider).value ?? const <Account>[];
    final base = ref.watch(baseCurrencyProvider).value ?? 'CNY';
    final rates = ref.watch(currencyServiceProvider);
    final accountsById = {for (final a in accounts) a.id: a};
    final categoryName = {for (final c in categories) c.id: c.name};
    final isLevel =
        item.kind == AssetChangeKind.opening ||
        item.kind == AssetChangeKind.closing;
    final color = switch (item.kind) {
      AssetChangeKind.opening ||
      AssetChangeKind.closing => AssetChartColors.level,
      _ =>
        item.amount >= 0 ? XpSemanticColors.income : XpSemanticColors.expense,
    };
    final amountText = masked
        ? '****'
        : isLevel
        ? formatMoney(item.amount)
        : formatSignedYuan(item.amount);
    final explanation = switch (item.kind) {
      AssetChangeKind.opening =>
        '期初净资产 = 所选月份开始前各资产账户最后的余额快照之和'
            '（多币种按当前生效汇率折算到本位币）。',
      AssetChangeKind.closing =>
        '期末净资产 = 所选区间结束时各资产账户最后的余额快照之和；'
            '没有快照的账户按当前余额平直兜底。',
      AssetChangeKind.other =>
        item.note ?? '无法归入收入/支出/余额调整的差额，可能来自缺失的历史快照或手动调整。',
      _ => null,
    };

    return Padding(
      padding: EdgeInsets.fromLTRB(
        XpSpacing.l,
        XpSpacing.s,
        XpSpacing.l,
        MediaQuery.paddingOf(context).bottom + XpSpacing.l,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: XpSpacing.s),
              Expanded(
                child: Text(
                  item.label,
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                amountText,
                style: textTheme.titleMedium
                    ?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: isLevel
                          ? scheme.onSurface
                          : assetChangeColor(context, item.amount),
                    )
                    .tabular,
              ),
            ],
          ),
          if (explanation != null) ...[
            const SizedBox(height: XpSpacing.m),
            Text(
              explanation,
              style: textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
                height: 1.5,
              ),
            ),
          ],
          if (item.bills.isNotEmpty) ...[
            const SizedBox(height: XpSpacing.s),
            Text(
              '共 ${item.bills.length} 笔',
              style: textTheme.labelSmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: XpSpacing.s),
            Expanded(
              child: ListView.separated(
                padding: EdgeInsets.zero,
                itemCount: item.bills.length,
                separatorBuilder: (_, _) => Divider(
                  height: 1,
                  color: scheme.outlineVariant.withValues(alpha: 0.3),
                ),
                itemBuilder: (context, i) {
                  final b = item.bills[i];
                  final signed = _signedBill(
                    b,
                    refundTotals,
                    accountsById,
                    base,
                    rates,
                  );
                  final name = categoryName[b.categoryId] ?? '未分类';
                  final d = DateTime.fromMillisecondsSinceEpoch(b.time);
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: XpSpacing.s),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(name, style: textTheme.bodyMedium),
                              const SizedBox(height: 2),
                              Text(
                                '${d.year}/${d.month}/${d.day}'
                                '${(b.comment ?? '').isNotEmpty ? ' · ${b.comment}' : ''}',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.labelSmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: XpSpacing.s),
                        Text(
                          masked ? '****' : formatSignedYuan(signed),
                          style: textTheme.bodyMedium
                              ?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: signed >= 0
                                    ? XpSemanticColors.income
                                    : XpSemanticColors.expense,
                              )
                              .tabular,
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// 给单笔账单一个带符号的本位币金额（收入正、支出按退款净额负）。
  int _signedBill(
    Bill bill,
    Map<String, int> refundTotals,
    Map<String, Account> accountsById,
    String baseCurrency,
    Map<String, double> rates,
  ) {
    final raw = bill.type == BillType.income.name
        ? bill.amount
        : -netAmountOf(bill, refundTotals);
    final account = bill.accountId == null
        ? null
        : accountsById[bill.accountId];
    if (account == null) return raw;
    return convertAmount(raw, account.currency, baseCurrency, rates);
  }
}
