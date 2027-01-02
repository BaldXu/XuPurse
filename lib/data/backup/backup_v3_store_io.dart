import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'auto_backup_store_io.dart' show listAutoBackupsIn;
import 'backup_v3_models.dart';
import 'backup_v3_store_base.dart';
import 'public_backup_store_io.dart';

bool get backupV3OnAndroid =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

bool get backupV3OnIOS =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

/// 是否走 Android 公共 Download 目录（默认位置）。
bool get backupV3UsesPublicDir => backupV3OnAndroid;

String get backupV3DefaultAndroidLabel =>
    '手机存储/Download/$kBackupV3RootFolderName';

String get backupV3DefaultDesktopLabel =>
    '应用文档目录/$kBackupV3RootFolderName';

/// 打开当前配置的备份文件夹（父目录 → XuPurseBackup）。
Future<BackupFolderStore> openCurrentBackupV3Store(
  String? location, {
  bool create = false,
}) async {
  if (backupV3OnAndroid) {
    if (isTreeUri(location)) {
      final tree = location!;
      return _AndroidFolderStore(
        tree: tree,
        basePath: kBackupV3RootFolderName,
        label: '${treeDirLabel(tree)}/$kBackupV3RootFolderName',
      );
    }
    return _AndroidFolderStore(
      tree: null,
      basePath: kBackupV3RootFolderName,
      label: backupV3DefaultAndroidLabel,
    );
  }
  if (backupV3OnIOS) {
    throw const BackupV3Exception('当前平台暂不支持备份');
  }
  String parent;
  if (location != null && location.isNotEmpty) {
    if (location.startsWith('content://')) {
      throw const BackupV3Exception('该位置暂不支持，请重新选择备份位置');
    }
    parent = location;
  } else {
    parent = (await getApplicationDocumentsDirectory()).path;
  }
  final dir = Directory(p.join(parent, kBackupV3RootFolderName));
  if (create) await dir.create(recursive: true);
  return _DesktopFolderStore(dir, p.join(parent, kBackupV3RootFolderName));
}

Future<String> backupV3LocationLabel(String? location) async {
  if (backupV3OnAndroid) {
    if (isTreeUri(location)) {
      return '${treeDirLabel(location!)}/$kBackupV3RootFolderName';
    }
    return backupV3DefaultAndroidLabel;
  }
  if (location != null && location.isNotEmpty) {
    return p.join(location, kBackupV3RootFolderName);
  }
  return backupV3DefaultDesktopLabel;
}

/// 选择新的备份位置（父目录），App 会在其中创建 XuPurseBackup。
Future<BackupLocationChoice?> pickBackupV3Location() async {
  if (backupV3OnAndroid) {
    final tree = await pickBackupTreeDir();
    if (tree == null || tree.isEmpty) return null;
    final store = _AndroidFolderStore(
      tree: tree,
      basePath: kBackupV3RootFolderName,
      label: '${treeDirLabel(tree)}/$kBackupV3RootFolderName',
    );
    return BackupLocationChoice(
      token: tree,
      label: store.label,
      store: store,
    );
  }
  if (backupV3OnIOS) {
    throw const BackupV3Exception('当前平台暂不支持备份');
  }
  final picked = await FilePicker.platform.getDirectoryPath(
    dialogTitle: '选择备份位置（会在此创建 XuPurseBackup 文件夹）',
  );
  if (picked == null || picked.isEmpty) return null;
  if (picked.startsWith('content://')) {
    throw const BackupV3Exception('该位置暂不支持，请选择其他文件夹');
  }
  final dir = Directory(p.join(picked, kBackupV3RootFolderName));
  final store = _DesktopFolderStore(dir, p.join(picked, kBackupV3RootFolderName));
  return BackupLocationChoice(
    token: picked,
    label: store.label,
    store: store,
  );
}

