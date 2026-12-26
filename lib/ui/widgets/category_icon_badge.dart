import 'package:flutter/material.dart';

import '../../core/utils/icons.dart';
import '../tokens/design_tokens.dart';
import 'app_icon.dart';

/// 分类图标色块：同色淡底 + 分类色图标（自定义图片由 AppIcon 负责渲染）。
///
/// 分类列表、记账面板、编辑页预览、图标选择器统一走这一处，避免各处
/// 手写圆角/底色导致图标发灰或尺寸不一致。
class CategoryIconBadge extends StatelessWidget {
  const CategoryIconBadge({
    super.key,
    required this.icon,
    required this.color,
    this.size = 36,
    this.iconSize,
    this.radius,
  });

  final String? icon;
  final Color color;
  final double size;
  final double? iconSize;
  final double? radius;

  @override
  Widget build(BuildContext context) {
    final isCustom = icon != null && icon!.startsWith(kCustomIconPrefix);
    final r = radius ?? (size <= 36 ? XpRadius.s : XpRadius.m);
    final shape = XpShape.smooth(
      borderRadius: BorderRadius.circular(r),
    );
    return SizedBox(
      width: size,
      height: size,
      child: ClipPath(
        clipper: ShapeBorderClipper(shape: shape),
        child: DecoratedBox(
          decoration: ShapeDecoration(
            color: color.withValues(alpha: 0.12),
            shape: shape,
          ),
          child: Center(
            child: AppIcon(
              name: icon,
              icon: (icon == null || icon!.isEmpty)
                  ? Icons.category_outlined
                  : null,
              // 自定义图片按 BoxFit.cover 铺满整个圆角矩形；内置字体图标
              // 仍在色块里居中显示，避免和自定义图标的视觉大小不一致。
              size: isCustom ? size : (iconSize ?? size * 0.56),
              color: color,
            ),
          ),
        ),
      ),
    );
  }
}
