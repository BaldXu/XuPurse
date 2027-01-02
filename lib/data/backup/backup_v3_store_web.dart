import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:web/web.dart' as web;

import 'backup_v3_models.dart';
import 'backup_v3_store_base.dart';

bool get backupV3OnAndroid => false;
bool get backupV3OnIOS => false;
bool get backupV3UsesPublicDir => false;

String get backupV3DefaultAndroidLabel => '';
String get backupV3DefaultDesktopLabel => '浏览器目录（未选择）';

Future<BackupFolderStore> openCurrentBackupV3Store(
  String? location, {
  bool create = false,
}) async {
  final parent = await _loadParentHandle();
  if (parent == null) {
    throw const BackupV3Exception('还没有选择备份文件夹，请先选择备份位置');
  }
  if (!await _ensurePermission(parent, request: true)) {
    throw const BackupV3Exception('备份位置不可访问，请重新授权或重新选择文件夹');
  }
  final child = await parent
      .getDirectoryHandle(
        kBackupV3RootFolderName,
        web.FileSystemGetDirectoryOptions(create: true),
      )
      .toDart;
  final label = location == null || location.isEmpty
      ? '${parent.name}/$kBackupV3RootFolderName'
      : '$location/$kBackupV3RootFolderName';
  return _WebFolderStore(child, label);
}

Future<String> backupV3LocationLabel(String? location) async {
  if (location == null || location.isEmpty) return '未选择备份文件夹';
  return '$location/$kBackupV3RootFolderName';
}

Future<BackupLocationChoice?> pickBackupV3Location() async {
  final JSObject? picked;
  try {
    picked =
        await _showDirectoryPicker(
          <String, Object?>{'mode': 'readwrite'}.jsify()! as JSObject,
        ).toDart as JSObject?;
  } catch (e) {
    if (e.toString().contains('Abort')) return null;
    throw const BackupV3Exception('当前浏览器不支持选择文件夹（请用 Chrome / Edge）');
  }
  if (picked == null) return null;
  final parent = picked as web.FileSystemDirectoryHandle;
  final child = await parent
      .getDirectoryHandle(
        kBackupV3RootFolderName,
        web.FileSystemGetDirectoryOptions(create: true),
      )
      .toDart;
  final label = '${parent.name}/$kBackupV3RootFolderName';
  final store = _WebFolderStore(child, label);
  return BackupLocationChoice(
    token: parent.name,
    label: label,
    store: store,
    persist: () async {
      await _saveParentHandle(parent);
    },
  );
}

Future<BackupFolderStore?> pickBackupV3FolderForRestore() async {
  final JSObject? picked;
  try {
    picked =
        await _showDirectoryPicker(
          <String, Object?>{'mode': 'readwrite'}.jsify()! as JSObject,
        ).toDart as JSObject?;
  } catch (e) {
    if (e.toString().contains('Abort')) return null;
    throw const BackupV3Exception('当前浏览器不支持选择文件夹（请用 Chrome / Edge）');
  }
  if (picked == null) return null;
  final parent = picked as web.FileSystemDirectoryHandle;
  final parentStore = _WebFolderStore(parent, parent.name);
  if (await parentStore.readBytes('format.json') != null) return parentStore;
  try {
    final child = await parent
        .getDirectoryHandle(kBackupV3RootFolderName)
        .toDart;
    final childStore = _WebFolderStore(
      child,
      '${parent.name}/$kBackupV3RootFolderName',
    );
    if (await childStore.readBytes('format.json') != null) return childStore;
    return childStore;
  } catch (_) {
    return parentStore;
  }
}

/// Web 端旧自动备份在 localStorage / OPFS 中；这里只清理旧 localStorage 兜底，
/// 不动用户手动保存的 JSON。
Future<void> cleanupLegacyAutoBackupFiles(String? oldDir) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auto_backup_json');
  } catch (_) {}
}

Future<BackupFolderStore> createBackupV3RollbackStore() async {
  final root = await web.window.navigator.storage.getDirectory().toDart;
  final dir = await root
      .getDirectoryHandle(
        'backup_v3_rollback',
        web.FileSystemGetDirectoryOptions(create: true),
      )
      .toDart;
  return _WebFolderStore(dir, '本机恢复回滚快照');
}

class _WebFolderStore implements BackupFolderStore {
  _WebFolderStore(this.handle, this.label);

  final web.FileSystemDirectoryHandle handle;

  @override
  final String label;

