import 'package:flutter/material.dart';

import '../../domain/activity/activity_aggregator.dart';
import '../../domain/activity/activity_message.dart';
import '../tokens/design_tokens.dart';
import 'app_icon.dart';
import 'xp_status_pill.dart';

/// 动态中心的一行消息。
///
/// 视觉与「我的」页分组行一致：36×36 图标色块 + 标题/正文 + 右侧时间。
/// 未读时标题加粗并带小圆点；待处理项额外给一个「已处理」快捷操作。
class ActivityMessageTile extends StatelessWidget {
  const ActivityMessageTile({
    super.key,
    required this.entry,
    required this.onTap,
    this.onLongPress,
    this.footer,
    this.expanded = false,
  });

  final ActivityEntry entry;
  final VoidCallback onTap;

  /// 长按（待处理项的「标记为已处理」入口，避免误触）。
  final VoidCallback? onLongPress;

  /// 点开后展开的附加操作区（周期记账的「编辑 / 撤销」）。
  /// 为空时高度为 0，不占位。
  final Widget? footer;

  /// 单击展开：标题与正文不再截断，显示完整文本。
  final bool expanded;

  IconData get _icon => switch (entry.message.type) {
    'backupFailed' => Icons.backup_outlined,
    'backupSucceeded' => Icons.backup_outlined,
    'autoBackupSucceeded' => Icons.backup_outlined,
    'backupOverdue' => Icons.notifications_active_outlined,
    'updateAvailable' => Icons.system_update_alt,
    'importFailed' => Icons.file_download_off_outlined,
    'importSucceeded' => Icons.file_download_done_outlined,
    'autoCapturePending' => Icons.document_scanner_outlined,
    'voiceAiFailed' => Icons.mic_none_rounded,
    'voiceAiInterrupted' => Icons.mic_none_rounded,
    'budgetReminder' => Icons.savings_outlined,
    _ => switch (entry.category) {
      ActivityCategory.pending => Icons.error_outline,
      ActivityCategory.notice => Icons.notifications_none,
      ActivityCategory.record => Icons.history,
    },
  };

  Color _accent(ColorScheme scheme) => switch (entry.category) {
    ActivityCategory.pending => XpSemanticColors.warning,
    ActivityCategory.notice => scheme.primary,
    ActivityCategory.record => scheme.onSurfaceVariant,
  };

  /// 状态胶囊文案：待处理 / 已处理（仅待处理类有这两个状态）。
  String get _statusLabel {
    if (entry.category == ActivityCategory.pending) {
      return entry.status == ActivityStatus.done ? '已处理' : '待处理';
    }
    return entry.category.label;
  }

  /// 状态胶囊底色：待处理黄、已处理蓝；通知/记录用中性灰（不与状态混淆）。
  Color _statusColor(ColorScheme scheme) {
    if (entry.category != ActivityCategory.pending) {
      return scheme.onSurfaceVariant.withValues(alpha: 0.72);
    }
    return entry.status == ActivityStatus.done
        ? scheme.primary
        : XpSemanticColors.warning;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final accent = _accent(scheme);
    final message = entry.message;
    final unread = !entry.read;

    return InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          XpSpacing.l,
          XpSpacing.m,
          XpSpacing.m,
          XpSpacing.m,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: ShapeDecoration(
                    color: accent.withValues(alpha: 0.12),
                    shape: XpShape.smooth(
                      borderRadius: BorderRadius.circular(XpRadius.s),
                    ),
                  ),
                  child: AppIcon(icon: _icon, size: 20, color: accent),
                ),
                const SizedBox(width: XpSpacing.m),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          if (unread) ...[
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: XpSemanticColors.expenseStrong,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                          ],
                          Expanded(
                            child: Text(
                              message.title,
                              maxLines: expanded ? null : 1,
                              overflow: expanded
                                  ? TextOverflow.visible
                                  : TextOverflow.ellipsis,
                              style: textTheme.bodyLarge?.copyWith(
                                fontWeight: unread
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if ((message.body ?? '').isNotEmpty) ...[
                        const SizedBox(height: 2),
                        AnimatedSize(
                          duration: MediaQuery.disableAnimationsOf(context)
                              ? Duration.zero
                              : XpMotion.micro,
                          alignment: Alignment.topCenter,
                          child: Text(
                            message.body!,
                            maxLines: expanded ? null : 2,
                            overflow: expanded
                                ? TextOverflow.visible
                                : TextOverflow.ellipsis,
                            style: textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                              height: 1.35,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Text(
                            activityRelativeTime(message.time),
                            style: textTheme.labelSmall?.copyWith(
                              color: scheme.onSurfaceVariant.withValues(
                                alpha: 0.8,
                              ),
                            ),
                          ),
                          const SizedBox(width: XpSpacing.s),
                          XpStatusPill(
                            text: _statusLabel,
                            color: _statusColor(scheme),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            AnimatedSize(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : XpMotion.micro,
              curve: XpMotion.easeOut,
              alignment: Alignment.topCenter,
              child: footer == null
                  ? const SizedBox.shrink()
                  : Padding(
                      padding: const EdgeInsets.only(
                        left: 48,
                        top: XpSpacing.s,
                      ),
                      child: footer,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
