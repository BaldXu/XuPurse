import 'package:flutter/material.dart';

/// 路由被覆盖 / 返回时的整页快照冻结。
///
/// 转场（`SharedAxis`）会把整页（含标题栏、液态玻璃底栏）包进
/// `FadeTransition` / `Transform`：页内的 `BackdropFilter` 与捕获层在
/// `OpacityLayer` 里采不到背景，期间整条栏会「变成透明」。
///
/// 这里用 Flutter 自带的 [SnapshotWidget] 在本页被盖住 / 返回的整个转场
/// 期间把子树换成一张静止快照（拍的是未淡、未位移的完整页面，已包含栏的
/// 最终外观，含磨砂/液态玻璃），转场里不再跑任何玻璃层；动画结束立刻恢复
/// live 子树。被盖住期间快照保持缓存，pop 回来复用同一张。
///
/// 状态机跟随本页的 [ModalRoute.secondaryAnimation]：
/// - `forward`（有新页压上来）→ 冻结（首次 paint 时拍快照）
/// - `reverse`（返回动画进行中）→ 继续用缓存快照
/// - `dismissed`（完全回到本页）→ 解除冻结，恢复 widget 绘制
///
/// 注意：只对「被盖住 / 被返回」的那一页生效；新进场的页没有历史帧，
/// 它的标题栏需要转场期的实底兜底（见 [XpFrostedContainer] / 标题栏玻璃）。
///
/// 同一 route 里只允许最外层生效（MainShell 整页已包了一层时，其内部
/// 各 tab 页的 `buildXpScaffold` 再包的就是多余的——嵌套整页快照既浪费
/// 又会让内层先拍成没有玻璃的帧）。
class XpRouteSnapshot extends StatelessWidget {
  const XpRouteSnapshot({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (_XpRouteSnapshotScope.of(context)) return child;
    return _XpRouteSnapshotScope(child: _XpRouteSnapshotHost(child: child));
  }
}

/// 标记同一 route 已有外层冻结，内层直接透传。
class _XpRouteSnapshotScope extends InheritedWidget {
  const _XpRouteSnapshotScope({required super.child});

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_XpRouteSnapshotScope>() !=
      null;

  @override
  bool updateShouldNotify(covariant _XpRouteSnapshotScope oldWidget) => false;
}

class _XpRouteSnapshotHost extends StatefulWidget {
  const _XpRouteSnapshotHost({required this.child});

  final Widget child;

  @override
  State<_XpRouteSnapshotHost> createState() => _XpRouteSnapshotHostState();
}

class _XpRouteSnapshotHostState extends State<_XpRouteSnapshotHost> {
  final SnapshotController _controller = SnapshotController();
  Animation<double>? _secondary;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final anim = ModalRoute.of(context)?.secondaryAnimation;
    if (anim == _secondary) return;
    _secondary?.removeStatusListener(_onStatus);
    _secondary = anim;
    if (anim == null) {
      _controller.allowSnapshotting = false;
      return;
    }
    anim.addStatusListener(_onStatus);
    _onStatus(anim.status);
  }

  void _onStatus(AnimationStatus status) {
    // 只有在完全回到本页（dismissed）时才恢复 live；被盖住（forward /
    // completed）与返回中（reverse）都保持快照。
    final freeze = status != AnimationStatus.dismissed;
    if (_controller.allowSnapshotting == freeze) return;
    _controller.allowSnapshotting = freeze;
  }

  @override
  void dispose() {
    _secondary?.removeStatusListener(_onStatus);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SnapshotWidget(
      controller: _controller,
      // 无平台视图，保守用 permissive：不可快照时自动退回 live 绘制。
      mode: SnapshotMode.permissive,
      child: widget.child,
    );
  }
}
