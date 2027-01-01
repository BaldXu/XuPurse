import 'package:flutter/material.dart';

import '../tokens/design_tokens.dart';

/// 统一输入框基类：无描边实心色块 + 连续贝塞尔（G2）圆角。
///
/// 对应 AGENTS「输入框合法样式」中的“无描边实心填充”一种；标签由调用方
/// 放在框外上方（不要用浮动 label 压边框）。需要描边样式时另行扩展此组件，
/// 不要在页面里手写 `OutlineInputBorder` + 普通圆角。
class XpTextField extends StatelessWidget {
  const XpTextField({
    super.key,
    required this.controller,
    this.hintText,
    this.obscureText = false,
    this.keyboardType,
    this.textInputAction,
    this.onChanged,
    this.onSubmitted,
    this.suffixIcon,
    this.style,
    this.maxLines = 1,
    this.minLines,
    this.borderRadius = XpRadius.c,
  });

  final TextEditingController controller;
  final String? hintText;
  final bool obscureText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final Widget? suffixIcon;
  final TextStyle? style;
  final int maxLines;
  final int? minLines;

  /// 圆角档位（默认 XpRadius.c；聊天输入框用 XpRadius.pill）。
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.55),
        shape: XpShape.smooth(
          borderRadius: BorderRadius.circular(borderRadius),
        ),
      ),
      child: TextField(
        controller: controller,
        obscureText: obscureText,
        keyboardType: keyboardType,
        textInputAction: textInputAction,
        onChanged: onChanged,
        onSubmitted: onSubmitted,
        maxLines: maxLines,
        minLines: minLines,
        style: style,
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: theme.textTheme.bodyMedium?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
          isDense: true,
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          disabledBorder: InputBorder.none,
          errorBorder: InputBorder.none,
          focusedErrorBorder: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: XpSpacing.m,
            vertical: 14,
          ),
          suffixIcon: suffixIcon,
        ),
      ),
    );
  }
}
