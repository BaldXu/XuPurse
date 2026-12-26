import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/database/app_database.dart';
import '../../../domain/budget/budget_models.dart';
import '../../../domain/budget/budget_period.dart';
import '../../../state/budget_providers.dart';
import '../../../state/providers.dart';
import '../../layout/xp_page_scaffold_mixin.dart';
import '../../tokens/design_tokens.dart';
import '../../widgets/xp_card.dart';
import '../../widgets/xp_empty_state.dart';
import '../../widgets/xp_list.dart';
import '../../widgets/xp_skeleton.dart';
import '../../widgets/xp_sliding_segmented.dart';
import '../bookkeeping_page.dart';
import 'budget_bills_page.dart';
import 'budget_category_page.dart';
import 'budget_edit_page.dart';
import 'budget_settings_page.dart';
import 'budget_shared.dart';

/// 预算详情页：周期切换 + 总览 + 分类预算 + 趋势 + 关联账单。
class BudgetDetailPage extends ConsumerStatefulWidget {
  const BudgetDetailPage({
    super.key,
    this.initialScope = BudgetScope.month,
    this.initialAnchor,
  });

  final BudgetScope initialScope;

  /// 可选锚点日期（统计页查看某个历史月份时用）；默认今天。
  final DateTime? initialAnchor;

  @override
  ConsumerState<BudgetDetailPage> createState() => _BudgetDetailPageState();
}

class _BudgetDetailPageState extends ConsumerState<BudgetDetailPage>
    with XpPageScaffold<BudgetDetailPage> {
  static const _scopes = BudgetScope.values;

  late BudgetScope _scope;
  late DateTime _anchor;
  late final PageController _pageController;

  /// 点击顶部 Tab 触发的程序化翻页：期间忽略 onPageChanged 的中间页回调，
  /// 避免跨多页时滑块跟着中间页闪一下。
  bool _programmaticScroll = false;

  /// 连续快速点击 Tab 时只有最后一次动画能收尾（防止旧动画提前清标记）。
  int _scrollToken = 0;

  @override
  void initState() {
    super.initState();
    _scope = widget.initialScope;
    final a = widget.initialAnchor ?? DateTime.now();
    _anchor = DateTime(a.year, a.month, a.day);
    _pageController = PageController(initialPage: _scopes.indexOf(_scope));
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _onScopeTapped(BudgetScope scope) async {
    if (scope == _scope) return;
    final index = _scopes.indexOf(scope);
    final token = ++_scrollToken;
    setState(() => _scope = scope);
    _programmaticScroll = true;
    await _pageController.animateToPage(
      index,
      duration: XpMotion.component,
      curve: XpMotion.easeOut,
    );
    if (!mounted || token != _scrollToken) return;
    _programmaticScroll = false;
    final settled = _pageController.page?.round() ?? index;
    final settledScope =
        _scopes[math.min(math.max(settled, 0), _scopes.length - 1)];
    if (settledScope != _scope) {
      setState(() => _scope = settledScope);
    }
  }

  void _onPageChanged(int index) {
    if (_programmaticScroll) return;
    final scope = _scopes[index];
    if (scope != _scope) setState(() => _scope = scope);
  }

  @override
  Widget build(BuildContext context) {
    return buildXpScaffold(
      appBar: AppBar(
        title: const Text('预算详情'),
        actions: [
          IconButton(
            tooltip: '预算设置',
            icon: const Icon(Icons.tune),
            onPressed: () => Navigator.of(
              context,
            ).push(XpRoute<void>(builder: (_) => const BudgetSettingsPage())),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              XpSpacing.l,
              XpSpacing.m,
              XpSpacing.l,
              XpSpacing.s,
            ),
            child: XpSlidingSegmented<BudgetScope>(
              items: const [
                XpSegmentedItem(value: BudgetScope.week, label: '本周'),
                XpSegmentedItem(value: BudgetScope.month, label: '本月'),
                XpSegmentedItem(value: BudgetScope.year, label: '本年'),
              ],
              selected: _scope,
              onChanged: _onScopeTapped,
            ),
          ),
          Expanded(
            child: PageView.builder(
              controller: _pageController,
              onPageChanged: _onPageChanged,
              itemCount: _scopes.length,
              itemBuilder: (context, index) =>
                  _BudgetPeriodPage(scope: _scopes[index], anchor: _anchor),
            ),
          ),
        ],
      ),
    );
  }
}

