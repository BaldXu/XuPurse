import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/amount.dart';
import '../../data/database/app_database.dart';
import '../../domain/services/asset_analytics.dart';
import '../../domain/services/trend_service.dart';
import '../../state/providers.dart';
import '../../state/theme_provider.dart';
import '../layout/xp_page_scaffold_mixin.dart';
import '../tokens/design_tokens.dart';
import '../widgets/bill_tile.dart' show kExpenseColor, kIncomeColor;
import '../widgets/xp_card.dart';
import '../widgets/xp_empty_state.dart';
import '../widgets/xp_glass_menu.dart';
import '../widgets/xp_menu_options.dart';
import '../widgets/xp_sheet.dart';
import '../widgets/xp_skeleton.dart';
import 'accounts/asset_allocation_card.dart';
import 'accounts/asset_change_card.dart';
import 'accounts/asset_overview_card.dart';
import 'accounts/asset_style.dart';
import 'accounts/asset_trend_card.dart';
import 'accounts/asset_trend_chart.dart';
import 'statistics/stats_shared.dart' show statsDataVersionProvider;

/// 资产趋势页（资产 → 资产趋势）：个人财富管理中心。
///
/// 从上到下：资产总览 → 资产趋势（平滑面积图 + 范围/粒度/口径切换）→
/// 资产结构（环形图）与资产变动（瀑布图，宽屏左右并排）→ 单账户余额
/// 趋势 → 累计收支净额。
///
/// 页面持有统一的时间窗口与粒度，所有趋势类卡片共用同一口径；资产趋势
/// 与总览/结构/变动统一走 `asset_analytics.dart` / `buildAssetTrendSeries`
/// （与 `totalAssetsProvider` 口径一致，支持多币种折算）。
class TrendPage extends ConsumerStatefulWidget {
  const TrendPage({super.key});

  @override
  ConsumerState<TrendPage> createState() => _TrendPageState();
}

