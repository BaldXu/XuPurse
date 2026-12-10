import 'package:flutter/material.dart';
import 'package:graphic/graphic.dart';

import '../../core/utils/amount.dart';
import '../tokens/design_tokens.dart';

/// 对比柱状图的单根柱子数据。
class XpBarBucket {
  const XpBarBucket({
    required this.label,
    required this.current,
    required this.previous,
    this.future = false,
  });

  /// 轴上刻度文案（周一 → 一 / 12 月 → 12月）。
  final String label;

  /// 本期金额（万分之元）。
  final int current;

  /// 同期对比金额（万分之元）。
  final int previous;

  /// 未来日期：只占轴位、不画柱、不计入统计。
  final bool future;
}

/// 双系列对比柱状图（本期 vs 同期），基于 graphic 声明式图表库。
///
/// 为什么引入 graphic 而不是继续手写 fl_chart：这里需要「入场生长动画 +
/// 点击 tooltip + 圆角柱 + 轴标签灰度」这套组合，graphic 用声明式 mark
/// 一次配好，后续全站图表 UI 升级可直接复用本组件（系列可替换）。
///
/// 约定：
/// - 数据一律传真实金额（万分之元），不做归一化，tooltip 才是真实数字；
/// - [XpBarBucket.future] 的桶只出现在轴上，不参与绘制（未来日期占位）；
/// - 减少动态效果时退化为无动画版本（入场 + 过渡全关）。
class XpCompareBarChart extends StatelessWidget {
  const XpCompareBarChart({
    super.key,
    required this.buckets,
    required this.currentName,
    required this.previousName,
    this.height = 176,
    this.currentColor,
    this.previousColor,
    this.animationsEnabled = true,
  });

  final List<XpBarBucket> buckets;

  /// 本期系列名（图例 / tooltip 用）。
  final String currentName;

  /// 同期系列名（图例 / tooltip 用）。
  final String previousName;

  final double height;

  /// 本期柱色（默认主题主色）。
  final Color? currentColor;

  /// 同期柱色（默认中性灰）。
  final Color? previousColor;

  final bool animationsEnabled;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final current = currentColor ?? scheme.primary;
    final previous =
        previousColor ??
        scheme.onSurfaceVariant.withValues(alpha: dark ? 0.38 : 0.2);
    final axisText = TextStyle(
      fontSize: 10.5,
      height: 1.2,
      fontFamily: kAppFontFamily,
      color: scheme.onSurfaceVariant,
    );
    final mutedAxisText = axisText.copyWith(
      color: scheme.onSurfaceVariant.withValues(alpha: 0.36),
    );

    // 未来日期不上图：轴位仍保留（labels 全量），只是没有数据。
    final data = <_BarDatum>[
      for (var i = 0; i < buckets.length; i++)
        if (!buckets[i].future) ...[
          _BarDatum(
            label: buckets[i].label,
            series: 0,
            amount: buckets[i].current,
          ),
          _BarDatum(
            label: buckets[i].label,
            series: 1,
            amount: buckets[i].previous,
          ),
        ],
    ];
    final labels = [for (final b in buckets) b.label];
    final byLabel = {
      for (final b in buckets)
        b.label: (current: b.current, previous: b.previous),
    };

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final count = buckets.length;
        // 7 天 / 12 月 / 30 天共用一套自适应：柱子别细成线，也别挤成一坨。
        final band = ((width - 44) / count).clamp(8.0, 160.0);
        final barWidth = (band * 0.24).clamp(6.5, 16.0);
        final gap = (barWidth * 0.34).clamp(2.0, 5.0);
        // DodgeModifier 的 ratio 是「相对离散 band 的比例」，换算成像素步长。
        final dodgeRatio = ((barWidth * 2 + gap) / band).clamp(0.04, 0.92);
        final tickStep = (count / (width / 36)).ceil().clamp(1, count);

        final transition = animationsEnabled
            ? Transition(
                duration: const Duration(milliseconds: 520),
                curve: XpMotion.easeOut,
              )
            : null;

