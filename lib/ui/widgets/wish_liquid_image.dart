import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/amount.dart';
import '../../state/providers.dart';
import '../tokens/design_tokens.dart';

/// 愿望封面：灰度底层 + 原始彩色层，彩色从底部按进度向上「液面」生长。
///
/// 细节：
/// - 两层使用同一份 `Uint8List`、同样的 [BoxFit.contain] 与约束，避免错位；
/// - 液面用连续正弦叠加的裁剪路径，带轻微上下浮动和柔和边缘高光；
/// - 进度变化走 800ms 缓动，0% 全灰、100% 全彩并淡出液面；
/// - 波浪控制器可外部共享（列表页一只控制器驱动多张卡），页面不可见时
///   由 TickerMode / 生命周期自动暂停，不空转。
class WishLiquidImage extends StatefulWidget {
  const WishLiquidImage({
    super.key,
    required this.progress,
    this.imageBytes,
    this.wave,
    this.animate = true,
    this.borderRadius = BorderRadius.zero,
    this.cacheWidth = 900,
  });

  /// 0..1；超过范围会被钳制。
  final double progress;

  /// 图片字节；null 时使用统一占位视觉（也带简化液面效果）。
  final Uint8List? imageBytes;

  /// 外部共享波浪（0..1 循环）；null 时组件自己创建并管理。
  final Animation<double>? wave;

  /// 关闭后不启动任何动画，用于报告静态封面 / reduce-motion。
  final bool animate;

  final BorderRadiusGeometry borderRadius;

  /// 解码宽度上限：列表小图降一档，详情/报告保留清晰度。
  final int cacheWidth;

  @override
  State<WishLiquidImage> createState() => _WishLiquidImageState();
}

