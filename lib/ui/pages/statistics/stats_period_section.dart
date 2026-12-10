import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/enums.dart';
import '../../../core/utils/amount.dart';
import '../../../data/database/app_database.dart';
import '../../../domain/services/refund_service.dart';
import '../../../state/providers.dart';
import '../../tokens/design_tokens.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/xp_card.dart';
import '../../widgets/xp_compare_bar_chart.dart';
import '../../widgets/xp_empty_state.dart';
import '../../widgets/xp_skeleton.dart';
import 'stats_shared.dart';

/// 「报告」分区：周期对比报告（本期 vs 上一周期同期）。
///
/// 与「总览」的区别：总览回答「这段时间收支多少」，本分区回答
/// 「和上一个同样的周期比，花得多了还是少了、变在哪」——
/// 因此它按**同期口径**统计（未结束的周期只比已经发生的自然日），
/// 并额外给出：日均变化、分类变化 Top、本地规则生成的自然语言小结。
///
/// 数据口径全部复用现有统计基建：`sumByType` / `sumByCategoryInRange`
/// （已排除转账与「不计入收支」，支出按净额扣退款），不另起一套引擎。
/// 自定义范围不做周期对比（回到 [XpEmptyState] 引导切换范围）。
class StatsPeriodSection extends ConsumerStatefulWidget {
  const StatsPeriodSection({
    super.key,
    required this.start,
    required this.end,
    required this.preset,
    this.onPresetSelected,
    this.onReady,
  });

  final int start;
  final int end;
  final StatsRangePreset preset;

  /// 空态里「回到本周」按钮的回调（由统计页切换范围）。
  final ValueChanged<StatsRangePreset>? onPresetSelected;

  /// 数据加载完成（成功或失败）后的回调；统计页用它切换分区可见性。
  final VoidCallback? onReady;

  @override
  ConsumerState<StatsPeriodSection> createState() => _PeriodSectionState();
}

