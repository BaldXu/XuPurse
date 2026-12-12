import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/backup/auto_backup_service.dart';

/// 定时备份 UI 状态（任务开关 / 上次时间 / 加密密码 / 保存目录 / 备份内容）。
class AutoBackupState {
  const AutoBackupState({
    required this.enabled,
    this.lastAt,
    this.hasPassword = false,
    this.dir,
    this.includeSettings = true,
    this.messagesEnabled = true,
    this.lastError,
    this.lastErrorCode,
    this.lastWarning,
    this.lastErrorAt,
  });

  final bool enabled;

  /// 上次自动备份时间（毫秒）；从未备份过为 null。
  final int? lastAt;

  /// 是否已设置定时备份加密密码。
  final bool hasPassword;

  /// 已配置的保存目录（IO：路径；Web：目录名）；null = 默认位置。
  final String? dir;

  /// 备份内容是否包含应用设置。
  final bool includeSettings;

  /// 是否在动态中心提示定时备份结果（成功记录 / 失败待办）。默认开。
  final bool messagesEnabled;

  /// 上次自动备份失败原因（成功时为空）。
  final String? lastError;

  /// 上次失败分类（决定「怎么办」的建议与去重指纹）。
  final String? lastErrorCode;

  /// 上次「提示」（备份成功但有话说，例如自选目录失效已退回默认位置）。
  final String? lastWarning;

  /// 上次失败发生时间（毫秒；无失败为 null）。动态中心「备份失败」待办用。
  final int? lastErrorAt;

  AutoBackupState copyWith({
    bool? enabled,
    int? lastAt,
    bool? hasPassword,
    String? dir,
    bool? includeSettings,
    bool? messagesEnabled,
    String? lastError,
    String? lastErrorCode,
    String? lastWarning,
    int? lastErrorAt,
  }) {
    return AutoBackupState(
      enabled: enabled ?? this.enabled,
      lastAt: lastAt ?? this.lastAt,
      hasPassword: hasPassword ?? this.hasPassword,
      dir: dir ?? this.dir,
      includeSettings: includeSettings ?? this.includeSettings,
      messagesEnabled: messagesEnabled ?? this.messagesEnabled,
      lastError: lastError ?? this.lastError,
      lastErrorCode: lastErrorCode ?? this.lastErrorCode,
      lastWarning: lastWarning ?? this.lastWarning,
      lastErrorAt: lastErrorAt ?? this.lastErrorAt,
    );
  }
}

/// 定时备份状态：持久化到 SharedPreferences（main 预热缓存）。
final autoBackupProvider =
    NotifierProvider<AutoBackupNotifier, AutoBackupState>(
      AutoBackupNotifier.new,
    );

class AutoBackupNotifier extends Notifier<AutoBackupState> {
  static SharedPreferences? _prefsCache;

  /// main 启动时调用，预热 SharedPreferences 缓存（build 同步读取）。
  static Future<void> init() async {
    _prefsCache = await SharedPreferences.getInstance();
  }

  @override
  AutoBackupState build() {
    return _fromPrefs(_prefsCache);
  }

  static AutoBackupState _fromPrefs(SharedPreferences? p) {
    return AutoBackupState(
      enabled: p?.getBool(AutoBackupService.kEnabled) ?? false,
      lastAt: p?.getInt(AutoBackupService.kLastAt),
      hasPassword: (p?.getString(AutoBackupService.kPassword) ?? '').isNotEmpty,
      dir: p?.getString(AutoBackupService.kDir),
      includeSettings: p?.getBool(AutoBackupService.kIncludeSettings) ?? true,
      messagesEnabled: p?.getBool(AutoBackupService.kMessages) ?? true,
      lastError: p?.getString(AutoBackupService.kLastError),
      lastErrorCode: p?.getString(AutoBackupService.kLastErrorCode),
      lastWarning: p?.getString(AutoBackupService.kLastWarning),
      lastErrorAt: p?.getInt(AutoBackupService.kLastErrorAt),
    );
  }

  /// 从 SharedPreferences 重新读一遍状态（备份跑完/失败后刷新用）。
  Future<void> refreshFromPrefs() async {
    final p = await SharedPreferences.getInstance();
    _prefsCache = p;
    state = _fromPrefs(p);
  }

  /// 设置（或清除，传 null）定时备份保存目录。
  Future<void> setDir(String? dir) async {
    state = state.copyWith(dir: dir);
    final prefs = await SharedPreferences.getInstance();
    _prefsCache = prefs;
    if (dir == null || dir.isEmpty) {
      await prefs.remove(AutoBackupService.kDir);
    } else {
      await prefs.setString(AutoBackupService.kDir, dir);
    }
  }

  /// 保存定时备份任务：启用（enabled=true）并持久化备份内容选择。
  Future<void> saveTask({required bool includeSettings}) async {
    state = state.copyWith(enabled: true, includeSettings: includeSettings);
    final prefs = await SharedPreferences.getInstance();
    _prefsCache = prefs;
    await prefs.setBool(AutoBackupService.kEnabled, true);
    await prefs.setBool(AutoBackupService.kIncludeSettings, includeSettings);
  }

  Future<void> setEnabled(bool value) async {
    state = state.copyWith(enabled: value);
    final prefs = await SharedPreferences.getInstance();
    _prefsCache = prefs;
    await prefs.setBool(AutoBackupService.kEnabled, value);
  }

  /// 「定时备份消息」开关：关掉后动态中心不再提示备份成功/失败。
  Future<void> setMessagesEnabled(bool value) async {
    state = state.copyWith(messagesEnabled: value);
    final prefs = await SharedPreferences.getInstance();
    _prefsCache = prefs;
    await prefs.setBool(AutoBackupService.kMessages, value);
  }

  /// 设置定时备份加密密码（空串 = 清除）。
  Future<void> setPassword(String password) async {
    state = state.copyWith(hasPassword: password.isNotEmpty);
    final prefs = await SharedPreferences.getInstance();
    _prefsCache = prefs;
    if (password.isEmpty) {
      await prefs.remove(AutoBackupService.kPassword);
    } else {
      await prefs.setString(AutoBackupService.kPassword, password);
    }
  }
}
