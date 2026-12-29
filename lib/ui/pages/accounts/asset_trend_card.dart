import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/services/asset_analytics.dart';
import '../../../domain/services/trend_service.dart';
import '../../../state/amount_privacy_provider.dart';
import '../../../state/providers.dart';
import '../../tokens/design_tokens.dart';
import '../../widgets/xp_card.dart';
import '../../widgets/xp_empty_state.dart';
import '../../widgets/xp_filter_button.dart';
import '../../widgets/xp_hidden_amount.dart';
import '../../widgets/xp_sliding_segmented.dart';
import 'asset_style.dart';
import 'asset_trend_chart.dart';

export 'asset_trend_chart.dart' show AssetTrendSeriesMode;
export 'asset_trend_chart.dart' show AssetTrendSeriesModeLabel;

/// 资产趋势卡片：时间范围（近一周~全部 + 本年/去年 + 自定义）、粒度
/// （日/周/月）、净资产 / 总资产切换、上下两行核心数字 + 平滑面积图。
///
/// 范围与粒度由宿主页（趋势页）持有，保证同页的单账户趋势/累计净额
/// 使用完全一致的统计窗口与粒度。
class AssetTrendCard extends ConsumerWidget {
  const AssetTrendCard({
    super.key,
    required this.range,
    required this.granularity,
    required this.custom,
    required this.window,
    required this.mode,
    required this.onRangeChanged,
    required this.onGranularityChanged,
    required this.onModeChanged,
    required this.onPickCustom,
    this.respectAmountPrivacy = false,
  });

  /// 是否套用全局金额打码；资产趋势页默认 false。
  final bool respectAmountPrivacy;

  final AssetTrendRange range;
  final TrendGranularity granularity;
  final ({int start, int end})? custom;
  final ({int start, int end}) window;
  final AssetTrendSeriesMode mode;
  final ValueChanged<AssetTrendRange> onRangeChanged;
  final ValueChanged<TrendGranularity> onGranularityChanged;
  final ValueChanged<AssetTrendSeriesMode> onModeChanged;
  final VoidCallback onPickCustom;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final accounts = ref.watch(accountsProvider).value ?? const [];
    final snaps = ref.watch(snapshotsProvider).value ?? const [];
    final base = ref.watch(baseCurrencyProvider).value ?? 'CNY';
    final rates = ref.watch(currencyServiceProvider);
    // 资产趋势页不应用全局金额打码（用户主动进入的详情页不再遮金额）。
    final masked = respectAmountPrivacy && accounts.any((a) => a.hideAmount);

    final assetIds = {
      for (final a in accounts)
        if (isAssetAccount(a)) a.id,
    };
    final daily = buildAssetTrendSeries(
      snaps: snaps,
      assetIds: assetIds,
      accounts: accounts,
      start: window.start,
      end: window.end,
      baseCurrency: base,
      rates: rates,
    );
    final points = aggregateAssetTrendSeries(daily, granularity);

    final totals = computeAssetTotals(
      accounts: accounts,
      baseCurrency: base,
      rates: rates,
    );
    int valueOf(AssetTrendPoint p) =>
        mode == AssetTrendSeriesMode.net ? p.net : p.totalAssets;
    final seriesValues = [for (final p in points) valueOf(p)];
    final highest = seriesValues.isEmpty ? null : seriesValues.reduce(math.max);
    final lowest = seriesValues.isEmpty ? null : seriesValues.reduce(math.min);
    final avgChange = seriesValues.length >= 2
        ? ((seriesValues.last - seriesValues.first) / (seriesValues.length - 1))
              .round()
        : null;
    final avgChangeText = avgChange == null
        ? '—'
        : avgChange == 0
        ? formatMoney(0)
        : formatSignedYuan(avgChange);

    final current = points.isNotEmpty
        ? valueOf(points.last)
        : (mode == AssetTrendSeriesMode.net ? totals.net : totals.totalAssets);
    final first = points.isNotEmpty ? valueOf(points.first) : null;
    final change = points.length >= 2 && first != null
        ? valueOf(points.last) - first
        : null;
    final pct = change != null && first != null && first > 0
        ? change / first * 100
        : null;
    final lineColor = mode == AssetTrendSeriesMode.net
        ? AssetChartColors.net
        : AssetChartColors.total;
    final valueStyle = textTheme.headlineMedium
        ?.copyWith(fontWeight: FontWeight.w700)
        .tabular;

