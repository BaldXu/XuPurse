/// 周期记账的业务枚举与常量（纯 Dart）。
library;

/// 规则状态。
enum RecurringStatus { active, paused, ended }

extension RecurringStatusX on RecurringStatus {
  String get label => switch (this) {
    RecurringStatus.active => '进行中',
    RecurringStatus.paused => '已暂停',
    RecurringStatus.ended => '已结束',
  };

  static RecurringStatus parse(String? raw) {
    for (final s in RecurringStatus.values) {
      if (s.name == raw) return s;
    }
    return RecurringStatus.active;
  }
}

/// 执行记录状态。
enum RecurringExecutionStatus { ok, reverted, failed }

extension RecurringExecutionStatusX on RecurringExecutionStatus {
  static RecurringExecutionStatus parse(String? raw) {
    for (final s in RecurringExecutionStatus.values) {
      if (s.name == raw) return s;
    }
    return RecurringExecutionStatus.ok;
  }
}

/// 账单 extra 里的来源标记键（不改 bills 表结构）。
const String kExtraRecurringRuleId = 'recurringRuleId';
const String kExtraRecurringExecutionId = 'recurringExecutionId';

/// 编辑页「接下来 5 次」预览条数。
const int kRecurringPreviewCount = 5;

/// 单次检查最多补记的笔数（超出部分下次启动继续推进，避免长眠一年一次生成上千笔）。
const int kRecurringMaxPerRun = 100;

/// 连续失败多少次后跳过该日期（避免坏规则每次启动都卡住）。
const int kRecurringMaxFailures = 3;

/// 周期记账异常（面向用户的原因）。
class RecurringException implements Exception {
  const RecurringException(this.message);

  final String message;

  @override
  String toString() => message;
}
