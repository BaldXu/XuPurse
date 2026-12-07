import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

/// 底栏背后那条画面的共享载体。
///
/// MainShell 里的 [GlassCaptureHost] 每帧在合成阶段把页面重绘到一条离屏图
/// （已模糊），底栏的着色器直接采样它。相比「定时截图」，画面是当帧的，
/// 滚动时不会滞后、也不会出现上一页残留。
class GlassCaptureController {
  ui.Image? image;
  Size size = Size.zero;
  double blurSigma = 24;
  Color backgroundColor = const Color(0xFFF7F8FA);

  /// 每发布一帧 +1，底栏用它驱动重绘。
  final ValueNotifier<int> revision = ValueNotifier<int>(0);

  void publish(ui.Image next, Size nextSize) {
    final old = image;
    image = next;
    size = nextSize;
    revision.value++;
    if (old != null) {
      // 上一帧的图可能还被上一帧的绘制引用着，帧后再释放。
      WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
    }
  }

  void dispose() {
    image?.dispose();
    image = null;
    revision.dispose();
  }
}

/// 把 [child]（页面）包进一个合成期捕获层：每帧取最底部 [stripHeight]
/// 的一条，模糊后发布给底栏。
class GlassCaptureHost extends StatelessWidget {
  const GlassCaptureHost({
    super.key,
    required this.controller,
    required this.stripHeight,
    this.captureTop = false,
    required this.child,
  });

  final GlassCaptureController controller;
  final double stripHeight;

  /// true 时捕获顶部一条（标题栏用），否则捕获底部一条（导航栏用）。
  final bool captureTop;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    // 页面转场动画期间暂停捕获：合成阶段里的 toImageSync 会把这一帧提前
    // 拍平，和页面里的 BackdropFilter（磨砂标题栏/磨砂卡片）叠加时会把整页
    // 换成模糊副本（二级页返回时整屏闪一下的根因之一）。转场只有 400ms，
    // 这期间底栏沿用上一帧的捕获图，肉眼看不出；转场结束立刻恢复。
    final route = ModalRoute.of(context);
    return _GlassHost(
      controller: controller,
      stripHeight: stripHeight,
      captureTop: captureTop,
      devicePixelRatio: MediaQuery.devicePixelRatioOf(context),
      routeAnimation: route?.animation,
      routeSecondaryAnimation: route?.secondaryAnimation,
      child: child,
    );
  }
}

class _GlassHost extends SingleChildRenderObjectWidget {
  const _GlassHost({
    required this.controller,
    required this.stripHeight,
    required this.captureTop,
    required this.devicePixelRatio,
    required this.routeAnimation,
    required this.routeSecondaryAnimation,
    required Widget super.child,
  });

  final GlassCaptureController controller;
  final double stripHeight;
  final bool captureTop;
  final double devicePixelRatio;

  /// 本页所在路由的转场动画；正在播放时不捕获。
  final Animation<double>? routeAnimation;
  final Animation<double>? routeSecondaryAnimation;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderGlassHost(
    controller: controller,
    stripHeight: stripHeight,
    captureTop: captureTop,
    devicePixelRatio: devicePixelRatio,
    routeAnimation: routeAnimation,
    routeSecondaryAnimation: routeSecondaryAnimation,
  );

  @override
  void updateRenderObject(BuildContext context, _RenderGlassHost renderObject) {
    renderObject
      ..controller = controller
      ..stripHeight = stripHeight
      ..captureTop = captureTop
      ..devicePixelRatio = devicePixelRatio
      ..routeAnimation = routeAnimation
      ..routeSecondaryAnimation = routeSecondaryAnimation;
  }
}

class _RenderGlassHost extends RenderProxyBox {
  _RenderGlassHost({
    required GlassCaptureController controller,
    required double stripHeight,
    required bool captureTop,
    required double devicePixelRatio,
    Animation<double>? routeAnimation,
    Animation<double>? routeSecondaryAnimation,
  }) : _controller = controller,
       _stripHeight = stripHeight,
       _captureTop = captureTop,
       _devicePixelRatio = devicePixelRatio,
       _routeAnimation = routeAnimation,
       _routeSecondaryAnimation = routeSecondaryAnimation;

  final LayerHandle<_GlassHostLayer> _layer = LayerHandle<_GlassHostLayer>();
  GlassCaptureController _controller;
  double _stripHeight;
  bool _captureTop;
  double _devicePixelRatio;
  Animation<double>? _routeAnimation;
  Animation<double>? _routeSecondaryAnimation;

  set controller(GlassCaptureController value) {
    if (identical(value, _controller)) {
      return;
    }
    _controller = value;
    markNeedsPaint();
  }

  set stripHeight(double value) {
    if (value == _stripHeight) {
      return;
    }
    _stripHeight = value;
    markNeedsPaint();
  }

  set captureTop(bool value) {
    if (value == _captureTop) {
      return;
    }
    _captureTop = value;
    markNeedsPaint();
  }

  set devicePixelRatio(double value) {
    if (value == _devicePixelRatio) {
      return;
    }
    _devicePixelRatio = value;
    markNeedsPaint();
  }

  set routeAnimation(Animation<double>? value) {
    if (identical(value, _routeAnimation)) {
      return;
    }
    _routeAnimation = value;
  }

  set routeSecondaryAnimation(Animation<double>? value) {
    if (identical(value, _routeSecondaryAnimation)) {
      return;
    }
    _routeSecondaryAnimation = value;
  }

  @override
  bool get alwaysNeedsCompositing => true;