class _PeriodSectionState extends ConsumerState<StatsPeriodSection>
    with
        StatsSectionRefresh,
        AutomaticKeepAliveClientMixin<StatsPeriodSection> {
  /// 保活：TabBarView 的 PageView 未开 allowImplicitScrolling（cacheExtent=0），
  /// 不保活时切走即 dispose、切回重新查库重建图表。
  @override
  bool get wantKeepAlive => true;
  late Future<_PeriodReportData> _future;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  @override
  void didUpdateWidget(covariant StatsPeriodSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.start != widget.start ||
        oldWidget.end != widget.end ||
        oldWidget.preset != widget.preset) {
      _reload();
    }
  }

  @override
  void onDataVersionChanged() {
    _reload();
  }

  void _reload() {
    _future = _load();
    _future.then(
      (_) => widget.onReady?.call(),
      onError: (_) => widget.onReady?.call(),
    );
  }

  Future<_PeriodReportData> _load() async {
    final preset = widget.preset;
    if (!preset.hasComparison) {
      return _PeriodReportData.empty(preset);
    }
    final now = DateTime.now();
    final window = buildPeriodWindow(widget.start, widget.end, now);
    final repo = ref.read(billRepoProvider);
    final categoryRepo = ref.read(categoryRepoProvider);
    final refundService = ref.read(refundServiceProvider);

    final currentTotal = await repo.sumByType(
      window.start,
      window.end,
      BillType.expense,
    );
    final previousTotal = await repo.sumByType(
      window.prevStart,
      window.prevEnd,
      BillType.expense,
    );
    final previousFullTotal = window.prevIsFull
        ? previousTotal
        : await repo.sumByType(
            window.prevStart,
            window.prevFullEnd,
            BillType.expense,
          );
    final currentCats = await repo.sumByCategoryInRange(
      window.start,
      window.end,
      BillType.expense,
    );
    final previousCats = await repo.sumByCategoryInRange(
      window.prevStart,
      window.prevEnd,
      BillType.expense,
    );
    final currentBills = await repo.listByRange(
      window.start,
      window.end,
      type: BillType.expense,
    );
    final previousBills = await repo.listByRange(
      window.prevStart,
      window.prevEnd,
      type: BillType.expense,
    );
    final refunds = await refundService.totals();
    final categories = await categoryRepo.getAll();

    final byId = {for (final c in categories) c.id: c};
    String topId(String id) {
      var cur = id;
      final seen = <String>{};
      while (true) {
        final c = byId[cur];
        if (c == null || c.parentId == null || !seen.add(cur)) return cur;
        cur = c.parentId!;
      }
    }

    Map<String, int> rollup(List<({String categoryId, int amount})> sums) {
      final m = <String, int>{};
      for (final s in sums) {
        if (s.amount == 0) continue;
        final id = topId(s.categoryId);
        m[id] = (m[id] ?? 0) + s.amount;
      }
      return m;
    }

    final currentAgg = rollup(currentCats);
    final previousAgg = rollup(previousCats);
    final allIds = <String>{...currentAgg.keys, ...previousAgg.keys};
    final rows = <_CatChange>[
      for (final id in allIds)
        _CatChange(
          name: byId[id]?.name ?? (id.isEmpty ? '未分类' : '未知分类'),
          current: currentAgg[id] ?? 0,
          previous: previousAgg[id] ?? 0,
        ),
    ]..sort((a, b) => b.diff.abs().compareTo(a.diff.abs()));

    // 小额波动不占报告主位：阈值取「本期支出的 2%」与 1 元中较大者。
    final minDelta = math.max(currentTotal ~/ 50, 10000);
    final increases = rows.where((r) => r.diff >= minDelta).toList()
      ..sort((a, b) => b.diff.compareTo(a.diff));
    final decreases = rows.where((r) => r.diff <= -minDelta).toList()
      ..sort((a, b) => a.diff.compareTo(b.diff));
    final topIncreases = increases.take(3).toList();
    final topDecreases = decreases.take(3).toList();
    final shown = <_CatChange>{...topIncreases, ...topDecreases};
    final others = rows
        .where((r) => !shown.contains(r) && r.diff != 0)
        .toList();

    final currentDays = window.days;
    final currentAvg = currentDays > 0 ? currentTotal ~/ currentDays : 0;
    final previousAvg = currentDays > 0 ? previousTotal ~/ currentDays : 0;
    final changeAmount = currentTotal - previousTotal;
    final changePercent = previousTotal > 0
        ? changeAmount / previousTotal * 100
        : null;

    final buckets = _buildBuckets(
      preset: preset,
      window: window,
      currentBills: currentBills,
      previousBills: previousBills,
      refunds: refunds,
      now: now,
    );

    return _PeriodReportData(
      preset: preset,
      window: window,
      currentTotal: currentTotal,
      previousTotal: previousTotal,
      previousFullTotal: previousFullTotal,
      currentAvg: currentAvg,
      previousAvg: previousAvg,
      changeAmount: changeAmount,
      changePercent: changePercent,
      buckets: buckets,
      increases: topIncreases,
      decreases: topDecreases,
      others: others,
      summary: _buildSummary(
        preset: preset,
        window: window,
        currentTotal: currentTotal,
        previousTotal: previousTotal,
        currentAvg: currentAvg,
        previousAvg: previousAvg,
        increases: topIncreases,
        decreases: topDecreases,
      ),
      futureNote: _futureNote(preset, window, buckets, now),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return FutureBuilder<_PeriodReportData>(
      future: _future,
      builder: (context, snap) => xpFadeGate(snap, () {
        if (snap.connectionState != ConnectionState.done) {
          return const XpSkeletonList();
        }
        if (snap.hasError) {
          return XpErrorState(
            message: '${snap.error}',
            actionLabel: '重试',
            onAction: () => setState(_reload),
          );
        }
        final data = snap.data!;
        final preset = widget.preset;
        if (!preset.hasComparison) {
          return _customRangeHint(context);
        }
        if (!data.hasAnyBill && !data.prevHasBill) {
          return ListView(
            padding: _pagePadding(context),
            children: [
              XpCard(
                padding: EdgeInsets.zero,
                child: XpEmptyState(
                  icon: Icons.insights_outlined,
                  title: '${preset.periodWord}还没有支出',
                  message: '记上几笔账，这里会生成周期对比、消费小结和分类变化。',
                ),
              ),
            ],
          );
        }
        return ListView(
          padding: _pagePadding(context),
          children: [
            _ReportCard(data: data),
            const SizedBox(height: XpSpacing.l),
            _RhythmCard(data: data),
            const SizedBox(height: XpSpacing.l),
            _ChangesCard(data: data),
            const SizedBox(height: XpSpacing.m),
            Text(
              '数据不含转账与「不计入收支」，退款按净额冲减支出。',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        );
      }),
    );
  }

  EdgeInsets _pagePadding(BuildContext context) => EdgeInsets.fromLTRB(
    XpSpacing.l,
    XpSpacing.l,
    XpSpacing.l,
    16 + MediaQuery.paddingOf(context).bottom,
  );

  Widget _customRangeHint(BuildContext context) {
    return ListView(
      padding: _pagePadding(context),
      children: [
        XpCard(
          padding: EdgeInsets.zero,
          child: XpEmptyState(
            icon: Icons.date_range_outlined,
            title: '自定义范围不提供周期对比',
            message:
                '周期报告要和上一个同样的周期比。切到本周、本月或本年，就能看到同期对比、'
                '消费小结和分类变化。',
            actionLabel: widget.onPresetSelected == null ? null : '回到本周',
            onAction: widget.onPresetSelected == null
                ? null
                : () => widget.onPresetSelected!(StatsRangePreset.thisWeek),
          ),
        ),
      ],
    );
  }
}

/// 周期报告数据集（一次性算好，UI 只做展示）。
class _PeriodReportData {
  const _PeriodReportData({
    required this.preset,
    required this.window,
    required this.currentTotal,
    required this.previousTotal,
    required this.previousFullTotal,
    required this.currentAvg,
    required this.previousAvg,
    required this.changeAmount,
    required this.changePercent,
    required this.buckets,
    required this.increases,
    required this.decreases,
    required this.others,
    required this.summary,
    required this.futureNote,
  });

  /// 自定义范围等「不参与对比」场景的空数据集。
  factory _PeriodReportData.empty(StatsRangePreset preset) => _PeriodReportData(
    preset: preset,
    window: const PeriodWindow(
      start: 0,
      end: 0,
      fullEnd: 0,
      prevStart: 0,
      prevEnd: 0,
      prevFullEnd: 0,
      days: 0,
      ongoing: false,
    ),
    currentTotal: 0,
    previousTotal: 0,
    previousFullTotal: 0,
    currentAvg: 0,
    previousAvg: 0,
    changeAmount: 0,
    changePercent: null,
    buckets: const [],
    increases: const [],
    decreases: const [],
    others: const [],
    summary: '',
    futureNote: null,
  );

  final StatsRangePreset preset;
  final PeriodWindow window;
  final int currentTotal;
  final int previousTotal;
  final int previousFullTotal;
  final int currentAvg;
  final int previousAvg;
  final int changeAmount;
  final double? changePercent;
  final List<XpBarBucket> buckets;
  final List<_CatChange> increases;
  final List<_CatChange> decreases;
  final List<_CatChange> others;
  final String summary;
  final String? futureNote;

  bool get hasAnyBill => currentTotal != 0;
  bool get prevHasBill => previousTotal != 0;

  /// 变化是否小到可以按「基本持平」处理。
  bool get isFlat =>
      changePercent == null ||
      (changeAmount.abs() < 50000 && changePercent!.abs() < 0.5);

  String get prevWord => preset.prevPeriodWord;

  /// 折叠状态下的一行摘要。
  String get compactLine {
    if (!hasAnyBill) return '${preset.periodWord}暂无支出';
    final base = '${preset.periodWord}支出 ¥${formatYuan(currentTotal)}';
    if (!prevHasBill) return '$base · $prevWord同期无支出';
    if (isFlat) return '$base · 与$prevWord同期持平';
    final dir = changeAmount > 0 ? '多' : '少';
    final pct = changePercent!.abs().toStringAsFixed(1);
    return '$base · 较$prevWord同期$dir $pct%';
  }
}

class _CatChange {
  const _CatChange({
    required this.name,
    required this.current,
    required this.previous,
  });

  final String name;
  final int current;
  final int previous;

  int get diff => current - previous;
  bool get isNew => previous == 0 && current > 0;
  bool get isGone => current == 0 && previous > 0;
}

/// 汇总自然日金额：键为「当日 00:00 的毫秒」。
Map<int, int> _sumByDay(List<Bill> bills, Map<String, int> refunds) {
  final m = <int, int>{};
  for (final b in bills) {
    final day = dayStartOf(
      DateTime.fromMillisecondsSinceEpoch(b.time),
    ).millisecondsSinceEpoch;
    m[day] = (m[day] ?? 0) + netAmountOf(b, refunds);
  }
  return m;
}

/// 按「日」「月」汇总（月粒度对比用；一年 12 个桶）。
Map<int, int> _sumByMonth(List<Bill> bills, Map<String, int> refunds) {
  final m = <int, int>{};
  for (final b in bills) {
    final dt = DateTime.fromMillisecondsSinceEpoch(b.time);
    m[dt.month] = (m[dt.month] ?? 0) + netAmountOf(b, refunds);
  }
  return m;
}

/// 生成图表桶：当前周期每一格 + 上一周期同期同一格（未来日期留空占位）。
List<XpBarBucket> _buildBuckets({
  required StatsRangePreset preset,
  required PeriodWindow window,
  required List<Bill> currentBills,
  required List<Bill> previousBills,
  required Map<String, int> refunds,
  required DateTime now,
}) {
  final currentByDay = _sumByDay(currentBills, refunds);
  final previousByDay = _sumByDay(previousBills, refunds);
  final today = dayStartOf(now);
  final start = DateTime.fromMillisecondsSinceEpoch(window.start);
  final prevStart = DateTime.fromMillisecondsSinceEpoch(window.prevStart);

  switch (preset) {
    case StatsRangePreset.thisWeek:
      return [
        for (var i = 0; i < 7; i++)
          _weekBucket(
            day: DateTime(start.year, start.month, start.day + i),
            prevDay: DateTime(
              prevStart.year,
              prevStart.month,
              prevStart.day + i,
            ),
            currentByDay: currentByDay,
            previousByDay: previousByDay,
            today: today,
          ),
      ];
    case StatsRangePreset.thisMonth:
    case StatsRangePreset.lastMonth:
      // 月视图按「7 天一段」聚合（1–7 / 8–14 / 15–21 / 22–28 / 29–月末）：
      // 30 多根日柱在手机上会细成条码，按周分段既好读，也和「月 → 按周」
      // 的默认颗粒度一致。上一月同一段同样只取到同期那一天（prevBills
      // 已被 prevEnd 截断）。
      final monthDays = DateTime(start.year, start.month + 1, 0).day;
      final prevMonthDays = DateTime(
        prevStart.year,
        prevStart.month + 1,
        0,
      ).day;
      final currentByDom = <int, int>{};
      final previousByDom = <int, int>{};
      currentByDay.forEach((day, amount) {
        currentByDom[DateTime.fromMillisecondsSinceEpoch(day).day] = amount;
      });
      previousByDay.forEach((day, amount) {
        previousByDom[DateTime.fromMillisecondsSinceEpoch(day).day] = amount;
      });
      return [
        for (var i = 0; i < 5; i++)
          if (i * 7 + 1 <= monthDays)
            _monthSegment(
              from: i * 7 + 1,
              to: math.min(i * 7 + 7, monthDays),
              prevMonthDays: prevMonthDays,
              currentByDom: currentByDom,
              previousByDom: previousByDom,
              year: start.year,
              month: start.month,
              today: today,
            ),
      ];
    case StatsRangePreset.thisYear:
    case StatsRangePreset.lastYear:
      final currentByMonth = _sumByMonth(currentBills, refunds);
      final previousByMonth = _sumByMonth(previousBills, refunds);
      return [
        for (var m = 1; m <= 12; m++)
          XpBarBucket(
            label: '$m月',
            current: currentByMonth[m] ?? 0,
            previous: previousByMonth[m] ?? 0,
            future: DateTime(start.year, m).isAfter(today),
          ),
      ];
    case StatsRangePreset.custom:
      return const [];
  }
}

XpBarBucket _weekBucket({
  required DateTime day,
  required DateTime prevDay,
  required Map<int, int> currentByDay,
  required Map<int, int> previousByDay,
  required DateTime today,
}) {
  return XpBarBucket(
    label: cnWeekday(day.weekday),
    current: currentByDay[day.millisecondsSinceEpoch] ?? 0,
    previous: previousByDay[prevDay.millisecondsSinceEpoch] ?? 0,
    future: day.isAfter(today),
  );
}

XpBarBucket _monthSegment({
  required int from,
  required int to,
  required int prevMonthDays,
  required Map<int, int> currentByDom,
  required Map<int, int> previousByDom,
  required int year,
  required int month,
  required DateTime today,
}) {
  var current = 0;
  for (var d = from; d <= to; d++) {
    current += currentByDom[d] ?? 0;
  }
  var previous = 0;
  for (var d = from; d <= math.min(to, prevMonthDays); d++) {
    previous += previousByDom[d] ?? 0;
  }
  return XpBarBucket(
    label: '$from–$to',
    current: current,
    previous: previous,
    future: DateTime(year, month, from).isAfter(today),
  );
}

/// 未来日期占位说明（没有未来日期时返回 null）。
String? _futureNote(
  StatsRangePreset preset,
  PeriodWindow window,
  List<XpBarBucket> buckets,
  DateTime now,
) {
  if (!buckets.any((b) => b.future)) return null;
  final range = preset.periodWord;
  return switch (preset) {
    StatsRangePreset.thisWeek =>
      '${cnWeekday(window.days + 1)}起为未来日期，仅占位、不计入$range统计',
    StatsRangePreset.thisMonth => '${window.days + 1} 日起为未来日期，仅占位、不计入统计',
    StatsRangePreset.thisYear => '${now.month + 1} 月起为未来日期，仅占位、不计入统计',
    _ => '未来日期仅占位、不计入统计',
  };
}

/// 本地规则生成的自然语言小结。
///
/// 只陈述事实（金额、方向、分类），不做「消费习惯变好了」这类主观评价；
/// 周期刚开始（≤2 天）时明确提示样本还少。
String _buildSummary({
  required StatsRangePreset preset,
  required PeriodWindow window,
  required int currentTotal,
  required int previousTotal,
  required int currentAvg,
  required int previousAvg,
  required List<_CatChange> increases,
  required List<_CatChange> decreases,
}) {
  final range = preset.periodWord;
  final prev = preset.prevPeriodWord;
  if (currentTotal == 0 && previousTotal == 0) {
    return '这个周期还没有支出记录，记上几笔之后，这里会出现消费对比和分类变化。';
  }
  if (currentTotal == 0) {
    return '$range暂时还没有支出记录，$prev同期支出了 ¥${formatYuan(previousTotal)}。';
  }

  final lines = <String>[];
  final change = currentTotal - previousTotal;
  if (previousTotal == 0) {
    lines.add(
      '$range已经支出了 ¥${formatYuan(currentTotal)}，$prev同期没有支出记录，先把这个数字留作起点。',
    );
  } else if (change == 0) {
    lines.add('$range已支出 ¥${formatYuan(currentTotal)}，和$prev同期持平。');
  } else {
    final dir = change > 0 ? '多' : '少';
    final pct = (change.abs() / previousTotal * 100).toStringAsFixed(1);
    lines.add(
      '$range已支出 ¥${formatYuan(currentTotal)}，'
      '比$prev同期$dir ¥${formatYuan(change.abs())}（$pct%）。',
    );
    if (window.days >= 2) {
      final avgChange = currentAvg - previousAvg;
      if (avgChange == 0) {
        lines.add('日均 ¥${formatYuan(currentAvg)}，与$prev同期持平。');
      } else {
        final avgDir = avgChange > 0 ? '高' : '低';
        lines.add(
          '日均 ¥${formatYuan(currentAvg)}，比$prev同期的 '
          '¥${formatYuan(previousAvg)}$avgDir ¥${formatYuan(avgChange.abs())}。',
        );
      }
    }
  }

  final changeParts = <String>[];
  final upTop = increases.isEmpty ? null : increases.first;
  final downTop = decreases.isEmpty ? null : decreases.first;
  if (upTop != null) {
    changeParts.add(
      upTop.isNew
          ? '${upTop.name}新增 ¥${formatYuan(upTop.current)}'
          : '${upTop.name}多 ¥${formatYuan(upTop.diff)}',
    );
  }
  if (downTop != null) {
    changeParts.add(
      downTop.isGone
          ? '${downTop.name}$range没有支出'
          : '${downTop.name}少 ¥${formatYuan(downTop.diff.abs())}',
    );
  }
  if (changeParts.isNotEmpty) {
    lines.add('分类里，${changeParts.join('，')}。');
  }
  if (increases.isEmpty && decreases.isEmpty && previousTotal > 0) {
    lines.add('各分类的变化都不大，支出结构和$prev同期接近。');
  }
  if (window.ongoing && window.days <= 2) {
    lines.add('周期刚开始，样本还少，趋势可以再观察几天。');
  }
  return lines.join('');
}

// ───────────────────────────── UI ─────────────────────────────

/// 报告卡：大金额 + 变化 + 日均 + 本地小结，默认展开、可折叠。
class _ReportCard extends StatefulWidget {
  const _ReportCard({required this.data});

  final _PeriodReportData data;

  @override
  State<_ReportCard> createState() => _ReportCardState();
}

class _ReportCardState extends State<_ReportCard> {
  bool _expanded = true;

  void _toggle() => setState(() => _expanded = !_expanded);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final data = widget.data;
    final aux = _auxNote(data);

    return XpCard(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: _toggle,
            borderRadius: BorderRadius.circular(XpRadius.s),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '周期报告',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          _expanded
                              ? '${data.preset.periodWord} · '
                                    '${periodRangeDetail(data.window.start, data.window.fullEnd)}'
                              : data.compactLine,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: XpSpacing.s),
                  AnimatedRotation(
                    turns: _expanded ? 0 : -0.5,
                    duration: XpMotion.component,
                    curve: XpMotion.easeOut,
                    child: Icon(
                      Icons.expand_more_rounded,
                      size: 22,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: XpMotion.component,
            curve: XpMotion.easeOut,
            alignment: Alignment.topCenter,
            child: _expanded
                ? _body(context, data, aux)
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }

  Widget _body(BuildContext context, _PeriodReportData data, String? aux) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final muted = theme.textTheme.labelSmall?.copyWith(
      color: scheme.onSurfaceVariant,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: XpSpacing.m),
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              '¥',
              style: theme.textTheme.headlineSmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: XpSpacing.xs),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  formatYuan(data.currentTotal),
                  style: theme.textTheme.displayLarge
                      ?.copyWith(fontWeight: FontWeight.w700)
                      .tabular,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: XpSpacing.s),
        Row(
          children: [
            if (data.prevHasBill) ...[
              _DeltaPill(data: data),
              const SizedBox(width: XpSpacing.s),
            ],
            Flexible(
              child: Text(
                _changeLine(data),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: XpSpacing.m),
        Divider(height: 1, color: scheme.outlineVariant.withValues(alpha: 0.5)),
        const SizedBox(height: XpSpacing.m),
        Row(
          children: [
            Expanded(
              child: _Metric(
                label: '日均支出',
                value: '¥${formatYuan(data.currentAvg)}',
                sub: data.prevHasBill
                    ? '${data.prevWord}同期 ¥${formatYuan(data.previousAvg)}'
                    : '${data.prevWord}同期无支出',
              ),
            ),
            Container(
              width: 1,
              height: 34,
              color: scheme.outlineVariant.withValues(alpha: 0.5),
            ),
            Expanded(
              child: _Metric(
                label: '已统计',
                value: '${data.window.days} 天',
                sub: prevSyncLabel(data.preset, data.window),
                alignEnd: true,
              ),
            ),
          ],
        ),
        const SizedBox(height: XpSpacing.m),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHighest.withValues(
              alpha: theme.brightness == Brightness.dark ? 0.28 : 0.42,
            ),
            borderRadius: BorderRadius.circular(XpRadius.s),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  AppIcon(
                    icon: Icons.notes_rounded,
                    size: 14,
                    color: scheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '消费小结',
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.3,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                data.summary,
                style: theme.textTheme.bodyMedium?.copyWith(height: 1.65),
              ),
            ],
          ),
        ),
        if (aux != null) ...[
          const SizedBox(height: XpSpacing.s),
          Text(aux, style: muted),
        ],
      ],
    );
  }

  /// 「上周全周期 ¥X（11/24 – 11/30）· 仅作参考」——同期口径的辅助参考。
  String? _auxNote(_PeriodReportData data) {
    if (data.window.prevIsFull) return null;
    if (data.previousFullTotal == 0) return null;
    return '${data.prevWord}全周期 ¥${formatYuan(data.previousFullTotal)}'
        '（${periodRangeDetail(data.window.prevStart, data.window.prevFullEnd)}）'
        ' · 仅作参考';
  }
}

