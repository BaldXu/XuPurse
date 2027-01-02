import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/backup/auto_backup_service.dart';
import '../data/backup/backup_reminder_store.dart';
import '../data/backup/backup_v3_service.dart';

/// 备份 UI 状态（V3：三开关 / 位置 / 保留数量 / 自动备份 / 失败信息）。
class AutoBackupState {
  const AutoBackupState({
    required this.enabled,
    this.lastSuccessAt,
    this.dir,
    this.includeDatabase = true,
    this.includeConfig = true,
    this.includeImages = true,
    this.retention = 30,
    this.messagesEnabled = true,
    this.lastError,
    this.lastErrorCode,
    this.lastWarning,
    this.lastErrorAt,
  });

  final bool enabled;

  /// 上次成功备份时间（毫秒；任意手动/自动备份都算）。
  final int? lastSuccessAt;

  /// 备份位置 token：Android SAF 树 URI / 桌面父路径 / Web 目录名；null = 默认。
  final String? dir;

  final bool includeDatabase;
  final bool includeConfig;
  final bool includeImages;
  final int retention;
  final bool messagesEnabled;

  final String? lastError;
  final String? lastErrorCode;
  final String? lastWarning;
  final int? lastErrorAt;

  AutoBackupState copyWith({
    bool? enabled,
    int? lastSuccessAt,
    String? dir,
    bool? includeDatabase,
    bool? includeConfig,
    bool? includeImages,
    int? retention,
    bool? messagesEnabled,
    String? lastError,
    String? lastErrorCode,
    String? lastWarning,
    int? lastErrorAt,
  }) => AutoBackupState(
    enabled: enabled ?? this.enabled,
    lastSuccessAt: lastSuccessAt ?? this.lastSuccessAt,
    dir: dir ?? this.dir,
    includeDatabase: includeDatabase ?? this.includeDatabase,
    includeConfig: includeConfig ?? this.includeConfig,
    includeImages: includeImages ?? this.includeImages,
    retention: retention ?? this.retention,
    messagesEnabled: messagesEnabled ?? this.messagesEnabled,
    lastError: lastError ?? this.lastError,
    lastErrorCode: lastErrorCode ?? this.lastErrorCode,
    lastWarning: lastWarning ?? this.lastWarning,
    lastErrorAt: lastErrorAt ?? this.lastErrorAt,
  );
}

final autoBackupProvider =
    NotifierProvider<AutoBackupNotifier, AutoBackupState>(
      AutoBackupNotifier.new,
    );

class AutoBackupNotifier extends Notifier<AutoBackupState> {
  static SharedPreferences? _prefsCache;

  static Future<void> init() async {
    _prefsCache = await SharedPreferences.getInstance();
  }

  @override
  AutoBackupState build() => _fromPrefs(_prefsCache);

  static AutoBackupState _fromPrefs(SharedPreferences? p) {
    if (p == null) return const AutoBackupState(enabled: false);
    final comps = BackupV3Prefs.componentsFromPrefs(p);
    final last = p.getInt(BackupV3Prefs.lastSuccessAt) ??
        BackupReminderStore.readLastSuccessAt(p);
    return AutoBackupState(
      enabled: p.getBool(AutoBackupService.kEnabled) ?? false,
      lastSuccessAt: last > 0 ? last : null,
      dir: BackupV3Prefs.locationFromPrefs(p),
      includeDatabase: comps.database,
      includeConfig: comps.config,
      includeImages: comps.images,
      retention: BackupV3Prefs.retentionFromPrefs(p),
      messagesEnabled: p.getBool(AutoBackupService.kMessages) ?? true,
      lastError: p.getString(AutoBackupService.kLastError),
      lastErrorCode: p.getString(AutoBackupService.kLastErrorCode),
      lastWarning: p.getString(AutoBackupService.kLastWarning),
      lastErrorAt: p.getInt(AutoBackupService.kLastErrorAt),
    );
  }

  Future<void> refreshFromPrefs() async {
    final p = await SharedPreferences.getInstance();
    _prefsCache = p;
    state = _fromPrefs(p);
  }

  Future<void> setEnabled(bool value) async {
    final p = await SharedPreferences.getInstance();
    _prefsCache = p;
    await p.setBool(AutoBackupService.kEnabled, value);
    state = state.copyWith(enabled: value);
  }

  Future<void> setDir(String? dir) async {
    final p = await SharedPreferences.getInstance();
    _prefsCache = p;
    if (dir == null || dir.isEmpty) {
      await p.remove(BackupV3Prefs.dir);
    } else {
      await p.setString(BackupV3Prefs.dir, dir);
    }
    state = state.copyWith(dir: dir);
  }

  Future<void> setIncludeDatabase(bool value) async {
    final p = await SharedPreferences.getInstance();
    _prefsCache = p;
    await p.setBool(BackupV3Prefs.includeDatabase, value);
    state = state.copyWith(includeDatabase: value);
  }

  Future<void> setIncludeConfig(bool value) async {
    final p = await SharedPreferences.getInstance();
    _prefsCache = p;
    await p.setBool(BackupV3Prefs.includeConfig, value);
    state = state.copyWith(includeConfig: value);
  }

  Future<void> setIncludeImages(bool value) async {
    final p = await SharedPreferences.getInstance();
    _prefsCache = p;
    await p.setBool(BackupV3Prefs.includeImages, value);
    state = state.copyWith(includeImages: value);
  }

  Future<void> setRetention(int value) async {
    final v = value.clamp(1, 500);
    final p = await SharedPreferences.getInstance();
    _prefsCache = p;
    await p.setInt(BackupV3Prefs.retention, v);
    state = state.copyWith(retention: v);
  }

  Future<void> setMessagesEnabled(bool value) async {
    final p = await SharedPreferences.getInstance();
    _prefsCache = p;
    await p.setBool(AutoBackupService.kMessages, value);
    state = state.copyWith(messagesEnabled: value);
  }
}
