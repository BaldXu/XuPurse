import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import 'glass_config.dart';

/// 液态玻璃二级表面：顶部标题栏、卡片这类「磨砂」表面的玻璃化版本。
///
/// 和底栏共用同一份 [GlassConfig]（模糊 / 白雾 / 高光），区别是这里没有
/// 逐帧捕获的背景图，所以不做折射/色散，只保留模糊 + 白雾 + 顶部反光 +
/// 描边，观感上比底栏「平」，但和底栏的质感是一套的。
class LiquidGlassSurface extends StatelessWidget {
  const LiquidGlassSurface({
    super.key,
    required this.config,
    required this.shape,
    this.child,
    this.minTint = 0,
    this.tintColor,
    this.blend = BlendMode.src,
    this.enableBlur = true,
  });

  final GlassConfig config;

  /// 表面形状（AppBar 用直角矩形，卡片用卡片自身的 ShapeBorder）。
  final ShapeBorder shape;

  final Widget? child;

  /// 白雾下限：卡片/标题栏需要保证前景可读性，不能像底栏那么透。
  final double minTint;

  /// 玻璃底色，默认白色；卡片传主题卡色即可保留卡片颜色。
  final Color? tintColor;

  /// 与背景的混合方式：栏用 src（替换背景），卡片用 srcOver（叠加）。
  final BlendMode blend;

  /// 是否使用 BackdropFilter 模糊；卡片关掉它，避免逐卡滤镜在 Impeller 上
  /// 把整页压暗。
  final bool enableBlur;

  @override
  Widget build(BuildContext context) {
    final tint = config.tint.clamp(0.0, 0.85).toDouble();
    final sigma = config.blur.clamp(0.0, 30.0).toDouble();
    final alpha = tint < minTint ? minTint : tint;
    final highlight = config.highlight.clamp(0.0, 1.0);
    final radius = _radiusOf(shape);
    final surface = DecoratedBox(
          decoration: BoxDecoration(
            color: (tintColor ?? Colors.white).withValues(alpha: alpha),
            borderRadius: radius,
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.white.withValues(alpha: 0.10 * highlight),
                Colors.transparent,
              ],
            ),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.45 * highlight),
              width: 1.5,
            ),
          ),
      child: child ?? const SizedBox.expand(),
    );
    final withRim = Stack(
      fit: StackFit.passthrough,
      children: [surface, Positioned.fill(child: IgnorePointer(child: CustomPaint(painter: _ChromaticRimPainter(shape: shape, strength: highlight))))],
    );
    // σ 为 0 时不能走 BackdropFilter（Impeller 上 0σ 会把整层压黑），
    // 直接画表面层。
    if (!enableBlur || sigma < 0.4) {
      return ClipPath(
        clipper: ShapeBorderClipper(shape: shape),
        child: withRim,
      );
    }
    return ClipPath(
      clipper: ShapeBorderClipper(shape: shape),
      child: BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: sigma,
          sigmaY: sigma,
          tileMode: TileMode.clamp,
        ),
        blendMode: blend,
        child: withRim,
      ),
    );
  }

  static BorderRadius? _radiusOf(ShapeBorder shape) {
    final geometry = switch (shape) {
      RoundedRectangleBorder(:final borderRadius) => borderRadius,
      RoundedSuperellipseBorder(:final borderRadius) => borderRadius,
      _ => null,
    };
    if (geometry is BorderRadius) {
      return geometry;
    }
    if (geometry is BorderRadiusDirectional) {
      return geometry.resolve(TextDirection.ltr);
    }
    return null;
  }
}
/// 边缘色散：用青/品红扫掠渐变描一圈极细的边，模拟玻璃边缘的色差。
class _ChromaticRimPainter extends CustomPainter {
  _ChromaticRimPainter({required this.shape, required this.strength});

  final ShapeBorder shape;
  final double strength;

  @override
  void paint(Canvas canvas, Size size) {
    if (strength <= 0.01) {
      return;
    }
    final rect = Offset.zero & size;
    final path = shape.getOuterPath(rect);
    final shader = const SweepGradient(
      colors: [
        Color(0x7000E5FF),
        Color(0x70FF4FD8),
        Color(0x70FFD166),
        Color(0x7000E5FF),
      ],
    ).createShader(rect);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0
        ..shader = shader
        ..color = Colors.white.withValues(alpha: 0.4 * strength),
    );
  }

  @override
  bool shouldRepaint(covariant _ChromaticRimPainter oldDelegate) =>
      oldDelegate.shape != shape || oldDelegate.strength != strength;
}