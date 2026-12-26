import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;

import '../liquid_glass/glass_capture_host.dart';
import '../liquid_glass/glass_config.dart';
import '../liquid_glass/glass_program.dart';
import '../liquid_glass/liquid_glass_surface.dart';

/// 磨砂玻璃容器:固定白色高斯模糊(不随主题色变化)。
///
/// 内容(列表/卡片)从栏底穿过时透出模糊影像,形成磨砂质感。
/// 必须配合 [Scaffold.extendBody] / [Scaffold.extendBodyBehindAppBar]
/// 使用,否则栏下只有背景色,模糊无内容可透。
class XpFrostedContainer extends StatelessWidget {
  const XpFrostedContainer({
    super.key,
    this.child = const SizedBox.expand(),
    this.sigma = 15,
    this.alpha = 0.30,
  });

  /// 作为 AppBar 的磨砂底层时可省略(由 Positioned.fill 撑满)。
  final Widget child;

  /// 高斯模糊半径。
  final double sigma;

  /// 白色磨砂底的不透明度(叠在模糊内容之上,保证前景可读性)。
  final double alpha;

  @override
  Widget build(BuildContext context) {
    final surface = ColoredBox(
      color: Colors.white.withValues(alpha: alpha),
      child: child,
    );
    // 页面转场（整页缩放/位移）期间不建 BackdropFilter。
    //
    // 只看「本页进场」的 animation，不看 secondaryAnimation（本页被盖住 /
    // 返回）：被盖住/返回时本页已由 XpRouteSnapshot 冻成整页快照，快照捕获
    // 那一帧要拍的是带磨砂的真实外观——若按 secondaryAnimation 换成实底，
    // 快照里的标题栏就只剩页面底色，看起来就是「标题栏背景消失」。
    // 只有新页刚进场、整页处在 OpacityLayer 里采不到背景的那一段才兜底，
    // 且兜底色 = 白色磨砂 α 叠在页面底色上，与静止外观一致，不丢栏。
    final route = ModalRoute.of(context);
    final animation = route?.animation;
    if (animation == null) {
      return ClipRect(child: _blurred(surface));
    }
    final fallback = ColoredBox(
      color: Color.alphaBlend(
        Colors.white.withValues(alpha: alpha),
        Theme.of(context).scaffoldBackgroundColor,
      ),
      child: child,
    );
    return ClipRect(
      child: AnimatedBuilder(
        animation: animation,
        builder: (context, _) {
          return animation.isAnimating ? fallback : _blurred(surface);
        },
      ),
    );
  }

  Widget _blurred(Widget child) => BackdropFilter(
    filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
    blendMode: BlendMode.src,
    child: child,
  );
}

/// 磨砂/玻璃壳:把任意 [PreferredSizeWidget](通常是 [AppBar])包成栏目。
///
/// [glass] 非空时改用液态玻璃：有 [capture] 时走捕获着色器（带边缘折射），
/// 否则退回 `BackdropFilter` 表面（模糊 + 白雾 + 高光，不弯曲）。
class XpFrostedShell extends StatelessWidget implements PreferredSizeWidget {
  const XpFrostedShell({
    super.key,
    required this.child,
    this.glass,
    this.capture,
  });

  /// 原始栏(通常为 AppBar,须未显式指定不透明背景色)。
  final PreferredSizeWidget child;

  /// 非空时用液态玻璃表面代替磨砂（参数来自「液态玻璃」设置）。
  final GlassConfig? glass;

  /// 标题栏背后一条的捕获（有它才能做真正的边缘折射）。
  final GlassCaptureController? capture;

  @override
  Size get preferredSize => child.preferredSize;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final glassConfig = glass;
    final captureController = capture;
    return Stack(
      children: [
        Positioned.fill(
          child: glassConfig == null
              ? const XpFrostedContainer()
              : _AppBarGlassFill(
                  config: glassConfig,
                  capture: captureController,
                ),
        ),

        Theme(
          data: theme.copyWith(
            appBarTheme: theme.appBarTheme.copyWith(
              backgroundColor: Colors.transparent,
              surfaceTintColor: Colors.transparent,
              scrolledUnderElevation: 0,
              elevation: 0,
              systemOverlayStyle: theme.brightness == Brightness.dark
                  ? SystemUiOverlayStyle.light
                  : SystemUiOverlayStyle.dark,
            ),
          ),
          child: child,
        ),
      ],
    );
  }
}