    // 区间开始日前没有快照、但有其他快照的账户：曲线前段会低估，明确提示。
    final rangeStartDay = dayStart(window.start);
    final accountsWithAnySnapshot = {
      for (final s in snaps)
        if (assetIds.contains(s.accountId)) s.accountId,
    };
    final accountsWithHistoryInRange = {
      for (final s in snaps)
        if (assetIds.contains(s.accountId) &&
            s.timestamp < rangeStartDay + 86400000)
          s.accountId,
    };
    final missingOpeningCount = accounts
        .where(
          (a) =>
              isAssetAccount(a) &&
              accountsWithAnySnapshot.contains(a.id) &&
              !accountsWithHistoryInRange.contains(a.id) &&
              a.currentBalance != 0,
        )
        .length;

    return XpCard(
      padding: const EdgeInsets.all(XpSpacing.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                '资产趋势',
                style: textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              SizedBox(
                width: 150,
                child: XpSlidingSegmented<AssetTrendSeriesMode>(
                  height: 32,
                  items: [
                    for (final m in AssetTrendSeriesMode.values)
                      XpSegmentedItem(value: m, label: m.label),
                  ],
                  selected: mode,
                  onChanged: onModeChanged,
                ),
              ),
            ],
          ),
          const SizedBox(height: XpSpacing.m),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  current < 0 ? '-¥' : '¥',
                  style: textTheme.titleMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(width: XpSpacing.xs),
              Flexible(
                child: XpHiddenAmount(
                  amountKey: kTotalAmountKey,
                  masked: masked,
                  style: valueStyle,
                  alignment: AlignmentDirectional.centerStart,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      formatYuanGrouped(current.abs()),
                      style: valueStyle,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: XpSpacing.xs),
          if (change != null)
            XpHiddenAmount(
              amountKey: kTotalAmountKey,
              masked: masked,
              style: textTheme.bodySmall
                  ?.copyWith(
                    color: assetChangeColor(context, change),
                    fontWeight: FontWeight.w600,
                  )
                  .tabular,
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                '较期初 ${formatSignedYuan(change)}'
                '${pct == null ? '' : '（${formatSignedPercent(pct)}）'}',
                style: textTheme.bodySmall
                    ?.copyWith(
                      color: assetChangeColor(context, change),
                      fontWeight: FontWeight.w600,
                    )
                    .tabular,
              ),
            )
          else
            Text(
              points.length == 1 ? '所选范围内仅有一个数据点' : '所选范围内暂无历史数据点',
              style: textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          const SizedBox(height: XpSpacing.m),
          SizedBox(
            height: 36,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: AssetTrendRange.values.length,
              separatorBuilder: (_, _) => const SizedBox(width: XpSpacing.s),
              itemBuilder: (context, i) {
                final r = AssetTrendRange.values[i];
                final selected = r == range;
                return XpFilterButton(
                  label: r.label,
                  selected: selected,
                  backgroundColor: selected
                      ? lineColor.withValues(alpha: 0.14)
                      : null,
                  foregroundColor: selected ? lineColor : null,
                  onPressed: () => onRangeChanged(r),
                );
              },
            ),
          ),
          const SizedBox(height: XpSpacing.s),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: XpSpacing.s,
            runSpacing: XpSpacing.s,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '粒度',
                    style: textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(width: XpSpacing.s),
                  SizedBox(
                    width: 124,
                    child: XpSlidingSegmented<TrendGranularity>(
                      height: 32,
                      items: [
                        for (final g in TrendGranularity.values)
                          XpSegmentedItem(value: g, label: g.label),
                      ],
                      selected: granularity,
                      onChanged: onGranularityChanged,
                    ),
                  ),
                ],
              ),
              if (range == AssetTrendRange.custom && custom != null)
                XpFilterButton(
                  icon: Icons.date_range,
                  label:
                      '${formatFullDate(custom!.start)} ~ '
                      '${formatFullDate(custom!.end)}',
                  onPressed: onPickCustom,
                ),
            ],
          ),
          const SizedBox(height: XpSpacing.m),
          if (points.length < 2)
            SizedBox(
              height: 190,
              child: XpEmptyState(
                icon: Icons.show_chart,
                title: points.isEmpty ? '暂无资产趋势数据' : '数据点不足，暂无法绘制趋势',
                message: '记账或调账产生余额快照后，这里会显示资产变化曲线',
              ),
            )
          else
            AnimatedSize(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : XpMotion.component,
              curve: XpMotion.easeOut,
              alignment: Alignment.topCenter,
              child: SizedBox(
                height: 210,
                child: AssetTrendChart(
                  points: points,
                  mode: mode,
                  color: lineColor,
                  masked: masked,
                ),
              ),
            ),
          if (points.isNotEmpty) ...[
            const SizedBox(height: XpSpacing.l),
            Row(
              children: [
                Expanded(
                  child: _TrendStatCard(
                    label: '最高值',
                    value: masked || highest == null
                        ? '****'
                        : formatMoney(highest),
                  ),
                ),
                const SizedBox(width: XpSpacing.s),
                Expanded(
                  child: _TrendStatCard(
                    label: '最低值',
                    value: masked || lowest == null
                        ? '****'
                        : formatMoney(lowest),
                  ),
                ),
                const SizedBox(width: XpSpacing.s),
                Expanded(
                  child: _TrendStatCard(
                    label: '平均${granularity.label}变化',
                    value: masked ? '****' : avgChangeText,
                    valueColor: masked || avgChange == null
                        ? null
                        : assetChangeColor(context, avgChange),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: XpSpacing.xs),
          Text(
            '仅使用真实余额快照推算，无快照账户按当前余额平直兜底'
            '${missingOpeningCount > 0 ? '；$missingOpeningCount 个账户缺少区间开始前的快照，曲线前段可能低估' : ''}',
            style: textTheme.labelSmall?.copyWith(
              color: scheme.onSurfaceVariant.withValues(alpha: 0.7),
            ),
          ),
        ],
      ),
    );
  }
}

