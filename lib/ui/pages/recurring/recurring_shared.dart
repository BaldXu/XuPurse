import 'package:flutter/material.dart';

import '../../../core/constants/enums.dart';
import '../../../core/utils/money_display.dart';
import '../../../data/database/app_database.dart';
import '../../../domain/recurring/recurring_rule_x.dart';
import '../../../ui/tokens/design_tokens.dart';
import '../../widgets/bill_tile.dart' show semanticColorOf;

/// 周期摘要：「每月 15 日 · 09:00」。
String recurringScheduleLabel(RecurringRule rule) =>
    '${rule.specOf.describe()} · ${rule.timeLabel}';

/// 规则标题：分类名；转账显示「转账」。
/// 账户摘要：支出/收入=账户；转账=转出 → 转入。
String recurringAccountLabel(RecurringRule rule, Map<String, Account> byId) {
  final from = byId[rule.accountId]?.name ?? '账户已删除';
  if (rule.billType != BillType.transfer) return from;
  final to = byId[rule.toAccountId]?.name ?? '账户已删除';
  return '$from → $to';
}

/// 规则金额（规则币种口径），带正负号与色。
String recurringAmountLabel(RecurringRule rule) {
  final money = formatMoney(rule.amount, rule.currencyCode);
  return switch (rule.billType) {
    BillType.expense => '-$money',
    BillType.income => '+$money',
    BillType.transfer => money,
  };
}

Color recurringAmountColor(RecurringRule rule) =>
    semanticColorOf(rule.billType);

/// 「12月15日」/「2027年1月15日」（跨年才显示年份）。
String recurringDayLabel(DateTime date, {DateTime? now}) {
  final today = now ?? DateTime.now();
  final md = '${date.month}月${date.day}日';
  return date.year == today.year ? md : '${date.year}年$md';
}

/// 「12月15日 09:00」。
String recurringDateTimeLabel(DateTime date, {DateTime? now}) =>
    '${recurringDayLabel(date, now: now)} '
    '${date.hour.toString().padLeft(2, '0')}:'
    '${date.minute.toString().padLeft(2, '0')}';

/// 页面内的小节标题（与其它二级页同规格）。
class RecurringSectionLabel extends StatelessWidget {
  const RecurringSectionLabel(this.text, {super.key, this.trailing});

  final String text;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        XpSpacing.xs,
        XpSpacing.l,
        XpSpacing.xs,
        XpSpacing.s,
      ),
      child: Row(
        children: [
          Text(
            text,
            style: textTheme.labelMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          if (trailing != null) ...[
            const Spacer(),
            Text(
              trailing!,
              style: textTheme.labelSmall?.copyWith(
                color: scheme.onSurfaceVariant.withValues(alpha: 0.7),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
