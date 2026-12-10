import '../../core/constants/enums.dart';
import '../../data/database/app_database.dart';
import 'recurrence.dart';
import 'recurring_types.dart';

extension RecurringRuleX on RecurringRule {
  RecurrenceSpec get specOf => RecurrenceSpec(
    freq: RecurrenceFreqX.parse(freq),
    intervalDays: intervalDays,
    weekdays: (weekdays ?? '')
        .split(',')
        .where((e) => e.trim().isNotEmpty)
        .map(int.parse)
        .toList(),
    dayOfMonth: dayOfMonth ?? 1,
    monthOfYear: monthOfYear ?? 1,
  );

  BillType get billType => BillType.values.firstWhere(
    (t) => t.name == type,
    orElse: () => BillType.expense,
  );

  RecurringStatus get statusEnum => RecurringStatusX.parse(status);

  DateTime get startAtDate => DateTime.fromMillisecondsSinceEpoch(startAt);

  DateTime? get endAtDate =>
      endAt == null ? null : DateTime.fromMillisecondsSinceEpoch(endAt!);

  DateTime? get nextRunDate => nextRunAt == null
      ? null
      : DateTime.fromMillisecondsSinceEpoch(nextRunAt!);

  DateTime? get lastRunDate => lastRunAt == null
      ? null
      : DateTime.fromMillisecondsSinceEpoch(lastRunAt!);

  /// 计划执行时刻（时:分）的展示文本。
  String get timeLabel {
    final h = (timeOfDay ~/ 60).toString().padLeft(2, '0');
    final m = (timeOfDay % 60).toString().padLeft(2, '0');
    return '$h:$m';
  }
}

extension RecurringExecutionX on RecurringExecution {
  RecurringExecutionStatus get statusEnum =>
      RecurringExecutionStatusX.parse(status);

  DateTime get scheduledDate =>
      DateTime.fromMillisecondsSinceEpoch(scheduledAt);

  DateTime get generatedDate =>
      DateTime.fromMillisecondsSinceEpoch(generatedAt);

  bool get isSuccess => statusEnum == RecurringExecutionStatus.ok;
  bool get isReverted => statusEnum == RecurringExecutionStatus.reverted;
  bool get isFailed => statusEnum == RecurringExecutionStatus.failed;
}
