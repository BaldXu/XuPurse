/// 语音记账 UI 偏好：明细页「记一笔」FAB 长按语音入口 + 首次提示。
///
/// - `voice_fab_long_press_enabled`：语音记账设置页的「在明细页显示语音记账」开关；
/// - `voice_fab_hint_pending`：开关刚打开时在 FAB 上方显示一次「长按，试试语音记账」，
///   用户长按使用后（或关掉开关）清除。
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String kVoiceFabEnabledKey = 'voice_fab_long_press_enabled';
const String kVoiceFabHintKey = 'voice_fab_hint_pending';

class VoiceUiPrefs {
  const VoiceUiPrefs({
    this.fabLongPressEnabled = false,
    this.fabHintPending = false,
  });

  final bool fabLongPressEnabled;
  final bool fabHintPending;
}

class VoiceUiPrefsNotifier extends Notifier<VoiceUiPrefs> {
  static SharedPreferences? _prefs;

  static Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  static Future<SharedPreferences> _ensurePrefs() async {
    return _prefs ??= await SharedPreferences.getInstance();
  }

  @override
  VoiceUiPrefs build() {
    final prefs = _prefs;
    return VoiceUiPrefs(
      fabLongPressEnabled: prefs?.getBool(kVoiceFabEnabledKey) ?? false,
      fabHintPending: prefs?.getBool(kVoiceFabHintKey) ?? false,
    );
  }

  /// 打开 / 关闭「在明细页显示语音记账」。每次打开都重新显示一次 FAB 提示。
  Future<void> setFabLongPressEnabled(bool value) async {
    if (state.fabLongPressEnabled == value) return;
    state = VoiceUiPrefs(fabLongPressEnabled: value, fabHintPending: value);
    final prefs = await _ensurePrefs();
    await prefs.setBool(kVoiceFabEnabledKey, value);
    await prefs.setBool(kVoiceFabHintKey, value);
  }

  /// 用户已经长按使用（或提示已展示过）后清掉 FAB 提示。
  Future<void> dismissFabHint() async {
    if (!state.fabHintPending) return;
    state = VoiceUiPrefs(
      fabLongPressEnabled: state.fabLongPressEnabled,
      fabHintPending: false,
    );
    final prefs = await _ensurePrefs();
    await prefs.setBool(kVoiceFabHintKey, false);
  }
}

final voiceUiPrefsProvider =
    NotifierProvider<VoiceUiPrefsNotifier, VoiceUiPrefs>(
      VoiceUiPrefsNotifier.new,
    );
