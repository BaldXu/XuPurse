import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// 记账键盘的单次按键震动。
///
/// Android 走宿主 App 的 `xupurse/haptics` 通道，用 Vibrator 的振幅控制
/// 做到连续可调的力度（0 = 关闭）；其他平台或通道不可用时退回系统的
/// [HapticFeedback] 分档。
class KeyboardHaptic {
  KeyboardHaptic._();

  static const MethodChannel _channel = MethodChannel('xupurse/haptics');

  /// 触发一次震动；[intensity] 取值 0..1，0 表示不震动。
  static void play(double intensity) {
    final level = intensity.clamp(0.0, 1.0);
    if (level <= 0) return;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      unawaited(_playAndroid(level));
      return;
    }
    _fallback(level);
  }

  static Future<void> _playAndroid(double level) async {
    final amplitude = (level * 255).round().clamp(1, 255);
    final durationMs = (8 + level * 14).round();
    try {
      final ok = await _channel.invokeMethod<bool>('vibrate', {
        'amplitude': amplitude,
        'durationMs': durationMs,
      });
      if (ok != true) _fallback(level);
    } catch (_) {
      _fallback(level);
    }
  }

  static void _fallback(double level) {
    if (level < 0.15) {
      HapticFeedback.selectionClick();
    } else if (level < 0.4) {
      HapticFeedback.lightImpact();
    } else if (level < 0.75) {
      HapticFeedback.mediumImpact();
    } else {
      HapticFeedback.heavyImpact();
    }
  }
}
