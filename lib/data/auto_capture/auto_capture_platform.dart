/// 自动记账原生能力入口（条件导入）。
///
/// Android 走 MethodChannel；Web / 桌面走空实现，保证 `flutter run -d chrome`
/// 与桌面构建不受影响（与 `data/backup/saver.dart`、`auto_backup_store.dart`
/// 同一种平台拆分模式）。
library;

export 'auto_capture_platform_io.dart'
    if (dart.library.js_interop) 'auto_capture_platform_web.dart';
