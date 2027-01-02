import 'dart:typed_data';

import 'backup_v3_models.dart';

/// 备份文件夹里的一个文件（路径相对备份文件夹根）。
class BackupStoreFile {
  const BackupStoreFile({
    required this.path,
    required this.size,
    this.modified = 0,
  });

  final String path;
  final int size;
  final int modified;
}

/// 对「XuPurseBackup」根目录的最小文件操作抽象。
///
/// 平台实现：
/// - IO（桌面/Android 公共目录/Android SAF）→ backup_v3_store_io.dart
/// - Web（File System Access API 目录句柄）→ backup_v3_store_web.dart
abstract class BackupFolderStore {
  /// 展示用位置名。
  String get label;

  Future<void> writeBytes(String path, List<int> bytes);

  Future<Uint8List?> readBytes(String path);

  Future<void> deleteFile(String path);

  /// 递归列出 [dir] 下的全部文件（路径相对备份根目录）。
  Future<List<BackupStoreFile>> listFiles({String dir = ''});

  Future<void> ensureDir(String dir);
}

/// 用户新选的备份位置（父目录 + 其中已建/将建的 XuPurseBackup 文件夹）。
///
/// Web 端句柄需要等复制成功后再持久化，避免切换失败后旧位置丢失授权。
class BackupLocationChoice {
  const BackupLocationChoice({
    required this.token,
    required this.label,
    required this.store,
    Future<void> Function()? persist,
  }) : _persist = persist;

  final String token;
  final String label;
  final BackupFolderStore store;
  final Future<void> Function()? _persist;

  Future<void> persist() async {
    await _persist?.call();
  }
}

bool isSafeBackupV3Path(String path) {
  if (path.isEmpty || path.startsWith('/') || path.contains('\\')) return false;
  for (final seg in path.split('/')) {
    if (seg.isEmpty || seg == '.' || seg == '..') return false;
    if (seg.contains(':')) return false;
  }
  return true;
}

void ensureSafeBackupV3Path(String path) {
  if (!isSafeBackupV3Path(path)) {
    throw BackupV3Exception('非法的备份文件路径：$path');
  }
}

/// 把相对路径拆成父子段：返回 (父目录路径, 文件名)。
(String dir, String name) splitBackupPath(String path) {
  ensureSafeBackupV3Path(path);
  final i = path.lastIndexOf('/');
  if (i < 0) return ('', path);
  return (path.substring(0, i), path.substring(i + 1));
}

String joinBackupPath(String a, String b) {
  if (a.isEmpty) return b;
  if (b.isEmpty) return a;
  return '$a/$b';
}
