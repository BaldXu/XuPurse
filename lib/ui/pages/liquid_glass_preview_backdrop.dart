import 'package:flutter/material.dart';

/// 预览背景场景高度（dp）；比预览卡高，供设置页上下拖动。
const double kLiquidGlassPreviewSceneHeight = 620;

/// 液态玻璃设置页的展示背景：流动彩带 + 散落图标。
///
/// 彩带是矢量绘制的，不依赖图片资源；整幅场景先画好，再由父级用
/// [Positioned] 上下平移，所以拖动时只移动图层，不重复栅格化彩带。
/// 图标是普通 widget，尺寸/颜色/角度都可控，捕获层会把它们一起烘进
/// 玻璃采样图。
class LiquidGlassPreviewBackdrop extends StatelessWidget {
  const LiquidGlassPreviewBackdrop({super.key, required this.offset});

  final double offset;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        return ClipRect(
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: 0,
                top: -offset,
                width: width,
                height: kLiquidGlassPreviewSceneHeight,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    const Positioned.fill(
                      child: CustomPaint(painter: _RibbonPainter()),
                    ),
                    ..._scatter(width),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  List<Widget> _scatter(double w) {
    return [
      _plain(Icons.receipt_long, w * 0.50, 46, 18, -0.12, 0.30),
      _plain(Icons.music_note, w * 0.84, 74, 20, 0.15, 0.34),
      _badge(
        Icons.account_balance_wallet,
        w * 0.20,
        112,
        38,
        -0.08,
        const Color(0xFF4F7DF3),
      ),
      _plain(Icons.savings_outlined, w * 0.66, 138, 22, 0.10, 0.32),
      _plain(Icons.person_outline, w * 0.90, 150, 16, 0.05, 0.20),
      _plain(Icons.headphones, w * 0.24, 300, 20, 0.12, 0.32),
      _badge(Icons.pie_chart, w * 0.74, 320, 40, 0.08, const Color(0xFFF26B5E)),
      _plain(Icons.train_outlined, w * 0.52, 356, 18, -0.10, 0.30),
      _plain(Icons.shopping_bag_outlined, w * 0.12, 400, 20, 0.10, 0.32),
      _badge(
        Icons.local_cafe,
        w * 0.34,
        420,
        36,
        -0.06,
        const Color(0xFF2FAE9A),
      ),
      _plain(Icons.menu_book_outlined, w * 0.86, 440, 18, 0.20, 0.30),
      _plain(Icons.star_outline, w * 0.60, 486, 22, -0.15, 0.34),
      _plain(Icons.cloud_outlined, w * 0.20, 520, 20, 0.10, 0.28),
      _badge(
        Icons.photo_camera,
        w * 0.78,
        548,
        38,
        0.12,
        const Color(0xFF7C6CFF),
      ),
      _plain(Icons.favorite_border, w * 0.46, 582, 18, -0.20, 0.30),
    ];
  }

  Widget _plain(
    IconData icon,
    double x,
    double y,
    double size,
    double angle,
    double alpha,
  ) {
    return Positioned(
      left: x - size / 2,
      top: y - size / 2,
      child: Transform.rotate(
        angle: angle,
        child: Icon(
          icon,
          size: size,
          color: const Color(0xFF26324A).withValues(alpha: alpha),
        ),
      ),
    );
  }

  Widget _badge(
    IconData icon,
    double x,
    double y,
    double size,
    double angle,
    Color tint,
  ) {
    return Positioned(
      left: x - size / 2,
      top: y - size / 2,
      child: Transform.rotate(
        angle: angle,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.55),
            borderRadius: BorderRadius.circular(size * 0.28),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.75),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF5E6B8A).withValues(alpha: 0.18),
                blurRadius: 9,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Icon(
            icon,
            size: size * 0.52,
            color: tint.withValues(alpha: 0.9),
          ),
        ),
      ),
    );
  }
}

class _RibbonPainter extends CustomPainter {
  const _RibbonPainter();

