/// 系统通知权限实现（Android / iOS）。
library;

import 'package:permission_handler/permission_handler.dart';

abstract final class NotificationPermission {
  /// 当前平台是否有状态栏通知通道（Android / iOS 为 true）。
  static bool get supported => true;

  /// 当前是否已授权（只查状态，不弹窗）。
  static Future<bool> isGranted() async {
    try {
      return await Permission.notification.isGranted;
    } catch (_) {
      return false;
    }
  }

  /// 申请通知权限。
  ///
  /// - 已授权 → true；
  /// - 未授权 → 弹系统权限对话框（Android 13+ / iOS 授权弹窗）；
  /// - 被「永久拒绝」（用户点过不再询问）→ 打开系统设置页，返回 false。
  ///
  /// 国产 ROM（MIUI 等）在低版本上由 permission_handler 读系统通知开关，
  /// 比插件的 requestNotificationsPermission() 可靠。
  static Future<bool> request() async {
    try {
      var status = await Permission.notification.status;
      if (status.isGranted) return true;
      if (status.isDenied) {
        status = await Permission.notification.request();
        if (status.isGranted) return true;
      }
      if (status.isPermanentlyDenied) {
        await openAppSettings();
      }
      return false;
    } catch (_) {
      return false;
    }
  }
}