class _TrendPageState extends ConsumerState<TrendPage>
    with XpPageScaffold<TrendPage> {
  AssetTrendRange _range = AssetTrendRange.all;
  TrendGranularity? _granularityOverride;
  ({int start, int end})? _custom;
  String? _accountId;
  AssetTrendSeriesMode _mode = AssetTrendSeriesMode.net;

  @override
  double get xpMaxWidth => 960;

  @override
  Widget build(BuildContext context) {
    final appBar = AppBar(title: const Text('资产趋势'));
    // 磨砂穿透：滚动内容从磨砂栏后穿过，栏内模糊可见。
    final bleedTop = ref.watch(frostedGlassProvider).barsOn
        ? xpFrostedBleedTop(context, appBar)
        : 0.0;
    // 转场期间只渲染骨架（buildBody 门）：首帧构建多张图表会撞上转场动画。
    final snapsAsync = ref.watch(snapshotsProvider);
    final accounts = ref.watch(accountsProvider).value ?? const <Account>[];
    final minDataTime = ref.watch(minDataTimeProvider).value;

    final window = _resolveRange(minDataTime);
    final granularity =
        _granularityOverride ??
        autoAssetTrendGranularity(_range, assetTrendSpanDays(window));

    // 资产账户口径与 totalAssetsProvider 一致（fund 恒计入；
    // debt/record 仅 includeInAssets；外币在趋势内按当前汇率折算）
    final assetIds = {
      for (final a in accounts)
        if (isAssetAccount(a)) a.id,
    };
    final selectedAccount = accounts.where((a) => a.id == _accountId).toList();

    return buildXpScaffold(
      appBar: appBar,
      frostedBleed: true,
      buildBody: (_) => snapsAsync.when(
        loading: () => const XpSkeletonPage(),
        error: (e, _) => XpErrorState(
          message: '$e',
          actionLabel: '重试',
          onAction: () => ref.invalidate(snapshotsProvider),
        ),
        data: (_) {
          return _TrendPageScope(
            granularity: granularity,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 760;
                final structureCard = const AssetAllocationCard();
                final changeCard = const AssetChangeCard();
                return ListView(
                  // 顶部穿透留白：随内容滚出，可从磨砂栏后穿过。
                  padding: EdgeInsets.fromLTRB(
                    XpSpacing.l,
                    bleedTop,
                    XpSpacing.l,
                    32 + MediaQuery.paddingOf(context).bottom,
                  ),
                  children: [
                    const AssetOverviewCard(),
                    const SizedBox(height: XpSpacing.l),
                    AssetTrendCard(
                      range: _range,
                      granularity: granularity,
                      custom: _custom,
                      window: window,
                      mode: _mode,
                      onRangeChanged: (r) => _onRangeChanged(r, minDataTime),
                      onGranularityChanged: (g) =>
                          setState(() => _granularityOverride = g),
                      onModeChanged: (m) => setState(() => _mode = m),
                      onPickCustom: () => _pickCustomRange(minDataTime),
                    ),
                    const SizedBox(height: XpSpacing.l),
                    if (wide)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: structureCard),
                          const SizedBox(width: XpSpacing.l),
                          Expanded(child: changeCard),
                        ],
                      )
                    else ...[
                      structureCard,
                      const SizedBox(height: XpSpacing.l),
                      changeCard,
                    ],
                    const SizedBox(height: XpSpacing.xl),
                    // 单账户余额趋势（沿用原趋势页能力，范围/粒度与主图一致）
                    _AccountTrendCard(
                      accounts: accounts
                          .where((a) => a.enabled && assetIds.contains(a.id))
                          .toList(),
                      selectedId: _accountId,
                      onSelected: (id) => setState(() => _accountId = id),
                      range: window,
                      granularity: granularity,
                      accountName: selectedAccount.isEmpty
                          ? null
                          : selectedAccount.first.name,
                    ),
                    const SizedBox(height: XpSpacing.xl),
                    // 累计收支净额（listByRange 的 end 是排他上界，+1 天覆盖末日）
                    _CumulativeNetCard(
                      range: (start: window.start, end: window.end + 86400000),
                    ),
                  ],
                );
              },
            ),
          );
        },
      ),
    );
  }

  ({int start, int end}) _resolveRange(int? minDataTime) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final todayMs = today.millisecondsSinceEpoch;
    int daysAgo(int n) =>
        DateTime(now.year, now.month, now.day - n).millisecondsSinceEpoch;
    return switch (_range) {
      AssetTrendRange.week => (start: daysAgo(6), end: todayMs),
      AssetTrendRange.month => (start: daysAgo(29), end: todayMs),
      AssetTrendRange.quarter => (start: daysAgo(89), end: todayMs),
      AssetTrendRange.halfYear => (start: daysAgo(179), end: todayMs),
      AssetTrendRange.year => (start: daysAgo(364), end: todayMs),
      AssetTrendRange.thisYear => (
        start: DateTime(now.year).millisecondsSinceEpoch,
        end: todayMs,
      ),
      AssetTrendRange.lastYear => (
        start: DateTime(now.year - 1).millisecondsSinceEpoch,
        end: DateTime(now.year - 1, 12, 31).millisecondsSinceEpoch,
      ),
      AssetTrendRange.all => (
        start: dayStart(minDataTime ?? todayMs),
        end: todayMs,
      ),
      AssetTrendRange.custom => _custom ?? (start: daysAgo(29), end: todayMs),
    };
  }

  void _onRangeChanged(AssetTrendRange r, int? minDataTime) {
    if (r == AssetTrendRange.custom && _custom == null) {
      final previous = _range;
      setState(() => _range = r);
      _pickCustomRange(minDataTime, fallback: previous);
    } else {
      setState(() {
        _range = r;
        _granularityOverride = null;
      });
    }
  }

  /// 自定义范围：下界 = 最早有数据之日（账单/快照取更早者），上界 = 今天。
  /// 结束日存当天 0 点（含当天），与趋势序列的 end 语义一致。
  Future<void> _pickCustomRange(
    int? minDataTime, {
    AssetTrendRange? fallback,
  }) async {
    final now = DateTime.now();
    final DateTime first;
    if (minDataTime == null) {
      first = now.subtract(const Duration(days: 365));
    } else {
      final dt = DateTime.fromMillisecondsSinceEpoch(minDataTime);
      first = DateTime(dt.year, dt.month, dt.day);
    }
    final picked = await showXpDateRangePicker(
      context: context,
      firstDate: first,
      lastDate: now,
      initialDateRangeStart: _custom == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(_custom!.start),
      initialDateRangeEnd: _custom == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(_custom!.end),
      helpText: '选择趋势日期范围',
      saveText: '确定',
    );
    if (!mounted) return;
    if (picked == null) {
      if (fallback != null && _custom == null) {
        setState(() => _range = fallback);
      }
      return;
    }
    setState(() {
      _custom = (
        start: DateTime(
          picked.start.year,
          picked.start.month,
          picked.start.day,
        ).millisecondsSinceEpoch,
        end: DateTime(
          picked.end.year,
          picked.end.month,
          picked.end.day,
        ).millisecondsSinceEpoch,
      );
      _range = AssetTrendRange.custom;
      _granularityOverride = null;
    });
  }
}

/// 期间变化文本（带涨跌色）。
class _ChangeText extends StatelessWidget {
  const _ChangeText({required this.change});

  final int change;

