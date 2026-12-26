import 'package:flutter/material.dart';

import '../tokens/design_tokens.dart';
import 'app_icon.dart';

/// 统一搜索输入框：浅填充 + 无边框，聚焦时主色描边。
///
/// 清除按钮直接清空 [controller] 并回调 `onChanged('')`，由父级同步
/// 自己的关键词状态（避免组件内部偷偷持有第二份状态）。
class XpSearchField extends StatelessWidget {
  const XpSearchField({
    super.key,
    required this.controller,
    required this.hintText,
    required this.onChanged,
    this.onSubmitted,
    this.autofocus = false,
    this.fillColor,
    this.borderColor,
  });

  final TextEditingController controller;
  final String hintText;
  final ValueChanged<String> onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool autofocus;

  /// 可选填充色；默认仍是原来的半透明表面色。
  final Color? fillColor;

  /// 可选描边色；传入后启用常驻描边与主题色聚焦描边。
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final shape = OutlineInputBorder(
      borderRadius: BorderRadius.circular(XpRadius.s),
      borderSide: borderColor == null
          ? BorderSide.none
          : BorderSide(color: borderColor!, width: 1.2),
    );
    return TextField(
      controller: controller,
      autofocus: autofocus,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      textInputAction: TextInputAction.search,
      style: Theme.of(context).textTheme.bodyMedium,
      decoration: InputDecoration(
        hintText: hintText,
        prefixIcon: const AppIcon(icon: Icons.search, size: 20),
        suffixIcon: controller.text.isEmpty
            ? null
            : IconButton(
                tooltip: '清除',
                icon: const AppIcon(icon: Icons.clear, size: 20),
                onPressed: () {
                  controller.clear();
                  onChanged('');
                },
              ),
        isDense: true,
        filled: true,
        fillColor:
            fillColor ?? scheme.surfaceContainerHighest.withValues(alpha: 0.55),
        border: shape,
        enabledBorder: shape,
        focusedBorder: shape.copyWith(
          borderSide: BorderSide(
            color: borderColor ?? scheme.primary,
            width: 1.5,
          ),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: XpSpacing.l,
          vertical: 12,
        ),
      ),
    );
  }
}
