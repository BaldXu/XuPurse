import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'bill_photo_path.dart';

/// 应用私有目录下的明细照片读写。
///
/// 文件布局：`ApplicationSupport/bill_photos/<bookId>/<billId>/<photoId>.jpg`。
/// 读取失败 / 文件不存在统一返回 null，由 UI 显示占位；清理失败不向上抛，
/// 避免因为删文件失败而破坏已经提交的数据库操作结果。
Future<Directory> _bookDir(String bookId, {required bool create}) async {
  final base = await getApplicationSupportDirectory();
  final dir = Directory(p.join(base.path, kBillPhotoRootDir, bookId));
  if (create) await dir.create(recursive: true);
  return dir;
}

Future<String?> saveBillPhotoFile(
  String bookId,
  String relativePath,
  Uint8List bytes,
) async {
  if (!isSafeBillPhotoSegment(bookId) || !isSafeBillPhotoPath(relativePath)) {
    return null;
  }
  try {
    final dir = await _bookDir(bookId, create: true);
    final file = File(p.joinAll([dir.path, ...relativePath.split('/')]));
    await file.parent.create(recursive: true);
    await file.writeAsBytes(bytes, flush: true);
    return relativePath;
  } catch (_) {
    return null;
  }
}

Future<Uint8List?> readBillPhotoFile(String bookId, String relativePath) async {
  if (!isSafeBillPhotoSegment(bookId) || !isSafeBillPhotoPath(relativePath)) {
    return null;
  }
  try {
    final dir = await _bookDir(bookId, create: false);
    final file = File(p.joinAll([dir.path, ...relativePath.split('/')]));
    if (!await file.exists()) return null;
    final bytes = await file.readAsBytes();
    return bytes.isEmpty ? null : bytes;
  } catch (_) {
    return null;
  }
}

Future<bool> deleteBillPhotoFile(String bookId, String relativePath) async {
  if (!isSafeBillPhotoSegment(bookId) || !isSafeBillPhotoPath(relativePath)) {
    return false;
  }
  try {
    final dir = await _bookDir(bookId, create: false);
    final file = File(p.joinAll([dir.path, ...relativePath.split('/')]));
    if (await file.exists()) await file.delete();
    return true;
  } catch (_) {
    return false;
  }
}

Future<bool> deleteBillPhotoDirectory(String bookId, String billId) async {
  if (!isSafeBillPhotoSegment(bookId) || !isSafeBillPhotoSegment(billId)) {
    return false;
  }
  try {
    final dir = await _bookDir(bookId, create: false);
    final billDir = Directory(p.join(dir.path, billId));
    if (await billDir.exists()) await billDir.delete(recursive: true);
    return true;
  } catch (_) {
    return false;
  }
}

Future<bool> deleteBookPhotoDirectory(String bookId) async {
  if (!isSafeBillPhotoSegment(bookId)) return false;
  try {
    final dir = await _bookDir(bookId, create: false);
    if (await dir.exists()) await dir.delete(recursive: true);
    return true;
  } catch (_) {
    return false;
  }
}
