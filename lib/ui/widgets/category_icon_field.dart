import 'package:flutter/material.dart';

import '../../core/utils/icon_catalog.dart';
import '../pages/category_icon_picker_page.dart';
import '../tokens/design_tokens.dart';
import 'category_icon_badge.dart';

/// 表单里的「图标」入口：显示当前图标预览，点击进入整页图标选择器。
class CategoryIconField extends StatelessWidget {
  const CategoryIconField({
    super.key,
    required this.selected,
    required this.color,
    required this.onChanged,
    this.enabled = true,
  });

  final String selected;
  final Color color;
  final ValueChanged<String> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final child = InkWell(
      borderRadius: BorderRadius.circular(XpRadius.s),
      onTap: enabled
          ? () async {
              final picked = await openCategoryIconPicker(
                context,
                selected: selected,
                accent: color,
              );
              if (!context.mounted) return;
              if (picked != null && picked != selected) onChanged(picked);
            }
          : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: XpSpacing.xs),
        child: Row(
          children: [
            CategoryIconBadge(
              icon: selected,
              color: color,
              size: 40,
              iconSize: 22,
            ),
            const SizedBox(width: XpSpacing.m),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '图标',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    categoryIconLabel(selected),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right,
              size: 20,
              color: scheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
    return Opacity(opacity: enabled ? 1 : 0.5, child: child);
  }
}