  @override
  void paint(PaintingContext context, Offset offset) {
    final layer = _layer.layer ??= _GlassHostLayer();
    layer
      ..controller = _controller
      ..stripHeight = _stripHeight
      ..captureTop = _captureTop
      ..devicePixelRatio = _devicePixelRatio
      ..routeAnimation = _routeAnimation
      ..routeSecondaryAnimation = _routeSecondaryAnimation
      ..origin = offset
      ..hostSize = size;
    context.pushLayer(layer, super.paint, offset);
  }

  @override
  void dispose() {
    _layer.layer = null;
    super.dispose();
  }
}

/// 每一帧把子层树重画到底部一条离屏图上，并发布给底栏。
class _GlassHostLayer extends ContainerLayer {
  GlassCaptureController? controller;
  double stripHeight = 0;
  bool captureTop = false;
  double devicePixelRatio = 1;

  /// 本页所在路由的转场动画：正在播放时本帧不捕获，沿用上一帧的图。
  /// （判定放在 addToScene 里，不依赖宿主是否重绘。）
  Animation<double>? routeAnimation;
  Animation<double>? routeSecondaryAnimation;
  Offset origin = Offset.zero;
  Size hostSize = Size.zero;

  bool get _routeTransitionRunning =>
      (routeAnimation?.isAnimating ?? false) ||
      (routeSecondaryAnimation?.isAnimating ?? false);

  @override
  void addToScene(ui.SceneBuilder builder) {
    _capture();
    super.addToScene(builder);
  }

  void _capture() {
    final controller = this.controller;
    if (_routeTransitionRunning ||
        controller == null ||
        hostSize.isEmpty ||
        stripHeight <= 0.1 ||
        stripHeight > hostSize.height + 0.5) {
      return;
    }
    final strip = Rect.fromLTWH(
      origin.dx,
      captureTop ? origin.dy : origin.dy + hostSize.height - stripHeight,
      hostSize.width,
      stripHeight,
    );
    if (strip.isEmpty) {
      return;
    }
    final dpr = devicePixelRatio <= 0 ? 1.0 : devicePixelRatio;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.save();
    // capture picture coordinates are strip-local dp; scale to device pixels.
    canvas.scale(dpr);
    // 页面内容在屏幕坐标里：先把条带左上角移到原点，再按 strip 裁切。
    canvas.translate(-strip.left, -strip.top);
    canvas.clipRect(strip);

    canvas.drawColor(controller.backgroundColor, BlendMode.src);
    final replay = _LayerReplay(canvas);
    for (Layer? child = firstChild; child != null; child = child.nextSibling) {
      replay.draw(child);
    }
    canvas.restore();

    final width = (strip.width * dpr).round();
    final height = (strip.height * dpr).round();
    if (width <= 0 || height <= 0) {
      recorder.endRecording().dispose();
      return;
    }
    final sharp = recorder.endRecording();

    // 模糊在捕获时用引擎高斯烘掉（和 prism_ui 一样）：着色器只做采样，
    // 不再自己算 25 个 tap，彻底避免离散采样造成的重影。
    final outRecorder = ui.PictureRecorder();
    final outCanvas = Canvas(outRecorder);
    final sigma = controller.blurSigma * dpr;
    final blurred = sigma > 0.1;
    if (blurred) {
      outCanvas.saveLayer(
        Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
        Paint()
          ..imageFilter = ui.ImageFilter.blur(
            sigmaX: sigma,
            sigmaY: sigma,
            tileMode: TileMode.clamp,
          ),
      );
    }
    outCanvas.drawPicture(sharp);
    if (blurred) {
      outCanvas.restore();
    }
    final picture = outRecorder.endRecording();
    sharp.dispose();

    try {
      final image = picture.toImageSync(width, height);
      controller.publish(image, Size(strip.width, strip.height));
      // toImageSync 在 Impeller 上可能延迟到栅格化才读 picture，帧后再释放。
      WidgetsBinding.instance.addPostFrameCallback((_) => picture.dispose());
    } catch (error) {
      debugPrint('glass capture failed: $error');
      picture.dispose();
    }
  }
}

/// 把一层的内容重画到画布上，处理页面里常见的层类型。
class _LayerReplay {
  _LayerReplay(this.canvas);

  final Canvas canvas;
  final Set<Object> _drawn = <Object>{};

  void draw(Layer layer) {
    switch (layer) {
      case PictureLayer():
        final picture = layer.picture;
        // 同一张 picture 可能同时挂在旧/新 RepaintBoundary 层上，重复回放
        // 会让捕获图出现两份内容（模糊时表现为重影）。
        if (picture != null && _drawn.add(picture)) {
          canvas.drawPicture(picture);
        }
      case TransformLayer(:final transform):
        canvas.save();
        if (transform != null) canvas.transform(transform.storage);
        _children(layer);
        canvas.restore();
      case ClipRectLayer(:final clipRect):
        canvas.save();
        if (clipRect != null) canvas.clipRect(clipRect);
        _children(layer);
        canvas.restore();
      case ClipRRectLayer(:final clipRRect):
        canvas.save();
        if (clipRRect != null) canvas.clipRRect(clipRRect);
        _children(layer);
        canvas.restore();
      case ClipPathLayer(:final clipPath):
        canvas.save();
        if (clipPath != null) canvas.clipPath(clipPath);
        _children(layer);
        canvas.restore();
      case OpacityLayer(:final alpha):
        canvas.saveLayer(
          null,
          Paint()..color = Color.fromARGB(alpha ?? 255, 0, 0, 0),
        );
        _children(layer);
        canvas.restore();
      case OffsetLayer(:final offset):
        canvas.save();
        canvas.translate(offset.dx, offset.dy);
        _children(layer);
        canvas.restore();
      case ContainerLayer():
        _children(layer);
      default:
        break;
    }
  }

  void _children(ContainerLayer layer) {
    for (var child = layer.firstChild; child != null; child = child.nextSibling) {
      draw(child);
    }
  }
}