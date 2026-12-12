import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/backup/auto_backup_service.dart';
import '../data/backup/backup_reminder_store.dart';

/// 备份提醒状态：开关 + 上次成功备份时间（动态中心据此投影提醒消息）。
class BackupReminderState {
  const BackupReminderState({
    required this.enabled,
    required this.lastBackupAt,
    required this.anchorAt,
    this.epoch = 0,
  });

  /// 「备份提醒」开关（默认开）。关掉后不再生成任何提醒消息。
  final bool enabled;

  /// 上次成功备份时间（毫秒）；0 = 从未备份过。
  final int lastBackupAt;

  /// 从未备份过时用来算「多少天没备份」的基线（首次启动本功能的时间）。
  final int anchorAt;

  /// 开关重开的代号（见 [BackupReminderStore.kEpoch]）。
  final int epoch;

  /// 提醒判断用的基线：备份过就按上次备份算，没备份过按首次启用时间算。
  int get baseline => lastBackupAt > 0 ? lastBackupAt : anchorAt;

  BackupReminderState copyWith({
    bool? enabled,
    int? lastBackupAt,
    int? anchorAt,
    int? epoch,
  }) {
    return BackupReminderState(
      enabled: enabled ?? this.enabled,
      lastBackupAt: lastBackupAt ?? this.lastBackupAt,
      anchorAt: anchorAt ?? this.anchorAt,
      epoch: epoch ?? this.epoch,
    );
  }
}

/// 备份提醒：持久化在 SharedPreferences（main 预热缓存，build 同步读取）。
final backupReminderProvider =
    NotifierProvider<BackupReminderNotifier, BackupReminderState>(
      BackupReminderNotifier.new,
    );

class BackupReminderNotifier extends Notifier<BackupReminderState> {
  static SharedPreferences? _prefsCache;

  /// main 启动时调用：预热缓存 + 首次运行写入基线时间。
  static Future<void> init() async {
    _prefsCache = await SharedPreferences.getInstance();
    await BackupReminderStore.ensureAnchor();
  }

  @override
  BackupReminderState build() {
    final p = _prefsCache;
    return _fromPrefs(p);
  }

  static BackupReminderState _fromPrefs(SharedPreferences? p) {
    if (p == null) {
      // 理论上 init 一定会先跑；兜底按「默认开启 + 今天为基线」处理，不崩。
      final now = DateTime.now().millisecondsSinceEpoch;
      return BackupReminderState(enabled: true, lastBackupAt: 0, anchorAt: now);
    }
    final manualAt = BackupReminderStore.readLastSuccessAt(p);
    // 旧版本只记录定时备份时间（kLastAt）：升级用户的历史备份也算数。
    final legacyAutoAt = p.getInt(AutoBackupService.kLastAt) ?? 0;
    return BackupReminderState(
      enabled: BackupReminderStore.readEnabled(p),
      lastBackupAt: manualAt > legacyAutoAt ? manualAt : legacyAutoAt,
      anchorAt: BackupReminderStore.readAnchorAt(p),
      epoch: BackupReminderStore.readEpoch(p),
    );
  }

  /// 重新读一遍 prefs（自动备份跑完 / App 回前台时对齐时间线）。
  Future<void> reload() async {
    final p = await SharedPreferences.getInstance();
    _prefsCache = p;
    state = _fromPrefs(p);
  }

  /// 开关切换。从关到开时代号 +1：提醒重新变成未读，别被旧指纹压住。
  Future<void> setEnabled(bool value) async {
    await BackupReminderStore.writeEnabled(value);
    final epoch = value && !state.enabled
        ? await BackupReminderStore.bumpEpoch()
        : state.epoch;
    state = state.copyWith(enabled: value, epoch: epoch);
  }

  /// 记一次备份成功（手动备份成功后由备份页调用）。
  Future<void> markBackedUp() async {
    await BackupReminderStore.writeLastSuccessAt();
    await reload();
  }
}
