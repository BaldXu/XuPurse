import 'package:flutter/material.dart';

import '../../core/utils/amount.dart';
import '../../core/utils/app_colors.dart';
import '../../data/database/app_database.dart';
import '../../domain/quick/quick_types.dart';
import '../tokens/design_tokens.dart';
import 'app_icon.dart';

/// 快捷项目的语义色：分类有颜色用分类色，否则回退主题色。
Color quickCategoryColor(Category? category, ColorScheme scheme) =>
    hexToColor(category?.color, fallback: scheme.primary);

/// 快捷项目图标：优先项目自定义图标，其次分类图标。
class QuickEntryIcon extends StatelessWidget {
  const QuickEntryIcon({
    super.key,
    required this.entry,
    this.category,
    this.size = 44,
  });

  final QuickEntry entry;
  final Category? category;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = quickCategoryColor(category, scheme);
    return Container(
      width: size,
      height: size,
      decoration: ShapeDecoration(
        color: color.withValues(alpha: 0.14),
        shape: XpShape.smooth(borderRadius: BorderRadius.circular(XpRadius.m)),
      ),
      alignment: Alignment.center,
      child: AppIcon(
        name: entry.icon ?? category?.icon,
        icon: Icons.bolt,
        size: size * 0.5,
        color: color,
      ),
    );
  }
}

/// 快捷项目在卡片 / 网格上的金额提示。
String quickEntryAmountLabel(QuickEntry entry) {
  final mode = QuickAmountMode.parse(entry.amountMode);
  switch (mode) {
    case QuickAmountMode.fixed:
      return '¥${formatYuan(entry.amount)}';
    case QuickAmountMode.last:
      return entry.amount > 0 ? '上次 ¥${formatYuan(entry.amount)}' : '输入金额';
    case QuickAmountMode.input:
      return '每次输入';
  }
}

/// 推荐卡片的金额模式短标签。
String quickModeShortLabel(QuickAmountMode mode) {
  switch (mode) {
    case QuickAmountMode.fixed:
      return '固定金额';
    case QuickAmountMode.last:
      return '可变金额';
    case QuickAmountMode.input:
      return '每次输入';
  }
}
