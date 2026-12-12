import 'package:shared_preferences/shared_preferences.dart';

/// 备份提醒的持久化（SharedPreferences，键统一 `backup_reminder_` 前缀）。
///
/// 这些键在 `BackupService._exportSettings` 里被前缀排除：都属于本机提醒
/// 状态，跟着备份跑到别的设备会让提醒错乱，也没必要随备份导出。
abstract final class BackupReminderStore {
  /// 「备份提醒」开关（默认开）。
  static const String kEnabled = 'backup_reminder_enabled';

  /// 上次成功备份时间（毫秒）：手动 / 定时（含立即备份）成功都写。
  static const String kLastSuccessAt = 'backup_reminder_last_success_at';

  /// 从未备份过时的基线时间（首次启动本功能时写入，之后不再改）。
  static const String kAnchorAt = 'backup_reminder_anchor_at';

  /// 开关重新打开的代号：每次从关到开 +1，让提醒重新成为「一条新消息」，
  /// 不会因为旧指纹已读而不再冒红点。
  static const String kEpoch = 'backup_reminder_epoch';

  /// 默认开启：键不存在 = 用户没关过。
  static bool readEnabled(SharedPreferences p) => p.getBool(kEnabled) ?? true;

  static int readLastSuccessAt(SharedPreferences p) =>
      p.getInt(kLastSuccessAt) ?? 0;

  static int readAnchorAt(SharedPreferences p) => p.getInt(kAnchorAt) ?? 0;

  static int readEpoch(SharedPreferences p) => p.getInt(kEpoch) ?? 0;

  /// 首次运行写入基线（已有则保持原值），返回最终基线。
  static Future<int> ensureAnchor() async {
    final prefs = await SharedPreferences.getInstance();
    final existing = prefs.getInt(kAnchorAt);
    if (existing != null && existing > 0) return existing;
    final now = DateTime.now().millisecondsSinceEpoch;
    await prefs.setInt(kAnchorAt, now);
    return now;
  }

  static Future<void> writeEnabled(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(kEnabled, value);
  }

  /// 记一次「备份成功」。定时备份服务（无 Riverpod 上下文）也直接调它。
  static Future<void> writeLastSuccessAt([int? at]) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(
      kLastSuccessAt,
      at ?? DateTime.now().millisecondsSinceEpoch,
    );
  }

  /// 开关从关到开：代号 +1（新提醒指纹 = 重新未读）。
  static Future<int> bumpEpoch() async {
    final prefs = await SharedPreferences.getInstance();
    final next = readEpoch(prefs) + 1;
    await prefs.setInt(kEpoch, next);
    return next;
  }
}
