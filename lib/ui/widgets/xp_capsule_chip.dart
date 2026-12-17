import 'package:flutter/material.dart';

import '../tokens/design_tokens.dart';

/// 横向胶囊列表里的快捷参数胶囊：图标 + 单行文案，选中态用主题色低饱和底。
///
/// 用于记账简约模式键盘上方的参数条（账户 / 日期 / 位置 / 不计入收支 等）。
class XpCapsuleChip extends StatelessWidget {
  const XpCapsuleChip({
    super.key,
    required this.label,
    this.icon,
    this.selected = false,
    this.onTap,
    this.maxWidth = 180,
  });

  final String label;
  final IconData? icon;
  final bool selected;
  final VoidCallback? onTap;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final fg = selected ? scheme.primary : scheme.onSurfaceVariant;
    final bg = selected
        ? Color.alphaBlend(
            scheme.primary.withValues(alpha: 0.14),
            scheme.surfaceContainerLowest,
          )
        : scheme.surfaceContainerLowest;

    return Semantics(
      button: true,
      selected: selected,
      enabled: onTap != null,
      child: Opacity(
        opacity: onTap == null ? 0.55 : 1,
        child: Material(
          color: bg,
          shape: XpShape.smooth(
            borderRadius: BorderRadius.circular(XpRadius.pill),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxWidth, minHeight: 38),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: XpSpacing.m,
                  vertical: 7,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icon != null) ...[
                      Icon(icon, size: 16, color: fg),
                      const SizedBox(width: 5),
                    ],
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: fg,
                          fontWeight: selected
                              ? FontWeight.w600
                              : FontWeight.w500,
                          height: 1.2,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
