/// 系统通知权限的 Web 空实现（浏览器没有可用的权限通道）。
library;

abstract final class NotificationPermission {
  static Future<bool> isGranted() async => false;

  static Future<bool> request() async => false;
}
