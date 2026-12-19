import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'wish_image_path.dart';

/// 应用私有目录下的愿望图片读写。路径必须是 `wish_images/<name>`。
Future<String?> saveWishImage(String relativePath, Uint8List bytes) async {
  if (!isSafeWishImagePath(relativePath)) return null;
  try {
    final base = await getApplicationSupportDirectory();
    final file = File(p.joinAll([base.path, ...relativePath.split('/')]));
    await file.parent.create(recursive: true);
    await file.writeAsBytes(bytes, flush: true);
    return relativePath;
  } catch (_) {
    return null;
  }
}

Future<Uint8List?> readWishImage(String relativePath) async {
  if (!isSafeWishImagePath(relativePath)) return null;
  try {
    final base = await getApplicationSupportDirectory();
    final file = File(p.joinAll([base.path, ...relativePath.split('/')]));
    if (!await file.exists()) return null;
    final bytes = await file.readAsBytes();
    return bytes.isEmpty ? null : bytes;
  } catch (_) {
    return null;
  }
}

Future<bool> deleteWishImage(String relativePath) async {
  if (!isSafeWishImagePath(relativePath)) return false;
  try {
    final base = await getApplicationSupportDirectory();
    final file = File(p.joinAll([base.path, ...relativePath.split('/')]));
    if (!await file.exists()) return true;
    await file.delete();
    return true;
  } catch (_) {
    return false;
  }
}
