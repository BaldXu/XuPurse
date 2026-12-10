/// 系统通知权限的 Web 空实现（浏览器没有可用的权限通道）。
library;

abstract final class NotificationPermission {
  /// Web 没有状态栏通知通道。
  static bool get supported => false;

  static Future<bool> isGranted() async => false;

  static Future<bool> request() async => false;
}