  @override
  Future<void> writeBytes(String path, List<int> bytes) async {
    ensureSafeBackupV3Path(path);
    final (dir, name) = _parentAndName(path);
    final dirHandle = await _getDir(dir, create: true);
    if (dirHandle == null) {
      throw BackupV3Exception('无法创建备份目录：$dir');
    }
    final file = await dirHandle
        .getFileHandle(name, web.FileSystemGetFileOptions(create: true))
        .toDart;
    final writable = await file.createWritable().toDart;
    final data = bytes is Uint8List ? bytes : Uint8List.fromList(bytes);
    await writable.write(data.toJS).toDart;
    await writable.close().toDart;
  }

  @override
  Future<Uint8List?> readBytes(String path) async {
    ensureSafeBackupV3Path(path);
    try {
      final (dir, name) = _parentAndName(path);
      final dirHandle = await _getDir(dir, create: false);
      if (dirHandle == null) return null;
      final file = await dirHandle.getFileHandle(name).toDart;
      final webFile = await file.getFile().toDart;
      final buffer = await webFile.arrayBuffer().toDart;
      return buffer.toDart.asUint8List();
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> deleteFile(String path) async {
    ensureSafeBackupV3Path(path);
    try {
      final (dir, name) = _parentAndName(path);
      final dirHandle = await _getDir(dir, create: false);
      if (dirHandle == null) return;
      await dirHandle.removeEntry(name).toDart;
    } catch (_) {
      // 文件不存在时视为已清理。
    }
  }

  @override
  Future<List<BackupStoreFile>> listFiles({String dir = ''}) async {
    final start = dir.isEmpty
        ? handle
        : await _getDir(dir, create: false);
    if (start == null) return const [];
    final out = <BackupStoreFile>[];
    await _walk(start, dir, out);
    out.sort((a, b) => a.path.compareTo(b.path));
    return out;
  }

  Future<void> _walk(
    web.FileSystemDirectoryHandle dir,
    String prefix,
    List<BackupStoreFile> out,
  ) async {
    try {
      final entries = await _entries(dir);
      for (final (name, rawHandle, isDir) in entries) {
        final rel = prefix.isEmpty ? name : '$prefix/$name';
        if (isDir) {
          await _walk(rawHandle as web.FileSystemDirectoryHandle, rel, out);
        } else {
          try {
            final fileHandle = rawHandle as web.FileSystemFileHandle;
            final file = await fileHandle.getFile().toDart;
            out.add(
              BackupStoreFile(
                path: rel,
                size: file.size,
                modified: file.lastModified,
              ),
            );
          } catch (_) {
            // 文件读不到时按 0 字节列出，上层校验会报损坏/缺失。
            out.add(BackupStoreFile(path: rel, size: -1));
          }
        }
      }
    } catch (_) {
      // 目录不可读时返回已读部分。
    }
  }

  Future<web.FileSystemDirectoryHandle?> _getDir(
    String dir, {
    required bool create,
  }) async {
    try {
      var current = handle;
      if (dir.isNotEmpty) {
        for (final seg in dir.split('/')) {
          if (seg.isEmpty) continue;
          current = await current
              .getDirectoryHandle(
                seg,
                web.FileSystemGetDirectoryOptions(create: create),
              )
              .toDart;
        }
      }
      return current;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> ensureDir(String dir) async {
    if (dir.isEmpty) return;
    ensureSafeBackupV3Path(dir);
    await _getDir(dir, create: true);
  }
}

(String, String) _parentAndName(String path) => splitBackupPath(path);

Future<bool> _ensurePermission(
  web.FileSystemDirectoryHandle handle, {
  required bool request,
}) async {
  final obj = handle as JSObject;
  try {
    var state = (await obj.queryPermission(_permissionDescriptor()).toDart).toDart;
    if (state == 'granted') return true;
    if (!request) return false;
    state = (await obj.requestPermission(_permissionDescriptor()).toDart).toDart;
    return state == 'granted';
  } catch (_) {
    return false;
  }
}

JSObject _permissionDescriptor() =>
    <String, Object?>{'mode': 'readwrite'}.jsify()! as JSObject;

Future<List<(String, JSObject, bool)>> _entries(
  web.FileSystemDirectoryHandle dir,
) async {
  final out = <(String, JSObject, bool)>[];
  final iterator = (dir as JSObject).entries();
  while (true) {
    final result = (await iterator.next().toDart) as JSObject?;
    if (result == null) break;
    if (result.done) break;
    final value = result.value;
    if (value == null) continue;
    final arr = (value as JSArray).toDart;
    if (arr.length < 2) continue;
    final name = (arr[0] as JSString).toDart;
    final handle = (arr[1] as JSObject);
    final h = handle as web.FileSystemHandle;
    out.add((name, handle, h.kind == 'directory'));
  }
  return out;
}

@JS('showDirectoryPicker')
external JSPromise<JSAny?> _showDirectoryPicker(JSObject options);

extension _FsDirExt on JSObject {
  @JS('entries')
  external JSObject entries();

  @JS('queryPermission')
  external JSPromise<JSString> queryPermission(JSObject descriptor);

  @JS('requestPermission')
  external JSPromise<JSString> requestPermission(JSObject descriptor);
}

extension _FsIteratorExt on JSObject {
  @JS('next')
  external JSPromise<JSObject> next();

  @JS('done')
  external bool get done;

  @JS('value')
  external JSAny? get value;
}

// ---------- IndexedDB 持久化父目录句柄 ----------

const String _idbName = 'xupurse_backup_v3';
const String _idbStore = 'dirs';
const String _idbKey = 'parent';

@JS('indexedDB')
external JSObject get _indexedDB;

extension _IdbFactory on JSObject {
  @JS('open')
  external JSObject open(String name, [int? version]);
}

extension _IdbRequest on JSObject {
  external JSAny? get result;

  external set onsuccess(JSFunction? v);

  external set onerror(JSFunction? v);

  external set onupgradeneeded(JSFunction? v);
}

extension _IdbDatabase on JSObject {
  @JS('objectStoreNames')
  external JSObject get objectStoreNames;

  @JS('createObjectStore')
  external JSObject createObjectStore(String name);

  @JS('transaction')
  external JSObject transaction(JSAny storeNames, [JSAny? mode]);
}

extension _IdbDomStringList on JSObject {
  @JS('contains')
  external bool contains(String name);
}

extension _IdbTransaction on JSObject {
  @JS('objectStore')
  external JSObject objectStore(String name);
}

extension _IdbObjectStore on JSObject {
  @JS('put')
  external JSObject put(JSAny value, [JSAny? key]);

  @JS('get')
  external JSObject get(JSAny key);
}

Future<void> _idbRequestFuture(JSObject request) {
  final completer = Completer<void>();
  request.onsuccess = ((JSAny _) => completer.complete()).toJS;
  request.onerror = ((JSAny _) => completer.completeError(Exception('IndexedDB 操作失败'))).toJS;
  return completer.future;
}

Future<JSObject> _idbOpenNamed(String name, String storeName) async {
  final req = _indexedDB.open(name, 1);
  req.onupgradeneeded = ((JSAny _) {
    try {
      final db = req.result as JSObject;
      if (!db.objectStoreNames.contains(storeName)) {
        db.createObjectStore(storeName);
      }
    } catch (_) {}
  }).toJS;
  await _idbRequestFuture(req);
  return req.result as JSObject;
}

Future<JSObject> _idbOpen() => _idbOpenNamed(_idbName, _idbStore);

Future<void> _saveParentHandle(web.FileSystemDirectoryHandle handle) async {
  final db = await _idbOpen();
  final tx = db.transaction(_idbStore.toJS, 'readwrite'.toJS);
  final store = tx.objectStore(_idbStore);
  await _idbRequestFuture(store.put(handle as JSObject, _idbKey.toJS));
}

Future<web.FileSystemDirectoryHandle?> _loadParentHandle() async {
  try {
    final db = await _idbOpen();
    final tx = db.transaction(_idbStore.toJS, 'readonly'.toJS);
    final store = tx.objectStore(_idbStore);
    final req = store.get(_idbKey.toJS);
    await _idbRequestFuture(req);
    final r = req.result;
    if (r != null && !r.isUndefinedOrNull) {
      return r as web.FileSystemDirectoryHandle;
    }
  } catch (_) {}
  // 兼容旧版定时备份保存过的目录句柄（升级后首次打开可直接沿用父目录）。
  try {
    final db = await _idbOpenNamed('xupurse_auto_backup', 'dirs');
    final tx = db.transaction('dirs'.toJS, 'readonly'.toJS);
    final store = tx.objectStore('dirs');
    final req = store.get('dir'.toJS);
    await _idbRequestFuture(req);
    final r = req.result;
    if (r != null && !r.isUndefinedOrNull) {
      final handle = r as web.FileSystemDirectoryHandle;
      await _saveParentHandle(handle);
      return handle;
    }
  } catch (_) {}
  return null;
}
