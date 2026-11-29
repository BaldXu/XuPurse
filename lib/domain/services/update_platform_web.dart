import 'package:web/web.dart' as web;

import 'update_platform.dart';

/// Web 端没有「安装包」概念：更新 = 刷新页面拿新 JS，不提供下载。
bool get supportsApkDownload => false;

/// Web 端没有本地 APK。
Future<String?> downloadedApkPath(String version) async => null;

/// Web 端没有安装包文件，无需清理。
Future<void> cleanupInstalledApks(
  bool Function(String version) isInstalled,
) async {}

/// Web 端不会走应用内下载（UI 上按钮直接打开发布页）。
Future<String?> downloadApk({
  required String version,
  required String url,
  required void Function(int received, int total) onProgress,
  required bool Function() isCancelled,
}) async => 'Web 端不支持应用内下载';

/// Web 端不能安装 APK。
Future<InstallOutcome> installApk(String path) async {
  return InstallOutcome.unsupported;
}

/// 新标签页打开发布页。
///
/// 注意：必须在用户点击的回调链里同步调用（不要 await 别的异步操作再开），
/// 否则会被浏览器当成非用户手势弹窗直接拦掉。
Future<bool> openReleasePage(String url) async {
  if (url.isEmpty) return false;
  try {
    // 返回 null 说明被浏览器弹窗拦截（非用户手势 / 拦截器）。
    return web.window.open(url, '_blank') != null;
  } catch (_) {
    return false;
  }
}