/// 单个周期（周/月/年）的预算内容页：按需构建 + 保活，切换时首屏可显示骨架。
class _BudgetPeriodPage extends ConsumerStatefulWidget {
  const _BudgetPeriodPage({required this.scope, required this.anchor});

  final BudgetScope scope;
  final DateTime anchor;

  @override
  ConsumerState<_BudgetPeriodPage> createState() => _BudgetPeriodPageState();
}

class _BudgetPeriodPageState extends ConsumerState<_BudgetPeriodPage>
    with AutomaticKeepAliveClientMixin<_BudgetPeriodPage> {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final scope = widget.scope;
    final anchor = widget.anchor;
    final detailAsync = ref.watch(budgetDetailProvider((scope, anchor)));
    final categories =
        ref.watch(categoriesProvider).valueOrNull ?? const <Category>[];
    final categoryById = {for (final c in categories) c.id: c};

    return detailAsync.when(
      loading: () => const XpSkeletonList(itemCount: 5),
      error: (e, _) => XpErrorState(
        title: '预算加载失败',
        message: '$e',
        actionLabel: '重试',
        onAction: () => ref.invalidate(budgetDetailProvider((scope, anchor))),
      ),
      data: (data) {
        if (data == null) {
          return Center(
            child: XpEmptyState(
              icon: Icons.savings_outlined,
              title: '还没有设置月度预算',
              message: '先设一个月度预算，再来看周、月、年的执行情况。',
              actionLabel: '创建月度预算',
              onAction: () => openBudgetEditPage(context, data: null),
            ),
          );
        }
        final view = data.view;
        return ListView(
          padding: EdgeInsets.fromLTRB(
            XpSpacing.l,
            XpSpacing.xs,
            XpSpacing.l,
            32 + MediaQuery.paddingOf(context).bottom,
          ),
          children: [
            _OverviewCard(view: view),
            if (view.hasBudget) ...[
              if (scope == BudgetScope.week || scope == BudgetScope.year) ...[
                const SizedBox(height: XpSpacing.s),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: XpSpacing.xs),
                  child: Text(
                    scope == BudgetScope.week
                        ? '本周预算根据月度预算按自然周自动推算，并非单独设置的预算。'
                        : '年度预算只统计已设置预算的月份，并自动包含已设置的特殊月份；预算前的月份不计入。',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: XpSpacing.l),
              _CategorySection(
                view: view,
                categoryById: categoryById,
                onTapCategory: (id) => Navigator.of(context).push(
                  XpRoute<void>(
                    builder: (_) => BudgetCategoryPage(
                      scope: scope,
                      categoryId: id,
                      anchor: anchor,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: XpSpacing.l),
              _TrendCard(trend: data.trend, scope: scope),
            ],
            const SizedBox(height: XpSpacing.l),
            _BillsSection(
              bills: data.bills,
              categoryById: categoryById,
              onTapBill: (bill) => BookkeepingPage.push(context, bill: bill),
              onViewAll: () => Navigator.of(context).push(
                XpRoute<void>(
                  builder: (_) => BudgetBillsPage(scope: scope, anchor: anchor),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _OverviewCard extends StatelessWidget {
  const _OverviewCard({required this.view});

  final BudgetPeriodView view;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final hasBudget = view.budget > 0;
    final healthColor = budgetHealthColor(context, view.health);
    final remaining = view.remaining;

    return XpCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        view.period.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (view.includesSpecial) ...[
                      const SizedBox(width: XpSpacing.s),
                      const BudgetSpecialPill(),
                    ],
                  ],
                ),
              ),
              if (hasBudget)
                BudgetStatusPill(health: view.health)
              else
                Text(
                  '未设置预算',
                  style: textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 2),
          if (hasBudget) ...[
            Text(
              '${view.scope.label}预算 ${budgetMoneyText(view.budget)}',
              style: textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: XpSpacing.l),
            Row(
              children: [
                Expanded(
                  child: _OverviewMetric(
                    label: '已支出',
                    amount: view.spent,
                    bold: true,
                  ),
                ),
                const SizedBox(width: XpSpacing.m),
                Expanded(
                  child: _OverviewMetric(
                    label: remaining < 0 ? '已超支' : '剩余预算',
                    amount: remaining.abs(),
                    bold: true,
                    color: remaining < 0 ? healthColor : scheme.onSurface,
                    alignEnd: true,
                  ),
                ),
              ],
            ),
            const SizedBox(height: XpSpacing.m),
            BudgetProgressBar(
              usage: view.usage,
              health: view.health,
              height: 8,
            ),
            const SizedBox(height: XpSpacing.s),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '预算使用率 ${budgetPercentText(view.usage)}',
                    style: textTheme.bodySmall
                        ?.copyWith(color: scheme.onSurfaceVariant)
                        .tabular,
                  ),
                ),
                if (view.isCurrent)
                  Text(
                    '${view.scope.label}剩余 ${view.daysLeft} 天',
                    style: textTheme.bodySmall
                        ?.copyWith(color: scheme.onSurfaceVariant)
                        .tabular,
                  )
                else
                  Text(
                    view.isFuture ? '尚未开始' : '周期已结束',
                    style: textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
            if (view.dailyAvailable != null || view.projectedSpend != null) ...[
              const SizedBox(height: XpSpacing.m),
              XpRowDivider(inset: 0),
              const SizedBox(height: XpSpacing.m),
              Row(
                children: [
                  if (view.dailyAvailable != null)
                    Expanded(
                      child: _OverviewMetric(
                        label: '日均可用',
                        amount: view.dailyAvailable!,
                        small: true,
                      ),
                    ),
                  if (view.projectedSpend != null) ...[
                    if (view.dailyAvailable != null)
                      const SizedBox(width: XpSpacing.m),
                    Expanded(
                      child: _OverviewMetric(
                        label: '预计期末支出（估算）',
                        amount: view.projectedSpend!,
                        small: true,
                        alignEnd: view.dailyAvailable == null,
                      ),
                    ),
                  ],
                ],
              ),
            ],
            if (view.paceWarning) ...[
              const SizedBox(height: XpSpacing.m),
              Container(
                padding: const EdgeInsets.all(XpSpacing.m),
                decoration: BoxDecoration(
                  color: XpSemanticColors.warning.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(XpRadius.s),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.trending_up,
                      size: 18,
                      color: XpSemanticColors.warning,
                    ),
                    const SizedBox(width: XpSpacing.s),
                    Expanded(
                      child: Text(
                        '当前消费速度明显快于${view.scope.label}时间进度'
                        '（时间进度 ${budgetPercentText(view.timeProgress)}），'
                        '请留意后续支出。',
                        style: textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (view.totalDays > 0 && view.isCurrent) ...[
              const SizedBox(height: XpSpacing.s),
              Text(
                '时间进度 ${budgetPercentText(view.timeProgress)} · '
                '周期共 ${view.totalDays} 天',
                style: textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant.withValues(alpha: 0.8),
                ),
              ),
            ],
          ] else ...[
            const SizedBox(height: XpSpacing.s),
            Text(
              '该周期未设置预算，历史月份的预算不会被后续修改回溯调整。',
              style: textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: XpSpacing.l),
            _OverviewMetric(label: '周期支出', amount: view.spent, bold: true),
            if (view.totalDays > 0 && view.isCurrent) ...[
              const SizedBox(height: XpSpacing.s),
              Text(
                '时间进度 ${budgetPercentText(view.timeProgress)} · '
                '周期共 ${view.totalDays} 天',
                style: textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant.withValues(alpha: 0.8),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _OverviewMetric extends StatelessWidget {
  const _OverviewMetric({
    required this.label,
    required this.amount,
    this.bold = false,
    this.small = false,
    this.color,
    this.alignEnd = false,
  });

  final String label;
  final int amount;
  final bool bold;
  final bool small;
  final Color? color;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: alignEnd
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        Text(
          label,
          textAlign: alignEnd ? TextAlign.end : TextAlign.start,
          style: textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: alignEnd ? Alignment.centerRight : Alignment.centerLeft,
          child: Text(
            budgetMoneyText(amount),
            style: (small ? textTheme.bodyLarge : textTheme.titleMedium)
                ?.copyWith(
                  fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
                  color: color ?? scheme.onSurface,
                )
                .tabular,
          ),
        ),
      ],
    );
  }
}

class _CategorySection extends StatefulWidget {
  const _CategorySection({
    required this.view,
    required this.categoryById,
    required this.onTapCategory,
  });

  final BudgetPeriodView view;
  final Map<String, Category> categoryById;
  final ValueChanged<String?> onTapCategory;

  @override
  State<_CategorySection> createState() => _CategorySectionState();
}

class _CategorySectionState extends State<_CategorySection> {
  static const int _previewCount = 5;

  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final view = widget.view;
    final categories = view.categories;
    final hasMore = categories.length > _previewCount;
    final visibleCategories = hasMore && !_expanded
        ? categories.take(_previewCount).toList()
        : categories;

    final rows = <Widget>[
      for (var i = 0; i < visibleCategories.length; i++) ...[
        if (i > 0) const XpRowDivider(),
        BudgetCategoryRow(
          progress: visibleCategories[i],
          category: widget.categoryById[visibleCategories[i].categoryId],
          onTap: () => widget.onTapCategory(visibleCategories[i].categoryId),
        ),
      ],
    ];
    if (view.unallocatedBudget > 0 || view.unallocatedSpent > 0) {
      if (rows.isNotEmpty) rows.add(const XpRowDivider());
      rows.add(
        BudgetUnallocatedRow(
          budget: view.unallocatedBudget,
          spent: view.unallocatedSpent,
          onTap: () => widget.onTapCategory(null),
        ),
      );
    }
    if (hasMore) {
      if (rows.isNotEmpty) rows.add(const XpRowDivider());
      rows.add(
        _CategoryFoldToggle(
          expanded: _expanded,
          onTap: () => setState(() => _expanded = !_expanded),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '分类预算',
                style: textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Text(
              '${categories.length} 个分类',
              style: textTheme.labelSmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        const SizedBox(height: XpSpacing.s),
        if (categories.isEmpty &&
            view.unallocatedBudget == 0 &&
            view.unallocatedSpent == 0)
          Text(
            '还没有分类预算。可以到「预算设置」里给分类分配额度。',
            style: textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          )
        else
          XpCard(
            padding: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: Column(children: rows),
          ),
      ],
    );
  }
}

/// 分类预算折叠行：只有一行文字，高度刻意低于分类项。
class _CategoryFoldToggle extends StatelessWidget {
  const _CategoryFoldToggle({required this.expanded, required this.onTap});

  final bool expanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      child: SizedBox(
        height: 40,
        child: Center(
          child: Text(
            expanded ? '点击收起' : '点击展开',
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

class _TrendCard extends StatelessWidget {
  const _TrendCard({required this.trend, required this.scope});

  final List<BudgetTrendPoint> trend;
  final BudgetScope scope;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    // 年度只统计有预算月份时可能只剩 1 个点，无法画折线，直接不展示趋势卡。
    if (trend.length < 2) return const SizedBox.shrink();
    var maxValue = 0;
    for (final p in trend) {
      maxValue = math.max(maxValue, p.actualCumulative);
      maxValue = math.max(maxValue, p.plannedCumulative);
    }
    final maxY = math.max(1.0, maxValue * 1.15);
    final interval = math.max(1.0, maxY / 4);
    final n = trend.length;
    final bottomInterval = n <= 8 ? 1.0 : (n / 6).ceilToDouble();

    return XpCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '消费趋势',
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                '累计对比',
                style: textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            '实际支出 vs 预算线性消耗进度',
            style: textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: XpSpacing.m),
          SizedBox(
            height: 180,
            child: LineChart(
              LineChartData(
                minX: 0,
                maxX: (n - 1).toDouble(),
                minY: 0,
                maxY: maxY,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: interval,
                  getDrawingHorizontalLine: (_) => FlLine(
                    color: scheme.outlineVariant.withValues(alpha: 0.35),
                    strokeWidth: 1,
                  ),
                ),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 42,
                      interval: interval,
                      getTitlesWidget: (value, meta) {
                        if (value <= 0) return const SizedBox.shrink();
                        return Text(
                          _axisLabel(value),
                          style: textTheme.labelSmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                            fontSize: 10,
                          ),
                        );
                      },
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 22,
                      interval: bottomInterval,
                      getTitlesWidget: (value, meta) {
                        final i = value.toInt();
                        if (i < 0 || i >= n) return const SizedBox.shrink();
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            trend[i].label,
                            style: textTheme.labelSmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                              fontSize: 10,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                lineTouchData: LineTouchData(
                  touchTooltipData: LineTouchTooltipData(
                    getTooltipColor: (_) => scheme.surface,
                    tooltipBorder: BorderSide(color: scheme.outlineVariant),
                    tooltipPadding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    getTooltipItems: (spots) => [
                      for (final s in spots)
                        LineTooltipItem(
                          '${trend[math.min(math.max(s.x.toInt(), 0), n - 1)].label}\n'
                          '${s.barIndex == 0 ? '预算进度' : '实际支出'} '
                          '${budgetMoneyText(s.y.round())}',
                          textTheme.labelSmall?.copyWith(
                                color: scheme.onSurface,
                                fontWeight: FontWeight.w600,
                              ) ??
                              const TextStyle(fontSize: 11),
                        ),
                    ],
                  ),
                ),
                lineBarsData: [
                  LineChartBarData(
                    spots: [
                      for (var i = 0; i < n; i++)
                        FlSpot(
                          i.toDouble(),
                          trend[i].plannedCumulative.toDouble(),
                        ),
                    ],
                    color: scheme.onSurfaceVariant.withValues(alpha: 0.45),
                    barWidth: 1.5,
                    isCurved: false,
                    dashArray: const [5, 4],
                    dotData: const FlDotData(show: false),
                  ),
                  LineChartBarData(
                    spots: [
                      for (var i = 0; i < n; i++)
                        FlSpot(
                          i.toDouble(),
                          trend[i].actualCumulative.toDouble(),
                        ),
                    ],
                    color: scheme.primary,
                    barWidth: 2.2,
                    isCurved: false,
                    dotData: const FlDotData(show: false),
                    belowBarData: BarAreaData(
                      show: true,
                      color: scheme.primary.withValues(alpha: 0.08),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: XpSpacing.s),
          Row(
            children: [
              _LegendDot(color: scheme.primary, label: '实际支出'),
              const SizedBox(width: XpSpacing.l),
              _LegendDot(
                color: scheme.onSurfaceVariant.withValues(alpha: 0.55),
                label: '预算消耗进度',
                dashed: true,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

String _axisLabel(double value) {
  final yuan = value / 10000;
  if (yuan >= 10000) {
    final wan = yuan / 10000;
    return '${wan >= 10 ? wan.toStringAsFixed(0) : wan.toStringAsFixed(1)}万';
  }
  return yuan.toStringAsFixed(0);
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({
    required this.color,
    required this.label,
    this.dashed = false,
  });

  final Color color;
  final String label;
  final bool dashed;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 14,
          height: dashed ? 1.5 : 3,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: XpSpacing.xs),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _BillsSection extends StatelessWidget {
  const _BillsSection({
    required this.bills,
    required this.categoryById,
    required this.onTapBill,
    required this.onViewAll,
  });

  final List<BudgetBillItem> bills;
  final Map<String, Category> categoryById;
  final ValueChanged<Bill> onTapBill;
  final VoidCallback onViewAll;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final shown = bills.take(10).toList();
    final showMore = bills.length > shown.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '周期账单',
                style: textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Text(
              '共 ${bills.length} 笔',
              style: textTheme.labelSmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        const SizedBox(height: XpSpacing.s),
        if (bills.isEmpty)
          XpCard(
            child: Text(
              '这个周期还没有支出。',
              style: textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          )
        else
          XpCard(
            padding: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (var i = 0; i < shown.length; i++) ...[
                  if (i > 0) const XpRowDivider(),
                  BudgetBillRow(
                    item: shown[i],
                    category: categoryById[shown[i].bill.categoryId],
                    onTap: () => onTapBill(shown[i].bill),
                  ),
                ],
                if (showMore) ...[
                  const XpRowDivider(),
                  _ViewMoreRow(
                    label: '查看更多（共 ${bills.length} 条）',
                    onTap: onViewAll,
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

/// 列表卡末尾的「查看更多」行：居中主色文字 + 右箭头（同账户详情写法）。
class _ViewMoreRow extends StatelessWidget {
  const _ViewMoreRow({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    return InkWell(
      onTap: onTap,
      child: SizedBox(
        height: 48,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              label,
              style: theme.textTheme.labelLarge?.copyWith(
                color: primary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(width: 2),
            Icon(Icons.chevron_right, size: 18, color: primary),
          ],
        ),
      ),
    );
  }
}
