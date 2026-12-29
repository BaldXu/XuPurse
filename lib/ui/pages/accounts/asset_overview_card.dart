import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/services/asset_analytics.dart';
import '../../../domain/services/trend_service.dart';
import '../../../state/amount_privacy_provider.dart';
import '../../../state/providers.dart';
import '../../tokens/design_tokens.dart';
import '../../widgets/xp_card.dart';
import '../../widgets/xp_hidden_amount.dart';
import 'asset_style.dart';

/// 资产总览：净资产（主数字）+ 总资产 / 总负债 + 较上月变化。
///
/// 净资产直接沿用 `totalAssetsProvider` 的口径；总资产 = 计入资产账户的
/// 正余额之和，总负债 = 计入资产账户的负余额绝对值之和，净资产 = 总资产
/// - 总负债。上月对比基于真实快照推算，没有任何上月快照时显示「暂无上月
/// 可比数据」，不伪造 0%。
class AssetOverviewCard extends ConsumerWidget {
  const AssetOverviewCard({super.key, this.respectAmountPrivacy = false});

  /// 是否套用全局金额打码。资产趋势页默认 false（主动进入的详情页不打码）。
  final bool respectAmountPrivacy;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final accounts = ref.watch(accountsProvider).value ?? const [];
    final snaps = ref.watch(snapshotsProvider).value ?? const [];
    final base = ref.watch(baseCurrencyProvider).value ?? 'CNY';
    final rates = ref.watch(currencyServiceProvider);

    final totals = computeAssetTotals(
      accounts: accounts,
      baseCurrency: base,
      rates: rates,
    );
    // 资产趋势页默认不套用「离开 App 后打码」的公共隐私策略（打码防的是
    // 旁人瞥见，主动点进来查看资产趋势时不应再模糊金额）。
    final masked = respectAmountPrivacy && accounts.any((a) => a.hideAmount);

    // ── 上月对比：上月末最后时刻的净资产（仅在有真实历史快照时展示）──
    final now = DateTime.now();
    final monthStart = DateTime(now.year, now.month).millisecondsSinceEpoch;
    final assetIds = {
      for (final a in accounts)
        if (isAssetAccount(a)) a.id,
    };
    final hasPrevHistory = snaps.any(
      (s) => assetIds.contains(s.accountId) && s.timestamp < monthStart,
    );
    int? prevNet;
    if (hasPrevHistory) {
      final series = buildAssetTrendSeries(
        snaps: snaps,
        assetIds: assetIds,
        accounts: accounts,
        start: monthStart - 1,
        end: monthStart - 1,
        baseCurrency: base,
        rates: rates,
      );
      if (series.isNotEmpty) prevNet = series.last.net;
    }

    final netStyle = textTheme.displayLarge
        ?.copyWith(fontWeight: FontWeight.w700)
        .tabular;
    final metricStyle = textTheme.titleMedium
        ?.copyWith(fontWeight: FontWeight.w600)
        .tabular;

    return XpCard(
      padding: const EdgeInsets.all(XpSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                '净资产',
                style: textTheme.labelMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const Spacer(),
              Text(
                '截至 ${now.month}月${now.day}日',
                style: textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant.withValues(alpha: 0.7),
                ),
              ),
            ],
          ),
          const SizedBox(height: XpSpacing.s),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  totals.net < 0 ? '-¥' : '¥',
                  style: textTheme.headlineSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(width: XpSpacing.xs),
              Flexible(
                child: XpHiddenAmount(
                  amountKey: kTotalAmountKey,
                  masked: masked,
                  style: netStyle,
                  alignment: AlignmentDirectional.centerStart,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      formatYuanGrouped(totals.net.abs()),
                      style: netStyle,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: XpSpacing.s),
          _MonthChangeRow(masked: masked, net: totals.net, prevNet: prevNet),
          const SizedBox(height: XpSpacing.l),
          Divider(
            height: 1,
            thickness: 1,
            color: scheme.outlineVariant.withValues(alpha: 0.25),
          ),
          const SizedBox(height: XpSpacing.l),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _OverviewMetric(
                  label: '总资产',
                  amount: totals.totalAssets,
                  masked: masked,
                  style: metricStyle,
                ),
              ),
              const SizedBox(width: XpSpacing.l),
              Expanded(
                child: _OverviewMetric(
                  label: '总负债',
                  amount: totals.liabilities,
                  masked: masked,
                  style: metricStyle,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 较上月变化：金额 + 比例 + 语义色；无历史时给明确说明。
class _MonthChangeRow extends StatelessWidget {
  const _MonthChangeRow({
    required this.masked,
    required this.net,
    required this.prevNet,
  });

  final bool masked;
  final int net;
  final int? prevNet;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final prev = prevNet;
    if (prev == null) {
      return Text(
        '暂无上月可比数据',
        style: textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
      );
    }
    final change = net - prev;
    final color = assetChangeColor(context, change);
    final pct = prev > 0 ? change / prev * 100 : null;
    final amountText =
        '${formatSignedYuan(change)}'
        '${pct == null ? '' : '（${formatSignedPercent(pct)}）'}';
    final baseStyle = textTheme.bodyMedium
        ?.copyWith(color: color, fontWeight: FontWeight.w600)
        .tabular;
    return Row(
      children: [
        Icon(
          change > 0
              ? Icons.trending_up
              : change < 0
              ? Icons.trending_down
              : Icons.trending_flat,
          size: 18,
          color: color,
        ),
        const SizedBox(width: XpSpacing.xs),
        Flexible(
          child: XpHiddenAmount(
            amountKey: kTotalAmountKey,
            masked: masked,
            style: baseStyle,
            alignment: AlignmentDirectional.centerStart,
            child: Text(amountText, style: baseStyle),
          ),
        ),
        const SizedBox(width: XpSpacing.xs),
        Text(
          '较上月',
          style: textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
        ),
      ],
    );
  }
}

class _OverviewMetric extends StatelessWidget {
  const _OverviewMetric({
    required this.label,
    required this.amount,
    required this.masked,
    required this.style,
  });

  final String label;
  final int amount;
  final bool masked;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: XpSpacing.xs),
        XpHiddenAmount(
          amountKey: kTotalAmountKey,
          masked: masked,
          style: style,
          alignment: AlignmentDirectional.centerStart,
          child: Text(formatMoney(amount), style: style),
        ),
      ],
    );
  }
}