/// 恢复页：选择一个有效的备份文件夹（或含 XuPurseBackup 的父文件夹）。
Future<BackupFolderStore?> pickBackupV3FolderForRestore() async {
  if (backupV3OnAndroid) {
    final tree = await pickBackupTreeDir();
    if (tree == null || tree.isEmpty) return null;
    final rootStore = _AndroidFolderStore(
      tree: tree,
      basePath: '',
      label: '${treeDirLabel(tree)}/',
    );
    if (await _hasFormat(rootStore)) return rootStore;
    final childStore = _AndroidFolderStore(
      tree: tree,
      basePath: kBackupV3RootFolderName,
      label: '${treeDirLabel(tree)}/$kBackupV3RootFolderName',
    );
    if (await _hasFormat(childStore)) return childStore;
    return rootStore; // 让调用方给出「不是有效备份文件夹」提示
  }
  if (backupV3OnIOS) return null;
  final picked = await FilePicker.platform.getDirectoryPath(
    dialogTitle: '选择 XuPurseBackup 备份文件夹',
  );
  if (picked == null || picked.isEmpty) return null;
  final root = Directory(picked);
  final rootStore = _DesktopFolderStore(root, root.path);
  if (await _hasFormat(rootStore)) return rootStore;
  final child = Directory(p.join(picked, kBackupV3RootFolderName));
  final childStore = _DesktopFolderStore(child, child.path);
  if (await _hasFormat(childStore)) return childStore;
  return rootStore;
}

Future<bool> _hasFormat(BackupFolderStore store) async {
  try {
    return await store.readBytes('format.json') != null;
  } catch (_) {
    return false;
  }
}

/// 恢复前回滚快照的本地持久目录（应用私有；成功即清）。
Future<BackupFolderStore> createBackupV3RollbackStore() async {
  final base = await getApplicationSupportDirectory();
  final dir = Directory(p.join(base.path, 'backup_v3_rollback'));
  await dir.create(recursive: true);
  return _DesktopFolderStore(dir, '本机恢复回滚快照');
}

/// 新版首次成功备份后，清掉旧版自动备份 JSON（手动另存的 JSON 不动）。
Future<void> cleanupLegacyAutoBackupFiles(String? oldDir) async {
  if (backupV3OnAndroid) {
    final entries = await listAutoBackupsIn(dir: oldDir);
    final tree = oldDir != null && oldDir.isNotEmpty && isTreeUri(oldDir);
    for (final e in entries) {
      try {
        if (tree) {
          await deleteTreeBackup(oldDir, e.name);
        } else {
          await deletePublicBackup(e.name);
        }
      } catch (_) {
        // 某个旧文件删不掉不影响新备份。
      }
    }
    return;
  }
  Future<void> cleanDir(Directory dir) async {
    if (!await dir.exists()) return;
    await for (final entity in dir.list(followLinks: false)) {
      if (entity is! File) continue;
      final name = p.basename(entity.path);
      if (name.startsWith('xupurse_auto_') && name.endsWith('.json')) {
        try {
          await entity.delete();
        } catch (_) {}
      }
    }
  }

  await cleanDir(await getApplicationDocumentsDirectory());
  if (oldDir != null &&
      oldDir.isNotEmpty &&
      !oldDir.startsWith('content://') &&
      oldDir != (await getApplicationDocumentsDirectory()).path) {
    await cleanDir(Directory(oldDir));
  }
}

class _DesktopFolderStore implements BackupFolderStore {
  _DesktopFolderStore(this.root, this.label);

  final Directory root;

  @override
  final String label;

  File _file(String path) {
    ensureSafeBackupV3Path(path);
    return File(p.joinAll([root.path, ...path.split('/')]));
  }

  @override
  Future<void> writeBytes(String path, List<int> bytes) async {
    final file = _file(path);
    await file.parent.create(recursive: true);
    await file.writeAsBytes(bytes, flush: true);
  }

  @override
  Future<Uint8List?> readBytes(String path) async {
    final file = _file(path);
    if (!await file.exists()) return null;
    return await file.readAsBytes();
  }

  @override
  Future<void> deleteFile(String path) async {
    final file = _file(path);
    try {
      if (await file.exists()) await file.delete();
    } catch (_) {
      // 清理失败不向上抛：调用方会按校验结果继续/重试。
    }
  }

