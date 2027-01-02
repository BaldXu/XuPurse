/// ASR 模型本地存储（Android / iOS / 桌面：dart:io 实现）。
///
/// 目录：`<ApplicationSupport>/asr_models/<modelId>/`
/// - `model.int8.onnx` / `model.onnx`、`tokens.txt`：模型文件
/// - `*.part`：下载中的临时文件（可续传；安装成功后不存在）
/// - `manifest.json`：安装完成的提交标记（校验通过后才写）
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import 'asr_models.dart';
import 'asr_store_types.dart';

class AsrModelStore {
  const AsrModelStore();

  Future<Directory> _root() async {
    final support = await getApplicationSupportDirectory();
    final dir = Directory('${support.path}${Platform.pathSeparator}asr_models');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  Future<Directory> _dirOf(String modelId) async {
    final root = await _root();
    final dir = Directory('${root.path}${Platform.pathSeparator}$modelId');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  Future<AsrModelPaths> pathsOf(AsrModelSpec spec) async {
    final dir = await _dirOf(spec.id);
    final sep = Platform.pathSeparator;
    return AsrModelPaths(
      modelPath: '${dir.path}$sep${spec.modelFile.fileName}',
      tokensPath: '${dir.path}$sep${spec.tokensFile.fileName}',
    );
  }

  Future<AsrModelManifest?> readManifest(AsrModelSpec spec) async {
    try {
      final dir = await _dirOf(spec.id);
      final file = File('${dir.path}${Platform.pathSeparator}manifest.json');
      if (!await file.exists()) return null;
      return AsrModelManifest.fromJson(jsonDecode(await file.readAsString()));
    } catch (_) {
      return null;
    }
  }

  /// 轻量检查（manifest + 文件存在 + 大小）；完整 SHA-256 校验走 [verifyHashes]。
  Future<AsrHealth> inspect(AsrModelSpec spec) async {
    final manifest = await readManifest(spec);
    if (manifest == null) return AsrHealth.notInstalled;
    if (manifest.id != spec.id) {
      return const AsrHealth(AsrHealthStatus.damaged, '模型清单与当前规格不一致');
    }
    final dir = await _dirOf(spec.id);
    for (final f in spec.files) {
      final file = File('${dir.path}${Platform.pathSeparator}${f.fileName}');
      if (!await file.exists()) {
        return AsrHealth(AsrHealthStatus.damaged, '缺少文件：${f.fileName}');
      }
      if (await file.length() != f.sizeBytes) {
        return AsrHealth(AsrHealthStatus.damaged, '${f.fileName} 大小不符，文件可能损坏');
      }
    }
    return AsrHealth.ok;
  }

  /// 完整校验（SHA-256）。返回 null 表示通过；失败返回中文原因。
  Future<String?> verifyHashes(AsrModelSpec spec) async {
    final dir = await _dirOf(spec.id);
    for (final f in spec.files) {
      final file = File('${dir.path}${Platform.pathSeparator}${f.fileName}');
      if (!await file.exists()) return '缺少文件：${f.fileName}';
      final len = await file.length();
      if (len != f.sizeBytes) {
        return '${f.fileName} 大小不符（期望 ${f.sizeBytes} 字节，实际 $len 字节）';
      }
      String hex;
      try {
        hex = (await sha256.bind(file.openRead()).first).toString();
      } catch (e) {
        return '${f.fileName} 读取失败：$e';
      }
      if (hex != f.sha256) {
        return '${f.fileName} 校验失败（文件可能损坏，请重新下载）';
      }
    }
    return null;
  }

  /// 删除模型目录（含 .part 临时文件）。
  Future<void> delete(AsrModelSpec spec) async {
    final dir = await _dirOf(spec.id);
    if (await dir.exists()) await dir.delete(recursive: true);
  }

  /// 当前已下载（完成文件 + .part 未完成部分）的字节数，用于续传进度显示。
  Future<int> partialBytes(AsrModelSpec spec) async {
    final dir = await _dirOf(spec.id);
    final sep = Platform.pathSeparator;
    var sum = 0;
    for (final f in spec.files) {
      final target = File('${dir.path}$sep${f.fileName}');
      if (await target.exists() && await target.length() == f.sizeBytes) {
        sum += f.sizeBytes;
        continue;
      }
      final part = File('${dir.path}$sep${f.fileName}.part');
      if (await part.exists()) {
        final len = await part.length();
        sum += len > f.sizeBytes ? f.sizeBytes : len;
      }
    }
    return sum;
  }

  /// 取消下载：丢弃 .part 临时文件（已完整下载的文件保留，可供下次跳过）。
  Future<void> discardPartial(AsrModelSpec spec) async {
    final dir = await _dirOf(spec.id);
    final sep = Platform.pathSeparator;
    for (final f in spec.files) {
      final part = File('${dir.path}$sep${f.fileName}.part');
      try {
        if (await part.exists()) await part.delete();
      } catch (_) {}
    }
  }

  /// 下载并安装。失败/取消会保留 `.part` 以便继续下载（再次点击下载会续传）。
  Future<void> download(
    AsrModelSpec spec, {
    required AsrProgressCallback onProgress,
    required bool Function() isCancelled,
    required AsrPhaseCallback onPhase,
  }) async {
    final dir = await _dirOf(spec.id);
    final sep = Platform.pathSeparator;
    final manifestFile = File('${dir.path}${sep}manifest.json');
    // 重新下载前先移除旧清单：下载中途被杀/失败不会留下「已安装」假象。
    if (await manifestFile.exists()) await manifestFile.delete();

    final total = spec.downloadBytes;
    var completed = 0;
    onPhase(kAsrPhaseDownloading);
    final client = http.Client();
    // 取消 / 暂停时主动关闭 client，让卡住的请求立刻失败退出（不只是等下一个 chunk）。
    final cancelWatch = Timer.periodic(const Duration(milliseconds: 250), (_) {
      if (isCancelled()) client.close();
    });
    try {
      for (final f in spec.files) {
        if (isCancelled()) throw const AsrDownloadCancelled();
        final target = File('${dir.path}$sep${f.fileName}');
        final part = File('${dir.path}$sep${f.fileName}.part');
        await _downloadFile(
          client: client,
          spec: spec,
          file: f,
          target: target,
          part: part,
          baseReceived: completed,
          total: total,
          onProgress: onProgress,
          isCancelled: isCancelled,
        );
        completed += f.sizeBytes;
        onProgress(completed, total);
      }

      onPhase(kAsrPhaseVerifying);
      final bad = await verifyHashes(spec);
      if (bad != null) {
        // 校验不通过的文件不保留：避免下次下载因「文件大小碰巧对」被跳过，
        // 导致永远校验失败。删掉后重试会重新下载。
        for (final f in spec.files) {
          final part = File('${dir.path}$sep${f.fileName}.part');
          if (await part.exists()) await part.delete();
          final target = File('${dir.path}$sep${f.fileName}');
          if (await target.exists()) await target.delete();
        }
        throw AsrStoreException(bad);
      }

      final manifest = AsrModelManifest(
        id: spec.id,
        precision: spec.precision.name,
        version: spec.version,
        modelSha256: spec.modelFile.sha256,
        tokensSha256: spec.tokensFile.sha256,
        installedAt: DateTime.now().millisecondsSinceEpoch,
      );
      await manifestFile.writeAsString(
        jsonEncode(manifest.toJson()),
        flush: true,
      );
    } on AsrDownloadCancelled {
      rethrow;
    } finally {
      cancelWatch.cancel();
      client.close();
    }
  }

  Future<void> _downloadFile({
    required http.Client client,
    required AsrModelSpec spec,
    required AsrFileSpec file,
    required File target,
    required File part,
    required int baseReceived,
    required int total,
    required AsrProgressCallback onProgress,
    required bool Function() isCancelled,
  }) async {
    // 上一次下载已完成过这个文件（大小吻合）：跳过重下；最终统一做 SHA-256 校验。
    if (await target.exists() && await target.length() == file.sizeBytes) {
      if (await part.exists()) await part.delete();
      return;
    }
    Object? lastError;
    for (final url in spec.downloadUrls(file)) {
      if (isCancelled()) throw const AsrDownloadCancelled();
      try {
        var start = 0;
        if (await part.exists()) start = await part.length();
        if (start > file.sizeBytes) {
          await part.delete();
          start = 0;
        }
        if (start == file.sizeBytes) {
          await part.rename(target.path);
          return;
        }
        final req = http.Request('GET', Uri.parse(url));
        if (start > 0) req.headers['Range'] = 'bytes=$start-';
        // 连接/响应头超时：避免一直挂在「正在下载」。
        final resp = await client
            .send(req)
            .timeout(const Duration(seconds: 30));
        if (resp.statusCode != 200 && resp.statusCode != 206) {
          await resp.stream.drain<void>();
          throw AsrStoreException('HTTP ${resp.statusCode}');
        }
        // 服务端忽略 Range 时会返回 200 + 全文：从 0 重写。
        var written = start;
        if (start > 0 && resp.statusCode == 200) {
          written = 0;
          await part.writeAsBytes(const [], flush: true);
        }
        final sink = part.openWrite(
          mode: written == 0 ? FileMode.write : FileMode.append,
        );
        try {
          // chunk 间超时：网络卡死 30 秒无数据即判定失败，保留 .part 换源续传。
          await for (final chunk in resp.stream.timeout(
            const Duration(seconds: 30),
          )) {
            if (isCancelled()) throw const AsrDownloadCancelled();
            sink.add(chunk);
            written += chunk.length;
            onProgress(baseReceived + written, total);
          }
          await sink.flush();
        } finally {
          await sink.close();
        }
        final partLen = await part.length();
        if (partLen != file.sizeBytes) {
          throw AsrStoreException(
            '下载不完整（${file.fileName}: $partLen / ${file.sizeBytes} 字节）',
          );
        }
        await part.rename(target.path);
        return;
      } on AsrDownloadCancelled {
        rethrow;
      } catch (e) {
        if (isCancelled()) throw const AsrDownloadCancelled();
        lastError = e;
        // 换下一个下载源继续（尽量保留 .part 续传）。
      }
    }
    throw AsrStoreException('下载失败：${_errorText(lastError)}');
  }

  static String _errorText(Object? e) {
    if (e == null) return '未知错误';
    if (e is TimeoutException) return '下载超时，请检查网络后重试';
    if (e is AsrStoreException) return e.message;
    final text = e.toString();
    return text.length > 160 ? '${text.substring(0, 160)}…' : text;
  }
}
