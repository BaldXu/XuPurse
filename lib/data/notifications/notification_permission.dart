/// 系统通知权限（条件导入）。
///
/// 为什么不让 flutter_local_notifications 直接申请：插件在部分国产 ROM
/// （MIUI 等）上 requestNotificationsPermission() 不弹窗、也不反映系统里
/// 真实的通知开关状态。改用 permission_handler 统一：
/// 查状态 → 申请 → 仍被拒且「永久拒绝」时直接跳系统设置页。
library;

export 'notification_permission_io.dart'
    if (dart.library.js_interop) 'notification_permission_web.dart';
