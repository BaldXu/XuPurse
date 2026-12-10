import '../../core/utils/money_display.dart';
import '../../data/database/app_database.dart';
import '../activity/activity_message.dart';
import 'recurring_rule_x.dart';

/// 把周期执行记录投影成动态中心消息（纯函数）。
///
/// 动态中心不建消息表：执行记录本身就是持久化的事实来源，这里只负责翻译成
/// 「此刻应该展示什么」。撤销的执行记录不出现；失败的执行记录进「待处理」。
List<ActivityMessage> buildRecurringMessages(
  List<RecurringExecution> executions,
) {
  final result = <ActivityMessage>[];
  for (final e in executions) {
    if (e.isReverted) continue;
    if (e.isFailed) {
      result.add(
        ActivityMessage(
          id: 'recurringFailed:${e.id}',
          type: 'recurringFailed',
          category: ActivityCategory.pending,
          title: '周期记账执行失败',
          body: '「${e.title}」${e.error ?? '未知原因'}。点开可编辑规则后重试。',
          time: e.generatedAt,
          related: ActivityRelated('rule', e.ruleId),
          searchParts: ['周期记账', '失败', e.title],
        ),
      );
      continue;
    }

    final scheduled = e.scheduledDate;
    final dayText = '${scheduled.month}月${scheduled.day}日';
    final settledCode = e.settledCurrencyCode;
    final settledText = settledCode == null
        ? formatMoney(e.amount, e.currencyCode)
        : formatMoney(e.settledAmount, settledCode);
    // 跨币种时同时给出「按规则币种扣了多少」，避免用户对不上规则金额。
    final converted =
        settledCode != null && settledCode != e.currencyCode && e.amount > 0
        ? '（${formatMoney(e.amount, e.currencyCode)} 按汇率折算）'
        : '';
    final account = (e.accountName ?? '').trim();
    final parts = [
      e.title,
      '$settledText$converted',
      if (account.isNotEmpty) account,
      if (e.isBackfill) dayText,
    ];

    result.add(
      ActivityMessage(
        id: 'recurring:${e.id}',
        type: 'recurringGenerated',
        category: ActivityCategory.record,
        title: e.isBackfill ? '周期记账已补记' : '周期记账已生成',
        body: parts.join(' · '),
        time: e.generatedAt,
        status: ActivityStatus.done,
        related: ActivityRelated('bill', e.billId),
        searchParts: [
          '周期记账',
          e.title,
          account,
          dayText,
          '${scheduled.year}-${scheduled.month.toString().padLeft(2, '0')}-'
              '${scheduled.day.toString().padLeft(2, '0')}',
          settledCode ?? e.currencyCode,
        ],
      ),
    );
  }
  return result;
}
