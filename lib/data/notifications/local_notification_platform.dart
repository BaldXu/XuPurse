/// 状态栏本地通知的平台入口（条件导入）。
///
/// Android / iOS / 桌面走 flutter_local_notifications；Web 走空实现，
/// 保证 `flutter run -d chrome` 不因缺少插件通道报错（与
/// `data/auto_capture/auto_capture_platform.dart`、`data/backup/saver.dart`
/// 同一种平台拆分模式）。Web 端**绝不能** import 插件包。
library;

export 'local_notification_platform_io.dart'
    if (dart.library.js_interop) 'local_notification_platform_web.dart';
