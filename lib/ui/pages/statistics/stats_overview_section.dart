import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/enums.dart';
import '../../../core/utils/amount.dart';
import '../../../state/providers.dart';
import '../../tokens/design_tokens.dart';
import '../../widgets/xp_card.dart';
import '../../widgets/xp_empty_state.dart';
import '../../widgets/xp_skeleton.dart';
import 'stats_shared.dart';

/// 总览分区：收支汇总 KPI + 环比 + 日均。
///
/// 口径与「报告」分区统一：环比走 [buildPeriodWindow] 的同期窗口
/// （未结束周期只比已经发生的自然日），日均分母是**已发生天数**而不是
/// 整段天数——否则周一进来「本周日均」会被 7 天摊薄成很小的数。
class StatsOverviewSection extends ConsumerStatefulWidget {
  const StatsOverviewSection({
    super.key,
    required this.start,
    required this.end,
    required this.preset,
    this.onReady,
  });

  final int start;
  final int end;
  final StatsRangePreset preset;

  /// 数据加载完成（成功或失败）后的回调；统计页用它切换分区可见性。
  final VoidCallback? onReady;

  @override
  ConsumerState<StatsOverviewSection> createState() => _OverviewSectionState();
}

class _OverviewData {
  const _OverviewData({
    required this.expense,
    required this.income,
    required this.prevExpense,
    required this.prevIncome,
    required this.days,
  });

  final int expense;
  final int income;
  final int prevExpense;
  final int prevIncome;

  /// 已发生的自然日数（日均分母）。
  final int days;
}

class _OverviewSectionState extends ConsumerState<StatsOverviewSection>
    with
        StatsSectionRefresh,
        AutomaticKeepAliveClientMixin<StatsOverviewSection> {
  /// 保活：TabBarView 的 PageView 未开 allowImplicitScrolling（cacheExtent=0），
  /// 不保活时切走即 dispose、切回重新查库重建图表。保活后切回直接复用数据，
  /// 后台数据变化由 StatsSectionRefresh 的可见性闸门统一延后。
  @override
  bool get wantKeepAlive => true;
  late Future<_OverviewData> _future;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  @override
  void didUpdateWidget(covariant StatsOverviewSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.start != widget.start || oldWidget.end != widget.end) {
      _reload();
    }
  }

  @override
  void onDataVersionChanged() {
    _reload();
  }

  /// 触发查询并在完成（成功或失败）后通知 onReady。
  void _reload() {
    _future = _load();
    _future.then(
      (_) => widget.onReady?.call(),
      onError: (_) => widget.onReady?.call(),
    );
  }

  Future<_OverviewData> _load() async {
    final repo = ref.read(billRepoProvider);
    final window = buildPeriodWindow(widget.start, widget.end, DateTime.now());
    final expense = await repo.sumByType(
      window.start,
      window.end,
      BillType.expense,
    );
    final income = await repo.sumByType(
      window.start,
      window.end,
      BillType.income,
    );
    // 环比：与上一周期的**同期**对比（日历对齐 + 只算已发生天数）。
    final prevExpense = await repo.sumByType(
      window.prevStart,
      window.prevEnd,
      BillType.expense,
    );
    final prevIncome = await repo.sumByType(
      window.prevStart,
      window.prevEnd,
      BillType.income,
    );
    return _OverviewData(
      expense: expense,
      income: income,
      prevExpense: prevExpense,
      prevIncome: prevIncome,
      days: window.days,
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return FutureBuilder<_OverviewData>(
      future: _future,
      builder: (context, snap) => xpFadeGate(snap, () {
        if (snap.connectionState != ConnectionState.done) {
          return const XpSkeletonList();
        }
        if (snap.hasError) {
          return XpErrorState(
            message: '${snap.error}',
            actionLabel: '重试',
            onAction: () => setState(() => _future = _load()),
          );
        }
        final d = snap.data!;
        final balance = d.income - d.expense;
        return ListView(
          // 底部留出穿透导航栏的高度(extendBody 注入的 MediaQuery bottom)。
          padding: EdgeInsets.fromLTRB(
            XpSpacing.l,
            XpSpacing.l,
            XpSpacing.l,
            16 + MediaQuery.paddingOf(context).bottom,
          ),
          children: [
            _SummaryCard(
              expense: d.expense,
              income: d.income,
              balance: balance,
            ),
            const SizedBox(height: XpSpacing.l),
            _CompareCard(
              expense: d.expense,
              income: d.income,
              prevExpense: d.prevExpense,
              prevIncome: d.prevIncome,
              prevWord: widget.preset.prevPeriodWord,
              days: d.days,
            ),
            const SizedBox(height: XpSpacing.l),
            _DailyCard(expense: d.expense, income: d.income, days: d.days),
          ],
        );
      }),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.expense,
    required this.income,
    required this.balance,
  });

  final int expense;
  final int income;
  final int balance;

  @override
  Widget build(BuildContext context) {
    return XpCard(
      child: Row(
        children: [
          _cell(context, '支出', formatYuan(expense), XpSemanticColors.expense),
          _cell(context, '收入', formatYuan(income), XpSemanticColors.income),
          _cell(
            context,
            '结余',
            formatYuan(balance),
            balance >= 0 ? XpSemanticColors.income : XpSemanticColors.expense,
          ),
        ],
      ),
    );
  }

  Widget _cell(BuildContext context, String label, String value, Color color) {
    return Expanded(
      child: Column(
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: XpSpacing.xs),
          Text(
            value,
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(color: color, fontWeight: FontWeight.w700)
                .tabular,
          ),
        ],
      ),
    );
  }
}

