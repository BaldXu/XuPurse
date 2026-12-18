import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 「点击日期条新增明细」交互开关，持久化到 SharedPreferences。
///
/// 默认开（保持原有行为）：首页点日期条进入新增明细并自动带上当天日期；
/// 关闭后日期条只展示日期与小计，不响应点击。
final dateHeaderTapAddProvider =
    NotifierProvider<DateHeaderTapAddNotifier, bool>(
      DateHeaderTapAddNotifier.new,
    );

class DateHeaderTapAddNotifier extends Notifier<bool> {
  static const _key = 'ui_date_header_tap_add';

  static SharedPreferences? _prefsCache;

  /// main 启动时调用，预热 SharedPreferences 缓存（build 需要同步读取）。
  static Future<void> init() async {
    _prefsCache = await SharedPreferences.getInstance();
  }

  @override
  bool build() => _prefsCache?.getBool(_key) ?? true;

  Future<void> set(bool value) async {
    if (state == value) return;
    state = value;
    final prefs = await SharedPreferences.getInstance();
    _prefsCache = prefs;
    await prefs.setBool(_key, value);
  }
}
