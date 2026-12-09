/// 自动记账状态层：设置（prefs + 下发原生）、待确认列表、能力状态、同步控制器。
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/auto_capture/auto_capture_platform.dart';
import '../data/database/app_database.dart';
import '../data/repositories/auto_capture_repository.dart';
import '../domain/auto_capture/auto_capture_models.dart';
import '../domain/services/auto_capture_service.dart';
import 'providers.dart';

/// 自动记账设置（全局偏好，跨账本共享）。
class AutoCaptureSettings {
  const AutoCaptureSettings({
    required this.enabled,
    required this.targets,
    required this.ocrEnabled,
    required this.screenshotConsent,
  });

  /// 总开关（默认关：用户必须主动开启）。
  final bool enabled;

  /// 监听的目标应用包名集合。
  final Set<String> targets;

  /// OCR 二级识别开关（Phase 4 才真正生效，先占位）。
  final bool ocrEnabled;

  /// 允许无障碍截图用于 OCR（默认关，向导里一次性同意）。
  final bool screenshotConsent;

  AutoCaptureSettings copyWith({
    bool? enabled,
    Set<String>? targets,
    bool? ocrEnabled,
    bool? screenshotConsent,
  }) {
    return AutoCaptureSettings(
      enabled: enabled ?? this.enabled,
      targets: targets ?? this.targets,
      ocrEnabled: ocrEnabled ?? this.ocrEnabled,
      screenshotConsent: screenshotConsent ?? this.screenshotConsent,
    );
  }

  /// 内置目标应用的默认值（只含当前真正支持采集的应用）。
  static Set<String> get defaultTargets => kSupportedTargetPackages;
}

class AutoCaptureNotifier extends Notifier<AutoCaptureSettings> {
  static const _keyEnabled = 'auto_capture_enabled';
  static const _keyTargets = 'auto_capture_targets';
  static const _keyOcr = 'auto_capture_ocr';
  static const _keyConsent = 'auto_capture_screenshot_consent';

  static SharedPreferences? _prefsCache;

  /// main 启动时预热（build 需要同步读取）。
  static Future<void> init() async {
    _prefsCache = await SharedPreferences.getInstance();
  }

  @override
  AutoCaptureSettings build() {
    final prefs = _prefsCache;
    final rawTargets = prefs?.getStringList(_keyTargets);
    return AutoCaptureSettings(
      enabled: prefs?.getBool(_keyEnabled) ?? false,
      targets: rawTargets == null
          ? AutoCaptureSettings.defaultTargets
          : rawTargets.toSet(),
      ocrEnabled: prefs?.getBool(_keyOcr) ?? false,
      screenshotConsent: prefs?.getBool(_keyConsent) ?? false,
    );
  }

  Future<void> setEnabled(bool value) async {
    if (state.enabled == value) return;
    state = state.copyWith(enabled: value);
    final prefs = await SharedPreferences.getInstance();
    _prefsCache = prefs;
    await prefs.setBool(_keyEnabled, value);
    await pushConfig();
  }

  Future<void> setTarget(String packageName, bool enabled) async {
    final targets = {...state.targets};
    if (enabled) {
      targets.add(packageName);
    } else {
      targets.remove(packageName);
    }
    state = state.copyWith(targets: targets);
    final prefs = await SharedPreferences.getInstance();
    _prefsCache = prefs;
    await prefs.setStringList(_keyTargets, targets.toList());
    await pushConfig();
  }

  Future<void> setOcrEnabled(bool value) async {
    if (state.ocrEnabled == value) return;
    state = state.copyWith(ocrEnabled: value);
    final prefs = await SharedPreferences.getInstance();
    _prefsCache = prefs;
    await prefs.setBool(_keyOcr, value);
  }

  Future<void> setScreenshotConsent(bool value) async {
    if (state.screenshotConsent == value) return;
    state = state.copyWith(screenshotConsent: value);
    final prefs = await SharedPreferences.getInstance();
    _prefsCache = prefs;
    await prefs.setBool(_keyConsent, value);
  }

  /// 把开关与白名单下发给原生（原生据此设置 serviceInfo.packageNames）。
  Future<void> pushConfig() async {
    await AutoCapturePlatform.setConfig(
      enabled: state.enabled,
      // 只下发当前支持的包名：旧版存下来的「微信」不会再把白名单撑大。
      targets: state.targets.where(kSupportedTargetPackages.contains).toList(),
    );
  }
}

final autoCaptureSettingsProvider =
    NotifierProvider<AutoCaptureNotifier, AutoCaptureSettings>(
      AutoCaptureNotifier.new,
    );

final autoCaptureRepoProvider = Provider<AutoCaptureRepository>(
  (ref) => AutoCaptureRepository(ref.watch(dbProvider)),
);

final autoCaptureServiceProvider = Provider<AutoCaptureService>(
  (ref) => AutoCaptureService(ref.watch(autoCaptureRepoProvider)),
);

/// 待确认候选（新抓取在前）。push 进出的页面级流，用 autoDispose。
final autoCaptureDraftsProvider =
    StreamProvider.autoDispose<List<AutoCaptureDraft>>(
      (ref) => ref.watch(autoCaptureRepoProvider).watchPending(),
    );

/// 原生能力/权限/连接状态。刷新时机：进入页面、切回前台、每次同步后。
final autoCaptureStatusProvider = FutureProvider<AutoCaptureStatus>(
  (ref) => AutoCapturePlatform.status(),
);

final autoCaptureControllerProvider = Provider<AutoCaptureController>(
  (ref) => AutoCaptureController(ref),
);

/// 自动记账控制器：同步原生队列 + 调试用的模拟采集。
class AutoCaptureController {
  AutoCaptureController(this._ref);

  final Ref _ref;

  /// 把原生队列搬进数据库；顺带把当前配置下发给原生（开关可能已变）。
  Future<AutoCaptureSyncResult> sync() async {
    final settings = _ref.read(autoCaptureSettingsProvider);
    try {
      await AutoCapturePlatform.setConfig(
        enabled: settings.enabled,
        targets: settings.targets
            .where(kSupportedTargetPackages.contains)
            .toList(),
      );
    } catch (_) {
      // 非 Android 平台（Web/桌面）没有通道，静默跳过。
    }
    if (!settings.enabled) {
      _ref.invalidate(autoCaptureStatusProvider);
      return AutoCaptureSyncResult.empty;
    }
    final result = await _ref.read(autoCaptureServiceProvider).sync();
    _ref.invalidate(autoCaptureStatusProvider);
    return result;
  }
}
