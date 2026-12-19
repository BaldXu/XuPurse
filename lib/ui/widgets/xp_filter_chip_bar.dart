import 'package:flutter/material.dart';

import '../tokens/design_tokens.dart';
import 'app_icon.dart';

/// 单选筛选 chips 的一个选项。
class XpFilterOption<T> {
  const XpFilterOption({
    required this.value,
    required this.label,
    this.icon,
    this.iconName,
    this.color,
  });

  final T value;
  final String label;

  /// Material 图标（界面图标，跟随图标包映射）。
  final IconData? icon;

  /// 语义图标名（分类/账户等业务图标，优先于 [icon]）。
  final String? iconName;

  /// 图标强调色；没有图标时用作左侧色点。
  final Color? color;
}

/// 横向滚动的单选筛选栏：固定「全部」+ 若干选项。
///
/// 点击已选中的选项会回到「全部」；`selected == null` 即全部。
/// chips 统一走主色选中底 + 无描边，和首页筛选/搜索页 chips 同一套语言。
class XpFilterChipBar<T> extends StatelessWidget {
  const XpFilterChipBar({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
    this.allLabel = '全部',
    this.padding = const EdgeInsets.symmetric(horizontal: XpSpacing.l),
  });

  final List<XpFilterOption<T>> options;
  final T? selected;
  final ValueChanged<T?> onChanged;
  final String allLabel;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final chips = <Widget>[
      _XpFilterChip(
        label: allLabel,
        selected: selected == null,
        onTap: () => onChanged(null),
      ),
      for (final option in options)
        _XpFilterChip(
          label: option.label,
          selected: option.value == selected,
          icon: option.icon,
          iconName: option.iconName,
          color: option.color,
          onTap: () =>
              onChanged(option.value == selected ? null : option.value),
        ),
    ];
    return SizedBox(
      height: 48,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: padding,
        itemCount: chips.length,
        separatorBuilder: (_, __) => const SizedBox(width: XpSpacing.s),
        itemBuilder: (_, index) => Center(child: chips[index]),
      ),
    );
  }
}

class _XpFilterChip extends StatelessWidget {
  const _XpFilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.iconName,
    this.color,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  final String? iconName;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final foreground = selected ? scheme.onPrimary : scheme.onSurface;
    final accent = selected
        ? scheme.onPrimary
        : (color ?? scheme.onSurfaceVariant);

    Widget? leading;
    if (iconName != null || icon != null) {
      leading = AppIcon(name: iconName, icon: icon, size: 16, color: accent);
    } else if (color != null) {
      leading = Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      );
    }

    return ChoiceChip(
      selected: selected,
      onSelected: (_) => onTap(),
      showCheckmark: false,
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (leading != null) ...[leading, const SizedBox(width: 6)],
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: foreground,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ],
      ),
      backgroundColor: scheme.surfaceContainerHighest.withValues(alpha: 0.55),
      selectedColor: scheme.primary,
      side: BorderSide.none,
      shape: XpShape.smooth(borderRadius: BorderRadius.circular(XpRadius.pill)),
      padding: const EdgeInsets.symmetric(horizontal: XpSpacing.m, vertical: 0),
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.padded,
    );
  }
}
