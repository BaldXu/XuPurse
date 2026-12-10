import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'glass_capture_host.dart';
import 'glass_config.dart';
import 'glass_geometry.dart';
import 'glass_program.dart';
import 'glass_spring.dart';
import '../tokens/design_tokens.dart';
import '../widgets/xp_frosted_bar.dart';

/// 一个导航项。
@immutable
class LiquidGlassNavItem {
  const LiquidGlassNavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    this.showDot = false,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;

  /// 图标右上角的未读红点。画在图标框外、**不参与布局**，因此胶囊的
  /// 测量/几何/镜面放大副本都不受影响（沿用同一 child，自动带上红点）。
  final bool showDot;
}

/// 悬浮底栏（正式版）。
///
/// 渲染分四档：
/// - 捕获层可用（移动端）：`GlassCaptureHost` 每帧在合成阶段把底栏背后一条
///   重画成已模糊的离屏图，本组件用 [GlassProgram] 采样它，做折射/色散/高光；
/// - Web / 无着色器：退化为 `BackdropFilter` + 白雾 + 描边高光，不弯曲；
/// - 关闭液态玻璃总开关：**保持同一胶囊形态**，退化为磨砂胶囊
///   （`XpFrostedContainer`，固定白色高斯模糊，与全站磨砂栏同款）。
///   注意别再退化成实心胶囊或横条导航栏——那会让「悬浮 + 关闭」变成另一种栏。
///
/// 交互：点击/按住拖动跟手、松手按速度投影吸附、边界橡皮筋、跨 tab 触感，
/// 页面切换只通过 [onIndexChanged] 通知，拖动过程中不重建页面。
class LiquidGlassNavBar extends StatefulWidget {
  const LiquidGlassNavBar({
    super.key,
    required this.config,
    required this.index,
    required this.onIndexChanged,
    required this.items,
    this.safeBottom,
    this.capture,
  });

  final GlassConfig config;
  final int index;
  final ValueChanged<int> onIndexChanged;
  final List<LiquidGlassNavItem> items;

  /// 底部系统安全区；null 时取 MediaQuery。
  final double? safeBottom;

  /// 底栏背后一条的实时捕获（MainShell 提供）。
  final GlassCaptureController? capture;

  @override
  State<LiquidGlassNavBar> createState() => _LiquidGlassNavBarState();
}

