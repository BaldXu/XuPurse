import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../bill_photo/bill_photo_store.dart';
import '../database/database_manager.dart';
import '../database/global_database.dart';
import '../wish/wish_image_store.dart';
import 'backup_v3_models.dart';
import 'backup_v3_service.dart';
import 'backup_v3_store.dart';
import 'backup_v3_store_base.dart';
import 'restore_service.dart';

class BackupV3MissingImagesException extends BackupV3Exception {
  const BackupV3MissingImagesException(this.missingCount)
    : super('备份缺少 $missingCount 张图片');
  final int missingCount;
}

class BackupV3RestoreResult {
  const BackupV3RestoreResult({
    required this.snapshot,
    required this.restoredImages,
    required this.missingImages,
    required this.restoredBooks,
  });

  final BackupV3SnapshotInfo snapshot;
  final int restoredImages;
  final int missingImages;
  final int restoredBooks;
}

/// V3 恢复：恢复前自动做本机回滚快照；失败整体回退。
class BackupV3RestoreService {
  BackupV3RestoreService(
    this._mgr, {
    Future<BackupFolderStore> Function()? rollbackStoreFactory,
  }) : _rollbackStoreFactory =
           rollbackStoreFactory ?? createBackupV3RollbackStore;

  final DatabaseManager _mgr;
  final Future<BackupFolderStore> Function() _rollbackStoreFactory;
  BackupV3Service get _backup => BackupV3Service(_mgr);

  Future<BackupV3FolderInspection> inspectFolder(
    BackupFolderStore store, {
    bool deep = false,
    void Function(BackupV3Progress)? onProgress,
  }) => _backup.inspectFolder(store: store, deep: deep, onProgress: onProgress);

  Future<BackupV3SnapshotCheck> verifySnapshot(
    BackupFolderStore store,
    BackupV3SnapshotInfo info,
  ) => _backup.checkSnapshot(store, info, deep: true, checkRefs: true);

  /// 恢复指定快照（覆盖式）。调用方需先完成用户确认。
  Future<BackupV3RestoreResult> restoreSnapshot(
    BackupFolderStore store,
    BackupV3SnapshotInfo info, {
    bool allowMissingImages = false,
    void Function(BackupV3Progress)? onProgress,
  }) async {
    if (BackupV3Lock.busy) throw const BackupV3BusyException();
    BackupV3Lock.busy = true;
    try {
      onProgress?.call(const BackupV3Progress(stage: BackupV3Stage.verifying));
      final check = await verifySnapshot(store, info);
      if (!check.dataFilesOk) {
        throw BackupV3Exception(
          '备份文件不完整：缺少 ${check.missingFiles.length} 个、损坏 ${check.corruptFiles.length} 个文件',
        );
      }
      final missing = check.problemImageCount;
      if (missing > 0 && !allowMissingImages) {
        throw BackupV3MissingImagesException(missing);
      }
      final guard = await BackupV3RestoreGuard.begin(
        _mgr,
        store: await _rollbackStoreFactory(),
        onProgress: onProgress,
      );
      try {
        onProgress?.call(
          const BackupV3Progress(stage: BackupV3Stage.restoring, message: '正在恢复'),
        );
        final restored = await _applySnapshot(store, info, onProgress: onProgress);
        await guard.commit();
        return BackupV3RestoreResult(
          snapshot: info,
          restoredImages: restored.images,
          missingImages: missing,
          restoredBooks: restored.books,
        );
      } catch (e) {
        try {
          await guard.rollback(onProgress: onProgress);
        } catch (re) {
          throw BackupV3Exception('恢复失败：$e；回退失败：$re');
        }
        rethrow;
      }
    } finally {
      BackupV3Lock.busy = false;
    }
  }

  /// 给旧版 JSON 恢复套上同一套「本机回滚快照」保护。
  Future<T> runWithGuard<T>(
    Future<T> Function() action, {
    void Function(BackupV3Progress)? onProgress,
  }) async {
    if (BackupV3Lock.busy) throw const BackupV3BusyException();
    BackupV3Lock.busy = true;
    try {
      final guard = await BackupV3RestoreGuard.begin(
        _mgr,
        store: await _rollbackStoreFactory(),
        onProgress: onProgress,
      );
      try {
        final result = await action();
        await guard.commit();
        return result;
      } catch (e) {
        try {
          await guard.rollback(onProgress: onProgress);
        } catch (re) {
          throw BackupV3Exception('恢复失败：$e；回退失败：$re');
        }
        rethrow;
      }
    } finally {
      BackupV3Lock.busy = false;
    }
  }

