import 'package:flutter/material.dart';

import '../tokens/design_tokens.dart';
import 'app_icon.dart';
import 'xp_card.dart';

/// AI 模式条：实心悬浮卡片，单独一行写明「当前模式」。
///
/// - 模式名用更大的字号：详细为红色、标准为蓝色；
/// - 其余文字使用主文字色（浅色主题下即黑色）；
/// - 传 [onTap] 时整张卡片可点（如跳转「数据边界」说明页）。
class AiModeBanner extends StatelessWidget {
  const AiModeBanner({
    super.key,
    required this.modeLabel,
    required this.description,
    this.warning = false,
    this.onTap,
  });

  /// 模式名（标准 / 详细）。
  final String modeLabel;

  /// 第二行说明。
  final String description;

  /// 是否使用浅红警示配色（详细模式）。
  final bool warning;

  /// 整条点击回调。
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final modeColor = warning
        ? XpSemanticColors.expenseStrong
        : scheme.primary;
    return XpCard(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(
        XpSpacing.l,
        XpSpacing.m,
        XpSpacing.m,
        XpSpacing.m,
      ),
      child: Row(
        children: [
          AppIcon(
            icon: warning
                ? Icons.shield_outlined
                : Icons.auto_awesome_outlined,
            size: 22,
            color: modeColor,
          ),
          const SizedBox(width: XpSpacing.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: '当前模式：',
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: scheme.onSurface,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      TextSpan(
                        text: modeLabel,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          color: modeColor,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: XpSpacing.xs),
                Text(
                  description,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurface,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
          if (onTap != null)
            Padding(
              padding: const EdgeInsets.only(left: XpSpacing.xs),
              child: Icon(Icons.chevron_right, size: 20, color: modeColor),
            ),
        ],
      ),
    );
  }
}
