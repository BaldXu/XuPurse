import 'package:flutter/material.dart';

import '../../core/utils/app_colors.dart';
import '../tokens/design_tokens.dart';
import 'app_icon.dart';

/// 标签头像：有自定义图片（`custom:<id>`）时显示图片，否则显示标签色 + 图标。
///
/// 标签管理页、标签选择器、标签编辑页统一走这一处，保证圆角/底色/尺寸一致。
class TagAvatar extends StatelessWidget {
  const TagAvatar({super.key, this.icon, this.color, this.size = 36});

  /// 自定义图片引用（`custom:<id>`）；null 表示无图片。
  final String? icon;

  /// 标签颜色（hex 字符串）。
  final String? color;

  final double size;

  @override
  Widget build(BuildContext context) {
    final tagColor = hexToColor(color, fallback: const Color(0xFF4D3C77));
    final hasImage = icon != null && icon!.isNotEmpty;
    final radius = size <= 36 ? XpRadius.s : XpRadius.m;
    final shape = XpShape.smooth(borderRadius: BorderRadius.circular(radius));
    return SizedBox(
      width: size,
      height: size,
      child: ClipPath(
        clipper: ShapeBorderClipper(shape: shape),
        child: ColoredBox(
          color: tagColor.withValues(alpha: 0.12),
          child: Center(
            child: hasImage
                ? AppIcon(name: icon, size: size)
                : AppIcon(
                    icon: Icons.label,
                    size: size * 0.56,
                    color: tagColor,
                  ),
          ),
        ),
      ),
    );
  }
}