  /// 低层应用（供 V3 恢复与启动时恢复中止的回滚共用）。
  Future<({int books, int images})> _applySnapshot(
    BackupFolderStore store,
    BackupV3SnapshotInfo info, {
    void Function(BackupV3Progress)? onProgress,
  }) async {
    var books = 0;
    var images = 0;
    final rawData = info.files.any((f) => f.path == 'data.json')
        ? await store.readBytes('snapshots/${info.id}/data.json')
        : null;
    Map<String, Object?>? dataPayload;
    if (rawData != null) {
      final decoded = jsonDecode(utf8.decode(rawData));
      if (decoded is Map) dataPayload = Map<String, Object?>.from(decoded);
    }

    if (info.components.database) {
      if (dataPayload == null) {
        throw const BackupV3Exception('快照缺少业务数据文件');
      }
      final booksList = dataPayload['books'];
      if (booksList is! List) {
        throw const BackupV3Exception('快照业务数据格式不正确');
      }
      books = booksList.length;
      // 复用 V2 的恢复实现（含 bill_photos 关联；V3 data.json 结构与其一致）。
      final bridge = jsonEncode({
        'format': 'xupurse-backup',
        'version': 2,
        'books': booksList,
      });
      await RestoreService(_mgr).restore(
        bridge,
        mode: RestoreMode.overwrite,
        overwriteSettings: false,
      );
    }

    if (info.components.config) {
      final rawConfig = info.files.any((f) => f.path == 'config.json')
          ? await store.readBytes('snapshots/${info.id}/config.json')
          : null;
      if (rawConfig == null) throw const BackupV3Exception('快照缺少配置数据文件');
      final decoded = jsonDecode(utf8.decode(rawConfig));
      if (decoded is Map) {
        await _restoreConfig(
          Map<String, Object?>.from(decoded),
          hasSecrets: info.configHasSecrets,
        );
      }
    }

    if (info.components.images) {
      onProgress?.call(
        const BackupV3Progress(stage: BackupV3Stage.restoring, message: '正在恢复图片'),
      );
      final byKey = {for (final i in info.images) i.key: i};
      final blobCache = <String, Uint8List>{};
      Future<Uint8List?> blob(String hash) async {
        if (blobCache.containsKey(hash)) return blobCache[hash];
        final b = await store.readBytes('images/$hash');
        if (b != null) blobCache[hash] = b;
        return b;
      }

      // 先清掉当前全局自定义图标，再按快照重建（与覆盖恢复语义一致）。
      final global = await _mgr.global();
      await global.delete(global.customIcons).go();

      for (final icon in info.customIcons) {
        final entry = byKey['custom_icons/${icon.id}'];
        if (entry == null) continue;
        final bytes = await blob(entry.hash);
        if (bytes == null ||
            bytes.isEmpty ||
            sha256.convert(bytes).toString() != entry.hash) {
          continue;
        }
        await global
            .into(global.customIcons)
            .insert(
              CustomIconsCompanion.insert(
                id: icon.id,
                imageBase64: base64Encode(bytes),
                createdAt: icon.createdAt,
                updatedAt: icon.updatedAt,
              ),
            );
        images++;
      }

      for (final entry in info.images) {
        if (entry.key.startsWith('custom_icons/')) continue;
        final bytes = await blob(entry.hash);
        if (bytes == null ||
            bytes.isEmpty ||
            sha256.convert(bytes).toString() != entry.hash) {
          continue;
        }
        if (entry.key.startsWith('bill_photos/')) {
          final rest = entry.key.substring('bill_photos/'.length);
          final parts = rest.split('/');
          if (parts.length != 3) continue;
          final bookId = parts[0];
          final rel = '${parts[1]}/${parts[2]}';
          final saved = await saveBillPhotoFile(bookId, rel, bytes);
          if (saved != null) images++;
        } else {
          final saved = await saveWishImage(entry.key, bytes);
          if (saved != null) images++;
        }
      }
    }
    return (books: books, images: images);
  }

