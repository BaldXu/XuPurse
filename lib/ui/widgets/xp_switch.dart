import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../../state/liquid_glass_provider.dart';
import '../liquid_glass/glass_quality_map.dart';

/// 统一开关：液态玻璃版是 [GlassSwitch]，纯色模式是自绘的同尺寸实色开关。
///
/// 两种模式的**几何完全一致**（63×28 轨道 + 37×24 滑块 + 2 内缩），只是材质
/// 不同：玻璃模式带折射与按压抬升，纯色模式是实色轨道 + 纯白滑块，没有任何
/// 阴影/模糊/半透明。
///
/// **跟手 + 松手才生效**：
/// - 点按：指针按下就把滑块挪到另一侧（视觉跟手），松手才回调业务；
/// - 拖动：玻璃模式交给 GlassSwitch 自己 1:1 跟手，纯色模式由 [_PlainSwitch]
///   跟着位移画，两者都在松手时提交。
class XpSwitch extends ConsumerStatefulWidget {
  const XpSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.semanticLabel,
  });

  final bool value;

  /// null = 禁用（组件会自己降到 50% 不透明度并忽略点击）。
  final ValueChanged<bool>? onChanged;

  final String? semanticLabel;

  @override
  ConsumerState<XpSwitch> createState() => _XpSwitchState();
}

/// 轨道 / 滑块尺寸（与 GlassSwitch 原生比例一致）。
const double _kSwitchWidth = 63;
const double _kSwitchHeight = 28;
const double _kThumbWidth = 37;
const double _kThumbHeight = 24;

/// 超过这个位移就认为用户在拖拽，视觉交给组件自己跟手。
const double _kDragHandover = 8;

class _XpSwitchState extends ConsumerState<XpSwitch> {
  /// 点按时的视觉预览值（按下翻转，松手提交）。
  bool? _visual;

  /// 组件自身交互（拖动/点按）上报的待定值。
  bool? _pending;

  Offset? _downPosition;

  void _onPointerDown(PointerDownEvent event) {
    if (widget.onChanged == null) return;
    _downPosition = event.localPosition;
    setState(() => _visual = !widget.value);
  }

  void _onPointerMove(PointerMoveEvent event) {
    final down = _downPosition;
    if (down == null || _visual == null) return;
    if ((event.localPosition.dx - down.dx).abs() > _kDragHandover) {
      // 用户在拖：撤掉点按预览，交给组件自己的拖拽跟手。
      setState(() => _visual = null);
    }
  }

  void _commit() {
    final visual = _visual;
    final pending = _pending;
    _pending = null;
    setState(() => _visual = null);
    final next = visual ?? pending;
    if (next == null || next == widget.value) return;
    widget.onChanged?.call(next);
  }

  void _scheduleCommit() {
    // 抬起后的下一帧再落地，给组件的 onChanged 留出写入时间。
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _commit();
    });
  }

  @override
  Widget build(BuildContext context) {
    final glassOn = ref.watch(
      liquidGlassProvider.select((config) => config.switchGlass),
    );
    final scheme = Theme.of(context).colorScheme;
    final enabled = widget.onChanged != null;
    final displayValue = _visual ?? widget.value;

    final Widget knob = glassOn
        ? GlassSwitch(
            value: displayValue,
            onChanged: enabled ? (value) => _pending = value : null,
            width: _kSwitchWidth,
            height: _kSwitchHeight,
            activeColor: scheme.primary,
            quality: glassQualityFor(true),
            // 触感交给全局手感设置，这里不要二次震动。
            enableHaptics: false,
            semanticLabel: widget.semanticLabel,
          )
        : _PlainSwitch(
            value: displayValue,
            enabled: enabled,
            onChanged: (value) => _pending = value,
            activeColor: scheme.primary,
            inactiveColor: scheme.surfaceContainerHighest,
            semanticLabel: widget.semanticLabel,
          );

    return Listener(
      onPointerDown: _onPointerDown,
      onPointerMove: _onPointerMove,
      onPointerUp: (_) => _scheduleCommit(),
      onPointerCancel: (_) => _scheduleCommit(),
      child: knob,
    );
  }
}

/// 纯色开关：实色轨道 + 纯白滑块，零阴影零模糊零半透明。
///
/// 点击/拖动的提交统一由外层处理：这里只画「当前视觉值」，并把用户操作
/// 上报成新的目标值。
class _PlainSwitch extends StatefulWidget {
  const _PlainSwitch({
    required this.value,
    required this.enabled,
    required this.onChanged,
    required this.activeColor,
    required this.inactiveColor,
    this.semanticLabel,
  });

  final bool value;
  final bool enabled;
  final ValueChanged<bool> onChanged;
  final Color activeColor;
  final Color inactiveColor;
  final String? semanticLabel;

  @override
  State<_PlainSwitch> createState() => _PlainSwitchState();
}

class _PlainSwitchState extends State<_PlainSwitch> {
  /// 拖动位移（像素），松手归零。
  double _dragDx = 0;

  void _finishDrag() {
    final dx = _dragDx;
    setState(() => _dragDx = 0);
    if (dx.abs() < _kDragHandover) return;
    // 往右拖 = 打开，往左拖 = 关闭。
    widget.onChanged(dx > 0);
  }

  @override
  Widget build(BuildContext context) {
    final on = widget.value;
    const travel = _kSwitchWidth - _kThumbWidth - 4;
    return Semantics(
      toggled: on,
      label: widget.semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onHorizontalDragUpdate: widget.enabled
            ? (details) {
                setState(() {
                  _dragDx = (_dragDx + details.delta.dx)
                      .clamp(-travel, travel)
                      .toDouble();
                });
              }
            : null,
        onHorizontalDragEnd: widget.enabled ? (_) => _finishDrag() : null,
        onHorizontalDragCancel: widget.enabled
            ? () => setState(() => _dragDx = 0)
            : null,
        child: Opacity(
          opacity: widget.enabled ? 1 : 0.5,
          child: Container(
            width: _kSwitchWidth,
            height: _kSwitchHeight,
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: on ? widget.activeColor : widget.inactiveColor,
              borderRadius: BorderRadius.circular(_kSwitchHeight / 2),
            ),
            child: AnimatedAlign(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOut,
              alignment: on ? Alignment.centerRight : Alignment.centerLeft,
              child: Transform.translate(
                offset: Offset(_dragDx, 0),
                child: Container(
                  width: _kThumbWidth,
                  height: _kThumbHeight,
                  decoration: BoxDecoration(
                    // 纯白、不透明、无阴影。
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(_kThumbHeight / 2),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
