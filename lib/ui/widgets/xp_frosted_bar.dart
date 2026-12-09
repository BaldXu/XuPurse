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
    // 转场时整棵路由被 Transform 包裹，滤镜的背板不再只是「栏后一条」；
    // 一旦页面上还有逐帧合成的玻璃层（液态玻璃底栏的 GlassCaptureHost 会在
    // 合成阶段 toImageSync 把这一帧提前拍平），BackdropFilter(BlendMode.src)
    // 就会把整页替换成模糊副本——表现为二级页返回一级页时整屏闪一下
    // （2026-12-07 真机抓帧定位：液态玻璃底栏 + 磨砂标题栏同时开才复现）。
    // 转场只有 400ms，且磨砂栏下基本是页面底色，这期间退化成纯半透明白
    // 肉眼无差，转场结束立刻挂回模糊。
    final route = ModalRoute.of(context);
    final animation = route?.animation;
    final secondaryAnimation = route?.secondaryAnimation;
    return ClipRect(
      child: animation == null
          ? _blurred(surface)
          : AnimatedBuilder(
              animation: secondaryAnimation == null
                  ? animation
                  : Listenable.merge([animation, secondaryAnimation]),
              child: surface,
              builder: (context, child) {
                final busy =
                    animation.isAnimating ||
                    (secondaryAnimation?.isAnimating ?? false);
                return busy ? child! : _blurred(child!);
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
              : captureController != null
              ? CustomPaint(
                  painter: _AppBarGlassPainter(
                    config: glassConfig,
                    capture: captureController,
                    topInset: MediaQuery.paddingOf(context).top,
                  ),
                )
              : LiquidGlassSurface(
                  config: glassConfig,
                  shape: const RoundedRectangleBorder(),
                  minTint: 0,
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

/// 标题栏玻璃：采样捕获到的「栏后一条」，做和底栏一致的边缘折射/色散/高光。
class _AppBarGlassPainter extends CustomPainter {
  _AppBarGlassPainter({
    required this.config,
    required this.capture,
    required this.topInset,
  }) : super(repaint: capture.revision);

  final GlassConfig config;
  final GlassCaptureController capture;
  final double topInset;

  @override
  void paint(Canvas canvas, Size size) {
    final image = capture.image;
    final pageSize = capture.size;
    if (image == null || pageSize.isEmpty) {
      return;
    }
    final program = GlassProgram.program;
    if (program == null) {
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
      oldDelegate.capture != capture || oldDelegate.config != config;
}
