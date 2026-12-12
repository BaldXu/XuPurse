import 'package:flutter/material.dart';

import '../tokens/design_tokens.dart';
import 'long_press_hold_button.dart';

/// 动态中心「备份提醒」消息展开后的操作区。
///
/// 交互（用户定的）：
/// - 「去备份」：一下就到备份页；
/// - 「不再提醒」：必须**按住 3 秒**才生效（防误触），生效即关闭备份提醒开关，
///   之后可在「数据管理」里重新打开。
class BackupReminderActions extends StatelessWidget {
  const BackupReminderActions({
    super.key,
    required this.onGoBackup,
    required this.onDisable,
  });

  final VoidCallback onGoBackup;
  final VoidCallback onDisable;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : XpMotion.micro;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 2,
              child: FilledButton.tonal(
                onPressed: onGoBackup,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(38),
                  padding: const EdgeInsets.symmetric(horizontal: XpSpacing.s),
                  shape: XpShape.smooth(
                    borderRadius: BorderRadius.circular(XpRadius.c),
                  ),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.backup_outlined, size: 17),
                    SizedBox(width: 6),
                    Text('去备份'),
                  ],
                ),
              ),
            ),
            const SizedBox(width: XpSpacing.s),
            Expanded(
              child: LongPressHoldButton(
                seconds: 3,
                onConfirmed: onDisable,
                builder: (context, hold) => Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedContainer(
                      duration: duration,
                      height: 38,
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(
                        horizontal: XpSpacing.xs,
                      ),
                      decoration: BoxDecoration(
                        color: hold.holding
                            ? scheme.surfaceContainerHighest
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(XpRadius.c),
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          hold.holding
                              ? '松开取消 · ${hold.remainingSeconds}s'
                              : '不再提醒',
                          maxLines: 1,
                          style: textTheme.labelLarge?.copyWith(
                            color: hold.holding
                                ? scheme.onSurface
                                : scheme.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: XpSpacing.xs),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(2),
                      child: LinearProgressIndicator(
                        value: hold.progress,
                        minHeight: 2,
                        color: scheme.primary,
                        backgroundColor: scheme.surfaceContainerHighest,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: XpSpacing.xs),
        Text(
          '长按「不再提醒」3 秒可关闭备份提醒（数据管理里可重新打开）',
          style: textTheme.labelSmall?.copyWith(
            color: scheme.onSurfaceVariant.withValues(alpha: 0.8),
          ),
        ),
      ],
    );
  }
}