class _WishLiquidImageState extends State<WishLiquidImage>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _progressController;
  AnimationController? _ownWave;
  late Animation<double> _wave;

  late double _from;
  late double _to;

  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _from = widget.progress.clamp(0.0, 1.0);
    _to = _from;
    _progressController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
      value: 1,
    );
    _setupWave();
  }

  void _setupWave() {
    final external = widget.wave;
    if (external != null) {
      _wave = external;
      return;
    }
    final own = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    );
    _ownWave = own;
    _wave = own;
    if (_canAnimate() && _isPartial(_to)) own.repeat();
  }

  bool _isPartial(double p) => p > 0.001 && p < 0.999;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion != _reduceMotion) {
      _reduceMotion = reduceMotion;
      if (_reduceMotion) {
        _ownWave?.stop();
        _progressController.value = 1;
      } else if (_ownWave != null &&
          !_ownWave!.isAnimating &&
          _isPartial(_to)) {
        _ownWave!.repeat();
      }
    }
    if (_reduceMotion) _ownWave?.stop();
  }

  bool _canAnimate() => !_reduceMotion && widget.animate;

  @override
  void didUpdateWidget(WishLiquidImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    final next = widget.progress.clamp(0.0, 1.0);
    if (next != _to) {
      _from = _displayedProgress;
      _to = next;
      if (_canAnimate()) {
        _progressController.forward(from: 0);
      } else {
        _progressController.value = 1;
      }
    }
    if (!_canAnimate()) {
      // 运行中关闭动画（减少动态 / 不可见静态封面）时直接落到目标进度，
      // 不让进度停在半路。
      _progressController.value = 1;
    }
    if (!identical(widget.wave, oldWidget.wave)) {
      _ownWave?.stop();
      _ownWave?.dispose();
      _ownWave = null;
      _setupWave();
    }
    final own = _ownWave;
    if (own != null) {
      if (_canAnimate() && _isPartial(_to)) {
        if (!own.isAnimating) own.repeat();
      } else if (own.isAnimating) {
        own.stop();
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final own = _ownWave;
    if (own == null) return;
    if (state == AppLifecycleState.resumed) {
      if (_canAnimate() && _isPartial(_to) && !own.isAnimating) own.repeat();
    } else {
      own.stop();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _progressController.dispose();
    _ownWave?.dispose();
    super.dispose();
  }

  double get _displayedProgress {
    final p =
        _from +
        (_to - _from) * XpMotion.pageCurve.transform(_progressController.value);
    return p.clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // 波浪只重绘这张图，不带着卡片上的文字/进度条一起重绘。
    return RepaintBoundary(
      child: ClipRRect(
        borderRadius: widget.borderRadius,
        child: ColoredBox(
          color: scheme.surfaceContainerHighest,
          child: Stack(
            fit: StackFit.expand,
            children: [
              // 底层：灰度。
              RepaintBoundary(
                child: ColorFiltered(
                  colorFilter: const ColorFilter.matrix(_greyscale),
                  child: _imageLayer(context, colored: false),
                ),
              ),
              // 上层：原始彩色，只显示液面以下区域。
              // 进度到位（0% / 100%）时不再订阅波浪，列表里大量完成项不会逐帧重建。
              AnimatedBuilder(
                animation: _progressController,
                child: RepaintBoundary(
                  child: _imageLayer(context, colored: true),
                ),
                builder: (context, child) {
                  final p = _displayedProgress;
                  if (p <= 0.001) return const SizedBox.shrink();
                  if (p >= 0.999) return child!;
                  if (!_canAnimate()) {
                    // 减少动态 / 静态封面：保留液面形状，但不订阅持续波浪。
                    return ClipPath(
                      clipper: _LiquidClipper(progress: p, phase: 0),
                      child: child!,
                    );
                  }
                  return AnimatedBuilder(
                    animation: _wave,
                    child: child,
                    builder: (context, waveChild) => ClipPath(
                      clipper: _LiquidClipper(
                        progress: _displayedProgress,
                        phase: _wave.value * math.pi * 2,
                      ),
                      child: waveChild!,
                    ),
                  );
                },
              ),
              // 液面边缘高光：极轻，只在 0<p<1 且动画开启时出现。
              IgnorePointer(
                child: AnimatedBuilder(
                  animation: _progressController,
                  builder: (context, _) {
                    final p = _displayedProgress;
                    if (p <= 0.01 ||
                        p >= 0.99 ||
                        _reduceMotion ||
                        !widget.animate) {
                      return const SizedBox.shrink();
                    }
                    return AnimatedBuilder(
                      animation: _wave,
                      builder: (context, _) => CustomPaint(
                        painter: _SurfaceHighlightPainter(
                          progress: _displayedProgress,
                          phase: _wave.value * math.pi * 2,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _imageLayer(BuildContext context, {required bool colored}) {
    final bytes = widget.imageBytes;
    if (bytes == null) {
      return _WishPlaceholder(colored: colored);
    }
    return Image.memory(
      bytes,
      fit: BoxFit.contain,
      gaplessPlayback: true,
      filterQuality: FilterQuality.medium,
      cacheWidth: widget.cacheWidth,
      errorBuilder: (_, _, _) => _WishPlaceholder(colored: colored),
    );
  }
}

const List<double> _greyscale = <double>[
  0.2126,
  0.7152,
  0.0722,
  0,
  0,
  0.2126,
  0.7152,
  0.0722,
  0,
  0,
  0.2126,
  0.7152,
  0.0722,
  0,
  0,
  0,
  0,
  0,
  1,
  0,
];

/// 统一占位视觉：上层彩色版用主题色渐变，和下层灰度/中性版形状一致。
class _WishPlaceholder extends StatelessWidget {
  const _WishPlaceholder({required this.colored});

  final bool colored;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final gradient = colored
        ? LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              scheme.primary.withValues(alpha: 0.55),
              scheme.tertiary.withValues(alpha: 0.40),
            ],
          )
        : LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              scheme.surfaceContainerHighest,
              scheme.surface.withValues(alpha: 0.9),
            ],
          );
    final iconColor = colored
        ? Colors.white.withValues(alpha: 0.85)
        : scheme.onSurfaceVariant.withValues(alpha: 0.36);
    return DecoratedBox(
      decoration: BoxDecoration(gradient: gradient),
      child: Center(
        child: Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: (colored ? Colors.white : scheme.surface).withValues(
              alpha: colored ? 0.14 : 0.45,
            ),
          ),
          child: Icon(Icons.auto_awesome_outlined, size: 30, color: iconColor),
        ),
      ),
    );
  }
}

/// 液面裁剪路径：不同频率/相位的正弦叠加，避免机械的单一波浪。
class _LiquidClipper extends CustomClipper<Path> {
  const _LiquidClipper({required this.progress, required this.phase});

  final double progress;
  final double phase;

  @override
  Path getClip(Size size) => _liquidPath(size, progress, phase);

  @override
  bool shouldReclip(_LiquidClipper oldClipper) =>
      oldClipper.progress != progress || oldClipper.phase != phase;
}

Path _liquidPath(Size size, double progress, double phase) {
  final w = size.width;
  final h = size.height;
  final p = progress.clamp(0.0, 1.0);
  final envelope = math.sin(math.pi * p).clamp(0.0, 1.0);
  final base = h * (1 - p);
  // 缓慢的上下呼吸 + 细微波幅；靠近 0/100% 时液面自动收敛。
  final bob = math.sin(phase) * 1.6 * envelope;
  final amp = 2.4 * envelope;
  const segments = 28;
  final path = Path()..moveTo(0, h);
  for (var i = 0; i <= segments; i++) {
    final t = i / segments;
    final x = w * t;
    final y =
        base +
        bob +
        math.sin(t * math.pi * 3.0 + phase) * amp +
        math.sin(t * math.pi * 1.4 - phase * 0.72 + 1.2) * amp * 0.42;
    path.lineTo(x, y);
  }
  path
    ..lineTo(w, h)
    ..close();
  return path;
}

/// 液面高光：极细的白/主题色半透明线，只增强水面立体感。
class _SurfaceHighlightPainter extends CustomPainter {
  const _SurfaceHighlightPainter({required this.progress, required this.phase});

  final double progress;
  final double phase;

  @override
  void paint(Canvas canvas, Size size) {
    final p = progress.clamp(0.0, 1.0);
    final envelope = math.sin(math.pi * p).clamp(0.0, 1.0);
    if (envelope < 0.02) return;
    final h = size.height;
    final w = size.width;
    final base = h * (1 - p);
    final bob = math.sin(phase) * 1.6 * envelope;
    final amp = 2.4 * envelope;
    final path = Path();
    for (var i = 0; i <= 28; i++) {
      final t = i / 28;
      final x = w * t;
      final y =
          base +
          bob +
          math.sin(t * math.pi * 3.0 + phase) * amp +
          math.sin(t * math.pi * 1.4 - phase * 0.72 + 1.2) * amp * 0.42;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..color = Colors.white.withValues(alpha: 0.30 * envelope)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 0.8);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_SurfaceHighlightPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.phase != phase;
}

/// 根据数据库里的相对路径加载图片，再交给 [WishLiquidImage]。
///
/// 文件缺失/恢复备份后不存在时返回 null → 组件自动显示占位图。
class WishImageByPath extends ConsumerWidget {
  const WishImageByPath({
    super.key,
    required this.path,
    required this.progress,
    this.wave,
    this.animate = true,
    this.borderRadius = BorderRadius.zero,
    this.cacheWidth = 900,
  });

  final String? path;
  final double progress;
  final Animation<double>? wave;
  final bool animate;
  final BorderRadiusGeometry borderRadius;
  final int cacheWidth;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final file = path;
    if (file == null || file.isEmpty) {
      return WishLiquidImage(
        progress: progress,
        wave: wave,
        animate: animate,
        borderRadius: borderRadius,
        cacheWidth: cacheWidth,
      );
    }
    final bytes = ref.watch(wishImageBytesProvider(file)).valueOrNull;
    return WishLiquidImage(
      progress: progress,
      imageBytes: bytes,
      wave: wave,
      animate: animate,
      borderRadius: borderRadius,
      cacheWidth: cacheWidth,
    );
  }
}

/// 金额数字平滑滚动（不改变金额本身，仅动画展示值）。
class WishAnimatedAmount extends StatefulWidget {
  const WishAnimatedAmount({
    super.key,
    required this.amount,
    this.style,
    this.prefix = '¥',
  });

  final int amount;
  final TextStyle? style;
  final String prefix;

  @override
  State<WishAnimatedAmount> createState() => _WishAnimatedAmountState();
}

class _WishAnimatedAmountState extends State<WishAnimatedAmount>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late double _from;
  late double _to;

  @override
  void initState() {
    super.initState();
    _from = widget.amount.toDouble();
    _to = _from;
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
      value: 1,
    );
  }

  @override
  void didUpdateWidget(WishAnimatedAmount oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.amount == oldWidget.amount) return;
    final value = _from + (_to - _from) * _controller.value;
    _from = value;
    _to = widget.amount.toDouble();
    final reduce = MediaQuery.disableAnimationsOf(context);
    if (reduce) {
      _controller.value = 1;
    } else {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final v =
            _from +
            (_to - _from) * XpMotion.easeOut.transform(_controller.value);
        final style = widget.style;
        return Text(
          '${widget.prefix}${formatYuan(v.round())}',
          style: style?.copyWith(
            fontFamily: kAmountFontFamily,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        );
      },
    );
  }
}
