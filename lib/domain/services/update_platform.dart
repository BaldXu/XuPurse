// 检查更新：下载 / 安装 / 打开发布页的平台差异。
//
// - IO（Android）：应用内下载 APK（断点续传）+ 拉起系统安装器；
// - Web：没有安装包概念，按钮直接打开 GitHub 发布页（浏览器新标签页）。
//
// 具体实现由 update_platform_io.dart / update_platform_web.dart 提供，
// 与 data/backup/auto_backup_store.dart 同一套条件导出写法。
export 'update_platform_io.dart'
    if (dart.library.html) 'update_platform_web.dart';

/// 安装请求的结果（由平台实现返回，UI 据此给不同提示）。
enum InstallOutcome {
  /// 系统安装器已拉起（用户随后可能取消，取消后可再点安装）。
  started,

  /// 安装包不在了（被系统清理 / 用户删除），需要重新下载。
  missingFile,

  /// Android 未授予「安装未知应用」权限：已跳到系统设置页。
  needPermission,

  /// 当前平台不支持应用内安装（Web / iOS）。
  unsupported,

  /// 其它失败（意图被拒、安装器缺失等）。
  failed,
}