  @override
  Future<List<BackupStoreFile>> listFiles({String dir = ''}) async {
    final target = dir.isEmpty
        ? root
        : Directory(
            p.joinAll([root.path, ...dir.split('/').where((s) => s.isNotEmpty)]),
          );
    if (!await target.exists()) return const [];
    final out = <BackupStoreFile>[];
    try {
      await for (final entity in target.list(recursive: true, followLinks: false)) {
        if (entity is! File) continue;
        final rel = p.relative(entity.path, from: root.path).replaceAll('\\', '/');
        final stat = await entity.stat();
        out.add(BackupStoreFile(path: rel, size: stat.size, modified: stat.modified.millisecondsSinceEpoch));
      }
    } catch (_) {
      // 读取中途失败：返回目前读到的，由上层校验报告缺失。
    }
    out.sort((a, b) => a.path.compareTo(b.path));
    return out;
  }

  @override
  Future<void> ensureDir(String dir) async {
    if (dir.isEmpty) return;
    ensureSafeBackupV3Path(dir);
    await Directory(p.joinAll([root.path, ...dir.split('/')])).create(recursive: true);
  }
}

class _AndroidFolderStore implements BackupFolderStore {
  _AndroidFolderStore({
    required this.tree,
    required this.basePath,
    required this.label,
  });

  /// SAF 树 URI；null = 公共 Download/XuPurseBackup。
  final String? tree;

  /// 相对树/Download 的子目录（如 XuPurseBackup；恢复时可空）。
  final String basePath;

  @override
  final String label;

  static const _channel = MethodChannel('xupurse/public_backup');

  @override
  Future<void> writeBytes(String path, List<int> bytes) async {
    ensureSafeBackupV3Path(path);
    final data = bytes is Uint8List ? bytes : Uint8List.fromList(bytes);
    try {
      await _channel.invokeMethod<String>('v3Write', {
        'tree': tree,
        'base': basePath,
        'path': path,
        'bytes': data,
      });
    } on PlatformException catch (e) {
      throw BackupV3Exception(e.message ?? '写入备份失败');
    }
  }

  @override
  Future<Uint8List?> readBytes(String path) async {
    ensureSafeBackupV3Path(path);
    try {
      final raw = await _channel.invokeMethod<dynamic>('v3Read', {
        'tree': tree,
        'base': basePath,
        'path': path,
      });
      if (raw == null) return null;
      if (raw is Uint8List) return raw;
      if (raw is List) return Uint8List.fromList(raw.cast<int>());
      return null;
    } on PlatformException catch (e) {
      throw BackupV3Exception(e.message ?? '读取备份失败');
    }
  }

  @override
  Future<void> deleteFile(String path) async {
    ensureSafeBackupV3Path(path);
    try {
      await _channel.invokeMethod<bool>('v3Delete', {
        'tree': tree,
        'base': basePath,
        'path': path,
      });
    } on PlatformException catch (e) {
      throw BackupV3Exception(e.message ?? '删除备份文件失败');
    }
  }

  @override
  Future<List<BackupStoreFile>> listFiles({String dir = ''}) async {
    try {
      final raw = await _channel.invokeListMethod<dynamic>('v3List', {
        'tree': tree,
        'base': basePath,
      });
      final prefix = dir.isEmpty ? '' : (dir.endsWith('/') ? dir : '$dir/');
      final out = <BackupStoreFile>[
        for (final item in raw ?? const [])
          if (item is Map)
            BackupStoreFile(
              path: (item['path'] as String?) ?? '',
              size: (item['size'] as num?)?.toInt() ?? 0,
              modified: (item['modified'] as num?)?.toInt() ?? 0,
            ),
      ].where((f) => f.path.isNotEmpty && (prefix.isEmpty || f.path.startsWith(prefix))).toList();
      out.sort((a, b) => a.path.compareTo(b.path));
      return out;
    } on PlatformException catch (e) {
      throw BackupV3Exception(e.message ?? '读取备份位置失败');
    }
  }

  @override
  Future<void> ensureDir(String dir) async {
    // Android 通道在写入文件时自动创建父目录；这里无需操作。
  }
}

/// 恢复页文件选择用的旧 JSON 读取（仍保留）。
Future<String?> readBackupJsonFileFromPath(String path) async {
  final file = File(path);
  if (!await file.exists()) return null;
  return file.readAsString();
}

/// 仅用于测试/展示：把一段 JSON 解析成 map。
Map<String, Object?>? tryDecodeJsonMap(String raw) {
  try {
    final decoded = jsonDecode(raw);
    if (decoded is Map) return Map<String, Object?>.from(decoded);
  } catch (_) {}
  return null;
}
