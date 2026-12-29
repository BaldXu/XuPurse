import 'dart:convert';

import '../../core/constants/enums.dart';
import '../recurring/recurrence.dart';

/// 快捷记账的金额模式。
enum QuickAmountMode {
  fixed('fixed', '固定金额'),
  last('last', '使用最近一次金额'),
  input('input', '每次输入金额');

  const QuickAmountMode(this.value, this.label);

  final String value;
  final String label;

  String get hint => switch (this) {
    QuickAmountMode.fixed => '点击直接生成账单，不用再输入金额',
    QuickAmountMode.last => '默认带入最近一次金额，可在记账时修改',
    QuickAmountMode.input => '每次点击都弹出金额输入',
  };

  static QuickAmountMode parse(String? raw) {
    for (final m in values) {
      if (m.value == raw) return m;
    }
    return QuickAmountMode.fixed;
  }
}

/// 推荐可信度：只用于排序与展示策略，不向用户展示分数。
enum QuickConfidence { low, medium, high }

/// 推荐分析用的历史账单视图（由账单行 + 分类 + 标签拼出）。
class RecommendationBill {
  const RecommendationBill({
    required this.billId,
    required this.type,
    required this.amount,
    required this.time,
    required this.categoryId,
    required this.categoryName,
    this.categoryIcon,
    this.accountId,
    this.comment,
    this.tagIds = const [],
  });

  final String billId;
  final String type;
  final int amount; // 万分之元
  final int time; // 毫秒时间戳
  final String categoryId;
  final String categoryName;
  final String? categoryIcon;
  final String? accountId;
  final String? comment;
  final List<String> tagIds;

  DateTime get date => DateTime.fromMillisecondsSinceEpoch(time);

  BillType get billType => BillType.values.firstWhere(
    (t) => t.name == type,
    orElse: () => BillType.expense,
  );
}

/// 高频消费推荐 → 快捷记账。
class QuickSuggestion {
  const QuickSuggestion({
    required this.fingerprint,
    required this.name,
    this.icon,
    this.categoryId,
    this.accountId,
    this.comment,
    required this.amountMode,
    required this.amount,
    required this.count,
    required this.reasons,
    required this.confidence,
    required this.matches,
  });

  /// 去重/忽略用指纹（`quick:<归一化名称>`）。
  final String fingerprint;

  final String name;
  final String? icon;
  final String? categoryId;
  final String? accountId;
  final String? comment;
  final QuickAmountMode amountMode;

  /// 固定金额 = 建议金额；可变金额 = 最近一次金额（0 表示暂无）。
  final int amount;

  /// 近 30 天消费次数。
  final int count;

  /// 推荐依据（直接给用户看）。
  final List<String> reasons;

  final QuickConfidence confidence;

  /// 命中的历史账单（按时间倒序，供「查看历史记录」）。
  final List<RecommendationBill> matches;
}

/// 周期消费推荐 → 周期记账。
class RecurringSuggestion {
  const RecurringSuggestion({
    required this.fingerprint,
    required this.name,
    this.icon,
    this.categoryId,
    this.accountId,
    this.comment,
    required this.amount,
    required this.freq,
    required this.dayOfMonth,
    this.weekday,
    this.monthOfYear,
    required this.nextDate,
    required this.count,
    required this.reasons,
    required this.confidence,
    required this.matches,
  });

  final String fingerprint;
  final String name;
  final String? icon;
  final String? categoryId;
  final String? accountId;
  final String? comment;
  final int amount;
  final RecurrenceFreq freq;
  final int dayOfMonth;

  /// 每周：1=周一…7=周日。
  final int? weekday;

  /// 每年：1..12。
  final int? monthOfYear;

  /// 推测的下一次执行日期（预填到周期表单的开始日期，避免历史补记）。
  final DateTime nextDate;

  /// 历史记录次数。
  final int count;

  final List<String> reasons;
  final QuickConfidence confidence;
  final List<RecommendationBill> matches;
}

/// 快捷项目标签 JSON 解码（坏数据按空处理）。
List<String> decodeQuickTagIds(String? raw) {
  if (raw == null || raw.isEmpty) return const [];
  try {
    final decoded = jsonDecode(raw);
    if (decoded is List) {
      return [for (final e in decoded) if (e is String) e];
    }
  } catch (_) {
    // 忽略：历史坏数据按空标签处理
  }
  return const [];
}

/// 快捷项目标签 JSON 编码（空集合存 null）。
String? encodeQuickTagIds(Iterable<String> ids) {
  final list = ids.where((e) => e.isNotEmpty).toList();
  if (list.isEmpty) return null;
  return jsonEncode(list);
}
