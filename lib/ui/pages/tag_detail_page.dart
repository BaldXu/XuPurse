import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/amount.dart';
import '../../data/database/app_database.dart';
import '../../data/repositories/tag_repository.dart';
import '../../state/providers.dart';
import '../layout/xp_page_scaffold_mixin.dart';
import '../tokens/design_tokens.dart';
import '../widgets/tag_avatar.dart';
import '../widgets/xp_card.dart';
import '../widgets/xp_empty_state.dart';
import '../widgets/xp_sheet.dart';
import '../widgets/xp_skeleton.dart';
import '../widgets/xp_sliding_segmented.dart';
import 'tag_form_page.dart';

enum _Period { all, month, year, custom }

/// 标签详情页：标签信息 + 周期统计概览 + 收支趋势。
class TagDetailPage extends ConsumerStatefulWidget {
  const TagDetailPage({super.key, required this.tagId});

  final String tagId;

  @override
  ConsumerState<TagDetailPage> createState() => _TagDetailPageState();
}

class _TagDetailPageState extends ConsumerState<TagDetailPage>
    with XpPageScaffold<TagDetailPage> {
  _Period _period = _Period.all;
  DateTimeRange? _customRange;

  @override
  Widget build(BuildContext context) {
    final tagsAsync = ref.watch(tagsProvider);
    final pointsAsync = ref.watch(tagBillPointsProvider(widget.tagId));
    final tags = tagsAsync.valueOrNull;
    Tag? tag;
    if (tags != null) {
      for (final t in tags) {
        if (t.id == widget.tagId) {
          tag = t;
          break;
        }
      }
    }
    return buildXpScaffold(
      appBar: AppBar(title: Text(tag?.name ?? '标签详情')),
      body: _buildBodyState(tagsAsync, pointsAsync, tag),
    );
  }

  Widget _buildBodyState(
    AsyncValue<List<Tag>> tagsAsync,
    AsyncValue<List<TagBillPoint>> pointsAsync,
    Tag? tag,
  ) {
    if (tagsAsync.hasError) {
      return XpErrorState(
        title: '标签加载失败',
        message: '${tagsAsync.error}',
        actionLabel: '重试',
        onAction: () => ref.invalidate(tagsProvider),
      );
    }
    if (pointsAsync.hasError) {
      return XpErrorState(
        title: '标签账单加载失败',
        message: '${pointsAsync.error}',
        actionLabel: '重试',
        onAction: () => ref.invalidate(tagBillPointsProvider(widget.tagId)),
      );
    }
    final points = pointsAsync.valueOrNull;
    if (tagsAsync.isLoading || points == null) {
      return const XpSkeletonList(itemCount: 4);
    }
    if (tag == null) {
      return const Center(
        child: XpEmptyState(
          icon: Icons.label_off_outlined,
          title: '标签不存在',
          message: '该标签可能已被删除',
        ),
      );
    }
    return _buildBody(context, tag, points);
  }

  Widget _buildBody(BuildContext context, Tag tag, List<TagBillPoint> points) {
    final groups =
        ref.watch(tagGroupsProvider).valueOrNull ?? const <TagGroup>[];
    String? groupName;
    for (final g in groups) {
      if (g.id == tag.groupId) {
        groupName = g.name;
        break;
      }
    }
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final now = DateTime.now();
    final bounds = _rangeBounds(now);
    final filtered = [
      for (final p in points)
        if (p.time >= bounds.start && p.time < bounds.end) p,
    ];
    var used = 0;
    var expense = 0;
    var income = 0;
    for (final p in filtered) {
      used++;
      if (!p.included) continue;
      if (p.type == 'expense') {
        expense += p.amount;
      } else if (p.type == 'income') {
        income += p.amount;
      }
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        XpSpacing.l,
        XpSpacing.s,
        XpSpacing.l,
        XpSpacing.xl,
      ),
      children: [
        XpCard(
          padding: const EdgeInsets.all(XpSpacing.l),
          child: Row(
            children: [
              TagAvatar(icon: tag.icon, color: tag.color, size: 56),
              const SizedBox(width: XpSpacing.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(tag.name, style: textTheme.titleMedium),
                    const SizedBox(height: 2),
                    Text(
                      groupName ?? '未分类',
                      style: textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () {
                  Navigator.of(context).push<void>(
                    XpRoute<void>(builder: (_) => TagFormPage(tag: tag)),
                  );
                },
                child: const Text('编辑'),
              ),
            ],
          ),
        ),
        const SizedBox(height: XpSpacing.m),
        XpCard(
          padding: const EdgeInsets.all(XpSpacing.l),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: _StatCell(label: '使用次数', value: '$used 次'),
                  ),
                  Expanded(
                    child: _StatCell(
                      label: '累计支出',
                      value: '¥${formatYuan(expense)}',
                      color: XpSemanticColors.expense,
                    ),
                  ),
                  Expanded(
                    child: _StatCell(
                      label: '累计收入',
                      value: '¥${formatYuan(income)}',
                      color: XpSemanticColors.income,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: XpSpacing.s),
              Text(
                '金额按账本本位币统计，不含转账与「不计入收支」；使用次数为关联账单数。',
                style: textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: XpSpacing.m),
        XpSlidingSegmented<_Period>(
          items: const [
            XpSegmentedItem(value: _Period.all, label: '全部'),
            XpSegmentedItem(value: _Period.month, label: '本月'),
            XpSegmentedItem(value: _Period.year, label: '本年'),
            XpSegmentedItem(value: _Period.custom, label: '自定义'),
          ],
          selected: _period,
          onChanged: _onPeriod,
        ),
        if (_period == _Period.custom && _customRange != null) ...[
          const SizedBox(height: XpSpacing.s),
          Text(
            '${_fmtDate(_customRange!.start)} ~ ${_fmtDate(_customRange!.end)}',
            style: textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
        const SizedBox(height: XpSpacing.m),
        if (points.isEmpty)
          const XpEmptyState(
            icon: Icons.receipt_long_outlined,
            title: '还没有关联账单',
            message: '给账单打上这个标签后，这里会显示使用统计',
          )
        else if (filtered.isEmpty)
          const XpEmptyState(
            icon: Icons.receipt_long_outlined,
            title: '该时间段没有关联账单',
            message: '换一个时间范围看看',
          )
        else
          _TrendCard(points: filtered, period: _period, custom: _customRange),
      ],
    );
  }

  Future<void> _onPeriod(_Period p) async {
    if (p != _Period.custom) {
      setState(() => _period = p);
      return;
    }
    final now = DateTime.now();
    final picked = await showXpDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: now,
      initialDateRangeStart: _customRange?.start,
      initialDateRangeEnd: _customRange?.end,
      helpText: '选择统计周期',
      saveText: '确定',
    );
    if (picked == null || !mounted) return;
    setState(() {
      _customRange = picked;
      _period = _Period.custom;
    });
  }

  ({int start, int end}) _rangeBounds(DateTime now) {
    switch (_period) {
      case _Period.all:
        return (
          start: 0,
          end: DateTime(
            now.year,
            now.month,
            now.day + 1,
          ).millisecondsSinceEpoch,
        );
      case _Period.month:
        return (
          start: DateTime(now.year, now.month).millisecondsSinceEpoch,
          end: DateTime(now.year, now.month + 1).millisecondsSinceEpoch,
        );
      case _Period.year:
        return (
          start: DateTime(now.year).millisecondsSinceEpoch,
          end: DateTime(now.year + 1).millisecondsSinceEpoch,
        );
      case _Period.custom:
        final r = _customRange;
        if (r == null) {
          return (
            start: DateTime(now.year, now.month).millisecondsSinceEpoch,
            end: DateTime(now.year, now.month + 1).millisecondsSinceEpoch,
          );
        }
        return (
          start: DateTime(
            r.start.year,
            r.start.month,
            r.start.day,
          ).millisecondsSinceEpoch,
          end: DateTime(
            r.end.year,
            r.end.month,
            r.end.day + 1,
          ).millisecondsSinceEpoch,
        );
    }
  }
}

String _fmtDate(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

class _StatCell extends StatelessWidget {
  const _StatCell({required this.label, required this.value, this.color});

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w700, color: color)
                .tabular,
          ),
        ),
      ],
    );
  }
}

