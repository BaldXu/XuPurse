import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../tokens/design_tokens.dart';
import 'amount_keyboard_controller.dart';
import 'calculator_view.dart';

/// 悬浮 / 全屏计算器容器。
///
/// 放在记账页 body 的 `Stack` 里（不是 Navigator 路由）：负责遮罩、面板定位、
/// 顶部拖动、边界钳制以及两种模式之间的矩形过渡动画。
///
/// 面板子树始终只有一份 [CalculatorView]；模式切换只改它的矩形和可用手势，
/// 不会重建出第二个计算器，也不会动 [AmountKeyboardController] 里的金额状态。
class FloatingCalculatorContainer extends StatefulWidget {
  const FloatingCalculatorContainer({
    super.key,
    required this.controller,
    required this.billCurrencySymbol,
    required this.convertedLabel,
    required this.haptic,
    required this.onConfirm,
    required this.onDismiss,
    required this.visible,
  });

  /// 业务上是否处于打开状态。false 时先播退场动画，结束后才真正移除绘制。
  final bool visible;

  final AmountKeyboardController controller;
  final String billCurrencySymbol;
  final String? Function(int? amountYuan) convertedLabel;
  final double haptic;
  final VoidCallback onConfirm;
  final VoidCallback onDismiss;

  @override
  State<FloatingCalculatorContainer> createState() =>
      _FloatingCalculatorContainerState();
}

