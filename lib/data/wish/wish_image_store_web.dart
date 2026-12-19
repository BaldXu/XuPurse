import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

import 'wish_image_path.dart';

/// 浏览器 OPFS 中的愿望图片。数据库仍只存 `wish_images/<name>`。
Future<String?> saveWishImage(String relativePath, Uint8List bytes) async {
  if (!isSafeWishImagePath(relativePath)) return null;
  try {
    final (dir, name) = await _resolve(relativePath, create: true);
    if (dir == null) return null;
    final file = await dir
        .getFileHandle(name, web.FileSystemGetFileOptions(create: true))
        .toDart;
    final writable = await file.createWritable().toDart;
    await writable.write(bytes.toJS).toDart;
    await writable.close().toDart;
    return relativePath;
  } catch (_) {
    return null;
  }
}

Future<Uint8List?> readWishImage(String relativePath) async {
  if (!isSafeWishImagePath(relativePath)) return null;
  try {
    final (dir, name) = await _resolve(relativePath, create: false);
    if (dir == null) return null;
    final file = await dir.getFileHandle(name).toDart;
    final webFile = await file.getFile().toDart;
    final buffer = await webFile.arrayBuffer().toDart;
    final bytes = buffer.toDart.asUint8List();
    return bytes.isEmpty ? null : bytes;
  } catch (_) {
    return null;
  }
}

Future<bool> deleteWishImage(String relativePath) async {
  if (!isSafeWishImagePath(relativePath)) return false;
  try {
    final (dir, name) = await _resolve(relativePath, create: false);
    if (dir == null) return false;
    await dir.removeEntry(name).toDart;
    return true;
  } catch (_) {
    // 文件本来就不存在时也视为清理完成。
    return false;
  }
}

Future<(web.FileSystemDirectoryHandle?, String)> _resolve(
  String relativePath, {
  required bool create,
}) async {
  final parts = relativePath.split('/');
  final root = await web.window.navigator.storage.getDirectory().toDart;
  final dir = await root
      .getDirectoryHandle(
        parts[0],
        web.FileSystemGetDirectoryOptions(create: create),
      )
      .toDart;
  return (dir, parts[1]);
}
