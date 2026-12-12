import 'package:flutter/material.dart';

import '../tokens/design_tokens.dart';
import 'long_press_hold_button.dart';

/// 长按 N 秒才触发的危险确认按钮：按住显示进度，中途松开即取消。
///
/// 用于高危操作（清空数据、删除定时任务等），比二次确认弹窗更防误触。
/// 计时逻辑在 [LongPressHoldButton]，这里只负责「红色危险」外观。
class LongPressDeleteButton extends StatelessWidget {
  const LongPressDeleteButton({
    super.key,
    required this.seconds,
    required this.onConfirmed,
    this.label,
  });

  final int seconds;
  final VoidCallback onConfirmed;

  /// 未按住时的提示文案（默认「长按 N 秒确认删除」）。
  final String? label;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: XpSpacing.s),
      child: LongPressHoldButton(
        seconds: seconds,
        onConfirmed: onConfirmed,
        builder: (context, hold) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              decoration: BoxDecoration(
                color: hold.holding
                    ? colorScheme.error
                    : colorScheme.errorContainer,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                hold.holding
                    ? '松开取消 · ${hold.remainingSeconds}s'
                    : label ?? '长按 $seconds 秒确认删除',
                style: TextStyle(
                  color: hold.holding
                      ? colorScheme.onError
                      : colorScheme.onErrorContainer,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 6),
            SizedBox(
              width: 160,
              child: LinearProgressIndicator(
                value: hold.progress,
                minHeight: 3,
                backgroundColor: colorScheme.surfaceContainerHighest,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
