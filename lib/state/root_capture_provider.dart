/// ROOT 权限（实验性）状态层：开关 + 最近一次授权检查。
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/auto_capture/auto_capture_platform.dart';
import 'auto_capture_provider.dart';

/// ROOT 通道设置。
class RootCaptureSettings {
  const RootCaptureSettings({required this.enabled, this.granted = false});

  /// 是否使用 ROOT 权限（替代无障碍权限完成识屏与监听）。
  final bool enabled;

  /// 最近一次检查：root 是否已授权给 XuPurse。
  final bool granted;

  RootCaptureSettings copyWith({bool? enabled, bool? granted}) =>
      RootCaptureSettings(
        enabled: enabled ?? this.enabled,
        granted: granted ?? this.granted,
      );

  /// ROOT 通道是否可用（开关开着且已授权）。
  bool get hasPermission => enabled && granted;
}

class RootCaptureNotifier extends Notifier<RootCaptureSettings> {
  static const _keyEnabled = 'root_capture_enabled';

  static SharedPreferences? _prefsCache;
  static bool _grantedCache = false;

  /// main 启动时预热（build 同步读取）。
  static Future<void> init() async {
    _prefsCache = await SharedPreferences.getInstance();
  }

  @override
  RootCaptureSettings build() {
    final prefs = _prefsCache;
    return RootCaptureSettings(
      enabled: prefs?.getBool(_keyEnabled) ?? false,
      granted: _grantedCache,
    );
  }

  /// 检查 root 授权（不主动弹窗：已授权时 su 直接返回）。
  Future<bool> check() async {
    var ok = false;
    try {
      ok = await AutoCapturePlatform.rootStatus();
    } catch (_) {
      ok = false;
    }
    _grantedCache = ok;
    state = state.copyWith(granted: ok);
    ref.invalidate(autoCaptureStatusProvider);
    return ok;
  }

  /// 主动申请 root（未授权时触发 Magisk / KernelSU 弹窗）并开启 ROOT 模式。
  Future<bool> enable() async {
    var ok = false;
    try {
      ok = await AutoCapturePlatform.requestRoot();
    } catch (_) {
      ok = false;
    }
    _grantedCache = ok;
    if (!ok) {
      state = state.copyWith(granted: false);
      ref.invalidate(autoCaptureStatusProvider);
      return false;
    }
    final prefs = await SharedPreferences.getInstance();
    _prefsCache = prefs;
    await prefs.setBool(_keyEnabled, true);
    try {
      await AutoCapturePlatform.setRootMode(enabled: true);
    } catch (_) {
      // 原生通道异常：开关仍留在本地，下次进页面再同步。
    }
    state = state.copyWith(enabled: true, granted: true);
    ref.invalidate(autoCaptureStatusProvider);
    return true;
  }

  /// 关闭 ROOT 模式（回退无障碍权限）。
  Future<void> disable() async {
    final prefs = await SharedPreferences.getInstance();
    _prefsCache = prefs;
    await prefs.setBool(_keyEnabled, false);
    try {
      await AutoCapturePlatform.setRootMode(enabled: false);
    } catch (_) {
      // 非 Android 平台没有原生通道。
    }
    state = state.copyWith(enabled: false);
    ref.invalidate(autoCaptureStatusProvider);
  }

  /// 主动申请 root 授权（识屏记账页点「ROOT权限」行、开关已开但未授权时）。
  Future<bool> request() async {
    var ok = false;
    try {
      ok = await AutoCapturePlatform.requestRoot();
    } catch (_) {
      ok = false;
    }
    _grantedCache = ok;
    state = state.copyWith(granted: ok);
    ref.invalidate(autoCaptureStatusProvider);
    return ok;
  }
}

final rootCaptureSettingsProvider =
    NotifierProvider<RootCaptureNotifier, RootCaptureSettings>(
      RootCaptureNotifier.new,
    );
