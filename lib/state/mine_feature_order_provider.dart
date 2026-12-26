import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../ui/pages/page_registry.dart';

/// 「我的-功能」的用户自定义顺序（页面 id 列表）。
///
/// 只保存页面 id：页面标题、图标、配色、入口门槛都在
/// `lib/ui/pages/page_registry.dart` 的登记表里，页面下线/改 id 后
/// 解析时自动忽略，旧数据不影响使用。
final mineFeatureOrderProvider =
    NotifierProvider<MineFeatureOrderNotifier, List<String>>(
      MineFeatureOrderNotifier.new,
    );

/// 当前生效的「我的-功能」入口顺序：
/// 用户保存的顺序优先，未保存 / 新出现在登记表里的功能按默认顺序补到末尾。
final mineFeatureEntriesProvider = Provider<List<XpPageEntry>>((ref) {
  return xpResolveMineFeatureOrder(ref.watch(mineFeatureOrderProvider));
});

class MineFeatureOrderNotifier extends Notifier<List<String>> {
  static const String storageKey = 'mine_feature_order';

  static SharedPreferences? _prefsCache;

  /// main 启动时调用，预热 SharedPreferences 缓存（build 需要同步读取）。
  static Future<void> init() async {
    _prefsCache = await SharedPreferences.getInstance();
  }

  @override
  List<String> build() {
    final saved = _prefsCache?.getStringList(storageKey);
    return List<String>.unmodifiable(saved ?? const <String>[]);
  }

  /// 保存顺序并更新内存状态；返回是否写入成功。
  Future<bool> save(List<String> ids) async {
    final prefs = _prefsCache ?? await SharedPreferences.getInstance();
    _prefsCache = prefs;
    final ok = await prefs.setStringList(storageKey, List<String>.of(ids));
    if (ok) state = List<String>.unmodifiable(ids);
    return ok;
  }
}
