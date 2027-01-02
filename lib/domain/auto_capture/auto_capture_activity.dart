/// 自动记账：待确认候选 → 动态中心消息（纯函数）。
///
/// 动态中心不建消息表：`auto_capture_drafts` 里的 pending 行就是事实来源，
/// 这里只负责翻译成「此刻应该展示什么」：
/// - 用户在动态中心确认入账 / 取消 → 候选不再是 pending → 待办自动消失；
/// - 同一候选永远生成同一条消息（id 用候选 id），已读状态稳定。
///
/// 三个动作由动态中心提供：卡片里「查看 / 放弃」；点查看进结果页后
/// 「编辑 / 确认入账 / 放弃」。消息本身只描述识别结果，不做任何入账判断。
library;

import '../../core/utils/amount.dart';
import '../../data/database/app_database.dart';
import '../activity/activity_message.dart';
import '../ai_bookkeeping/ai_source.dart';
import 'auto_capture_models.dart';

/// 待确认候选 → 待处理消息（每个候选一条）。
List<ActivityMessage> buildAutoCaptureMessages(List<AutoCaptureDraft> drafts) {
  final result = <ActivityMessage>[];
  for (final draft in drafts) {
    final amount = draft.amount;
    final isRefund = draft.type == 'refund';
    final isIncome = draft.type == 'income';
    final amountText = amount == null ? null : '¥${formatYuan(amount)}';

    final title = amountText == null
        ? '识别到一笔待确认账单'
        : isRefund
        ? '识别到一笔退款 $amountText'
        : isIncome
        ? '识别到一笔收入 $amountText'
        : '识别到一笔支出 $amountText';

    final app = autoCaptureAppLabel(draft.sourceApp, draft.appLabel);
    final body = [
      app,
      (draft.merchant ?? '').trim().isEmpty ? '商户待补' : draft.merchant!.trim(),
      if (isRefund) '退款需关联原账单',
      '置信度 ${draft.confidence}%',
    ].join(' · ');

    result.add(
      ActivityMessage(
        id: 'autoCapture:${draft.id}',
        type: 'autoCapturePending',
        category: ActivityCategory.pending,
        title: title,
        body: body,
        // 交易时间优先：用户看到的是「花这笔钱的时间」，不是抓取时间。
        time: draft.time ?? draft.capturedAt,
        related: ActivityRelated('autoCapture', draft.id),
        searchParts: [
          aiSourceShortLabel(draft.sourceType),
          '自动记账',
          '待确认',
          if (app.isNotEmpty) app,
          draft.merchant ?? '',
          draft.note ?? '',
          if (amountText != null) amountText,
          if (isRefund) '退款',
          if (isIncome) '收入',
        ],
      ),
    );
  }
  return result;
}
