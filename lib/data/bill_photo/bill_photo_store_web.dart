import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

import 'bill_photo_path.dart';

/// 浏览器 OPFS 中的明细照片读写。
///
/// 布局与 IO 端一致：`bill_photos/<bookId>/<billId>/<photoId>.jpg`，
/// 数据库仍只存 `<billId>/<photoId>.jpg`。
Future<web.FileSystemDirectoryHandle?> _rootDir({required bool create}) async {
  try {
    final root = await web.window.navigator.storage.getDirectory().toDart;
    return await root
        .getDirectoryHandle(
          kBillPhotoRootDir,
          web.FileSystemGetDirectoryOptions(create: create),
        )
        .toDart;
  } catch (_) {
    return null;
  }
}

Future<web.FileSystemDirectoryHandle?> _bookDir(
  String bookId, {
  required bool create,
}) async {
  if (!isSafeBillPhotoSegment(bookId)) return null;
  final root = await _rootDir(create: create);
  if (root == null) return null;
  try {
    return await root
        .getDirectoryHandle(
          bookId,
          web.FileSystemGetDirectoryOptions(create: create),
        )
        .toDart;
  } catch (_) {
    return null;
  }
}

Future<web.FileSystemDirectoryHandle?> _billDir(
  String bookId,
  String billId, {
  required bool create,
}) async {
  if (!isSafeBillPhotoSegment(billId)) return null;
  final book = await _bookDir(bookId, create: create);
  if (book == null) return null;
  try {
    return await book
        .getDirectoryHandle(
          billId,
          web.FileSystemGetDirectoryOptions(create: create),
        )
        .toDart;
  } catch (_) {
    return null;
  }
}

Future<String?> saveBillPhotoFile(
  String bookId,
  String relativePath,
  Uint8List bytes,
) async {
  if (!isSafeBillPhotoPath(relativePath)) return null;
  final parts = relativePath.split('/');
  try {
    final dir = await _billDir(bookId, parts[0], create: true);
    if (dir == null) return null;
    final file = await dir
        .getFileHandle(parts[1], web.FileSystemGetFileOptions(create: true))
        .toDart;
    final writable = await file.createWritable().toDart;
    await writable.write(bytes.toJS).toDart;
    await writable.close().toDart;
    return relativePath;
  } catch (_) {
    return null;
  }
}

Future<Uint8List?> readBillPhotoFile(String bookId, String relativePath) async {
  if (!isSafeBillPhotoPath(relativePath)) return null;
  final parts = relativePath.split('/');
  try {
    final dir = await _billDir(bookId, parts[0], create: false);
    if (dir == null) return null;
    final file = await dir.getFileHandle(parts[1]).toDart;
    final webFile = await file.getFile().toDart;
    final buffer = await webFile.arrayBuffer().toDart;
    final bytes = buffer.toDart.asUint8List();
    return bytes.isEmpty ? null : bytes;
  } catch (_) {
    return null;
  }
}

Future<bool> deleteBillPhotoFile(String bookId, String relativePath) async {
  if (!isSafeBillPhotoPath(relativePath)) return false;
  final parts = relativePath.split('/');
  try {
    final dir = await _billDir(bookId, parts[0], create: false);
    if (dir == null) return false;
    await dir.removeEntry(parts[1]).toDart;
    return true;
  } catch (_) {
    return false;
  }
}

Future<bool> deleteBillPhotoDirectory(String bookId, String billId) async {
  if (!isSafeBillPhotoSegment(billId)) return false;
  try {
    final book = await _bookDir(bookId, create: false);
    if (book == null) return false;
    await book
        .removeEntry(billId, web.FileSystemRemoveOptions(recursive: true))
        .toDart;
    return true;
  } catch (_) {
    return false;
  }
}

Future<bool> deleteBookPhotoDirectory(String bookId) async {
  if (!isSafeBillPhotoSegment(bookId)) return false;
  try {
    final root = await _rootDir(create: false);
    if (root == null) return false;
    await root
        .removeEntry(bookId, web.FileSystemRemoveOptions(recursive: true))
        .toDart;
    return true;
  } catch (_) {
    return false;
  }
}
