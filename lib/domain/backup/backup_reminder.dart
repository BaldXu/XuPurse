/// 备份提醒：纯逻辑（无 IO、无 Riverpod）。
///
/// 规则（2026-12-12 用户定）：
/// - 手动备份、定时备份（含「立即备份」）成功都算「备份过」；
/// - 距上次成功备份超过 7 天 → 动态中心发一条「通知」类消息提醒去备份；
/// - 之后每再满 7 天续一次新的提醒（同一个 7 天周期内指纹不变，已读状态稳定）；
/// - 用户长按「不再提醒」3 秒 = 关掉「备份提醒」开关，消息随之消失；
///   开关可在「数据管理」重新打开，重开时重新变成未读（不记旧已读）。
///
/// 只算状态、不写存储：持久化见 `data/backup/backup_reminder_store.dart`。
library;

/// 提醒间隔：7 天没备份就提醒。
const Duration kBackupReminderInterval = Duration(days: 7);

/// 一次「该提醒了」的判定结果（不可变）。
class BackupOverdueStatus {
  const BackupOverdueStatus({
    required this.lastBackupAt,
    required this.dueAt,
    required this.daysSince,
    required this.period,
  });

  /// 计算用的基线时间（毫秒）：上次成功备份时间；
  /// 从未备份过时由调用方传入「首次启用提醒」的基线。
  final int lastBackupAt;

  /// 本期提醒的「应出现时间」= 基线 + [period] × 7 天。
  /// 用固定时间而不是 now，消息排序与「x 天前」文案才不会每帧乱跳。
  final int dueAt;

  /// 距上次备份的天数（向下取整，≥7）。
  final int daysSince;

  /// 第几个 7 天周期（1 起）：同一周期内消息指纹不变。
  final int period;

  /// 消息指纹：周期或基线一变就是一条新消息（拿回未读红点）。
  String get id => 'backupOverdue:$lastBackupAt:$period';
}

/// 判断此刻是否该提醒：未满 7 天 / 没有基线时返回 null。
///
/// [now] 可注入，便于测试；默认取当前时间。
BackupOverdueStatus? backupOverdueStatus({
  required int lastBackupAt,
  int? now,
}) {
  if (lastBackupAt <= 0) return null;
  final at = now ?? DateTime.now().millisecondsSinceEpoch;
  final elapsed = at - lastBackupAt;
  if (elapsed < kBackupReminderInterval.inMilliseconds) return null;
  final period = elapsed ~/ kBackupReminderInterval.inMilliseconds;
  return BackupOverdueStatus(
    lastBackupAt: lastBackupAt,
    dueAt: lastBackupAt + kBackupReminderInterval.inMilliseconds * period,
    daysSince: elapsed ~/ Duration.millisecondsPerDay,
    period: period,
  );
}
