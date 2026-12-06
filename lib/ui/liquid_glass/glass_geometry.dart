import 'dart:math' as math;
import 'dart:ui';

/// 悬浮胶囊导航栏的几何计算（纯函数，便于单测）。
class GlassNavGeometry {
  const GlassNavGeometry({
    required this.screen,
    required this.count,
    required this.barLeft,
    required this.barTop,
    required this.barWidth,
    required this.barHeight,
    required this.padding,
    required this.pitch,
    required this.lensWidth,
    required this.lensHeight,
  });

  factory GlassNavGeometry.resolve({
    required Size screen,
    required double safeBottom,
    required int count,
  }) {
    const sideMargin = 16.0;
    const bottomMargin = 16.0;
    const barHeight = 68.0;
    const padding = 5.0;

    final barWidth = math.max(
      220.0,
      math.min(420.0, screen.width - sideMargin * 2),
    );
    final barLeft = (screen.width - barWidth) / 2;
    final barTop = screen.height - safeBottom - bottomMargin - barHeight;
    final pitch = (barWidth - padding * 2) / math.max(count, 1);

    return GlassNavGeometry(
      screen: screen,
      count: count,
      barLeft: barLeft,
      barTop: barTop,
      barWidth: barWidth,
      barHeight: barHeight,
      padding: padding,
      pitch: pitch,
      lensWidth: pitch - 4,
      lensHeight: barHeight - 12,
    );
  }

  /// 正式底栏用：只给宽度，自己算出一条固定在屏幕底部的条带高度。
  ///
  /// 放进 `Scaffold.bottomNavigationBar` 时高度必须由组件自己决定，
  /// 不能依赖父级给的 `maxHeight`（那里是无界的）。
  factory GlassNavGeometry.strip({
    required double width,
    required double safeBottom,
    required int count,
  }) {
    const sideMargin = 16.0;
    const bottomMargin = 16.0;
    const barHeight = 68.0;
    const padding = 5.0;
    const topPad = 8.0;

    final barWidth = math.max(
      220.0,
      math.min(420.0, width - sideMargin * 2),
    );
    final barLeft = (width - barWidth) / 2;
    final stripHeight = topPad + barHeight + bottomMargin + safeBottom;
    final pitch = (barWidth - padding * 2) / math.max(count, 1);

    return GlassNavGeometry(
      screen: Size(width, stripHeight),
      count: count,
      barLeft: barLeft,
      barTop: topPad,
      barWidth: barWidth,
      barHeight: barHeight,
      padding: padding,
      pitch: pitch,
      lensWidth: pitch - 4,
      lensHeight: barHeight - 12,
    );
  }

  /// 条带总高度（含底部安全区）。
  double get stripHeight => screen.height;

  final Size screen;
  final int count;
  final double barLeft;
  final double barTop;
  final double barWidth;
  final double barHeight;
  final double padding;
  final double pitch;
  final double lensWidth;
  final double lensHeight;

  Rect get barRect => Rect.fromLTWH(barLeft, barTop, barWidth, barHeight);

  /// 把导航栏内的横向坐标映射成小数 tab 位置（0..count-1，越界走橡皮筋）。
  double positionAt(double dx) {
    final raw = (dx - barLeft - padding) / math.max(pitch, 1) - 0.5;
    final last = math.max(count - 1, 0);
    if (raw < 0) {
      return _rubberBand(raw, 0.35);
    }
    if (raw > last) {
      return last + _rubberBand(raw - last, 0.35);
    }
    return raw;
  }

  int indexAt(double position) => position.round().clamp(0, math.max(count - 1, 0));

  /// 镜片矩形：随 [lift] 略微放大，随 [stretch] 横向拉伸、纵向压扁。
  Rect lensRect({
    required double position,
    required double stretch,
    required double lift,
  }) {
    final grow = 16.0 * lift;
    final width = (lensWidth + grow) * (1 + stretch);
    final height = (lensHeight + grow) * (1 - stretch * 0.8);
    final centerX = barLeft + padding + (position + 0.5) * pitch;
    final centerY = barTop + barHeight / 2;
    return Rect.fromCenter(
      center: Offset(centerX, centerY),
      width: math.max(width, 1),
      height: math.max(height, 1),
    );
  }

  static double _rubberBand(double overshoot, double limit) {
    final pull = 1 - 1 / (overshoot.abs() * 0.55 / limit + 1);
    return limit * pull * overshoot.sign;
  }
}
