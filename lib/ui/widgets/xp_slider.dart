import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../../state/liquid_glass_provider.dart';
import '../liquid_glass/glass_quality_map.dart';

/// 统一滑动选择条：液态玻璃版是 [GlassSlider]，纯色模式是自绘的同尺寸实色
/// 滑块（实色轨道 + 纯白圆钮，零阴影零模糊）。
///
/// 两种模式几何一致（6dp 轨道 + 15dp 圆钮），档位跟随「液态玻璃 → 滑动
/// 选择条」开关。分段（[divisions]）语义与 Material Slider 相同：
/// 传值即吸附到刻度。
class XpSlider extends ConsumerWidget {
  const XpSlider({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 0.0,
    this.max = 1.0,
    this.divisions,
    this.label,
    this.enabled = true,
  });

  final double value;

  /// null = 禁用。
  final ValueChanged<double>? onChanged;

  final double min;
  final double max;

  /// 刻度数（null = 连续）。
  final int? divisions;

  /// Material Slider 的拖动气泡文案（玻璃模式下不显示气泡）。
  final String? label;

  final bool enabled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final glassOn = ref.watch(
      liquidGlassProvider.select((config) => config.sliderGlass),
    );
    final scheme = Theme.of(context).colorScheme;
    final active = enabled ? onChanged : null;

    if (!glassOn) {
      return _PlainSlider(
        value: value,
        onChanged: active,
        min: min,
        max: max,
        divisions: divisions,
        activeColor: scheme.primary,
        inactiveColor: scheme.surfaceContainerHighest,
      );
    }

    return GlassSlider(
      value: value,
      onChanged: active,
      min: min,
      max: max,
      divisions: divisions,
      activeColor: scheme.primary,
      thumbColor: Colors.white,
      quality: glassQualityFor(true),
    );
  }
}

/// 纯色滑动条：实色轨道 + 纯白圆钮，无阴影。
///
/// 拖动过程连续回调（滑动条本来就需要实时预览），松手不额外提交。
class _PlainSlider extends StatefulWidget {
  const _PlainSlider({
    required this.value,
    required this.onChanged,
    required this.min,
    required this.max,
    required this.activeColor,
    required this.inactiveColor,
    this.divisions,
  });

  final double value;
  final ValueChanged<double>? onChanged;
  final double min;
  final double max;
  final int? divisions;
  final Color activeColor;
  final Color inactiveColor;

  @override
  State<_PlainSlider> createState() => _PlainSliderState();
}

/// 轨道厚度 / 圆钮半径（与 GlassSlider 默认一致）。
const double _kTrackHeight = 6;
const double _kThumbRadius = 15;

class _PlainSliderState extends State<_PlainSlider> {
  double _width = 0;

  double get _span => widget.max - widget.min;

  double get _ratio {
    if (_span <= 0) return 0;
    return ((widget.value - widget.min) / _span).clamp(0.0, 1.0);
  }

  double _valueFor(double dx) {
    if (_width <= 0) return widget.value;
    final ratio = (dx / _width).clamp(0.0, 1.0);
    var raw = widget.min + ratio * _span;
    final divisions = widget.divisions;
    if (divisions != null && divisions > 0) {
      final step = _span / divisions;
      raw = widget.min + ((raw - widget.min) / step).round() * step;
    }
    return raw.clamp(widget.min, widget.max);
  }

  void _emit(double dx) {
    final onChanged = widget.onChanged;
    if (onChanged == null) return;
    final next = _valueFor(dx);
    if (next != widget.value) onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onChanged != null;
    return Opacity(
      opacity: enabled ? 1 : 0.5,
      child: SizedBox(
        height: _kThumbRadius * 2 + 8,
        child: LayoutBuilder(
          builder: (context, constraints) {
            _width = constraints.maxWidth - _kThumbRadius * 2;
            final x = _kThumbRadius + _width * _ratio;
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: enabled
                  ? (details) => _emit(details.localPosition.dx - _kThumbRadius)
                  : null,
              onHorizontalDragStart: enabled
                  ? (details) => _emit(details.localPosition.dx - _kThumbRadius)
                  : null,
              onHorizontalDragUpdate: enabled
                  ? (details) => _emit(details.localPosition.dx - _kThumbRadius)
                  : null,
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  // 轨道
                  Container(
                    height: _kTrackHeight,
                    margin: const EdgeInsets.symmetric(
                      horizontal: _kThumbRadius,
                    ),
                    decoration: BoxDecoration(
                      color: widget.inactiveColor,
                      borderRadius: BorderRadius.circular(_kTrackHeight / 2),
                    ),
                  ),
                  // 已选进度
                  Positioned(
                    left: _kThumbRadius,
                    right: constraints.maxWidth - x,
                    child: Container(
                      height: _kTrackHeight,
                      decoration: BoxDecoration(
                        color: widget.activeColor,
                        borderRadius: BorderRadius.circular(_kTrackHeight / 2),
                      ),
                    ),
                  ),
                  // 圆钮（纯白、无阴影）
                  Positioned(
                    left: x - _kThumbRadius,
                    child: Container(
                      width: _kThumbRadius * 2,
                      height: _kThumbRadius * 2,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