        return SizedBox(
          height: height,
          child: Chart<_BarDatum>(
            data: data,
            variables: {
              'label': Variable<_BarDatum, String>(
                accessor: (d) => d.label,
                scale: OrdinalScale(values: labels),
              ),
              'amount': Variable<_BarDatum, num>(
                accessor: (d) => d.amount,
                scale: LinearScale(
                  min: 0,
                  niceRange: true,
                  tickCount: 3,
                  formatter: (v) => v <= 0 ? '' : '¥${(v / 10000).round()}',
                ),
              ),
              'series': Variable<_BarDatum, String>(
                accessor: (d) => d.series == 0 ? currentName : previousName,
              ),
            },
            marks: [
              IntervalMark(
                position: Varset('label') * Varset('amount') / Varset('series'),
                color: ColorEncode(
                  variable: 'series',
                  values: [current, previous],
                ),
                size: SizeEncode(value: barWidth),
                shape: ShapeEncode(
                  value: RectShape(
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(barWidth / 2),
                    ),
                  ),
                ),
                modifiers: [DodgeModifier(ratio: dodgeRatio)],
                transition: transition,
                entrance: animationsEnabled ? {MarkEntrance.y} : null,
                tag: (tuple) => '${tuple['label']}·${tuple['series']}',
              ),
            ],
            axes: [
              AxisGuide(
                dim: Dim.x,
                line: PaintStyle(strokeColor: Colors.transparent),
                labelMapper: (text, index, total) {
                  // 刻度太密时只留整步长的标签（30 天的月份不至于糊成一片）。
                  if (index % tickStep != 0 && index != buckets.length - 1) {
                    return null;
                  }
                  final bucket = index >= 0 && index < buckets.length
                      ? buckets[index]
                      : null;
                  return LabelStyle(
                    textStyle: bucket != null && bucket.future
                        ? mutedAxisText
                        : axisText,
                    offset: const Offset(0, 8),
                  );
                },
              ),
              AxisGuide(
                dim: Dim.y,
                line: PaintStyle(strokeColor: Colors.transparent),
                label: LabelStyle(
                  textStyle: axisText,
                  offset: const Offset(-6, 0),
                ),
                grid: PaintStyle(
                  strokeColor: scheme.outlineVariant.withValues(alpha: 0.45),
                  strokeWidth: 1,
                  dash: const [3, 4],
                ),
              ),
            ],
            padding: (_) => const EdgeInsets.fromLTRB(40, 12, 6, 24),
            selections: {'tap': PointSelection(dim: Dim.x)},
            tooltip: TooltipGuide(
              selections: const {'tap'},
              renderer: (size, anchor, selected) => _tooltip(
                context,
                size,
                anchor,
                selected,
                byLabel,
                currentName,
                previousName,
              ),
            ),
          ),
        );
      },
    );
  }

  /// 自定义 tooltip：白底浮层 + 日期 + 本期/同期两行真实金额。
  List<MarkElement> _tooltip(
    BuildContext context,
    Size size,
    Offset anchor,
    Map<int, Tuple> selected,
    Map<String, ({int current, int previous})> byLabel,
    String currentName,
    String previousName,
  ) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final label = selected.values.isEmpty
        ? ''
        : (selected.values.first['label'] as String? ?? '');
    final row = byLabel[label];
    if (row == null) return const [];

    const w = 138.0;
    const h = 74.0;
    final left = (anchor.dx - w / 2).clamp(4.0, size.width - w - 4);
    final top = (anchor.dy - h - 12).clamp(4.0, size.height - h - 4);
    final rect = Rect.fromLTWH(left, top, w, h);
    final text =
        '$label\n$currentName   ¥${formatYuan(row.current)}\n'
        '$previousName   ¥${formatYuan(row.previous)}';

    return [
      RectElement(
        rect: rect,
        borderRadius: BorderRadius.circular(XpRadius.s),
        style: PaintStyle(
          fillColor: scheme.surface,
          strokeColor: scheme.outlineVariant,
          strokeWidth: 1,
          elevation: 8,
        ),
      ),
      LabelElement(
        text: text,
        anchor: rect.center,
        style: LabelStyle(
          textStyle: TextStyle(
            fontSize: 11.5,
            height: 1.45,
            fontFamily: kAppFontFamily,
            color: scheme.onSurface,
          ),
          textAlign: TextAlign.center,
          maxWidth: w - 12,
        ),
      ),
    ];
  }
}

class _BarDatum {
  const _BarDatum({
    required this.label,
    required this.series,
    required this.amount,
  });

  final String label;

  /// 0 = 当前周期，1 = 上一周期同期。
  final int series;
  final int amount;
}
