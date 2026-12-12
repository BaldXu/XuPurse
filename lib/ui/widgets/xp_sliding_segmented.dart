import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../../state/liquid_glass_provider.dart';
import '../liquid_glass/glass_quality_map.dart';
import '../tokens/design_tokens.dart';

/// 图标 + 文字竖排所需的最小高度（16 图标 + 2 间距 + 文字行高 + 内边距）。
const double _kIconMinHeight = 44;

/// 滑块式单选栏（Sliding Segmented Control / Pill Selector）。
///
/// 两种材质、**同一套几何**（等宽分段、2dp 内缩、pill 轨道）：
/// - 玻璃模式：liquid_glass_widgets 的 [GlassSegmentedControl]，选中段是真折射
///   镜片，带 jelly 挤压与按压缩放。
/// - 纯色模式：自绘实色轨道 + 纯白滑块，零阴影、零模糊、零半透明。
///
/// 两种模式都是**按下镜片就到位、松手才刷新数据**：触摸按下时用本地
/// `_visualIndex` 立刻把滑块移到手指所在段（视觉跟手），指针抬起后才把该段
/// 的值回调给业务。
class XpSlidingSegmented<T> extends ConsumerStatefulWidget {
  const XpSlidingSegmented({
    super.key,
    required this.items,
    required this.selected,
    required this.onChanged,
    this.height = 36,
    this.enabled = true,
  });

  /// 选项列表（泛型值 + 展示标签），顺序即排列顺序。
  final List<XpSegmentedItem<T>> items;

  /// 当前选中值。
  final T selected;

  /// 切换回调（仅松手且值真的变化时触发）。
  final ValueChanged<T> onChanged;

  /// 控件总高度（含内边距），默认 36。
  final double height;

  /// 是否可交互（false 时置灰并忽略点击/拖拽，用于只读场景）。
  final bool enabled;

  @override
  ConsumerState<XpSlidingSegmented<T>> createState() =>
      _XpSlidingSegmentedState<T>();
}

class _XpSlidingSegmentedState<T> extends ConsumerState<XpSlidingSegmented<T>> {
  /// 视觉上的选中段：按下/拖动时先动它，松手后才提交给业务。
  /// null = 没在交互，跟 [XpSlidingSegmented.selected] 走。
  int? _visualIndex;

  int get _selectedIndex {
    final index = widget.items.indexWhere(
      (item) => item.value == widget.selected,
    );
    return index < 0 ? 0 : index;
  }

  int get _displayIndex => _visualIndex ?? _selectedIndex;

  @override
  void didUpdateWidget(XpSlidingSegmented<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    // 外部改了选中值（重置筛选等）→ 丢掉未提交的视觉态。
    if (widget.selected != oldWidget.selected) {
      _visualIndex = null;
    }
  }

  /// 触点落在哪一段。
  int? _indexAt(Offset localPosition) {
    final width = context.size?.width ?? 0;
    final count = widget.items.length;
    if (width <= 0 || count == 0) return null;
    final index = (localPosition.dx / (width / count)).floor();
    return index.clamp(0, count - 1);
  }

  void _onPointerDown(PointerDownEvent event) {
    if (!widget.enabled) return;
    _moveVisualTo(event.localPosition);
  }

  void _onPointerMove(PointerMoveEvent event) {
    if (!widget.enabled) return;
    _moveVisualTo(event.localPosition);
  }

  void _moveVisualTo(Offset localPosition) {
    final index = _indexAt(localPosition);
    if (index == null || index == _visualIndex) return;
    setState(() => _visualIndex = index);
  }

  void _commit() {
    final visual = _visualIndex;
    if (visual == null) return;
    setState(() => _visualIndex = null);
    if (visual == _selectedIndex) return;
    widget.onChanged(widget.items[visual].value);
  }