class _LiquidGlassNavBarState extends State<LiquidGlassNavBar>
    with TickerProviderStateMixin {
  late final GlassSpring _lens;
  late final GlassSpring _lift;
  late final GlassSpring _jelly;
  late final GlassSpring _glow;
  final ValueNotifier<int> _frame = ValueNotifier<int>(0);
  late final Listenable _motion;
  final GlobalKey _stripKey = GlobalKey();
  bool _originNotified = false;

  int? _pointer;
  double _startDx = 0;
  double _lastDx = 0;
  bool _dragging = false;
  int _pressedIndex = 0;
  VelocityTracker? _tracker;
  Offset _glowAt = Offset.zero;

  double get _lensValue => _lens.value;
  double get _jellyValue => _jelly.value;
  double get _liftValue => _lift.value;
  double get _glowValue => _glow.value;

  SpringDescription get _followSpring => SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 950 * widget.config.spring,
    ratio: 0.9,
  );

  SpringDescription get _travelSpring =>
      SpringDescription.withDurationAndBounce(
        duration: Duration(milliseconds: (380 / widget.config.spring).round()),
        bounce: 0.18,
      );

  static final SpringDescription _liftSpring =
      SpringDescription.withDurationAndBounce(
        duration: const Duration(milliseconds: 220),
        bounce: 0.2,
      );

  static final SpringDescription _jellySpring =
      SpringDescription.withDampingRatio(mass: 1, stiffness: 120, ratio: 0.4);

  static final SpringDescription _glowIn =
      SpringDescription.withDurationAndBounce(
        duration: const Duration(milliseconds: 110),
      );

  static final SpringDescription _glowOut =
      SpringDescription.withDurationAndBounce(
        duration: const Duration(milliseconds: 320),
      );

  @override
  void initState() {
    super.initState();
    _lens = GlassSpring(this, widget.index.toDouble());
    _lift = GlassSpring(this, 0);
    _jelly = GlassSpring(this, 0);
    _glow = GlassSpring(this, 0);
    _motion = Listenable.merge([_lens, _lift, _jelly, _glow, _frame]);
    _lens.addListener(_wobble);
  }

  @override
  void didUpdateWidget(covariant LiquidGlassNavBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index != widget.index && _pointer == null) {
      _lens.springTo(widget.index.toDouble(), _travelSpring);
    }
  }

  @override
  void dispose() {
    _lens.dispose();
    _lift.dispose();
    _jelly.dispose();
    _glow.dispose();
    _frame.dispose();
    super.dispose();
  }

  static double _saturate(double value) => 1 - 2 / (math.exp(2 * value) + 1);

  void _wobble() {
    final velocity = _lens.velocity;
    final braking = math.max(0.0, -_lens.acceleration * velocity.sign);
    final target =
        widget.config.deform *
        (0.18 * _saturate(velocity.abs() / 3) - 0.14 * _saturate(braking / 25));
    if ((target - _jelly.target).abs() > 0.002) {
      _jelly.springTo(target, _jellySpring);
    }
  }

  void _haptic() {
    if (widget.config.haptics) {
      HapticFeedback.selectionClick();
    }
  }

  void _handleDown(PointerDownEvent event, GlassNavGeometry geometry) {
    if (_pointer != null) {
      return;
    }
    if (event.kind == PointerDeviceKind.mouse &&
        event.buttons & kPrimaryButton == 0) {
      return;
    }
    _pointer = event.pointer;
    _tracker = VelocityTracker.withKind(event.kind)
      ..addPosition(event.timeStamp, event.localPosition);
    _startDx = event.localPosition.dx;
    _lastDx = _startDx;
    _dragging = false;
    _glowAt = Offset(
      geometry.barLeft + event.localPosition.dx,
      geometry.barTop + event.localPosition.dy,
    );
    _pressedIndex = geometry.indexAt(
      geometry.positionAt(geometry.barLeft + _startDx),
    );
    _glow.jumpTo(0);
    _glow.springTo(1, _glowIn);
    _lift.springTo(1, _liftSpring);
    _lens.springTo(_pressedIndex.toDouble(), _travelSpring);
    setState(() {});
  }

  void _handleMove(PointerMoveEvent event, GlassNavGeometry geometry) {
    if (event.pointer != _pointer) {
      return;
    }
    _tracker?.addPosition(event.timeStamp, event.localPosition);
    _lastDx = event.localPosition.dx;
    _glowAt = Offset(
      geometry.barLeft + event.localPosition.dx,
      geometry.barTop + event.localPosition.dy,
    );
    _frame.value++;
    if (!_dragging && (event.localPosition.dx - _startDx).abs() > kTouchSlop) {
      _dragging = true;
    }
    if (!_dragging) {
      return;
    }
    final position = geometry.positionAt(geometry.barLeft + _lastDx);
    _lens.springTo(position, _followSpring);
    final index = geometry.indexAt(position);
    if (index != _pressedIndex) {
      _pressedIndex = index;
      _haptic();
      setState(() {});
    }
  }

  void _handleEnd(PointerEvent event, GlassNavGeometry geometry) {
    if (event.pointer != _pointer) {
      return;
    }
    _pointer = null;
    final tracker = _tracker;
    _tracker = null;

    double velocity = 0;
    if (event is PointerUpEvent && tracker != null) {
      velocity = tracker.getVelocity().pixelsPerSecond.dx;
    }

    var target = _pressedIndex;
    if (_dragging) {
      final projected =
          geometry.positionAt(geometry.barLeft + _lastDx) +
          velocity / math.max(geometry.pitch, 1) * 0.1;
      target = geometry.indexAt(projected);
    } else {
      target = geometry.indexAt(
        geometry.positionAt(geometry.barLeft + _lastDx),
      );
    }

    _pressedIndex = target;
    _lens.springTo(target.toDouble(), _travelSpring);
    _lift.springTo(0, _liftSpring);
    _glow.springTo(0, _glowOut);
    _dragging = false;

    if (event is PointerUpEvent && target != widget.index) {
      _haptic();
      widget.onIndexChanged(target);
    }
    setState(() {});
  }

  void _handleCancel(PointerCancelEvent event) {
    if (event.pointer != _pointer) {
      return;
    }
    _pointer = null;
    _tracker = null;
    _dragging = false;
    _lift.springTo(0, _liftSpring);
    _glow.springTo(0, _glowOut);
    _lens.springTo(widget.index.toDouble(), _travelSpring);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    widget.capture?.blurSigma = widget.config.blur;
    final safeBottom =
        widget.safeBottom ?? MediaQuery.paddingOf(context).bottom;
    return RepaintBoundary(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final geometry = GlassNavGeometry.strip(
            width: constraints.maxWidth,
            safeBottom: safeBottom,
            count: widget.items.length,
          );
          final screen = MediaQuery.sizeOf(context);
          final box =
              _stripKey.currentContext?.findRenderObject() as RenderBox?;
          final origin = box != null && box.hasSize
              ? box.localToGlobal(Offset.zero)
              : Offset(0, screen.height - geometry.stripHeight);
          if (box == null && !_originNotified) {
            _originNotified = true;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) setState(() {});
            });
          }
          return SizedBox(
            key: _stripKey,
            width: constraints.maxWidth,
            height: geometry.stripHeight,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: AnimatedBuilder(
                    animation: _motion,
                    builder: (context, _) =>
                        _buildBackdrop(context, geometry, screen, origin),
                  ),
                ),

                Positioned.fromRect(
                  rect: geometry.barRect,
                  child: Listener(
                    behavior: HitTestBehavior.opaque,
                    onPointerDown: (event) => _handleDown(event, geometry),
                    onPointerMove: (event) => _handleMove(event, geometry),
                    onPointerUp: (event) => _handleEnd(event, geometry),
                    onPointerCancel: _handleCancel,
                    child: AnimatedBuilder(
                      animation: _motion,
                      builder: (context, child) {
                        // 液态玻璃关闭时不做镜片放大/裁切：图标原样绘制，
                        // 只有后面那层磨砂胶囊和选中药丸在动。
                        if (!widget.config.enabled) {
                          return child!;
                        }
                        final lensLocal = _lensAt(
                          geometry,
                        ).shift(-geometry.barRect.topLeft);
                        final radius = lensLocal.height / 2;
                        final center = lensLocal.center;
                        final scale = 1 + 0.12 * _liftValue.clamp(0.0, 1.0);
                        final magnify = Matrix4.identity()
                          ..translateByDouble(center.dx, center.dy, 0, 1)
                          ..scaleByDouble(scale, scale, 1, 1)
                          ..translateByDouble(-center.dx, -center.dy, 0, 1);
                        return Stack(
                          clipBehavior: Clip.none,
                          children: [
                            ClipPath(
                              clipper: _OutsideLensClipper(lensLocal, radius),
                              child: child,
                            ),
                            ClipPath(
                              clipper: _LensClipper(lensLocal, radius),
                              child: ExcludeSemantics(
                                child: Transform(
                                  transform: magnify,
                                  child: child,
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                      child: Row(
                        children: [
                          for (var i = 0; i < widget.items.length; i++)
                            Expanded(
                              child: _NavItemView(
                                item: widget.items[i],
                                selected:
                                    i == widget.index || i == _pressedIndex,
                                emphasized: i == _pressedIndex,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildBackdrop(
    BuildContext context,
    GlassNavGeometry geometry,
    Size screen,
    Offset origin,
  ) {
    final lens = _lensAt(geometry);
    final tier = _tier;
    final shadow = CustomPaint(
      painter: _GlassShadowPainter(
        bar: geometry.barRect,
        lens: widget.config.lens ? lens : null,
      ),
    );

    if (tier == _GlassTier.snapshot) {
      final capture = widget.capture;
      final image = capture?.image;
      final pageSize = capture?.size;
      if (image != null &&
          pageSize != null &&
          pageSize.width > 0 &&
          pageSize.height > 0) {
        return Stack(
          children: [
            Positioned.fill(child: shadow),
            Positioned.fill(
              child: CustomPaint(
                painter: _SnapshotGlassPainter(
                  state: this,
                  config: widget.config,
                  geometry: geometry,
                  capture: capture!,
                ),
              ),
            ),
          ],
        );
      }
    }

    if (tier == _GlassTier.frosted) {
      final scheme = Theme.of(context).colorScheme;
      final barRadius = BorderRadius.circular(geometry.barHeight / 2);
      return Stack(
        children: [
          Positioned.fill(child: shadow),
          // 磨砂胶囊：和全站磨砂栏同一套固定白色高斯模糊（XpFrostedContainer），
          // 只是裁成胶囊形状；不建折射着色器、不采样捕获图。
          Positioned.fromRect(
            rect: geometry.barRect,
            child: ClipRRect(
              borderRadius: barRadius,
              child: const XpFrostedContainer(sigma: 18),
            ),
          ),
          if (widget.config.lens)
            Positioned.fromRect(
              rect: lens,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(lens.height / 2),
                  color: scheme.surfaceContainerHighest.withValues(alpha: 0.88),
                ),
              ),
            ),
        ],
      );
    }

    return Stack(
      children: [
        Positioned.fill(child: shadow),
        Positioned.fromRect(
          rect: geometry.barRect,
          child: _BlurCapsule(
            height: geometry.barHeight,
            blur: widget.config.blur,
            tint: widget.config.tint,
            highlight: GlassConfig.edgeHighlight,
          ),
        ),
        if (widget.config.lens)
          Positioned.fromRect(
            rect: lens,
            child: _TintCapsule(
              height: lens.height,
              tint: (widget.config.tint + 0.16).clamp(0.0, 0.6),
              highlight: GlassConfig.edgeHighlight,
            ),
          ),
      ],
    );
  }

  Rect _lensAt(GlassNavGeometry geometry) => geometry.lensRect(
    position: _lensValue,
    stretch: _jellyValue,
    lift: _liftValue,
  );

  _GlassTier get _tier {
    if (!widget.config.enabled) {
      // 关闭液态玻璃 ≠ 换成横条栏：保持悬浮胶囊，退化为磨砂材质。
      return _GlassTier.frosted;
    }
    // 折射用「静止截图 + 画笔着色器」，坐标完全可控；滚动中或没有截图时
    // 退回模糊胶囊，避免逐帧截图。
    final capture = widget.capture;
    if (capture?.image != null && GlassProgram.ready && !kIsWeb) {
      return _GlassTier.snapshot;
    }
    return _GlassTier.blur;
  }
}

enum _GlassTier { snapshot, blur, frosted }

class _NavItemView extends StatelessWidget {
  const _NavItemView({
    required this.item,
    required this.selected,
    required this.emphasized,
  });

  final LiquidGlassNavItem item;
  final bool selected;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = selected
        ? scheme.primary
        : scheme.onSurfaceVariant.withValues(alpha: 0.85);
    return Semantics(
      button: true,
      selected: emphasized,
      label: item.label,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _IconWithDot(
            icon: selected ? item.selectedIcon : item.icon,
            color: color,
            showDot: item.showDot,
          ),
          const SizedBox(height: 2),
          Text(
            item.label,
            maxLines: 1,
            style: TextStyle(
              fontSize: 11,
              height: 1.1,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

/// 导航图标 + 右上角未读红点。
///
/// 红点用 [Stack] 叠在图标框外（`Clip.none`），**不改变 24×24 的测量尺寸**，
/// 所以胶囊的几何、弹簧与镜面放大副本都不受影响。
class _IconWithDot extends StatelessWidget {
  const _IconWithDot({
    required this.icon,
    required this.color,
    required this.showDot,
  });

  final IconData icon;
  final Color color;
  final bool showDot;

  @override
  Widget build(BuildContext context) {
    final base = Icon(icon, size: 24, color: color);
    if (!showDot) return base;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        base,
        Positioned(
          right: -1,
          top: -1,
          child: Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: XpSemanticColors.expenseStrong,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 1.2),
            ),
          ),
        ),
      ],
    );
  }
}

class _BlurCapsule extends StatelessWidget {
  const _BlurCapsule({
    required this.height,
    required this.blur,
    required this.tint,
    required this.highlight,
  });

  final double height;
  final double blur;
  final double tint;
  final double highlight;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(height / 2);
    return ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(
          sigmaX: blur,
          sigmaY: blur,
          tileMode: TileMode.clamp,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: radius,
            color: Colors.white.withValues(alpha: tint),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.35 + 0.4 * highlight),
            ),
          ),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}

/// 无模糊的着色胶囊（降级镜片用）：底栏已经模糊过背景，镜片不再叠一层
/// BackdropFilter，避免二次采样导致发灰。
class _TintCapsule extends StatelessWidget {
  const _TintCapsule({
    required this.height,
    required this.tint,
    required this.highlight,
  });

  final double height;
  final double tint;
  final double highlight;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(height / 2);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        color: Colors.white.withValues(alpha: tint),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.35 + 0.4 * highlight),
        ),
      ),
    );
  }
}

class _GlassShadowPainter extends CustomPainter {
  const _GlassShadowPainter({required this.bar, this.lens});

  final Rect bar;
  final Rect? lens;

  @override
  void paint(Canvas canvas, Size size) {
    // 只画在胶囊之外：胶囊内部是玻璃采样区，阴影混进去会让玻璃发灰。
    final clip = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addRRect(RRect.fromRectAndRadius(bar, Radius.circular(bar.height / 2)));
    final lens = this.lens;
    if (lens != null) {
      clip.addRRect(
        RRect.fromRectAndRadius(lens, Radius.circular(lens.height / 2)),
      );
    }
    canvas.save();
    canvas.clipPath(clip);

    // 阴影只向下打：从胶囊上半部以下开始渐入，到画布底部之前渐隐。
    // 旧实现 blur(14) + 下移 7，模糊会向上、向下各溢出约 14px，而条带
    // 上下留白只有 8/16px，于是上下都被硬裁成一条突兀的暗边。
    final top = bar.top + bar.height * 0.35;
    final room = math.max(0.0, size.height - bar.bottom);
    final depth = math.max(4.0, math.min(26.0, room - 6.0));
    final shadowRect = Rect.fromLTRB(
      bar.left,
      top,
      bar.right,
      bar.bottom + depth,
    );
    final shader = const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0x00000000), Color(0x1A000000), Color(0x00000000)],
      stops: [0.0, 0.58, 1.0],
    ).createShader(shadowRect);
    canvas.drawRRect(
      RRect.fromRectAndRadius(shadowRect, Radius.circular(bar.height / 2)),
      Paint()
        ..shader = shader
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _GlassShadowPainter oldDelegate) =>
      oldDelegate.bar != bar || oldDelegate.lens != lens;
}