  @override
  Widget build(BuildContext context) {
    final color = change >= 0 ? kIncomeColor : kExpenseColor;
    return Text(
      '${change >= 0 ? '+' : '-'}${formatYuan(change.abs())}',
      style: Theme.of(
        context,
      ).textTheme.bodyMedium?.copyWith(color: color).tabular,
    );
  }
}

/// 单账户趋势选择器的触发区：G2 连续曲率圆角 + 主题色描边（不用
/// Material InputDecorator 的直角描边样式）。
class _AccountTrendTrigger extends StatelessWidget {
  const _AccountTrendTrigger({required this.value});

  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: XpSpacing.m,
        vertical: XpSpacing.s,
      ),
      decoration: ShapeDecoration(
        color: scheme.surfaceContainerLowest,
        shape: XpShape.smooth(
          borderRadius: BorderRadius.circular(XpRadius.m),
          side: BorderSide(
            color: scheme.primary.withValues(alpha: 0.62),
            width: 1.5,
          ),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '单账户余额趋势',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: XpSpacing.s),
          Icon(Icons.arrow_drop_down, size: 22, color: scheme.primary),
        ],
      ),
    );
  }
}

/// 把旧版 TrendPoint 序列接入新版平滑面积图（单账户余额 / 累计净额沿用）。
Widget _smoothTrendChart(List<TrendPoint> points, Color color) {
  return AssetTrendChart(
    points: [
      for (final p in points)
        AssetTrendPoint(
          p.day,
          net: p.value,
          totalAssets: p.value,
          liabilities: 0,
        ),
    ],
    mode: AssetTrendSeriesMode.net,
    color: color,
    masked: false,
    height: 200,
  );
}

// ---------------------------------------------------------------------------
// 单账户余额趋势卡片
// ---------------------------------------------------------------------------

class _AccountTrendCard extends ConsumerWidget {
  const _AccountTrendCard({
    required this.accounts,
    required this.selectedId,
    required this.onSelected,
    required this.range,
    required this.granularity,
    required this.accountName,
  });

  final List<Account> accounts;
  final String? selectedId;
  final ValueChanged<String?> onSelected;
  final ({int start, int? end}) range;
  final TrendGranularity granularity;
  final String? accountName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final snapsAsync = ref.watch(snapshotsProvider);
    return XpCard(
      padding: const EdgeInsets.fromLTRB(
        XpSpacing.l,
        XpSpacing.m,
        XpSpacing.l,
        XpSpacing.l,
      ),
      child: snapsAsync.maybeWhen(
        loading: () => const SizedBox(
          height: 120,
          child: XpSkeletonList(
            itemCount: 2,
            padding: EdgeInsets.symmetric(vertical: XpSpacing.s),
          ),
        ),
        orElse: () {
          final snaps = snapsAsync.value ?? const <BalanceSnapshot>[];
          if (accounts.isEmpty) {
            return const XpEmptyState(
              icon: Icons.account_balance_wallet_outlined,
              title: '暂无资产账户',
            );
          }
          final selected = selectedId ?? accounts.first.id;
          final snapsOf = snaps.where((s) => s.accountId == selected).toList();
          final base = ref.watch(baseCurrencyProvider).value ?? 'CNY';
          final rates = ref.watch(currencyServiceProvider);
          final daily = buildTrendPoints(
            snaps: snapsOf,
            assetIds: {selected},
            accounts: accounts,
            start: range.start,
            end: range.end,
            baseCurrency: base,
            rates: rates,
          );
          final points = aggregateTrendPoints(daily, granularity);
          final current = accounts.firstWhere(
            (a) => a.id == selected,
            orElse: () => accounts.first,
          );

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: XpGlassMenu<String?>(
                      selected: selected,
                      trigger: _AccountTrendTrigger(value: current.name),
                      options: xpAccountMenuOptions(
                        accounts: accounts,
                        showBalance: false,
                      ),
                      onSelected: (v) {
                        if (v != null) onSelected(v);
                      },
                    ),
                  ),
                  if (points.length >= 2) ...[
                    const SizedBox(width: XpSpacing.m),
                    _ChangeText(change: points.last.value - points.first.value),
                  ],
                ],
              ),
              const SizedBox(height: XpSpacing.m),
              if (points.isEmpty)
                XpEmptyState(
                  icon: Icons.show_chart,
                  title: accountName == null ? '选择账户查看余额趋势' : '该账户在所选范围内暂无快照',
                )
              else
                SizedBox(
                  height: 200,
                  child: _smoothTrendChart(points, AssetChartColors.net),
                ),
            ],
          );
        },
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 累计收支净额卡片
// ---------------------------------------------------------------------------

