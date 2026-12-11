import 'package:shared_preferences/shared_preferences.dart';

/// 当前账本 ID 的持久化存储。
///
/// 只解决一件事：**退 App / 清后台 / 杀进程后重新打开，要停在用户上次选的
/// 账本**，而不是退回最早创建的默认账本。
///
/// - 写：`DatabaseManager` 每次成功打开账本（新建 / 切换 / 恢复兜底）都会回调
///   到这里落盘。DatabaseManager 本身不依赖 SharedPreferences，测试可注入空
///   回调。
/// - 读：main 启动时先取一次，命中的账本存在才打开；记录为空或指向已被删除
///   的账本时退回账本列表第一个（并顺手覆盖成新值）。
class BookSelectionStore {
  const BookSelectionStore._();

  /// SharedPreferences 键名。
  static const key = 'current_book_id';

  /// 读取上次使用的账本 ID（无记录返回 null）。
  static Future<String?> read() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(key);
  }

  /// 记录当前账本 ID。
  static Future<void> write(String bookId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, bookId);
  }

  /// 清空记录（当前账本已被删除且暂无可用账本时用）。
  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(key);
  }
}