/// 环比卡：本期 vs 上一周期同期，展示涨跌幅。
class _CompareCard extends StatelessWidget {
  const _CompareCard({
    required this.expense,
    required this.income,
    required this.prevExpense,
    required this.prevIncome,
    required this.prevWord,
    required this.days,
  });

  final int expense;
  final int income;
  final int prevExpense;
  final int prevIncome;

  /// 上一周期的人话称呼（上周 / 上月 / 去年 …）。
  final String prevWord;

  /// 已发生天数（口径说明用）。
  final int days;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).textTheme.labelSmall?.copyWith(
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    );
    return XpCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '与$prevWord同期对比',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              Text('同期 $days 天', style: muted),
            ],
          ),
          const SizedBox(height: XpSpacing.m),
          _row(context, '支出', expense, prevExpense, upIsGood: false),
          const SizedBox(height: XpSpacing.s),
          _row(context, '收入', income, prevIncome, upIsGood: true),
        ],
      ),
    );
  }

  Widget _row(
    BuildContext context,
    String label,
    int current,
    int prev, {
    required bool upIsGood,
  }) {
    final pct = prev > 0 ? (current - prev) / prev * 100 : null;
    // 方向（↑/↓）只看涨跌；红绿按「对用户好坏」定：
    // 支出上涨/收入下降 = 坏（expense 红），收入上涨/支出下降 = 好（income 绿）。
    final (arrow, color) = pct == null
        ? ('—', Theme.of(context).colorScheme.onSurfaceVariant)
        : pct >= 0
        ? ('↑', upIsGood ? XpSemanticColors.income : XpSemanticColors.expense)
        : ('↓', upIsGood ? XpSemanticColors.expense : XpSemanticColors.income);
    return Row(
      children: [
        SizedBox(
          width: 40,
          child: Text(label, style: Theme.of(context).textTheme.bodyMedium),
        ),
        Expanded(
          child: Text(
            formatYuan(current),
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(fontWeight: FontWeight.w600)
                .tabular,
          ),
        ),
        Text(
          pct == null
              ? '$prevWord同期无$label'
              : '$arrow ${pct.abs().toStringAsFixed(1)}%',
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: color).tabular,
        ),
      ],
    );
  }
}

/// 日均卡。
class _DailyCard extends StatelessWidget {
  const _DailyCard({
    required this.expense,
    required this.income,
    required this.days,
  });

  final int expense;
  final int income;
  final int days;

  @override
  Widget build(BuildContext context) {
    final d = days > 0 ? days : 1;
    return XpCard(
      child: Row(
        children: [
          _cell(context, '日均支出', formatYuan((expense / d).round())),
          _cell(context, '日均收入', formatYuan((income / d).round())),
          _cell(context, '统计天数', '$days'),
        ],
      ),
    );
  }

  Widget _cell(BuildContext context, String label, String value) {
    return Expanded(
      child: Column(
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: XpSpacing.xs),
          Text(
            value,
            style: Theme.of(context).textTheme.titleSmall
                ?.copyWith(fontWeight: FontWeight.w600)
                .tabular,
          ),
        ],
      ),
    );
  }
}