/// 涨跌胶囊：支出上涨红、下降绿；无基数/持平时中性灰。
class _DeltaPill extends StatelessWidget {
  const _DeltaPill({required this.data});

  final _PeriodReportData data;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final flat = data.isFlat;
    final up = data.changeAmount > 0;
    final color = flat
        ? scheme.onSurfaceVariant
        : up
        ? XpSemanticColors.expense
        : XpSemanticColors.income;
    final label = flat
        ? '持平'
        : '${up ? '↑' : '↓'} ${data.changePercent!.abs().toStringAsFixed(1)}%';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(XpRadius.pill),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelSmall
            ?.copyWith(color: color, fontWeight: FontWeight.w700)
            .tabular,
      ),
    );
  }
}

String _changeLine(_PeriodReportData data) {
  if (!data.prevHasBill) return '${data.prevWord}同期没有支出记录';
  if (data.isFlat) return '与${data.prevWord}同期基本持平';
  final dir = data.changeAmount > 0 ? '多' : '少';
  return '较${data.prevWord}同期$dir ¥${formatYuan(data.changeAmount.abs())}';
}

class _Metric extends StatelessWidget {
  const _Metric({
    required this.label,
    required this.value,
    required this.sub,
    this.alignEnd = false,
  });

  final String label;
  final String value;
  final String sub;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final align = alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start;
    final textAlign = alignEnd ? TextAlign.right : TextAlign.left;
    return Column(
      crossAxisAlignment: align,
      children: [
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          maxLines: 1,
          textAlign: textAlign,
          style: theme.textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.w600)
              .tabular,
        ),
        const SizedBox(height: 2),
        Text(
          sub,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: textAlign,
          style: theme.textTheme.labelSmall?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

/// 支出节奏卡：本期 vs 同期柱状对比（未来日期留空占位）。
class _RhythmCard extends StatelessWidget {
  const _RhythmCard({required this.data});

  final _PeriodReportData data;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isYear =
        data.preset == StatsRangePreset.thisYear ||
        data.preset == StatsRangePreset.lastYear;
    final isMonth =
        data.preset == StatsRangePreset.thisMonth ||
        data.preset == StatsRangePreset.lastMonth;
    final currentColor = scheme.primary;
    final previousColor = scheme.onSurfaceVariant.withValues(alpha: 0.3);

    return XpCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  isYear
                      ? '每月支出对比'
                      : isMonth
                      ? '每周支出对比'
                      : '每日支出对比',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              _LegendDot(color: currentColor, label: data.preset.periodWord),
              const SizedBox(width: XpSpacing.m),
              _LegendDot(color: previousColor, label: '${data.prevWord}同期'),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            '与${data.prevWord}同期逐${isYear
                ? '月'
                : isMonth
                ? '周'
                : '日'}对比，点柱看金额',
            style: theme.textTheme.labelSmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: XpSpacing.m),
          XpCompareBarChart(
            buckets: data.buckets,
            currentName: data.preset.periodWord,
            previousName: '${data.prevWord}同期',
            currentColor: currentColor,
            previousColor: previousColor,
            animationsEnabled: !MediaQuery.disableAnimationsOf(context),
          ),
          if (data.futureNote != null) ...[
            const SizedBox(height: XpSpacing.s),
            Row(
              children: [
                AppIcon(
                  icon: Icons.info_outline_rounded,
                  size: 12,
                  color: scheme.onSurfaceVariant,
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    data.futureNote!,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

/// 分类变化卡：Top 增加 / 减少，其余折叠展开。
class _ChangesCard extends StatefulWidget {
  const _ChangesCard({required this.data});

  final _PeriodReportData data;

  @override
  State<_ChangesCard> createState() => _ChangesCardState();
}

class _ChangesCardState extends State<_ChangesCard> {
  bool _showAll = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final data = widget.data;
    final rows = [...data.increases, ...data.decreases];
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: scheme.onSurfaceVariant,
    );

    return XpCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '值得关注的变化',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                '较${data.prevWord}同期',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: XpSpacing.s),
          if (rows.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: XpSpacing.m),
              child: Text(
                data.prevHasBill
                    ? '各分类的波动都不大，支出结构和${data.prevWord}同期接近。'
                    : '${data.prevWord}同期没有支出，暂时没有可比较的分类变化。',
                style: muted,
              ),
            )
          else
            for (final row in rows) _ChangeRow(change: row),
          if (data.others.isNotEmpty) ...[
            const SizedBox(height: XpSpacing.xs),
            Divider(
              height: 1,
              color: scheme.outlineVariant.withValues(alpha: 0.5),
            ),
            InkWell(
              onTap: () => setState(() => _showAll = !_showAll),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _showAll ? '收起其他分类' : '展开其他 ${data.others.length} 个分类',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: scheme.primary,
                        ),
                      ),
                    ),
                    AnimatedRotation(
                      turns: _showAll ? 0.5 : 0,
                      duration: XpMotion.component,
                      curve: XpMotion.easeOut,
                      child: Icon(
                        Icons.expand_more_rounded,
                        size: 18,
                        color: scheme.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (_showAll)
              for (final row in data.others)
                _ChangeRow(change: row, dense: true),
          ],
        ],
      ),
    );
  }
}

