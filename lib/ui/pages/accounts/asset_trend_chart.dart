import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../domain/services/trend_service.dart';
import '../../tokens/design_tokens.dart';
import 'asset_style.dart';

/// 资产平滑面积趋势图（净资产 / 总资产共用）。
///
/// 视觉：平滑曲线 + 低饱和纵向渐变填充、仅 3 条极淡横向网格、隐藏左右
/// 边框与左侧大部分刻度；拖拽/长按显示竖准星 + 圆点 + 日期金额气泡。
class AssetTrendChart extends StatelessWidget {
  const AssetTrendChart({
    super.key,
    required this.points,
    required this.mode,
    required this.color,
    required this.masked,
    this.height = 210,
  });

  final List<AssetTrendPoint> points;
  final AssetTrendSeriesMode mode;
  final Color color;

  /// 金额打码开启时气泡只显示星号。
  final bool masked;
  final double height;

  int _valueOf(AssetTrendPoint p) =>
      mode == AssetTrendSeriesMode.net ? p.net : p.totalAssets;

  @override
  Widget build(BuildContext context) {
    if (points.length < 2) return SizedBox(height: height);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final values = [for (final p in points) _valueOf(p) / 10000];
    final minV = values.reduce(math.min);
    final maxV = values.reduce(math.max);
    final span = maxV - minV;
    final pad = span == 0 ? math.max(1.0, maxV.abs() * 0.05) : span * 0.18;
    final minY = minV - pad;
    final maxY = maxV + pad;
    final yInterval = (maxY - minY) / 3;
    final xInterval = math.max(1, ((points.length - 1) / 3).ceil()).toDouble();
    final animOn = !MediaQuery.disableAnimationsOf(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 300;
        return LineChart(
          LineChartData(
            minX: 0,
            maxX: (points.length - 1).toDouble(),
            minY: minY,
            maxY: maxY,
            gridData: FlGridData(
              show: true,
              drawVerticalLine: false,
              horizontalInterval: yInterval,
              getDrawingHorizontalLine: (_) => FlLine(
                color: scheme.outlineVariant.withValues(alpha: 0.24),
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
                  // 金额打码时不显示纵轴刻度（刻度值会泄露资产量级）。
                  showTitles: !compact && !masked,
                  reservedSize: 56,
                  interval: yInterval,
                  getTitlesWidget: (v, _) => Align(
                    alignment: Alignment.centerRight,
                    child: Padding(
                      padding: const EdgeInsets.only(right: XpSpacing.s),
                      child: Text(
                        formatAxisYuan((v * 10000).round()),
                        maxLines: 1,
                        softWrap: false,
                        style: textTheme.labelSmall?.copyWith(
                          fontSize: 10,
                          color: scheme.onSurfaceVariant.withValues(
                            alpha: 0.65,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 26,
                  interval: xInterval,
                  getTitlesWidget: (v, _) {
                    final i = v.round();
                    if ((v - i).abs() > 0.01 || i < 0 || i >= points.length) {
                      return const SizedBox.shrink();
                    }
                    return Padding(
                      padding: const EdgeInsets.only(top: XpSpacing.s),
                      child: Text(
                        _xLabel(points[i].day),
                        style: textTheme.labelSmall?.copyWith(
                          fontSize: 10,
                          color: scheme.onSurfaceVariant.withValues(alpha: 0.7),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            borderData: FlBorderData(show: false),
            lineTouchData: LineTouchData(
              handleBuiltInTouches: true,
              touchSpotThreshold: 28,
              getTouchedSpotIndicator: (barData, spotIndexes) => [
                for (final _ in spotIndexes)
                  TouchedSpotIndicatorData(
                    FlLine(
                      color: color.withValues(alpha: 0.35),
                      strokeWidth: 1,
                      dashArray: const [4, 4],
                    ),
                    FlDotData(
                      show: true,
                      getDotPainter: (spot, percent, bar, index) =>
                          FlDotCirclePainter(
                            radius: 4,
                            color: color,
                            strokeWidth: 2,
                            strokeColor: scheme.surface,
                          ),
                    ),
                  ),
              ],
              touchTooltipData: LineTouchTooltipData(
                tooltipRoundedRadius: 12,
                tooltipPadding: const EdgeInsets.symmetric(
                  horizontal: XpSpacing.m,
                  vertical: XpSpacing.s,
                ),
                maxContentWidth: 180,
                fitInsideHorizontally: true,
                fitInsideVertically: true,
                getTooltipColor: (_) => scheme.inverseSurface,
                getTooltipItems: (spots) => [
                  for (final s in spots)
                    LineTooltipItem(
                      '${formatFullDate(points[s.x.round().clamp(0, points.length - 1)].day)}\n'
                      '${masked ? '****' : formatMoney(_valueOf(points[s.x.round().clamp(0, points.length - 1)]))}',
                      TextStyle(
                        color: scheme.onInverseSurface,
                        fontSize: 11,
                        height: 1.35,
                      ),
                    ),
                ],
              ),
            ),
            lineBarsData: [
              LineChartBarData(
                spots: [
                  for (var i = 0; i < values.length; i++)
                    FlSpot(i.toDouble(), values[i]),
                ],
                isCurved: true,
                curveSmoothness: 0.28,
                preventCurveOverShooting: true,
                color: color,
                barWidth: 2.2,
                isStrokeCapRound: true,
                dotData: const FlDotData(show: false),
                belowBarData: BarAreaData(
                  show: true,
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      color.withValues(alpha: 0.22),
                      color.withValues(alpha: 0.02),
                    ],
                  ),
                ),
              ),
            ],
          ),
          duration: animOn ? const Duration(milliseconds: 300) : Duration.zero,
          curve: XpMotion.easeOut,
        );
      },
    );
  }

  String _xLabel(int dayMs) {
    final first = points.first.day;
    final last = points.last.day;
    final d = DateTime.fromMillisecondsSinceEpoch(dayMs);
    // 跨度超过一年时带上年份，避免跨年标签歧义。
    if (last - first > 366 * 86400000) {
      return '${d.year % 100}/${d.month}';
    }
    return '${d.month}/${d.day}';
  }
}

/// 资产趋势系列模式：净资产 / 总资产。
enum AssetTrendSeriesMode { net, total }

extension AssetTrendSeriesModeLabel on AssetTrendSeriesMode {
  String get label => switch (this) {
    AssetTrendSeriesMode.net => '净资产',
    AssetTrendSeriesMode.total => '总资产',
  };
}