  static const Color _ink = Color(0xFF26324A);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) {
      return;
    }
    final w = size.width;
    final base = Offset.zero & size;
    canvas.drawRect(
      base,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFF9F7FD), Color(0xFFE9EDFA), Color(0xFFDDE3F6)],
          stops: [0, 0.55, 1],
        ).createShader(base),
    );

    _glow(
      canvas,
      Offset(w * 0.78, size.height * 0.22),
      w * 0.55,
      const Color(0x558FB8FF),
    );
    _glow(
      canvas,
      Offset(w * 0.18, size.height * 0.72),
      w * 0.50,
      const Color(0x447DE8E0),
    );
    _glow(
      canvas,
      Offset(w * 0.92, size.height * 0.55),
      w * 0.45,
      const Color(0x44FF9A8B),
    );

    _ribbon(
      canvas,
      w,
      top: [
        const Offset(-40, -80),
        Offset(w * 0.22, -30),
        Offset(w * 0.58, 90),
        Offset(w + 40, 130),
      ],
      bottom: [
        Offset(w + 40, 240),
        Offset(w * 0.58, 200),
        Offset(w * 0.22, 80),
        const Offset(-40, 40),
      ],
      a: const Color(0xFF7DE8E0),
      b: const Color(0xFF8FB8FF),
      alpha: 0.50,
      blur: 18,
    );
    _ribbon(
      canvas,
      w,
      top: [
        Offset(w + 40, -60),
        Offset(w * 0.72, 40),
        Offset(w * 0.42, 110),
        const Offset(-40, 200),
      ],
      bottom: [
        const Offset(-40, 290),
        Offset(w * 0.42, 215),
        Offset(w * 0.72, 165),
        Offset(w + 40, 70),
      ],
      a: const Color(0xFF9B8CFF),
      b: const Color(0xFFC7A6FF),
      alpha: 0.42,
      blur: 22,
    );
    _ribbon(
      canvas,
      w,
      top: [
        const Offset(-40, 110),
        Offset(w * 0.28, 150),
        Offset(w * 0.62, 270),
        Offset(w + 40, 250),
      ],
      bottom: [
        Offset(w + 40, 350),
        Offset(w * 0.62, 360),
        Offset(w * 0.28, 245),
        const Offset(-40, 205),
      ],
      a: const Color(0xFF8FB8FF),
      b: const Color(0xFF9B8CFF),
      alpha: 0.38,
      blur: 22,
    );
    _ribbon(
      canvas,
      w,
      top: [
        Offset(w + 40, 120),
        Offset(w * 0.78, 250),
        Offset(w * 0.54, 330),
        const Offset(-40, 380),
      ],
      bottom: [
        const Offset(-40, 450),
        Offset(w * 0.54, 400),
        Offset(w * 0.78, 330),
        Offset(w + 40, 190),
      ],
      a: const Color(0xFFFF9A8B),
      b: const Color(0xFFFFC2A8),
      alpha: 0.42,
      blur: 20,
    );
    _ribbon(
      canvas,
      w,
      top: [
        const Offset(-40, 470),
        Offset(w * 0.30, 425),
        Offset(w * 0.64, 520),
        Offset(w + 40, 500),
      ],
      bottom: [
        Offset(w + 40, 600),
        Offset(w * 0.64, 615),
        Offset(w * 0.30, 520),
        const Offset(-40, 570),
      ],
      a: const Color(0xFFA7F3D0),
      b: const Color(0xFF7DE8E0),
      alpha: 0.36,
      blur: 24,
    );

    _hairline(canvas, [
      const Offset(-20, 60),
      Offset(w * 0.35, 140),
      Offset(w * 0.72, 120),
      Offset(w + 20, 40),
    ]);
    _hairline(canvas, [
      const Offset(-20, 360),
      Offset(w * 0.30, 300),
      Offset(w * 0.66, 360),
      Offset(w + 20, 420),
    ]);
    _hairline(canvas, [
      const Offset(-20, 540),
      Offset(w * 0.40, 500),
      Offset(w * 0.80, 560),
      Offset(w + 20, 520),
    ]);
  }

  void _glow(Canvas canvas, Offset center, double radius, Color color) {
    final rect = Rect.fromCircle(center: center, radius: radius);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          colors: [color, color.withValues(alpha: 0)],
        ).createShader(rect),
    );
  }

  void _ribbon(
    Canvas canvas,
    double w, {
    required List<Offset> top,
    required List<Offset> bottom,
    required Color a,
    required Color b,
    required double alpha,
    required double blur,
  }) {
    final path = Path()
      ..moveTo(top[0].dx, top[0].dy)
      ..cubicTo(
        top[1].dx,
        top[1].dy,
        top[2].dx,
        top[2].dy,
        top[3].dx,
        top[3].dy,
      )
      ..lineTo(bottom[0].dx, bottom[0].dy)
      ..cubicTo(
        bottom[1].dx,
        bottom[1].dy,
        bottom[2].dx,
        bottom[2].dy,
        bottom[3].dx,
        bottom[3].dy,
      )
      ..close();

    var minY = top.first.dy;
    var maxY = top.first.dy;
    for (final point in [...top, ...bottom]) {
      if (point.dy < minY) minY = point.dy;
      if (point.dy > maxY) maxY = point.dy;
    }
    final bounds = Rect.fromLTRB(0, minY, w, maxY);
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            a.withValues(alpha: alpha * 0.25),
            a.withValues(alpha: alpha),
            b.withValues(alpha: alpha * 0.8),
            b.withValues(alpha: alpha * 0.1),
          ],
          stops: const [0, 0.28, 0.72, 1],
        ).createShader(bounds)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, blur),
    );

    // 上缘的细高光，模拟彩带的转折面。
    canvas.drawPath(
      Path()
        ..moveTo(top[0].dx, top[0].dy)
        ..cubicTo(
          top[1].dx,
          top[1].dy,
          top[2].dx,
          top[2].dy,
          top[3].dx,
          top[3].dy,
        ),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.42)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
    );
  }

  void _hairline(Canvas canvas, List<Offset> points) {
    final path = Path()
      ..moveTo(points[0].dx, points[0].dy)
      ..cubicTo(
        points[1].dx,
        points[1].dy,
        points[2].dx,
        points[2].dy,
        points[3].dx,
        points[3].dy,
      );
    canvas.drawPath(
      path,
      Paint()
        ..color = _ink.withValues(alpha: 0.16)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(covariant _RibbonPainter oldDelegate) => false;
}
