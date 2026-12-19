import 'package:flutter/material.dart';

import '../../core/utils/app_colors.dart';
import '../../data/database/app_database.dart';
import '../tokens/design_tokens.dart';
import 'app_icon.dart';

/// 二级页的账户上下文行：账户图标 + 名称 + 右侧统计文案。
///
/// 用于从账户详情 push 出来的流水记录 / 历史快照页，避免用户只看到
/// 页面标题却不知道当前在看哪个账户。
class AccountContextLine extends StatelessWidget {
  const AccountContextLine({
    super.key,
    required this.account,
    required this.trailingLabel,
  });

  final Account account;
  final String trailingLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = hexToColor(account.color);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        XpSpacing.l,
        XpSpacing.s,
        XpSpacing.l,
        XpSpacing.xs,
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 14,
            backgroundColor: color.withValues(alpha: 0.15),
            foregroundColor: color,
            child: AppIcon(name: account.icon, size: 16),
          ),
          const SizedBox(width: XpSpacing.s),
          Expanded(
            child: Text(
              account.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: XpSpacing.s),
          Text(
            trailingLabel,
            style: theme.textTheme.labelMedium
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant)
                .tabular,
          ),
        ],
      ),
    );
  }
}
