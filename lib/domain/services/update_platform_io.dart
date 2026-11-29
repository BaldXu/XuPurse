import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'update_platform.dart';

/// 是否支持应用内下载安装包：只有 Android 有 APK 这一说。
bool get supportsApkDownload => Platform.isAndroid;

/// 与 MainActivity 的检查更新通道（安装 APK / 跳安装权限页）。
const MethodChannel _channel = MethodChannel('xupurse/update');

/// 安装包文件名（版本号归一化后拼，避免同一版本重复下载多份）。
String apkFileName(String version) => 'XuPurse-$version.apk';

/// 安装包下载目录：Android 用应用专属外部目录
/// （`Android/data/<包名>/files/updates`），免存储权限，FileProvider 能直接读；
/// 其它桌面平台退回应用支持目录（仅开发调试会走到）。
Future<Directory> updatesDirectory() async {
  final base =
      await getExternalStorageDirectory() ??
      await getApplicationSupportDirectory();
  final dir = Directory('${base.path}${Platform.pathSeparator}updates');
  if (!await dir.exists()) {
    await dir.create(recursive: true);
  }
  return dir;
}

/// 已下载完成的安装包路径；不存在 / 空文件返回 null。
Future<String?> downloadedApkPath(String version) async {
  final dir = await updatesDirectory();
  final file = File(
    '${dir.path}${Platform.pathSeparator}${apkFileName(version)}',
  );
  if (!await file.exists()) return null;
  if (await file.length() == 0) return null;
  return file.path;
}

/// 清掉已经装到手机上的安装包（连同没下完的 `.part`）。
///
/// 系统安装器是「发起即返回」，调用方拿不到安装结果；真正的确认方式是
/// 下次启动时比版本号——覆盖安装会把本进程杀掉，下次启动 `app_version`
/// 已经变了，此时 `isInstalled(fileVersion)` 为 true，直接删文件。
/// 用户取消安装的话版本号没变，文件保留，仍可点「安装更新」重试。
Future<void> cleanupInstalledApks(
  bool Function(String version) isInstalled,
) async {
  final dir = await updatesDirectory();
  if (!await dir.exists()) return;
  await for (final entity in dir.list(followLinks: false)) {
    if (entity is! File) continue;
    final version = _versionOfApkName(p.basename(entity.path));
    if (version == null) continue;
    if (!isInstalled(version)) continue;
    try {
      await entity.delete();
    } catch (_) {
      // 单个文件删不掉（占用 / 权限）不影响其它文件。
    }
  }
}

/// 从 `XuPurse-0.5.2.apk` / `XuPurse-0.5.2.apk.part` 里取出版本号。
String? _versionOfApkName(String name) {
  const prefix = 'XuPurse-';
  if (!name.startsWith(prefix)) return null;
  var rest = name.substring(prefix.length);
  if (rest.endsWith('.apk.part')) {
    rest = rest.substring(0, rest.length - '.apk.part'.length);
  } else if (rest.endsWith('.apk')) {
    rest = rest.substring(0, rest.length - '.apk'.length);
  } else {
    return null;
  }
  return rest.isEmpty ? null : rest;
}

/// 下载 APK，支持断点续传。
///
/// `onProgress(已下载字节, 总字节)`，总字节未知时为 0；`isCancelled` 返回 true
/// 时尽快收手（已写入的分片保留，下次接着下）。成功返回 null，失败返回面向
/// 用户的中文原因。
///
/// 线程说明：整个下载是 Dart 异步 I/O（socket + 文件写入），不阻塞 UI
/// isolate；进度回调只更新状态，不在这里做重活。
Future<String?> downloadApk({
  required String version,
  required String url,
  required void Function(int received, int total) onProgress,
  required bool Function() isCancelled,
}) async {
  final dir = await updatesDirectory();
  final target = File(
    '${dir.path}${Platform.pathSeparator}${apkFileName(version)}',
  );
  final part = File('${target.path}.part');

  // 上次已经下完（比如下完没装就退了 App）：直接当作完成。
  if (await target.exists() && await target.length() > 0) {
    final size = await target.length();
    onProgress(size, size);
    return null;
  }

  var start = await part.exists() ? await part.length() : 0;
  final client = http.Client();
  try {
    final request = http.Request('GET', Uri.parse(url))
      ..headers['Accept'] = 'application/octet-stream';
    if (start > 0) {
      request.headers['Range'] = 'bytes=$start-';
    }
    final response = await client
        .send(request)
        .timeout(const Duration(seconds: 30));
    if (response.statusCode >= 400) {
      return '下载失败（HTTP ${response.statusCode}），请稍后重试';
    }
    // 服务器不认 Range 时会回整包 200：丢掉旧分片从头写，避免拼出错包。
    if (response.statusCode == 200 && start > 0) {
      start = 0;
    }
    final remain = response.contentLength ?? 0;
    final total = remain > 0 ? start + remain : 0;

    final sink = part.openWrite(
      mode: start > 0 ? FileMode.append : FileMode.write,
    );
    var received = start;
    var lastFlush = DateTime.now();
    try {
      await for (final chunk in response.stream) {
        if (isCancelled()) {
          await sink.flush();
          return '已暂停下载，下次继续';
        }
        sink.add(chunk);
        received += chunk.length;
        onProgress(received, total);
        // 低频 flush：既让进度可续，也不至于每 64KB 就落一次盘。
        if (DateTime.now().difference(lastFlush) >
            const Duration(milliseconds: 800)) {
          await sink.flush();
          lastFlush = DateTime.now();
        }
      }
      await sink.flush();
    } finally {
      await sink.close();
    }

    if (total > 0 && received < total) {
      return '下载未完成，请重试（已保留进度）';
    }
    if (await target.exists()) {
      await target.delete();
    }
    await part.rename(target.path);
    onProgress(received, received);
    return null;
  } on TimeoutException {
    return '连接超时，请检查网络后重试';
  } on SocketException {
    return '网络连接失败，请检查网络后重试';
  } on HttpException {
    return '下载失败，请检查网络后重试';
  } catch (e) {
    return '下载失败：$e';
  } finally {
    client.close();
  }
}

/// 拉起系统安装器安装已下载的 APK。非 Android 返回 [InstallOutcome.unsupported]。
Future<InstallOutcome> installApk(String path) async {
  if (!Platform.isAndroid) return InstallOutcome.unsupported;
  try {
    final result = await _channel.invokeMethod<String>('install', {
      'path': path,
    });
    return switch (result) {
      'ok' => InstallOutcome.started,
      'missing' => InstallOutcome.missingFile,
      'need_permission' => InstallOutcome.needPermission,
      _ => InstallOutcome.failed,
    };
  } on MissingPluginException {
    return InstallOutcome.unsupported;
  } on PlatformException {
    return InstallOutcome.failed;
  }
}

/// 用系统浏览器打开发布页（Android 走 Intent.ACTION_VIEW）。
///
/// 其它桌面平台暂不支持：检查更新本身可用，按钮会提示打不开。
Future<bool> openReleasePage(String url) async {
  if (url.isEmpty) return false;
  if (!Platform.isAndroid) return false;
  try {
    final ok = await _channel.invokeMethod<bool>('openUrl', {'url': url});
    return ok ?? false;
  } on MissingPluginException {
    return false;
  } on PlatformException {
    return false;
  }
}