class _FloatingCalculatorContainerState
    extends State<FloatingCalculatorContainer>
    with TickerProviderStateMixin {
  /// 面板与页面安全区之间的呼吸边距。
  static const double _edgeInset = 8;

  /// 悬浮宽度：手机为可用宽度的 88%，宽屏封顶避免按键被拉得过宽。
  static const double _floatingWidthFactor = 0.88;
  static const double _floatingMaxWidth = 560;

  late final AnimationController _motion;

  /// 面板出现/消失动画：淡入 + 轻微上移 + 0.96→1 缩放，退场更快。
  late final AnimationController _enter;

  /// 覆盖层当前是否仍需绘制（打开中，或正在播放退场动画）。
  bool _active = false;

  final ValueNotifier<int> _dragTick = ValueNotifier(0);

  /// 悬浮位置锚点：0~1 表示在可移动空白范围内的比例（默认居中）。
  Offset _anchor = const Offset(0.5, 0.5);

  /// 安全区内的面板可活动区域。
  Rect _bounds = Rect.zero;
  double _canvasWidth = 0;
  Rect _currentRect = Rect.zero;
  Rect _floatingRect = Rect.zero;
  RectTween? _rectTween;
  bool _layoutReady = false;

  bool _dragging = false;
  Rect? _dragStartRect;
  Offset _dragDelta = Offset.zero;

  @override
  void initState() {
    super.initState();
    _anchor = widget.controller.floatingAnchor ?? const Offset(0.5, 0.5);
    _motion = AnimationController(vsync: this, duration: XpMotion.container)
      ..addStatusListener(_onMotionStatus);
    _enter = AnimationController(
      vsync: this,
      duration: XpMotion.component,
      reverseDuration: XpMotion.micro,
    )..addStatusListener(_onEnterStatus);
    _active = widget.visible;
    widget.controller.modeListenable.addListener(_onModeChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_active &&
        _enter.status == AnimationStatus.dismissed &&
        _enter.value == 0) {
      _playEntrance();
    }
  }

  @override
  void didUpdateWidget(covariant FloatingCalculatorContainer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.modeListenable.removeListener(_onModeChanged);
      widget.controller.modeListenable.addListener(_onModeChanged);
      _anchor = widget.controller.floatingAnchor ?? const Offset(0.5, 0.5);
      _layoutReady = false;
    }
    if (widget.visible != oldWidget.visible) {
      if (widget.visible) {
        _playEntrance();
      } else {
        _playExit();
      }
    }
  }

  @override
  void dispose() {
    widget.controller.modeListenable.removeListener(_onModeChanged);
    _dragTick.dispose();
    _enter.dispose();
    _motion.dispose();
    super.dispose();
  }

  void _playEntrance() {
    _active = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _enter.value = 1;
      return;
    }
    final from = _enter.status == AnimationStatus.reverse ? _enter.value : 0.0;
    _enter.forward(from: from);
  }

  void _playExit() {
    _dragging = false;
    _dragStartRect = null;
    if (MediaQuery.disableAnimationsOf(context) || _enter.value <= 0) {
      _enter.stop();
      _enter.value = 0;
      _active = false;
      return;
    }
    _enter.reverse(from: _enter.value);
  }

  void _onEnterStatus(AnimationStatus status) {
    if (status == AnimationStatus.dismissed &&
        !widget.visible &&
        _active &&
        mounted) {
      setState(() => _active = false);
    }
  }

  /// 进场走 easeOut（起步快）；退场是反向播放，线性收尾更干脆，不黏滞。
  double get _appearance {
    if (_enter.status == AnimationStatus.reverse) return _enter.value;
    return XpMotion.easeOut.transform(_enter.value);
  }

  void _onMotionStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) {
      _currentRect = _rectTween?.end ?? _currentRect;
      _dragTick.value++;
    }
  }

  void _onModeChanged() {
    if (!mounted || !_layoutReady) return;
    if (_dragging) {
      _dragging = false;
      _dragStartRect = null;
      widget.controller.floatingAnchor = _anchor;
    }

    _floatingRect = _floatingRectFor(_bounds, _canvasWidth);
    final target = widget.controller.isFullscreen ? _bounds : _floatingRect;
    final from = _visibleRect;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    // 面板已收起时只同步目标状态，不开动画；重新打开由 _syncBounds 落地。
    if (!_active) {
      _motion.stop();
      _rectTween = null;
      _currentRect = target;
      return;
    }

    if (reduceMotion || from == target) {
      _motion.stop();
      _rectTween = null;
      _currentRect = target;
      _dragTick.value++;
      return;
    }

    _rectTween = RectTween(begin: from, end: target);
    _motion.forward(from: 0);
  }

  Rect get _visibleRect {
    final tween = _rectTween;
    if (_motion.isAnimating && tween != null) {
      final t = XpMotion.easeOut.transform(_motion.value);
      return tween.transform(t) ?? _currentRect;
    }
    return _currentRect;
  }

  /// 约束变化时同步几何：正在动画或拖动中则立即落到当前模式的合法目标，
  /// 不让旧像素把面板留在屏幕外。
  void _syncBounds(Rect bounds, double canvasWidth) {
    if (!_layoutReady) {
      _canvasWidth = canvasWidth;
      _bounds = bounds;
      _floatingRect = _floatingRectFor(bounds, canvasWidth);
      _currentRect = widget.controller.isFullscreen ? _bounds : _floatingRect;
      _layoutReady = true;
      return;
    }
    if (_bounds == bounds && _canvasWidth == canvasWidth) return;

    _canvasWidth = canvasWidth;
    _bounds = bounds;
    if (_motion.isAnimating) _motion.stop();
    _rectTween = null;
    _dragging = false;
    _dragStartRect = null;
    _floatingRect = _floatingRectFor(bounds, canvasWidth);
    _currentRect = widget.controller.isFullscreen ? _bounds : _floatingRect;
  }

  Rect _floatingRectFor(Rect bounds, double canvasWidth) {
    final width = math
        .min(canvasWidth * _floatingWidthFactor, _floatingMaxWidth)
        .clamp(0.0, bounds.width)
        .toDouble();
    final height = math.min(
      CalculatorLayout.preferredFloatingHeight(width),
      bounds.height,
    );
    final freeX = math.max(0.0, bounds.width - width);
    final freeY = math.max(0.0, bounds.height - height);
    final ax = _anchor.dx.clamp(0.0, 1.0).toDouble();
    final ay = _anchor.dy.clamp(0.0, 1.0).toDouble();
    return Rect.fromLTWH(
      bounds.left + freeX * ax,
      bounds.top + freeY * ay,
      width,
      height,
    );
  }

  Offset _anchorFor(Rect rect) {
    final freeX = math.max(0.0, _bounds.width - rect.width);
    final freeY = math.max(0.0, _bounds.height - rect.height);
    return Offset(
      freeX <= 0
          ? 0.5
          : ((rect.left - _bounds.left) / freeX).clamp(0.0, 1.0).toDouble(),
      freeY <= 0
          ? 0.5
          : ((rect.top - _bounds.top) / freeY).clamp(0.0, 1.0).toDouble(),
    );
  }

  void _onDragStart(DragStartDetails details) {
    if (!_layoutReady ||
        _motion.isAnimating ||
        widget.controller.isFullscreen) {
      return;
    }
    _dragging = true;
    _dragStartRect = _currentRect;
    _dragDelta = Offset.zero;
  }

  void _onDragUpdate(DragUpdateDetails details) {
    if (!_dragging) return;
    final start = _dragStartRect;
    if (start == null) return;
    _dragDelta += details.delta;

    final maxLeft = math.max(_bounds.left, _bounds.right - start.width);
    final maxTop = math.max(_bounds.top, _bounds.bottom - start.height);
    final left = (start.left + _dragDelta.dx)
        .clamp(_bounds.left, maxLeft)
        .toDouble();
    final top = (start.top + _dragDelta.dy)
        .clamp(_bounds.top, maxTop)
        .toDouble();
    final next = Rect.fromLTWH(left, top, start.width, start.height);
    if (next == _currentRect) return;

    _currentRect = next;
    _anchor = _anchorFor(next);
    _dragTick.value++;
  }

  void _finishDrag() {
    if (!_dragging) return;
    _dragging = false;
    _dragStartRect = null;
    widget.controller.floatingAnchor = _anchor;
    _floatingRect = _floatingRectFor(_bounds, _canvasWidth);
  }

  void _onDragEnd(DragEndDetails details) => _finishDrag();

  void _onDragCancel() => _finishDrag();

  @override
  Widget build(BuildContext context) {
    // 未打开且退场动画也结束时，不再绘制/拦截任何事件。
    if (!_active) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;

    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        // 记账页 body 已避开 AppBar，这里的 padding 只需处理左右/底部安全区。
        final padding = MediaQuery.paddingOf(context);
        final left = padding.left + _edgeInset;
        final top = padding.top + _edgeInset;
        final right = math.max(left, size.width - padding.right - _edgeInset);
        final bottom = math.max(top, size.height - padding.bottom - _edgeInset);
        final bounds = Rect.fromLTRB(left, top, right, bottom);
        _syncBounds(bounds, size.width);

        return Stack(
          fit: StackFit.expand,
          children: [
            // 遮罩吸收面板外的点击：不让底部表单被误触，也不在面板外清空金额。
            // 随面板一起淡入，避免打开瞬间背景先整块变暗。
            AnimatedBuilder(
              animation: _enter,
              builder: (context, _) {
                final t = _appearance;
                return IgnorePointer(
                  ignoring: !widget.visible,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      if (!widget.controller.isFullscreen) widget.onDismiss();
                    },
                    child: ColoredBox(
                      color: Colors.black.withValues(
                        alpha: (dark ? 0.46 : 0.30) * t,
                      ),
                    ),
                  ),
                );
              },
            ),
            ValueListenableBuilder<CalculatorMode>(
              valueListenable: widget.controller.modeListenable,
              builder: (context, mode, _) {
                final fullscreen = mode == CalculatorMode.fullscreen;
                final view = CalculatorView(
                  controller: widget.controller,
                  isFullscreen: fullscreen,
                  billCurrencySymbol: widget.billCurrencySymbol,
                  convertedLabel: widget.convertedLabel,
                  haptic: widget.haptic,
                  onConfirm: widget.onConfirm,
                  onToggleFullscreen: widget.controller.toggleFullscreen,
                  onClose: widget.onDismiss,
                  onDragStart: fullscreen ? null : _onDragStart,
                  onDragUpdate: fullscreen ? null : _onDragUpdate,
                  onDragEnd: fullscreen ? null : _onDragEnd,
                  onDragCancel: fullscreen ? null : _onDragCancel,
                );
                return AnimatedBuilder(
                  animation: Listenable.merge([_motion, _dragTick, _enter]),
                  child: view,
                  builder: (context, child) {
                    final rect = _visibleRect;
                    final appear = _appearance;
                    return Positioned(
                      left: rect.left,
                      top: rect.top,
                      width: rect.width,
                      height: rect.height,
                      child: IgnorePointer(
                        ignoring: !widget.visible,
                        child: Opacity(
                          opacity: appear,
                          child: Transform.translate(
                            offset: Offset(0, 18 * (1 - appear)),
                            child: Transform.scale(
                              scale: 0.96 + 0.04 * appear,
                              alignment: Alignment.center,
                              child: child,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ],
        );
      },
    );
  }
}