class _CumulativeNetCard extends ConsumerStatefulWidget {
  const _CumulativeNetCard({required this.range});

  final ({int start, int? end}) range;

  @override
  ConsumerState<_CumulativeNetCard> createState() => _CumulativeNetCardState();
}

class _CumulativeNetCardState extends ConsumerState<_CumulativeNetCard> {
  Future<List<TrendPoint>>? _future;
  ({int start, int? end})? _lastRange;
  ProviderSubscription<int>? _dataSub;

  @override
  void initState() {
    super.initState();
    // 订阅账单 watch 流:数据变化时重算(与范围变化正交)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      var version = 0;
      _dataSub = ref.listenManual(
        statsDataVersionProvider.select((async) => async.valueOrNull ?? -1),
        (prev, next) {
          final v = next;
          if (v < 0 || v == version) return;
          version = v;
          if (!mounted) return;
          final range = widget.range;
          _lastRange = range;
          // 注意：setState 回调不能返回 Future（箭头闭包会返回赋值表达式
          // 的值 → debug 下抛 DartError: setState() callback returned a Future）。
          setState(() {
            _future = _loadFor(range);
          });
        },
      );
    });
  }

  Future<List<TrendPoint>> _loadFor(({int start, int? end}) range) async {
    final end = range.end ?? DateTime.now().millisecondsSinceEpoch;
    final bills = await ref
        .read(billRepoProvider)
        .listByRange(range.start, end);
    // 累计净额曲线：支出按净额（退款不算收入），并折算到本书本位币
    final refundTotals = await ref.read(refundServiceProvider).totals();
    final accounts = await ref.read(accountRepoProvider).getAll();
    final base = ref.read(baseCurrencyProvider).value ?? 'CNY';
    final rates = ref.read(currencyServiceProvider);
    return buildCumulativeNetPoints(
      bills,
      start: range.start,
      end: end,
      refundTotals: refundTotals,
      accounts: accounts,
      baseCurrency: base,
      rates: rates,
    );
  }

  @override
  void dispose() {
    _dataSub?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final range = widget.range;
    if (_lastRange != range || _future == null) {
      _lastRange = range;
      _future = _loadFor(range);
    }
    return XpCard(
      padding: const EdgeInsets.fromLTRB(
        XpSpacing.l,
        XpSpacing.m,
        XpSpacing.l,
        XpSpacing.l,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '累计收支净额',
            style: Theme.of(
              context,
            ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
          ),
          Text(
            '口径为记账流水（收入-支出累加，不含转账与「不计入收支」）；'
            '仅有余额快照而无流水的历史数据不参与计算',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: XpSpacing.m),
          FutureBuilder<List<TrendPoint>>(
            future: _future,
            builder: (context, snap) {
              if (snap.connectionState != ConnectionState.done) {
                return const SizedBox(
                  height: 200,
                  child: XpSkeletonList(
                    itemCount: 2,
                    padding: EdgeInsets.symmetric(vertical: XpSpacing.s),
                  ),
                );
              }
              if (snap.hasError) {
                return XpErrorState(
                  message: '${snap.error}',
                  actionLabel: '重试',
                  onAction: () => setState(() {
                    _future = _loadFor(widget.range);
                  }),
                );
              }
              final points = aggregateTrendPoints(
                snap.data ?? const <TrendPoint>[],
                _granularityOf(context),
              );
              if (points.isEmpty) {
                return const SizedBox(
                  height: 200,
                  child: XpEmptyState(
                    icon: Icons.stacked_line_chart,
                    title: '所选范围内暂无收支流水',
                  ),
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        '净额 ${points.last.value >= 0 ? '+' : '-'}'
                        '${formatYuan(points.last.value.abs())}',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              color: points.last.value >= 0
                                  ? kIncomeColor
                                  : kExpenseColor,
                              fontWeight: FontWeight.w600,
                            )
                            .tabular,
                      ),
                    ],
                  ),
                  const SizedBox(height: XpSpacing.s),
                  SizedBox(
                    height: 200,
                    child: _smoothTrendChart(points, AssetChartColors.net),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  TrendGranularity _granularityOf(BuildContext context) {
    // 粒度由宿主页面决定；通过 _TrendPageScope 向下传递（见页面 build）。
    return _TrendPageScope.of(context).granularity;
  }
}

/// 向下传递当前粒度的 InheritedWidget。
class _TrendPageScope extends InheritedWidget {
  const _TrendPageScope({required this.granularity, required super.child});

  final TrendGranularity granularity;

  static _TrendPageScope of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_TrendPageScope>()!;

  @override
  bool updateShouldNotify(_TrendPageScope oldWidget) =>
      oldWidget.granularity != granularity;
}
