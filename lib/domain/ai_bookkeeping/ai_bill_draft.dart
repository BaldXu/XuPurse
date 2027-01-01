/// AI 记账理解引擎产出的单条交易草稿（截图 / 后续语音 / 文字入口共用）。
///
/// 字段约定：不确定就是 null，绝不为填满字段而编造；分类 / 标签 / 账户只
/// 保存与用户现有数据严格匹配成功的 id，未匹配的原因写进 [needsConfirm]。
library;

class AiBillDraft {
  const AiBillDraft({
    required this.type,
    required this.amount,
    required this.currencyCode,
    required this.time,
    required this.merchant,
    required this.categoryId,
    required this.categoryName,
    required this.tagIds,
    required this.accountId,
    required this.note,
    required this.evidence,
    required this.txId,
    required this.needsConfirm,
    required this.confidence,
  });

  /// expense / income / refund / transfer / unknown
  final String type;

  /// 万分之元；null = AI 没有识别出金额。
  final int? amount;

  /// ISO 4217 货币代码；null = 无法判断。
  final String? currencyCode;

  /// 交易时间（毫秒）；null = 内容里没有明确时间。
  final int? time;

  /// 商家 / 收款方 / 对方名称。
  final String? merchant;

  /// 与现有分类严格匹配成功的分类 id。
  final String? categoryId;

  /// 分类完整路径（如「餐饮/饮品」），仅匹配成功时有值。
  final String? categoryName;

  /// 与现有标签严格匹配成功的标签 id。
  final List<String> tagIds;

  /// 与现有账户严格匹配成功的账户 id。
  final String? accountId;

  final String? note;

  /// 识别依据（图片 / 文字里的原文片段），用于人工核对。
  final String? evidence;

  /// 交易单号 / 订单号。
  final String? txId;

  /// 需要用户确认的原因（AI 给出 + 本地校验补充，已去重）。
  final List<String> needsConfirm;

  /// 0-100。
  final int confidence;
}

/// 一次 AI 理解的完整结果。
class AiBookkeepingResult {
  const AiBookkeepingResult({
    required this.isTransaction,
    required this.reason,
    required this.bills,
    required this.rawText,
  });

  /// 内容是否代表真实交易。
  final bool isTransaction;

  /// 非交易时的原因说明（AI 原文或兜底文案）。
  final String reason;

  final List<AiBillDraft> bills;

  /// AI 返回的原始文本（排错用，不直接展示）。
  final String rawText;
}
