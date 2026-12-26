import 'package:flutter/material.dart';

import '../tokens/design_tokens.dart';
import 'app_icon.dart';

/// 胶囊筛选按钮：与 [XpSlidingSegmented] 同几何（高 36 / G2 连续曲率 pill）。
///
/// 用于「日期范围」「筛选」这类筛选入口：替代 M3 [ActionChip]（默认 8 圆角、
/// 高度随 label/visualDensity 浮动），保证和旁边的分段选择器同高、同圆角语言。
class XpFilterButton extends StatelessWidget {
  const XpFilterButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.iconName,
    this.selected = false,
    this.height = 36,
    this.backgroundColor,
    this.foregroundColor,
  });

  /// 单行文案，超宽时省略号。
  final String label;

  /// 点击回调。
  final VoidCallback onPressed;

  /// Material 图标（界面图标，跟随图标包映射）。
  final IconData? icon;

  /// 语义图标名（优先于 [icon]）。
  final String? iconName;

  /// 选中态：主色底 + 白字。
  final bool selected;

  /// 按钮高度，默认 36（与 XpSlidingSegmented 默认高度一致）。
  final double height;

  /// 可选自定义背景；传入后覆盖默认选中/未选中配色。
  final Color? backgroundColor;

  /// 可选自定义前景色（文字与图标同色）。
  final Color? foregroundColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final fg =
        foregroundColor ?? (selected ? scheme.onPrimary : scheme.onSurface);
    final iconFg =
        foregroundColor ??
        (selected ? scheme.onPrimary : scheme.onSurfaceVariant);
    final shape = XpShape.smooth(
      borderRadius: BorderRadius.circular(XpRadius.pill),
    );
    final labelText = Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: (theme.textTheme.labelMedium ?? const TextStyle(fontSize: 12))
          .copyWith(
            color: fg,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
          ),
    );

    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color:
            backgroundColor ??
            (selected ? scheme.primary : scheme.surfaceContainerHighest),
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: SizedBox(
            height: height,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: XpSpacing.m),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final leading = iconName != null || icon != null
                      ? AppIcon(
                          name: iconName,
                          icon: icon,
                          size: 16,
                          color: iconFg,
                        )
                      : null;
                  return Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (leading != null) ...[
                        leading,
                        const SizedBox(width: 6),
                      ],
                      // 横向滚动列表里宽度无界（不能放 Flexible）；窄屏行内
                      // 有界时让文案可省略，避免长日期范围把按钮撑出屏幕。
                      if (constraints.hasBoundedWidth)
                        Flexible(child: labelText)
                      else
                        labelText,
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