class _TrendBucket {
  const _TrendBucket({
    required this.date,
    required this.expense,
    required this.income,
  });

  final DateTime date;
  final int expense;
  final int income;
}

class _TrendCard extends StatelessWidget {
  const _TrendCard({
    required this.points,
    required this.period,
    required this.custom,
  });

  final List<TagBillPoint> points;
  final _Period period;
  final DateTimeRange? custom;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final now = DateTime.now();
    final built = _buildBuckets(now);
    final buckets = built.buckets;
    final byMonth = built.byMonth;
    return XpCard(
      padding: const EdgeInsets.all(XpSpacing.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('金额变化趋势', style: textTheme.titleMedium),
          const SizedBox(height: XpSpacing.s),
          Row(
            children: [
              _LegendDot(color: XpSemanticColors.expense, label: '支出'),
              const SizedBox(width: XpSpacing.m),
              _LegendDot(color: XpSemanticColors.income, label: '收入'),
              const SizedBox(width: XpSpacing.m),
              Text(
                byMonth ? '按月' : '按日',
                style: textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: XpSpacing.m),
          SizedBox(
            height: 200,
            child: _TagTrendChart(buckets: buckets, byMonth: byMonth),
          ),
        ],
      ),
    );
  }

  ({List<_TrendBucket> buckets, bool byMonth}) _buildBuckets(DateTime now) {
    late DateTime start;
    late DateTime end;
    late bool byMonth;
    switch (period) {
      case _Period.month:
        byMonth = false;
        start = DateTime(now.year, now.month);
        end = DateTime(now.year, now.month + 1);
      case _Period.year:
        byMonth = true;
        start = DateTime(now.year);
        end = DateTime(now.year + 1);
      case _Period.custom:
        final r = custom;
        if (r == null) {
          // 自定义范围缺失时按本月兜底，与 _rangeBounds 保持一致。
          byMonth = false;
          start = DateTime(now.year, now.month);
          end = DateTime(now.year, now.month + 1);
        } else {
          start = DateTime(r.start.year, r.start.month, r.start.day);
          end = DateTime(r.end.year, r.end.month, r.end.day + 1);
          byMonth = end.difference(start).inDays > 62;
        }
      case _Period.all:
        var earliest = points.first.time;
        for (final p in points) {
          if (p.time < earliest) earliest = p.time;
        }
        final d = DateTime.fromMillisecondsSinceEpoch(earliest);
        start = DateTime(d.year, d.month, d.day);
        end = DateTime(now.year, now.month, now.day + 1);
        byMonth = end.difference(start).inDays > 62;
    }
    final keys = <DateTime>[];
    if (byMonth) {
      var cur = DateTime(start.year, start.month);
      final last = DateTime(end.year, end.month);
      while (cur.isBefore(last)) {
        keys.add(cur);
        cur = DateTime(cur.year, cur.month + 1);
      }
    } else {
      var cur = DateTime(start.year, start.month, start.day);
      final last = DateTime(end.year, end.month, end.day);
      while (cur.isBefore(last)) {
        keys.add(cur);
        cur = DateTime(cur.year, cur.month, cur.day + 1);
      }
    }
    final index = <DateTime, int>{
      for (var i = 0; i < keys.length; i++) keys[i]: i,
    };
    final expense = List<int>.filled(keys.length, 0);
    final income = List<int>.filled(keys.length, 0);
    for (final p in points) {
      if (!p.included) continue;
      final d = DateTime.fromMillisecondsSinceEpoch(p.time);
      final key = byMonth
          ? DateTime(d.year, d.month)
          : DateTime(d.year, d.month, d.day);
      final i = index[key];
      if (i == null) continue;
      if (p.type == 'expense') {
        expense[i] += p.amount;
      } else if (p.type == 'income') {
        income[i] += p.amount;
      }
    }
    return (
      buckets: [
        for (var i = 0; i < keys.length; i++)
          _TrendBucket(date: keys[i], expense: expense[i], income: income[i]),
      ],
      byMonth: byMonth,
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

class _TagTrendChart extends StatelessWidget {
  const _TagTrendChart({required this.buckets, required this.byMonth});

  final List<_TrendBucket> buckets;
  final bool byMonth;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final n = buckets.length;
    if (n == 0) return const SizedBox.shrink();
    var maxRaw = 0;
    for (final b in buckets) {
      if (b.expense > maxRaw) maxRaw = b.expense;
      if (b.income > maxRaw) maxRaw = b.income;
    }
    final maxY = maxRaw == 0 ? 1.0 : maxRaw / 10000 * 1.15;
    final spotsExpense = [
      for (var i = 0; i < n; i++)
        FlSpot(i.toDouble(), buckets[i].expense / 10000),
    ];
    final spotsIncome = [
      for (var i = 0; i < n; i++)
        FlSpot(i.toDouble(), buckets[i].income / 10000),
    ];
    final xInterval = n <= 6 ? 1.0 : (n / 5).ceilToDouble();
    return LineChart(
      LineChartData(
        minX: 0,
        maxX: (n - 1).toDouble().clamp(1, double.infinity),
        minY: 0,
        maxY: maxY,
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: maxY / 3,
          getDrawingHorizontalLine: (v) => FlLine(
            color: scheme.outlineVariant.withValues(alpha: 0.4),
            strokeWidth: 1,
          ),
        ),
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
              reservedSize: 44,
              interval: maxY / 3,
              getTitlesWidget: (v, _) =>
                  Text(_compactYuan(v), style: textTheme.labelSmall),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 26,
              interval: xInterval,
              getTitlesWidget: (v, _) {
                if ((v - v.roundToDouble()).abs() > 0.001) {
                  return const SizedBox();
                }
                final i = v.round();
                if (i < 0 || i >= n) return const SizedBox();
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    _xLabel(buckets[i].date),
                    style: textTheme.labelSmall,
                  ),
                );
              },
            ),
          ),
        ),
        borderData: FlBorderData(show: false),
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            getTooltipColor: (_) =>
                scheme.inverseSurface.withValues(alpha: 0.9),
            getTooltipItems: (spots) => [
              for (final s in spots)
                LineTooltipItem(
                  '${_fullLabel(buckets[s.x.round()].date)}\n'
                  '${s.barIndex == 0 ? '支出' : '收入'} ¥'
                  '${formatYuan((s.y * 10000).round())}',
                  TextStyle(color: scheme.onInverseSurface, fontSize: 11),
                ),
            ],
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: spotsExpense,
            preventCurveOverShooting: true,
            color: XpSemanticColors.expense,
            barWidth: 2,
            dotData: const FlDotData(show: false),
          ),
          LineChartBarData(
            spots: spotsIncome,
            preventCurveOverShooting: true,
            color: XpSemanticColors.income,
            barWidth: 2,
            dotData: const FlDotData(show: false),
          ),
        ],
      ),
    );
  }

  String _xLabel(DateTime d) =>
      byMonth ? '${d.year % 100}/${d.month}' : '${d.month}/${d.day}';

  String _fullLabel(DateTime d) => byMonth
      ? '${d.year}年${d.month}月'
      : '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

String _compactYuan(double v) {
  if (v.abs() >= 10000) return '${(v / 10000).toStringAsFixed(1)}w';
  if (v.abs() >= 100) return v.toStringAsFixed(0);
  if (v.abs() >= 1) return v.toStringAsFixed(1);
  return v.toStringAsFixed(2);
}
