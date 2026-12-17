import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 秒开模式偏好：打开 App 时直接进入新增明细并弹出记账键盘。
///
/// 默认关闭。触发时机由主导航壳控制：冷启动，以及从后台回到前台时
/// 仍停留在主导航壳（未打开其他页面/弹层）。
final instantOpenProvider = NotifierProvider<InstantOpenNotifier, bool>(
  InstantOpenNotifier.new,
);

class InstantOpenNotifier extends Notifier<bool> {
  static const _key = 'ui_instant_open';

  static SharedPreferences? _prefsCache;

  /// main 启动时调用，预热 SharedPreferences 缓存（build 需要同步读取）。
  static Future<void> init() async {
    _prefsCache = await SharedPreferences.getInstance();
  }

  @override
  bool build() => _prefsCache?.getBool(_key) ?? false;

  Future<void> set(bool enabled) async {
    if (state == enabled) return;
    state = enabled;
    final prefs = await SharedPreferences.getInstance();
    _prefsCache = prefs;
    await prefs.setBool(_key, enabled);
  }
}
