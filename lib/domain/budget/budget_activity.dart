/// 预算提醒 → 动态中心消息（纯函数）。
///
/// 提醒事件持久化在 budget_reminder_events（用于 90/100 只提醒一次的幂等去重），
/// 这里只做「此刻应该展示什么」的投影：
/// - 只投影当前周期（本周/本月/本年）的事件，周期结束自动不再出现；
/// - 被临时免打扰（budget_mutes）命中的 scope + periodKey 不展示；
/// - 同一次评估触发的多条事件按 batchId 合并成一条展示，但每个事件本身
///   仍然是独立的一行，去重与免打扰互不影响。
library;

import '../../data/database/app_database.dart';
import '../activity/activity_message.dart';
import 'budget_models.dart';
import 'budget_period.dart';

List<ActivityMessage> buildBudgetReminderMessages({
  required List<BudgetReminderEvent> events,
  required List<BudgetMute> mutes,
  DateTime? now,
}) {
  if (events.isEmpty) return const [];
  final current = now ?? DateTime.now();
  final nowMs = current.millisecondsSinceEpoch;

  final activeMutes = <String>{
    for (final m in mutes)
      if (m.until > nowMs) '${m.scope}|${m.periodKey}',
  };

  final currentKeys = <String, String>{
    for (final scope in BudgetScope.values)
      scope.name: BudgetPeriod.of(scope, current).key,
  };

  final visible = <BudgetReminderEvent>[
    for (final e in events)
      if (e.periodKey == currentKeys[e.scope] &&
          !activeMutes.contains('${e.scope}|${e.periodKey}'))
        e,
  ];
  if (visible.isEmpty) return const [];

  final byBatch = <String, List<BudgetReminderEvent>>{};
  for (final e in visible) {
    (byBatch[e.batchId] ??= []).add(e);
  }

  final messages = <ActivityMessage>[];
  for (final entry in byBatch.entries) {
    final group = [...entry.value]
      ..sort((a, b) => a.triggeredAt.compareTo(b.triggeredAt));
    final latest = group.last;
    final allOver = group.every((e) => e.level >= 100);
    final allNear = group.every((e) => e.level < 100);

    final String title;
    final String body;
    if (group.length == 1) {
      final e = group.single;
      final scope = BudgetScopeX.parse(e.scope);
      final isCategory = e.targetType == 'category';
      final subject = isCategory ? '${e.targetName}预算' : '${scope.label}总预算';
      title = '$subject${e.level >= 100 ? '已超支' : '即将耗尽'}';
      final over = e.spent - e.budgetAmount;
      final tail = over > 0
          ? '已超出 ${budgetYuanText(over)} 元。'
          : '剩余预算 ${budgetYuanText(e.budgetAmount - e.spent)} 元。';
      final prefix = isCategory
          ? '${scope.label}${e.targetName}预算'
          : '${scope.label}总预算';
      body =
          '$prefix ${budgetYuanText(e.budgetAmount)} 元，已支出 '
          '${budgetYuanText(e.spent)} 元，使用率 '
          '${budgetPercentText(e.ratioBp / 10000)}。$tail';
    } else {
      title = allOver
          ? '多项预算已超支'
          : allNear
          ? '多项预算即将耗尽'
          : '多项预算需要留意';
      body = '${group.map(_shortLabel).join(' · ')}。点开查看预算详情。';
    }

    final searchParts = <String>[
      '预算',
      '提醒',
      '即将耗尽',
      '超支',
      for (final e in group) ...[
        e.targetName,
        BudgetScopeX.parse(e.scope).label,
      ],
    ];

    messages.add(
      ActivityMessage(
        id: 'budgetReminder:${entry.key}',
        type: 'budgetReminder',
        category: ActivityCategory.notice,
        title: title,
        body: body,
        time: latest.triggeredAt,
        related: ActivityRelated('budget', 'batch:${entry.key}'),
        searchParts: searchParts,
      ),
    );
  }

  messages.sort((a, b) => b.time.compareTo(a.time));
  return messages;
}

String _shortLabel(BudgetReminderEvent e) {
  final scope = BudgetScopeX.parse(e.scope);
  final name = e.targetType == 'category' ? e.targetName : '${scope.label}总预算';
  return '$name ${budgetPercentText(e.ratioBp / 10000)}';
}
