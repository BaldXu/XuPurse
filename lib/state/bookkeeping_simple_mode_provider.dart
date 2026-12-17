import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 「明细页简约模式」偏好：开启后记账页改成紧凑布局——
/// 顶部标题栏合并支出/收入/转账切换、键盘常驻底部、分类列表可滑动、
/// 常用明细参数收拢为键盘上方的横向胶囊条。
///
/// 默认关闭 = 现有标准模式（顶部大金额 + 悬浮计算器）。
final bookkeepingSimpleModeProvider =
    NotifierProvider<BookkeepingSimpleModeNotifier, bool>(
      BookkeepingSimpleModeNotifier.new,
    );

class BookkeepingSimpleModeNotifier extends Notifier<bool> {
  static const _key = 'ui_bookkeeping_simple_mode';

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