  Future<void> _restoreConfig(
    Map<String, Object?> settings, {
    required bool hasSecrets,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    for (final e in settings.entries) {
      if (BackupV3Service.isExcludedConfigKey(e.key)) continue;
      // 普通备份不含 AI 模型配置：恢复时也不拿旧快照里的残缺配置覆盖本机。
      if (!hasSecrets && BackupV3Service.aiConfigKeys.contains(e.key)) continue;
      switch (e.value) {
        case final String s:
          await prefs.setString(e.key, s);
        case final bool b:
          await prefs.setBool(e.key, b);
        case final int i:
          await prefs.setInt(e.key, i);
        case final double d:
          await prefs.setDouble(e.key, d);
        case final List l when l.every((v) => v is String):
          await prefs.setStringList(e.key, l.cast<String>().toList());
      }
    }
  }

  /// 启动时检测到未完成的恢复：用回滚快照恢复。
  Future<void> recoverPendingIfNeeded() async {
    final prefs = await SharedPreferences.getInstance();
    final marker = prefs.getString(BackupV3Prefs.restoreMarker);
    if (marker == null || marker.isEmpty) return;
    final decoded = jsonDecode(marker);
    if (decoded is! Map || decoded['snapshotId'] is! String) {
      await prefs.remove(BackupV3Prefs.restoreMarker);
      return;
    }
    final snapshotId = decoded['snapshotId'] as String;
    final store = await createBackupV3RollbackStore();
    final inspection = await _backup.inspectFolder(store: store);
    BackupV3SnapshotInfo? info;
    for (final s in inspection.snapshots) {
      if (s.id == snapshotId) {
        info = s;
        break;
      }
    }
    if (info == null) {
      await prefs.remove(BackupV3Prefs.restoreMarker);
      return;
    }
    if (BackupV3Lock.busy) return;
    BackupV3Lock.busy = true;
    try {
      final check = await _backup.checkSnapshot(store, info, deep: false);
      if (!check.dataFilesOk) {
        throw const BackupV3Exception('回滚快照不完整，无法自动回退');
      }
      await _applySnapshot(store, info);
      await prefs.remove(BackupV3Prefs.restoreMarker);
      await _deleteRollbackFiles(store, snapshotId);
    } finally {
      BackupV3Lock.busy = false;
    }
  }

  Future<void> _deleteRollbackFiles(BackupFolderStore store, String id) async {
    for (final f in await store.listFiles(dir: 'snapshots/$id')) {
      try {
        await store.deleteFile(f.path);
      } catch (_) {}
    }
  }
}

/// 恢复前回滚快照的创建 / 提交 / 回退。
class BackupV3RestoreGuard {
  BackupV3RestoreGuard._(this._mgr, this._store, this.snapshot);

  final DatabaseManager _mgr;
  final BackupFolderStore _store;
  final BackupV3SnapshotInfo snapshot;

  static Future<BackupV3RestoreGuard> begin(
    DatabaseManager mgr, {
    BackupFolderStore? store,
    void Function(BackupV3Progress)? onProgress,
  }) async {
    final existingPrefs = await SharedPreferences.getInstance();
    final pending = existingPrefs.getString(BackupV3Prefs.restoreMarker);
    if (pending != null && pending.isNotEmpty) {
      throw const BackupV3Exception('上次恢复尚未完成，请重启 App 让系统先回退');
    }
    final rollbackStore = store ?? await createBackupV3RollbackStore();
    // 没有挂起的恢复标记 = 上次回滚快照已用完，先清掉旧的临时文件。
    for (final f in await rollbackStore.listFiles()) {
      try {
        await rollbackStore.deleteFile(f.path);
      } catch (_) {}
    }
    final backup = BackupV3Service(mgr);
    final snapshot = await backup.writeSnapshotToStore(
      store: rollbackStore,
      components: BackupV3Components.all,
      trigger: BackupV3Trigger.manual,
      includeSecretsInConfig: true,
      reuseExistingImages: false,
      onProgress: onProgress,
    );
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      BackupV3Prefs.restoreMarker,
      jsonEncode({
        'snapshotId': snapshot.id,
        'at': DateTime.now().millisecondsSinceEpoch,
      }),
    );
    return BackupV3RestoreGuard._(mgr, rollbackStore, snapshot);
  }

  Future<void> commit() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(BackupV3Prefs.restoreMarker);
    await _deleteFiles();
  }

  Future<void> rollback({
    void Function(BackupV3Progress)? onProgress,
  }) async {
    final service = BackupV3RestoreService(_mgr);
    final check = await service._backup.checkSnapshot(
      _store,
      snapshot,
      deep: false,
      checkRefs: false,
    );
    if (!check.dataFilesOk) {
      throw const BackupV3Exception('回滚快照不完整，无法自动回退');
    }
    await service._applySnapshot(_store, snapshot, onProgress: onProgress);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(BackupV3Prefs.restoreMarker);
    await _deleteFiles();
  }

  Future<void> _deleteFiles() async {
    for (final f in await _store.listFiles(dir: 'snapshots/${snapshot.id}')) {
      try {
        await _store.deleteFile(f.path);
      } catch (_) {}
    }
  }
}
