import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../domain/services/asset_analytics.dart';
import '../../tokens/design_tokens.dart';
import 'asset_style.dart';

/// 瀑布图：展示期初净资产 → 各项增减 → 期末净资产。
///
/// 水平条（期初/期末）从截断基线画起，变动条从前一水平浮动，
/// 条间用细虚线连接；点击某条返回其索引（与 items 下标一致）。
class AssetWaterfallChart extends StatelessWidget {
  const AssetWaterfallChart({
    super.key,
    required this.items,
    required this.masked,
    this.onTap,
    this.height = 190,
  });

  final List<AssetChangeItem> items;
  final bool masked;
  final ValueChanged<int>? onTap;
  final double height;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    if (items.isEmpty) return SizedBox(height: height);
    final valueStyle = textTheme.labelSmall
        ?.copyWith(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: scheme.onSurfaceVariant,
        )
        .tabular;
    final labelStyle = textTheme.labelSmall?.copyWith(
      fontSize: 10,
      color: scheme.onSurfaceVariant.withValues(alpha: 0.8),
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: onTap == null
              ? null
              : (d) {
                  final slot = width / items.length;
                  final index = (d.localPosition.dx / slot).floor();
                  if (index >= 0 && index < items.length) onTap!(index);
                },
          child: CustomPaint(
            size: Size(width, height),
            painter: _WaterfallPainter(
              items: items,
              masked: masked,
              valueStyle: valueStyle!,
              labelStyle: labelStyle!,
              connectorColor: scheme.outlineVariant.withValues(alpha: 0.5),
              textScaler: MediaQuery.textScalerOf(context),
            ),
          ),
        );
      },
    );
  }
}

class _WaterfallPainter extends CustomPainter {
  _WaterfallPainter({
    required this.items,
    required this.masked,
    required this.valueStyle,
    required this.labelStyle,
    required this.connectorColor,
    required this.textScaler,
  });

  final List<AssetChangeItem> items;
  final bool masked;
  final TextStyle valueStyle;
  final TextStyle labelStyle;
  final Color connectorColor;
  final TextScaler textScaler;

  static const double _topPad = 20;
  static const double _bottomPad = 24;

  @override
  void paint(Canvas canvas, Size size) {
    final n = items.length;
    if (n == 0) return;
    // 逐项推算运行水平：期初是水平值，中间项是带符号增减，期末收口。
    final from = <int>[];
    final to = <int>[];
    final cumulative = <int>[];
    var running = 0;
    for (var i = 0; i < n; i++) {
      final item = items[i];
      if (item.kind == AssetChangeKind.opening) {
        running = item.amount;
        from.add(item.amount);
        to.add(item.amount);
      } else if (item.kind == AssetChangeKind.closing) {
        from.add(item.amount);
        to.add(item.amount);
      } else {
        from.add(running);
        running += item.amount;
        to.add(running);
      }
      cumulative.add(running);
    }

    final levels = <int>[
      for (final item in items) item.amount,
      for (final v in cumulative) v,
      ...from,
      ...to,
    ];
    final minL = levels.reduce(math.min);
    final maxL = levels.reduce(math.max);
    final span = maxL - minL;
    final pad = span == 0
        ? math.max(1, minL.abs() ~/ 20 + 1)
        : math.max(1, (span * 0.08).ceil());
    final baseline = minL - pad;
    final top = maxL + pad;
    final plotTop = _topPad;
    final plotBottom = size.height - _bottomPad;
    double yOf(num value) {
      final ratio = (value - baseline) / (top - baseline);
      return plotBottom - ratio * (plotBottom - plotTop);
    }

    final slot = size.width / n;
    final barWidth = math.min(slot * 0.52, 28.0);

    // 底部基线
    final baselinePaint = Paint()
      ..color = connectorColor.withValues(alpha: 0.45)
      ..strokeWidth = 1;
    canvas.drawLine(
      Offset(0, plotBottom),
      Offset(size.width, plotBottom),
      baselinePaint,
    );

    // 连接线：前一条结束水平 → 后一条起始水平
    final connectorPaint = Paint()
      ..color = connectorColor
      ..strokeWidth = 1;
    for (var i = 0; i < n - 1; i++) {
      final level = cumulative[i];
      final y = yOf(level);
      final x1 = slot * (i + 0.5) + barWidth / 2;
      final x2 = slot * (i + 1.5) - barWidth / 2;
      _drawDashedLine(canvas, Offset(x1, y), Offset(x2, y), connectorPaint);
    }

    for (var i = 0; i < n; i++) {
      final item = items[i];
      final isLevel =
          item.kind == AssetChangeKind.opening ||
          item.kind == AssetChangeKind.closing;
      final startValue = isLevel ? baseline : from[i];
      final endValue = isLevel ? item.amount : to[i];
      final y1 = yOf(startValue);
      final y2 = yOf(endValue);
      final rectTop = math.min(y1, y2);
      final rectBottom = math.max(y1, y2);
      final barHeight = math.max(2.0, rectBottom - rectTop);
      final color = switch (item.kind) {
        AssetChangeKind.opening ||
        AssetChangeKind.closing => AssetChartColors.level,
        _ =>
          item.amount >= 0 ? XpSemanticColors.income : XpSemanticColors.expense,
      };
      final left = slot * (i + 0.5) - barWidth / 2;
      final rect = Rect.fromLTWH(left, rectTop, barWidth, barHeight);
      final paint = Paint()..color = color;
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(4)),
        paint,
      );

      // 条顶金额标签
      final label = masked
          ? '****'
          : isLevel
          ? '¥${formatCompactYuan(item.amount)}'
          : '${item.amount >= 0 ? '+' : '-'}'
                '¥${formatCompactYuan(item.amount.abs())}';
      final tp = _layoutText(
        label,
        valueStyle.copyWith(color: color),
        math.max(8, slot - 4),
      );
      tp.paint(
        canvas,
        Offset(
          slot * (i + 0.5) - tp.width / 2,
          math.max(0, rectTop - tp.height - 3),
        ),
      );

      // 底部名称标签
      final name = _shortLabel(item);
      final lp = _layoutText(name, labelStyle, math.max(8, slot - 2));
      lp.paint(canvas, Offset(slot * (i + 0.5) - lp.width / 2, plotBottom + 5));
    }
  }

  TextPainter _layoutText(String text, TextStyle style, double maxWidth) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
      textScaler: textScaler,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: maxWidth);
    return tp;
  }

  String _shortLabel(AssetChangeItem item) => switch (item.kind) {
    AssetChangeKind.opening => '期初',
    AssetChangeKind.closing => '期末',
    AssetChangeKind.income => '收入',
    AssetChangeKind.expense => '支出',
    AssetChangeKind.adjustment => '调整',
    AssetChangeKind.other => '其他',
    AssetChangeKind.investment => '投资',
  };

  void _drawDashedLine(Canvas canvas, Offset start, Offset end, Paint paint) {
    const dash = 3.0;
    const gap = 3.0;
    var x = start.dx;
    while (x < end.dx) {
      final xEnd = math.min(x + dash, end.dx);
      canvas.drawLine(Offset(x, start.dy), Offset(xEnd, end.dy), paint);
      x += dash + gap;
    }
  }

  @override
  bool shouldRepaint(covariant _WaterfallPainter old) {
    return old.items != items ||
        old.masked != masked ||
        old.valueStyle != valueStyle ||
        old.labelStyle != labelStyle ||
        old.connectorColor != connectorColor ||
        old.textScaler != textScaler;
  }
}
