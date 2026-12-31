import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 键盘震动强度：0 = 关闭，1 = 最强（默认 0.6，接近原来的中等力度）。
///
/// 仅控制自研数字键盘的按键反馈；Android 端走原生振动振幅通道，
/// 其他平台退回系统触感分档。
final keyboardHapticProvider = NotifierProvider<KeyboardHapticNotifier, double>(
  KeyboardHapticNotifier.new,
);

class KeyboardHapticNotifier extends Notifier<double> {
  static const _key = 'ui_keyboard_haptic_intensity';

  /// 旧版布尔开关的 key，仅用于升级时回填默认强度。
  static const _legacyKey = 'ui_keyboard_haptic';

  static const double defaultIntensity = 0.6;

  static SharedPreferences? _prefsCache;

  /// main 启动时调用，预热 SharedPreferences 缓存（build 需要同步读取）。
  static Future<void> init() async {
    _prefsCache = await SharedPreferences.getInstance();
  }

  @override
  double build() {
    final prefs = _prefsCache;
    if (prefs == null) return defaultIntensity;
    final saved = prefs.get(_key);
    if (saved is num) return saved.toDouble().clamp(0.0, 1.0);
    // 旧版本只有开关：开着按默认强度，关着保持关闭。
    if (prefs.getBool(_legacyKey) == false) return 0;
    return defaultIntensity;
  }

  Future<void> set(double intensity) async {
    final next = intensity.clamp(0.0, 1.0);
    if (state == next) return;
    state = next;
    final prefs = await SharedPreferences.getInstance();
    _prefsCache = prefs;
    await prefs.setDouble(_key, next);
  }
}
