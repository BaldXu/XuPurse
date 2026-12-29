import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/services/asset_analytics.dart';
import '../../../state/providers.dart';
import '../../tokens/design_tokens.dart';
import '../../widgets/xp_card.dart';
import '../../widgets/xp_empty_state.dart';
import '../../widgets/xp_sliding_segmented.dart';
import 'asset_style.dart';

/// 资产结构卡片：环形图（类型 / 账户维度）+ 金额占比列表。
class AssetAllocationCard extends ConsumerStatefulWidget {
  const AssetAllocationCard({super.key, this.respectAmountPrivacy = false});

  /// 是否套用全局金额打码；资产趋势页默认 false。
  final bool respectAmountPrivacy;

  @override
  ConsumerState<AssetAllocationCard> createState() =>
      _AssetAllocationCardState();
}

class _AssetAllocationCardState extends ConsumerState<AssetAllocationCard> {
  AssetAllocationDimension _dimension = AssetAllocationDimension.type;
  int? _selected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final accounts = ref.watch(accountsProvider).value ?? const [];
    final base = ref.watch(baseCurrencyProvider).value ?? 'CNY';
    final rates = ref.watch(currencyServiceProvider);
    // 资产趋势页不应用全局金额打码。
    final masked =
        widget.respectAmountPrivacy && accounts.any((a) => a.hideAmount);

    final allocation = _dimension == AssetAllocationDimension.type
        ? buildAssetAllocationByType(
            accounts: accounts,
            baseCurrency: base,
            rates: rates,
          )
        : buildAssetAllocationByAccount(
            accounts: accounts,
            baseCurrency: base,
            rates: rates,
          );
    final items = allocation.items;
    final selected =
        _selected != null && _selected! >= 0 && _selected! < items.length
        ? _selected
        : null;

    return XpCard(
      padding: const EdgeInsets.all(XpSpacing.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                '资产结构',
                style: textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              SizedBox(
                width: 140,
                child: XpSlidingSegmented<AssetAllocationDimension>(
                  height: 32,
                  items: const [
                    XpSegmentedItem(
                      value: AssetAllocationDimension.type,
                      label: '按类型',
                    ),
                    XpSegmentedItem(
                      value: AssetAllocationDimension.account,
                      label: '按账户',
                    ),
                  ],
                  selected: _dimension,
                  onChanged: (d) => setState(() {
                    _dimension = d;
                    _selected = null;
                  }),
                ),
              ),
            ],
          ),
          const SizedBox(height: XpSpacing.m),
          if (allocation.isEmpty)
            const SizedBox(
              height: 220,
              child: XpEmptyState(
                icon: Icons.donut_large,
                title: '暂无资产结构数据',
                message: '有余额的资产账户会在这里按占比展示',
              ),
            )
          else ...[
            SizedBox(
              height: 200,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  PieChart(
                    PieChartData(
                      startDegreeOffset: -90,
                      centerSpaceRadius: 62,
                      sectionsSpace: 2,
                      pieTouchData: PieTouchData(
                        touchCallback: (event, response) {
                          if (!event.isInterestedForInteractions) return;
                          final i =
                              response?.touchedSection?.touchedSectionIndex ??
                              -1;
                          if (i < 0 || i >= items.length) return;
                          if (i != _selected) setState(() => _selected = i);
                        },
                      ),
                      sections: [
                        for (var i = 0; i < items.length; i++)
                          PieChartSectionData(
                            value: items[i].amount / 10000,
                            color: AssetChartColors.allocationAt(i),
                            radius: i == selected ? 36 : 29,
                            showTitle: false,
                          ),
                      ],
                    ),
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 280),
                    curve: XpMotion.easeOut,
                  ),
                  IgnorePointer(
                    child: SizedBox(
                      width: 112,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '总资产',
                            style: textTheme.labelSmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 2),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              masked
                                  ? '****'
                                  : '¥${formatYuanGrouped(allocation.total)}',
                              style: textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700)
                                  .tabular,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: XpSpacing.s),
            _SelectionHint(
              item: selected == null ? null : items[selected],
              color: selected == null
                  ? null
                  : AssetChartColors.allocationAt(selected),
              masked: masked,
              count: items.length,
            ),
            const SizedBox(height: XpSpacing.xs),
            for (var i = 0; i < items.length; i++)
              _AllocationRow(
                item: items[i],
                color: AssetChartColors.allocationAt(i),
                selected: i == selected,
                masked: masked,
                onTap: () => setState(() => _selected = i),
              ),
          ],
        ],
      ),
    );
  }
}

class _SelectionHint extends StatelessWidget {
  const _SelectionHint({
    required this.item,
    required this.color,
    required this.masked,
    required this.count,
  });

  final AssetAllocationItem? item;
  final Color? color;
  final bool masked;
  final int count;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final item = this.item;
    final content = item == null
        ? Text(
            '共 $count 项 · 点击扇区或图例查看',
            style: textTheme.labelSmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          )
        : Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: XpSpacing.s),
              Expanded(
                child: Text(
                  '${item.label}  '
                  '${masked ? '****' : '¥${formatYuanGrouped(item.amount)}'}'
                  ' · ${formatRatioPercent(item.ratio)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.labelMedium
                      ?.copyWith(fontWeight: FontWeight.w600)
                      .tabular,
                ),
              ),
            ],
          );
    return AnimatedSwitcher(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : XpMotion.component,
      switchInCurve: XpMotion.easeOut,
      switchOutCurve: XpMotion.easeOut,
      child: KeyedSubtree(
        key: ValueKey(item?.id ?? '__hint__'),
        child: content,
      ),
    );
  }
}

class _AllocationRow extends StatelessWidget {
  const _AllocationRow({
    required this.item,
    required this.color,
    required this.selected,
    required this.masked,
    required this.onTap,
  });

  final AssetAllocationItem item;
  final Color color;
  final bool selected;
  final bool masked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final amountStyle = textTheme.bodyMedium
        ?.copyWith(fontWeight: FontWeight.w600)
        .tabular;
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(XpRadius.c),
          onTap: onTap,
          child: AnimatedContainer(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : XpMotion.micro,
            curve: XpMotion.easeOut,
            padding: const EdgeInsets.symmetric(
              horizontal: XpSpacing.s,
              vertical: XpSpacing.s,
            ),
            decoration: BoxDecoration(
              color: selected
                  ? color.withValues(alpha: 0.10)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(XpRadius.c),
            ),
            child: Row(
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                  ),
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
                  masked ? '****' : '¥${formatYuanGrouped(item.amount)}',
                  style: amountStyle,
                ),
                const SizedBox(width: XpSpacing.s),
                SizedBox(
                  width: 52,
                  child: Text(
                    formatRatioPercent(item.ratio),
                    textAlign: TextAlign.right,
                    style: textTheme.labelSmall
                        ?.copyWith(color: scheme.onSurfaceVariant)
                        .tabular,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