/// 用「底栏背后一条的截图」作背景，画笔模式着色器直接采样它。
///
/// 相比 `ImageFilter.shader`，这里所有坐标都是条带局部 dp，图片本身就裁到
/// 条带范围，不存在引擎坐标系不一致导致的错位。
class _SnapshotGlassPainter extends CustomPainter {
  _SnapshotGlassPainter({
    required this.state,
    required this.config,
    required this.geometry,
    required this.capture,
  }) : super(repaint: Listenable.merge([state._motion, capture.revision]));

  final _LiquidGlassNavBarState state;
  final GlassConfig config;
  final GlassNavGeometry geometry;
  final GlassCaptureController capture;

  @override
  void paint(Canvas canvas, Size size) {
    final image = capture.image;
    if (image == null) {
      return;
    }
    final pageSize = capture.size;
    final lens = geometry.lensRect(
      position: state._lensValue,
      stretch: state._jellyValue,
      lift: state._liftValue,
    );
    _GlassShadowPainter(
      bar: geometry.barRect,
      lens: config.lens ? lens : null,
    ).paint(canvas, size);

    final program = GlassProgram.program;
    if (program == null) {
      return;
    }
    final shader = program.fragmentShader();
    final bar = geometry.barRect;
    final refraction = config.refraction;
    const highlight = GlassConfig.edgeHighlight;
    final showLens = config.lens;
    // 用户可见值 0..1；代码层强度按 GlassConfig 的上限倍率放大
    // （折射 150%、色散 200%），斜面宽度只跟随 0..1 档增长。
    final bevelRefraction = refraction.clamp(0.0, 1.0);
    final refractionPx = 22 * config.refractionStrength;
    final dispersionPx = 6 * config.dispersionStrength;
    final lensBevelRefraction = config.lensRefraction.clamp(0.0, 1.0);
    final lensRefractionPx = 24 * config.lensRefractionStrength;
    final lensDispersionPx = 6 * config.lensDispersionStrength;

    void vec4(int index, double x, double y, double z, double w) {
      shader.setFloat(index, x);
      shader.setFloat(index + 1, y);
      shader.setFloat(index + 2, z);
      shader.setFloat(index + 3, w);
    }

    vec4(0, pageSize.width, pageSize.height, 0, 0);
    vec4(4, bar.left, bar.top, bar.width, bar.height);
    vec4(
      8,
      bar.height / 2,
      18 + 22 * bevelRefraction,
      refractionPx,
      dispersionPx,
    );
    vec4(12, 1, 1, 1, config.tint);
    vec4(16, 0.45 * highlight, 0.6 + 0.4 * highlight, -0.35, -1.0);

    vec4(
      20,
      showLens ? lens.left : 0,
      showLens ? lens.top : 0,
      showLens ? lens.width : 0,
      showLens ? lens.height : 0,
    );
    // 未按下时只是浅灰半透明底片；按下/拖动才逐渐变成有折射的液滴。
    final lift = state._liftValue.clamp(0.0, 1.0);
    vec4(
      24,
      lens.height / 2,
      16 + 10 * lensBevelRefraction,
      -lensRefractionPx * lift,
      lensDispersionPx * lift,
    );
    vec4(
      28,
      0.10 * config.lensHighlight * lift,
      0.6 + 0.2 * config.lensHighlight,
      0.30 * (1 - lift),
      0.32 * config.lensHighlight * lift,
    );

    final glow = state._glowAt;
    vec4(32, glow.dx, glow.dy, 0.55 * state._glowValue, 90);
    // 模糊已在捕获层烘好。
    vec4(36, 1.05, 1.02, 0, 1);
    vec4(40, (config.surfaceProfile / 100).clamp(0.0, 1.0), 0, 0, 0);
    vec4(44, config.surfaceReflection, config.reflectionRange, 0, 0);

    shader.setImageSampler(0, image);
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(covariant _SnapshotGlassPainter oldDelegate) =>
      oldDelegate.capture != capture ||
      oldDelegate.config != config ||
      oldDelegate.geometry != geometry;
}

/// 镜片形状的裁切路径（底栏局部坐标）。
class _LensClipper extends CustomClipper<Path> {
  const _LensClipper(this.rect, this.radius);

  final Rect rect;
  final double radius;

  @override
  Path getClip(Size size) =>
      Path()..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(radius)));

  @override
  bool shouldReclip(covariant _LensClipper oldClipper) =>
      oldClipper.rect != rect || oldClipper.radius != radius;
}

/// 底栏减去镜片：镜片外的图标/文字按原样绘制，镜片内交给放大副本。
class _OutsideLensClipper extends CustomClipper<Path> {
  const _OutsideLensClipper(this.rect, this.radius);

  final Rect rect;
  final double radius;

  @override
  Path getClip(Size size) => Path()
    ..fillType = PathFillType.evenOdd
    ..addRect(Offset.zero & size)
    ..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(radius)));

  @override
  bool shouldReclip(covariant _OutsideLensClipper oldClipper) =>
      oldClipper.rect != rect || oldClipper.radius != radius;
}