/// 顶部标题栏的玻璃面：有捕获帧时走着色器（带边缘折射），否则液态玻璃表面。
///
/// 新页进场期间（本页 animation 在播、还没有捕获帧或整页在 OpacityLayer
/// 里采不到背景）用接近静止外观的叠色兜底，避免标题栏在转场中变成透明；
/// 被盖住 / 返回时本页走 XpRouteSnapshot 整页快照，这里照常画真实玻璃。
class _AppBarGlassFill extends StatelessWidget {
  const _AppBarGlassFill({required this.config, required this.capture});

  final GlassConfig config;
  final GlassCaptureController? capture;

  @override
  Widget build(BuildContext context) {
    final captureController = capture;
    final fallbackColor = Color.alphaBlend(
      Colors.white.withValues(
        alpha: (config.tint + 0.06).clamp(0.0, 1.0).toDouble(),
      ),
      Theme.of(context).scaffoldBackgroundColor,
    );
    final fallback = ColoredBox(color: fallbackColor);
    // 同 XpFrostedContainer：只看本页进场的 animation；被盖住/返回时本页
    // 走整页快照，捕获时要画真实玻璃（用上一帧捕获帧），不能换成实底。
    final route = ModalRoute.of(context);
    final animation = route?.animation;

    Widget surface(bool busy) {
      if (captureController != null) {
        return CustomPaint(
          painter: _AppBarGlassPainter(
            config: config,
            capture: captureController,
            topInset: MediaQuery.paddingOf(context).top,
            busy: busy,
            fallbackColor: fallbackColor,
          ),
        );
      }
      if (busy) return fallback;
      return LiquidGlassSurface(
        config: config,
        shape: const RoundedRectangleBorder(),
        minTint: 0,
      );
    }

    if (animation == null) return surface(false);
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) => surface(animation.isAnimating),
    );
  }
}

/// 标题栏玻璃：采样捕获到的「栏后一条」，做和底栏一致的边缘折射/色散/高光。
class _AppBarGlassPainter extends CustomPainter {
  _AppBarGlassPainter({
    required this.config,
    required this.capture,
    required this.topInset,
    this.busy = false,
    required this.fallbackColor,
  }) : super(repaint: capture.revision);

  final GlassConfig config;
  final GlassCaptureController capture;
  final double topInset;

  /// 本页进场动画进行中：不使用捕获帧，画叠色兜底。
  final bool busy;

  /// 转场 / 无捕获帧时的兜底颜色。
  final Color fallbackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final image = capture.image;
    final pageSize = capture.size;
    // 进场期间（或首帧捕获尚未发布）没有可用玻璃帧：画叠色兜底；
    // 直接 return 会让整条标题栏变成透明。
    if (busy || image == null || pageSize.isEmpty) {
      canvas.drawRect(Offset.zero & size, Paint()..color = fallbackColor);
      return;
    }
    final program = GlassProgram.program;
    if (program == null) {
      canvas.drawRect(Offset.zero & size, Paint()..color = fallbackColor);
      return;
    }
    final shader = program.fragmentShader();

    final refraction = config.refraction;
    // 和底栏同一套映射：用户可见 0..1 档，代码层按上限倍率放大
    // （折射 150%、色散 200%）；斜面宽度只跟随 0..1 档增长。
    final bevelRefraction = refraction.clamp(0.0, 1.0);
    final refractionPx = 22 * config.refractionStrength;
    final dispersionPx = 6 * config.dispersionStrength;

    void vec4(int index, double x, double y, double z, double w) {
      shader.setFloat(index, x);
      shader.setFloat(index + 1, y);
      shader.setFloat(index + 2, z);
      shader.setFloat(index + 3, w);
    }

    vec4(0, pageSize.width, pageSize.height, 0, 0);
    vec4(4, 0, 0, size.width, size.height);
    vec4(8, 0, 18 + 22 * bevelRefraction, refractionPx, dispersionPx);
    vec4(12, 1, 1, 1, config.tint);
    vec4(
      16,
      0.45 * GlassConfig.edgeHighlight,
      0.6 + 0.4 * GlassConfig.edgeHighlight,
      -0.35,
      -1.0,
    );
    vec4(20, 0, 0, 0, 0);
    vec4(24, 0, 0, 0, 0);
    vec4(28, 0, 0, 0, 0);
    vec4(32, 0, 0, 0, 90);
    vec4(36, 1.05, 1.02, 0, 1);
    vec4(40, (config.surfaceProfile / 100).clamp(0.0, 1.0), 0, 0, 0);
    vec4(44, config.surfaceReflection, config.reflectionRange, 0, 0);

    shader.setImageSampler(0, image);
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(covariant _AppBarGlassPainter oldDelegate) =>
      oldDelegate.capture != capture ||
      oldDelegate.config != config ||
      oldDelegate.busy != busy ||
      oldDelegate.fallbackColor != fallbackColor;
}
