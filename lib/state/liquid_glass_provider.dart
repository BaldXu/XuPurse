import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../ui/liquid_glass/glass_config.dart';

/// 液态玻璃全局配置：唯一配置源。
///
/// 持久化为单个 JSON 字符串；build 同步读缓存，main 启动时预热。
class LiquidGlassNotifier extends Notifier<GlassConfig> {
  static const _key = 'ui_liquid_glass';
  static SharedPreferences? _prefsCache;

  Timer? _writeTimer;

  /// main 启动时调用，预热 SharedPreferences。
  static Future<void> init() async {
    _prefsCache = await SharedPreferences.getInstance();
  }

  @override
  GlassConfig build() {
    final raw = _prefsCache?.getString(_key);
    if (raw == null || raw.isEmpty) {
      return GlassConfig.defaults;
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, Object?>) {
        return GlassConfig.fromJson(decoded);
      }
      if (decoded is Map) {
        return GlassConfig.fromJson(decoded.cast<String, Object?>());
      }
    } catch (_) {
      // 配置损坏时回退默认值，不阻断启动。
    }
    return GlassConfig.defaults;
  }

  /// 更新配置；短暂防抖后落盘（拖动滑块时不频繁写磁盘）。
  void update(GlassConfig next) {
    if (next == state) {
      return;
    }
    state = next;
    _writeTimer?.cancel();
    _writeTimer = Timer(const Duration(milliseconds: 220), _persist);
  }

  Future<void> _persist() async {
    final prefs = _prefsCache ??= await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(state.toJson()));
  }

  /// 恢复默认值并立即落盘。
  Future<void> reset() async {
    state = GlassConfig.defaults;
    _writeTimer?.cancel();
    await _persist();
  }
}

final liquidGlassProvider = NotifierProvider<LiquidGlassNotifier, GlassConfig>(
  LiquidGlassNotifier.new,
);