class _ChangeRow extends StatelessWidget {
  const _ChangeRow({required this.change, this.dense = false});

  final _CatChange change;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final up = change.diff > 0;
    // 支出变多是红、变少是绿（与全站金额语义色一致）。
    final color = up ? XpSemanticColors.expense : XpSemanticColors.income;
    final delta = change.diff;
    final deltaText = '${delta > 0 ? '+' : '-'}¥${formatYuan(delta.abs())}';

    return Padding(
      padding: EdgeInsets.symmetric(vertical: dense ? 6 : 8),
      child: Row(
        children: [
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(XpRadius.c),
            ),
            child: Icon(
              up ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded,
              size: 14,
              color: color,
            ),
          ),
          const SizedBox(width: XpSpacing.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        change.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    if (change.isNew) ...[
                      const SizedBox(width: 6),
                      _MiniTag(text: '新增', color: scheme.primary),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '¥${formatYuan(change.previous)} → ¥${formatYuan(change.current)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall
                      ?.copyWith(color: scheme.onSurfaceVariant)
                      .tabular,
                ),
              ],
            ),
          ),
          const SizedBox(width: XpSpacing.s),
          Text(
            deltaText,
            style: theme.textTheme.bodyMedium
                ?.copyWith(fontWeight: FontWeight.w700, color: color)
                .tabular,
          ),
        ],
      ),
    );
  }
}

class _MiniTag extends StatelessWidget {
  const _MiniTag({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(XpRadius.pill),
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
