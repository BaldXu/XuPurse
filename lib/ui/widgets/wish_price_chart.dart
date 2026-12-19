import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../core/utils/amount.dart';
import '../../data/database/app_database.dart';

/// 价格走势：按记录时间升序连成的轻量折线。
///
/// 只有 >=2 条记录时才由父级展示；y 轴使用真实价格（元），不做归一化，
/// tooltip 直接显示真实记录值。
class WishPriceChart extends StatelessWidget {
  const WishPriceChart({super.key, required this.records});

  /// 价格记录（顺序不限，内部按 createdAt 升序）。
  final List<WishPriceRecord> records;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ordered = [...records]
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    if (ordered.length < 2) return const SizedBox.shrink();
    final values = [for (final r in ordered) r.price / 10000];
    final minV = values.reduce(math.min);
    final maxV = values.reduce(math.max);
    final span = (maxV - minV).abs();
    final pad = span == 0 ? 1.0 : span * 0.18;
    final minY = (minV - pad).clamp(0.0, double.infinity);
    final maxY = maxV + pad;
    final spots = [
      for (var i = 0; i < ordered.length; i++)
        FlSpot(i.toDouble(), ordered[i].price / 10000),
    ];
    final bottomInterval = (ordered.length - 1).toDouble().clamp(1.0, 9999.0);
    return SizedBox(
      height: 168,
      child: LineChart(
        LineChartData(
          minX: 0,
          maxX: (ordered.length - 1).toDouble(),
          minY: minY,
          maxY: maxY == minY ? minY + 1 : maxY,
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: ((maxY - minY) / 3).clamp(
              0.01,
              double.infinity,
            ),
            getDrawingHorizontalLine: (v) => FlLine(
              color: scheme.outlineVariant.withValues(alpha: 0.35),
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
            leftTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 26,
                interval: bottomInterval,
                getTitlesWidget: (v, _) {
                  final i = v.round();
                  if ((v - i).abs() > 0.01 || i < 0 || i >= ordered.length) {
                    return const SizedBox.shrink();
                  }
                  if (i != 0 &&
                      i != ordered.length - 1 &&
                      i != ordered.length ~/ 2) {
                    return const SizedBox.shrink();
                  }
                  final d = DateTime.fromMillisecondsSinceEpoch(
                    ordered[i].createdAt,
                  );
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      '${d.month}/${d.day}',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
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
                  scheme.inverseSurface.withValues(alpha: 0.92),
              getTooltipItems: (spots) => [
                for (final s in spots)
                  LineTooltipItem(
                    '${_dateLabel(ordered[s.x.round()].createdAt)}\n'
                    '¥ ${formatYuan((s.y * 10000).round())}',
                    TextStyle(
                      color: scheme.onInverseSurface,
                      fontSize: 11,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
              ],
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              isCurved: true,
              preventCurveOverShooting: true,
              color: scheme.primary,
              barWidth: 2.2,
              dotData: FlDotData(
                show: true,
                getDotPainter: (spot, percent, barData, index) =>
                    FlDotCirclePainter(
                      radius: 3,
                      color: scheme.primary,
                      strokeWidth: 1.5,
                      strokeColor: scheme.surface,
                    ),
              ),
              belowBarData: BarAreaData(
                show: true,
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    scheme.primary.withValues(alpha: 0.16),
                    scheme.primary.withValues(alpha: 0.01),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _dateLabel(int ms) {
    final d = DateTime.fromMillisecondsSinceEpoch(ms);
    return '${d.year}/${d.month}/${d.day}';
  }
}