  void _scheduleCommit() {
    // 抬起后的下一帧再落地，给组件的 onSegmentSelected 留出写入时间。
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _commit();
    });
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.items;
    if (items.isEmpty) {
      return SizedBox(height: widget.height);
    }

    // 只有一个选项时没有可切换的东西，退化成静态胶囊。
    if (items.length < 2) {
      return _SingleSegment(
        label: items.first.label,
        height: widget.height,
        enabled: widget.enabled,
      );
    }

    final glassOn = ref.watch(
      liquidGlassProvider.select((config) => config.segmentedGlass),
    );
    final hasIcon = items.any((item) => item.icon != null);
    final controlHeight = hasIcon
        ? math.max(widget.height, _kIconMinHeight)
        : widget.height;

    if (!glassOn) {
      // 纯色模式：自绘，指针按下/拖动只挪滑块，抬起才提交。
      return Listener(
        onPointerDown: _onPointerDown,
        onPointerMove: _onPointerMove,
        onPointerUp: (_) => _scheduleCommit(),
        onPointerCancel: (_) => _scheduleCommit(),
        child: _PlainSegmented(
          height: controlHeight,
          items: items,
          selectedIndex: _displayIndex,
          enabled: widget.enabled,
        ),
      );
    }

    // 玻璃模式：组件自己处理点击/拖动，我们只把手指所在的段同步成视觉态。
    final fontFamily = Theme.of(context).textTheme.labelMedium?.fontFamily;
    return Listener(
      onPointerDown: _onPointerDown,
      onPointerUp: (_) => _scheduleCommit(),
      onPointerCancel: (_) => _scheduleCommit(),
      child: GlassSegmentedControl(
        height: controlHeight,
        segments: [
          for (final item in items)
            GlassSegment(
              id: item.value,
              label: item.label,
              icon: item.icon == null ? null : Icon(item.icon),
            ),
        ],
        selectedIndex: _displayIndex,
        enabled: widget.enabled,
        quality: glassQualityFor(true),
        // 拖动时组件自己上报段变化：只挪镜片，不提交。
        onSegmentSelected: (next) {
          if (!widget.enabled || next == _displayIndex) return;
          setState(() => _visualIndex = next);
        },
        // 独立玻璃层：本控件不嵌在 GlassContainer 里，必须自己建层才折射。
        useOwnLayer: true,
        selectedTextStyle: TextStyle(
          fontFamily: fontFamily,
          fontWeight: FontWeight.w600,
        ),
        unselectedTextStyle: TextStyle(
          fontFamily: fontFamily,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

/// 纯色分段控件：实色轨道 + 纯白滑块，零阴影零模糊零半透明。
///
/// 只负责画；交互（按下跟手 / 松手提交）由外层 [Listener] 处理。
class _PlainSegmented<T> extends StatelessWidget {
  const _PlainSegmented({
    required this.height,
    required this.items,
    required this.selectedIndex,
    required this.enabled,
  });

  final double height;
  final List<XpSegmentedItem<T>> items;
  final int selectedIndex;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final count = items.length;

    return Opacity(
      opacity: enabled ? 1 : 0.4,
      child: Container(
        height: height,
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(XpRadius.pill),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final segWidth = constraints.maxWidth / count;
            final alignment = count <= 1
                ? Alignment.center
                : Alignment(-1 + 2 * selectedIndex / (count - 1), 0);
            return Stack(
              children: [
                AnimatedAlign(
                  alignment: alignment,
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOut,
                  child: Container(
                    width: segWidth,
                    height: constraints.maxHeight,
                    decoration: BoxDecoration(
                      // 纯白、不透明、无阴影。
                      color: scheme.surface,
                      borderRadius: BorderRadius.circular(XpRadius.pill),
                    ),
                  ),
                ),
                Row(
                  children: [
                    for (var i = 0; i < count; i++)
                      Expanded(
                        child: Center(
                          child: AnimatedDefaultTextStyle(
                            duration: const Duration(milliseconds: 160),
                            curve: Curves.easeOut,
                            style:
                                (textTheme.labelMedium ??
                                        const TextStyle(fontSize: 12))
                                    .copyWith(
                                      color: i == selectedIndex
                                          ? scheme.onSurface
                                          : scheme.onSurfaceVariant,
                                      fontWeight: i == selectedIndex
                                          ? FontWeight.w600
                                          : FontWeight.w500,
                                    ),
                            child: _PlainItemContent(item: items[i]),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// 选项内容：可选前置图标 + 标签（颜色跟随 AnimatedDefaultTextStyle）。
class _PlainItemContent<T> extends StatelessWidget {
  const _PlainItemContent({required this.item});

  final XpSegmentedItem<T> item;

  @override
  Widget build(BuildContext context) {
    final icon = item.icon;
    final label = Text(
      item.label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
    if (icon == null) return label;
    final color = DefaultTextStyle.of(context).style.color;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: XpSpacing.xs),
        Flexible(child: label),
      ],
    );
  }
}

/// 单项退化形态：静态胶囊（不可切换，视觉上与分段控件同轨）。
class _SingleSegment extends StatelessWidget {
  const _SingleSegment({
    required this.label,
    required this.height,
    required this.enabled,
  });

  final String label;
  final double height;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Opacity(
      opacity: enabled ? 1 : 0.4,
      child: Container(
        height: height,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(XpRadius.pill),
        ),
        child: Text(label, style: Theme.of(context).textTheme.labelMedium),
      ),
    );
  }
}

/// 单个选项：泛型值 + 展示标签（可选前置图标）。
class XpSegmentedItem<T> {
  const XpSegmentedItem({required this.value, required this.label, this.icon});

  final T value;
  final String label;

  /// 可选图标（如记账弹窗的类型 tab），选中态跟随文字着色。
  final IconData? icon;
}