/// 趋势统计小卡片：主题色描边 + 标签 + 金额。
class _TrendStatCard extends StatelessWidget {
  const _TrendStatCard({
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: XpSpacing.s,
        vertical: XpSpacing.s,
      ),
      decoration: ShapeDecoration(
        shape: XpShape.smooth(
          borderRadius: BorderRadius.circular(XpRadius.s),
          side: BorderSide(
            color: scheme.primary.withValues(alpha: 0.62),
            width: 1.4,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.labelSmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: XpSpacing.xs),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              maxLines: 1,
              style: textTheme.titleSmall
                  ?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: valueColor ?? scheme.onSurface,
                  )
                  .tabular,
            ),
          ),
        ],
      ),
    );
  }
}

/// 资产趋势时间范围（顺序即筛选条顺序）。
enum AssetTrendRange {
  week,
  month,
  quarter,
  halfYear,
  year,
  thisYear,
  lastYear,
  all,
  custom,
}

extension AssetTrendRangeLabel on AssetTrendRange {
  String get label => switch (this) {
    AssetTrendRange.week => '近一周',
    AssetTrendRange.month => '近一月',
    AssetTrendRange.quarter => '近三月',
    AssetTrendRange.halfYear => '近半年',
    AssetTrendRange.year => '近一年',
    AssetTrendRange.thisYear => '本年',
    AssetTrendRange.lastYear => '去年',
    AssetTrendRange.all => '全部',
    AssetTrendRange.custom => '自定义',
  };
}

/// 未手动指定粒度时按范围自动选择（避免近一周用月粒度出现空图）。
TrendGranularity autoAssetTrendGranularity(
  AssetTrendRange range,
  int spanDays,
) {
  return switch (range) {
    AssetTrendRange.week || AssetTrendRange.month => TrendGranularity.day,
    AssetTrendRange.quarter ||
    AssetTrendRange.halfYear => TrendGranularity.week,
    AssetTrendRange.year ||
    AssetTrendRange.thisYear ||
    AssetTrendRange.lastYear ||
    AssetTrendRange.all => TrendGranularity.month,
    AssetTrendRange.custom =>
      spanDays <= 45
          ? TrendGranularity.day
          : spanDays <= 270
          ? TrendGranularity.week
          : TrendGranularity.month,
  };
}

/// 计算趋势窗口内天数（含首尾），用于自动粒度判断。
int assetTrendSpanDays(({int start, int end}) window) =>
    math.max(1, ((window.end - window.start) / 86400000).ceil() + 1);
