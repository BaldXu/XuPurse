import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart' show DataClass, Selectable;
import 'package:shared_preferences/shared_preferences.dart';

import '../bill_photo/bill_photo_store.dart';
import '../database/book_selection_store.dart';
import '../database/database_manager.dart';
import '../wish/wish_image_path.dart';
import '../wish/wish_image_store.dart';
import 'auto_backup_service.dart';
import 'backup_reminder_store.dart';
import 'backup_v3_models.dart';
import 'backup_v3_store.dart';
import 'backup_v3_store_base.dart';

/// V3 备份偏好键。
abstract final class BackupV3Prefs {
  static const String dir = 'backup_v3_dir';
  static const String includeDatabase = 'backup_v3_include_database';
  static const String includeConfig = 'backup_v3_include_config';
  static const String includeImages = 'backup_v3_include_images';
  static const String retention = 'backup_v3_retention';
  static const String lastSuccessAt = 'backup_v3_last_success_at';
  static const String restoreMarker = 'backup_v3_restore_pending';
  static const String legacyCleanupDone = 'backup_v3_legacy_cleanup_done';
  static const String configHasSecrets = 'backup_v3_config_has_secrets';

  static BackupV3Components componentsFromPrefs(SharedPreferences p) =>
      BackupV3Components(
        database: p.getBool(includeDatabase) ?? true,
        config: p.getBool(includeConfig) ?? (p.getBool(AutoBackupService.kIncludeSettings) ?? true),
        images: p.getBool(includeImages) ?? true,
      );

  static int retentionFromPrefs(SharedPreferences p) =>
      (p.getInt(retention) ?? kBackupV3DefaultRetention).clamp(1, kBackupV3MaxRetention);

  static String? locationFromPrefs(SharedPreferences p) =>
      p.getString(dir) ?? p.getString(AutoBackupService.kDir);
}

class BackupV3RunResult {
  const BackupV3RunResult({
    required this.snapshot,
    required this.locationLabel,
  });

  final BackupV3SnapshotInfo snapshot;
  final String locationLabel;

  int get at => snapshot.createdAt;

  String get summary {
    final time = _fmtTime(snapshot.createdAt);
    final parts = <String>[];
    if (snapshot.components.database) {
      parts.add('共 ${snapshot.stats.billCount} 条明细');
    }
    if (snapshot.components.images) {
      parts.add('${snapshot.stats.imageCount} 张图片');
    }
    return parts.isEmpty ? time : '$time · ${parts.join(' · ')}';
  }

  static String _fmtTime(int ms) {
    final dt = DateTime.fromMillisecondsSinceEpoch(ms);
    String two(int v) => v.toString().padLeft(2, '0');
    final md = '${two(dt.month)}-${two(dt.day)} ${two(dt.hour)}:${two(dt.minute)}';
    return DateTime.now().year == dt.year ? md : '${dt.year}-$md';
  }
}

/// V3 备份引擎：写入快照、历史、去重图片、完整性检查、清理、换位置。
class BackupV3Service {
  BackupV3Service(this._mgr);

  final DatabaseManager _mgr;

  static bool get isBusy => BackupV3Lock.busy;

  static const Duration interval = Duration(hours: 24);

  Future<T> _runExclusive<T>(Future<T> Function() fn) async {
    if (BackupV3Lock.busy) throw const BackupV3BusyException();
    BackupV3Lock.busy = true;
    try {
      return await fn();
    } finally {
      BackupV3Lock.busy = false;
    }
  }

  Future<BackupFolderStore> _openConfiguredStore({bool create = false}) async {
    final prefs = await SharedPreferences.getInstance();
    return openCurrentBackupV3Store(
      BackupV3Prefs.locationFromPrefs(prefs),
      create: create,
    );
  }

  // ---------- 数据 / 配置导出 ----------

  Future<Map<String, Object?>> buildDataPayload() async {
    final books = await _mgr.listBooks();
    return {
      'exportedAt': DateTime.now().toIso8601String(),
      'books': [
        for (final book in books)
          {...book.toJson(), 'data': await _exportBookTables(book.id)},
      ],
    };
  }

  Future<Map<String, List<Map<String, Object?>>>> _exportBookTables(
    String bookId,
  ) async {
    final db = await _mgr.openBookReadOnly(bookId);
    return {
      'accounts': await _rows(db.select(db.accounts)),
      'categories': await _rows(db.select(db.categories)),
      'tags': await _rows(db.select(db.tags)),
      'tag_groups': await _rows(db.select(db.tagGroups)),
      'bills': await _rows(db.select(db.bills)),
      'bill_locations': await _rows(db.select(db.billLocations)),
      'bill_lists': await _rows(db.select(db.billLists)),
      'bill_list_sections': await _rows(db.select(db.billListSections)),
      'bill_list_items': await _rows(db.select(db.billListItems)),
      'bill_tags': await _rows(db.select(db.billTags)),
      // V3 新增：明细照片关联关系（图片本体走 images 库）。
      'bill_photos': await _rows(db.select(db.billPhotos)),
      'balance_snapshots': await _rows(db.select(db.balanceSnapshots)),
      'transfers': await _rows(db.select(db.transfers)),
      'lends': await _rows(db.select(db.lends)),
      'refunds': await _rows(db.select(db.refunds)),
      'reimbursements': await _rows(db.select(db.reimbursements)),
      'instalments': await _rows(db.select(db.instalments)),
      'budgets': await _rows(db.select(db.budgets)),
      'import_mappings': await _rows(db.select(db.importMappings)),
      'year_reports': await _rows(db.select(db.yearReports)),
      'auto_capture_drafts': await _rows(db.select(db.autoCaptureDrafts)),
      'recurring_rules': await _rows(db.select(db.recurringRules)),
      'recurring_executions': await _rows(db.select(db.recurringExecutions)),
      'wishes': await _rows(db.select(db.wishes)),
      'wish_savings': await _rows(db.select(db.wishSavings)),
      'wish_prices': await _rows(db.select(db.wishPrices)),
      'wish_milestones': await _rows(db.select(db.wishMilestones)),
      'budget_plans': await _rows(db.select(db.budgetPlans)),
      'budget_configs': await _rows(db.select(db.budgetConfigs)),
      'budget_months': await _rows(db.select(db.budgetMonths)),
      'budget_allocations': await _rows(db.select(db.budgetAllocations)),
      'budget_reminder_events': await _rows(db.select(db.budgetReminderEvents)),
      'budget_mutes': await _rows(db.select(db.budgetMutes)),
      'quick_entries': await _rows(db.select(db.quickEntries)),
      'recommendation_ignores': await _rows(db.select(db.recommendationIgnores)),
      'quick_recommendation_states': await _rows(
        db.select(db.quickRecommendationStates),
      ),
    };
  }

  Future<List<Map<String, Object?>>> _rows<T extends DataClass>(
    Selectable<T> query,
  ) async {
    final rows = await query.get();
    return [
      for (final r in rows) (r as dynamic).toJson() as Map<String, Object?>,
    ];
  }

  /// AI 模型配置类键：API Key、模型、地址等一起绑定，缺 Key 的配置没有意义，
  /// 普通备份整个都不带走；仅恢复前本机回滚快照（includeSecrets=true）保留。
  static const Set<String> aiConfigKeys = {
    'ai_configs',
    'ai_current_id',
    'ai_capabilities_v1',
  };

  static bool isExcludedConfigKey(String key) =>
      key.startsWith('auto_backup_') ||
      key.startsWith('backup_reminder_') ||
      key.startsWith('backup_v3_') ||
      key == 'update_notified_version' ||
      key == BookSelectionStore.key;

  Future<Map<String, Object?>> buildConfigPayload({
    bool includeSecrets = false,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final out = <String, Object?>{};
    for (final key in prefs.getKeys()) {
      if (isExcludedConfigKey(key)) continue;
      if (!includeSecrets && aiConfigKeys.contains(key)) continue;
      out[key] = prefs.get(key);
    }
    return out;
  }

  // ---------- 图片源 ----------

  Future<_CollectedImages> _collectImages() async {
    final files = <_ImageSource>[];
    final wishSeen = <String>{};
    final books = await _mgr.listBooks();
    for (final book in books) {
      final db = await _mgr.openBookReadOnly(book.id);
      final photos = await db.select(db.billPhotos).get();
      for (final photo in photos) {
        files.add(
          _ImageSource(
            key: 'bill_photos/${book.id}/${photo.path}',
            read: () => readBillPhotoFile(book.id, photo.path),
          ),
        );
      }
      final wishes = await db.select(db.wishes).get();
      for (final wish in wishes) {
        final path = wish.imagePath;
        if (path == null || path.isEmpty || !wishSeen.add(path)) continue;
        if (!isSafeWishImagePath(path)) continue;
        files.add(_ImageSource(key: path, read: () => readWishImage(path)));
      }
    }
    final icons = <_CustomIconSource>[];
    final global = await _mgr.global();
    final rows = await global.select(global.customIcons).get();
    for (final row in rows) {
      icons.add(
        _CustomIconSource(
          id: row.id,
          createdAt: row.createdAt,
          updatedAt: row.updatedAt,
          read: () async {
            try {
              return Uint8List.fromList(base64Decode(row.imageBase64));
            } catch (_) {
              return null;
            }
          },
        ),
      );
    }
    return _CollectedImages(files: files, icons: icons);
  }

  static String _sha256Hex(List<int> bytes) => sha256.convert(bytes).toString();

  // ---------- 估算 ----------

  Future<BackupV3Estimate> estimate({
    BackupV3Components? components,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final c = components ?? BackupV3Prefs.componentsFromPrefs(prefs);
    var databaseBytes = 0;
    var configBytes = 0;
    List<int>? dataRaw;
    List<int>? configRaw;
    if (c.database) {
      dataRaw = utf8.encode(jsonEncode(await buildDataPayload()));
      databaseBytes = dataRaw.length;
    }
    if (c.config) {
      configRaw = utf8.encode(jsonEncode(await buildConfigPayload()));
      configBytes = configRaw.length;
    }
    BackupV3SnapshotInfo? latest;
    Map<String, int> latestSizes = const {};
    try {
      final store = await _openConfiguredStore();
      final inspection = await inspectFolder(store: store);
      latest = inspection.latest;
      if (latest != null) {
        latestSizes = {for (final i in latest.images) i.key: i.size};
      }
    } catch (_) {
      // 位置不可用也要能估算本地内容。
    }
    bool dataPending = false;
    bool configPending = false;
    if (latest != null) {
      final dataFile = latest.files.where((f) => f.path == 'data.json');
      final configFile = latest.files.where((f) => f.path == 'config.json');
      if (c.database && dataRaw != null) {
        dataPending = dataFile.isEmpty ||
            dataFile.first.sha256 != _sha256Hex(dataRaw);
      }
      if (c.config && configRaw != null) {
        configPending = configFile.isEmpty ||
            configFile.first.sha256 != _sha256Hex(configRaw);
      }
    }
    var imageCount = 0;
    var imageBytes = 0;
    var pendingCount = 0;
    var pendingBytes = 0;
    if (c.images) {
      final collected = await _collectImages();
      Future<void> count(
        String key,
        Future<Uint8List?> Function() read,
      ) async {
        final bytes = await read();
        if (bytes == null || bytes.isEmpty) return;
        imageCount++;
        imageBytes += bytes.length;
        if (latestSizes[key] != bytes.length) {
          pendingCount++;
          pendingBytes += bytes.length;
        }
      }
      for (final s in collected.files) {
        await count(s.key, s.read);
      }
      for (final i in collected.icons) {
        await count('custom_icons/${i.id}', i.read);
      }
    }
    return BackupV3Estimate(
      databaseBytes: databaseBytes,
      configBytes: configBytes,
      imageCount: imageCount,
      imageBytes: imageBytes,
      pendingImageCount: pendingCount,
      pendingImageBytes: pendingBytes,
      dataPending: dataPending,
      configPending: configPending,
    );
  }

  // ---------- 写入快照 ----------

  Future<BackupV3RunResult> runBackup({
    required BackupV3Trigger trigger,
    BackupV3Components? components,
    void Function(BackupV3Progress)? onProgress,
  }) async {
    return _runExclusive(() async {
      final prefs = await SharedPreferences.getInstance();
      final c = components ?? BackupV3Prefs.componentsFromPrefs(prefs);
      try {
        if (!c.any) throw const BackupV3Exception('至少选择一项备份内容');
        final store = await _openConfiguredStore(create: true);
        final snapshot = await writeSnapshotToStore(
          store: store,
          components: c,
          trigger: trigger,
          onProgress: onProgress,
          includeSecretsInConfig: false,
        );
        final now = DateTime.now().millisecondsSinceEpoch;
        await BackupReminderStore.writeLastSuccessAt(now);
        await prefs.setInt(BackupV3Prefs.lastSuccessAt, now);
        await prefs.remove(AutoBackupService.kLastError);
        await prefs.remove(AutoBackupService.kLastErrorCode);
        await prefs.remove(AutoBackupService.kLastErrorAt);
        await prefs.remove(AutoBackupService.kLastWarning);
        if (trigger == BackupV3Trigger.auto) {
          await prefs.setInt(AutoBackupService.kLastAt, now);
        }
        // 保留策略 + 清理未被引用图片。失败只提示，不影响已提交快照。
        try {
          await enforceRetention(store, BackupV3Prefs.retentionFromPrefs(prefs));
        } catch (_) {}
        // 升级后第一次新备份成功：旧版自动备份 JSON 可以清理掉（手动另存的不动）。
        try {
          if (!(prefs.getBool(BackupV3Prefs.legacyCleanupDone) ?? false)) {
            await cleanupLegacyAutoBackupFiles(prefs.getString(AutoBackupService.kDir));
            await prefs.setBool(BackupV3Prefs.legacyCleanupDone, true);
          }
        } catch (_) {}
        return BackupV3RunResult(snapshot: snapshot, locationLabel: store.label);
      } catch (e) {
        if (trigger == BackupV3Trigger.auto) {
          final kind = AutoBackupService.classifyError(e);
          await prefs.setString(
            AutoBackupService.kLastError,
            AutoBackupService.describeError(e),
          );
          await prefs.setString(AutoBackupService.kLastErrorCode, kind.name);
          await prefs.setInt(
            AutoBackupService.kLastErrorAt,
            DateTime.now().millisecondsSinceEpoch,
          );
        }
        rethrow;
      }
    });
  }

  /// 把一份快照写进指定 store（备份与恢复前回滚共用）。
  Future<BackupV3SnapshotInfo> writeSnapshotToStore({
    required BackupFolderStore store,
    required BackupV3Components components,
    required BackupV3Trigger trigger,
    void Function(BackupV3Progress)? onProgress,
    bool includeSecretsInConfig = false,
    bool reuseExistingImages = true,
  }) async {
    onProgress?.call(const BackupV3Progress(stage: BackupV3Stage.preparing));
    await _ensureFormat(store);
    final now = DateTime.now().millisecondsSinceEpoch;
    final id = _newSnapshotId(trigger, now);
    final snapDir = 'snapshots/$id';
    final files = <BackupV3FileEntry>[];
    final images = <BackupV3ImageEntry>[];
    final missingImages = <String>[];
    final customIcons = <BackupV3CustomIcon>[];
    var bookCount = 0;
    var billCount = 0;
    var dataBytes = 0;
    var configBytes = 0;

    try {
      if (components.database) {
        onProgress?.call(
          const BackupV3Progress(
            stage: BackupV3Stage.data,
            current: 0,
            total: 1,
            message: '读取业务数据',
          ),
        );
        final payload = await buildDataPayload();
        final books = payload['books'];
        if (books is List) {
          bookCount = books.length;
          for (final b in books) {
            if (b is Map && b['data'] is Map) {
              final bills = (b['data'] as Map)['bills'];
              if (bills is List) billCount += bills.length;
            }
          }
        }
        final bytes = utf8.encode(jsonEncode(payload));
        dataBytes = bytes.length;
        await store.writeBytes('$snapDir/data.json', bytes);
        files.add(
          BackupV3FileEntry(
            path: 'data.json',
            sha256: _sha256Hex(bytes),
            size: bytes.length,
          ),
        );
        onProgress?.call(
          const BackupV3Progress(
            stage: BackupV3Stage.data,
            current: 1,
            total: 1,
            message: '业务数据已写入',
          ),
        );
      }

      if (components.config) {
        onProgress?.call(
          const BackupV3Progress(
            stage: BackupV3Stage.config,
            current: 0,
            total: 1,
            message: '读取应用配置',
          ),
        );
        final payload = await buildConfigPayload(
          includeSecrets: includeSecretsInConfig,
        );
        final bytes = utf8.encode(jsonEncode(payload));
        configBytes = bytes.length;
        await store.writeBytes('$snapDir/config.json', bytes);
        files.add(
          BackupV3FileEntry(
            path: 'config.json',
            sha256: _sha256Hex(bytes),
            size: bytes.length,
          ),
        );
        onProgress?.call(
          const BackupV3Progress(
            stage: BackupV3Stage.config,
            current: 1,
            total: 1,
            message: '应用配置已写入',
          ),
        );
      }

      if (components.images) {
        // 增量：已备份且未变化（同 key、同备份库大小）的图片直接复用，不再读源文件。
        final latestImages = <String, BackupV3ImageEntry>{};
        if (reuseExistingImages) {
          try {
            final ins = await inspectFolder(store: store);
            for (final s in ins.snapshots) {
              for (final i in s.images) {
                latestImages[i.key] = i;
              }
              break;
            }
          } catch (_) {}
        }
        final collected = await _collectImages();
        final total = collected.files.length + collected.icons.length;
        var done = 0;
        onProgress?.call(
          BackupV3Progress(
            stage: BackupV3Stage.images,
            current: 0,
            total: total,
            message: '准备图片',
          ),
        );
        final existing = <String, int>{};
        try {
          for (final f in await store.listFiles(dir: 'images')) {
            final name = f.path.contains('/') ? f.path.split('/').last : f.path;
            existing[name] = f.size;
          }
        } catch (_) {}
        final hashSizes = <String, int>{};

        Future<void> addImage(
          String key,
          Future<Uint8List?> Function() read,
        ) async {
          final cached = latestImages[key];
          if (cached != null && existing[cached.hash] == cached.size) {
            images.add(
              BackupV3ImageEntry(key: key, hash: cached.hash, size: cached.size),
            );
            hashSizes[cached.hash] = cached.size;
            done++;
            onProgress?.call(
              BackupV3Progress(
                stage: BackupV3Stage.images,
                current: done,
                total: total,
                message: key,
              ),
            );
            return;
          }
          final bytes = await read();
          if (bytes == null || bytes.isEmpty) {
            missingImages.add(key);
          } else {
            final hash = _sha256Hex(bytes);
            if ((existing[hash] ?? -1) != bytes.length) {
              await store.writeBytes('images/$hash', bytes);
              existing[hash] = bytes.length;
            }
            images.add(
              BackupV3ImageEntry(key: key, hash: hash, size: bytes.length),
            );
            hashSizes[hash] = bytes.length;
          }
          done++;
          onProgress?.call(
            BackupV3Progress(
              stage: BackupV3Stage.images,
              current: done,
              total: total,
              message: key,
            ),
          );
        }

        for (final s in collected.files) {
          await addImage(s.key, s.read);
        }
        for (final icon in collected.icons) {
          final before = images.length;
          await addImage('custom_icons/${icon.id}', icon.read);
          if (images.length > before) {
            final e = images.last;
            customIcons.add(
              BackupV3CustomIcon(
                id: icon.id,
                hash: e.hash,
                size: e.size,
                createdAt: icon.createdAt,
                updatedAt: icon.updatedAt,
              ),
            );
          }
        }
      }

      final info = BackupV3SnapshotInfo(
        id: id,
        createdAt: now,
        trigger: trigger,
        components: components,
        files: files,
        images: images,
        missingImages: missingImages,
        customIcons: customIcons,
        stats: BackupV3Stats(
          bookCount: bookCount,
          billCount: billCount,
          dataBytes: dataBytes,
          configBytes: configBytes,
          imageCount: images.length,
          imageBytes: {
            for (final i in images) i.hash: i.size,
          }.values.fold<int>(0, (a, b) => a + b),
          missingImageCount: missingImages.length,
        ),
        configHasSecrets: components.config && includeSecretsInConfig,
      );
      onProgress?.call(
        const BackupV3Progress(stage: BackupV3Stage.verifying),
      );
      final snapshotBytes = utf8.encode(jsonEncode(info.toJson()));
      await store.writeBytes('$snapDir/snapshot.json', snapshotBytes);
      await store.writeBytes('$snapDir/commit.txt', utf8.encode(_sha256Hex(snapshotBytes)));
      return info;
    } catch (e) {
      // 尽力清掉未提交的半成品，不留“看起来像备份”的目录文件。
      try {
        for (final f in await store.listFiles(dir: snapDir)) {
          await store.deleteFile(f.path);
        }
      } catch (_) {}
      rethrow;
    }
  }

  Future<void> _ensureFormat(BackupFolderStore store) async {
    final raw = await store.readBytes('format.json');
    if (raw != null) {
      final map = _decodeJsonMap(raw);
      if (map != null &&
          map['format'] == kBackupV3FolderFormat &&
          map['version'] == kBackupV3Version) {
        return;
      }
      // 首次建立备份文件夹时 format.json 写到一半被杀：只要还没有任何快照，
      // 就当作可重建的格式文件；已有快照时则拒绝，避免误写旧格式文件夹。
      final existingSnapshots = await store.listFiles(dir: 'snapshots');
      if (existingSnapshots.isNotEmpty) {
        throw const BackupV3FormatException('备份文件夹格式不适配或版本过新');
      }
    }
    await store.writeBytes(
      'format.json',
      utf8.encode(
        jsonEncode({
          'format': kBackupV3FolderFormat,
          'version': kBackupV3Version,
          'createdAt': DateTime.now().toIso8601String(),
        }),
      ),
    );
  }

  static String _newSnapshotId(BackupV3Trigger trigger, int ms) {
    final dt = DateTime.fromMillisecondsSinceEpoch(ms);
    String two(int v) => v.toString().padLeft(2, '0');
    final base =
        '${dt.year}${two(dt.month)}${two(dt.day)}_'
        '${two(dt.hour)}${two(dt.minute)}${two(dt.second)}_'
        '${ms % 1000}';
    return '${base}_${trigger.name}';
  }

  // ---------- 列表 / 检查 ----------

  Future<BackupV3FolderInspection> inspectFolder({
    BackupFolderStore? store,
    bool deep = false,
    void Function(BackupV3Progress)? onProgress,
  }) async {
    final s = store ?? await _openConfiguredStore(create: false);
    final fmt = await s.readBytes('format.json');
    final map = fmt == null ? null : _decodeJsonMap(fmt);
    if (map == null ||
        map['format'] != kBackupV3FolderFormat ||
        map['version'] != kBackupV3Version) {
      throw const BackupV3FormatException('不是有效的 XuPurse 备份文件夹');
    }
    final allFiles = await s.listFiles();
    final fileSizes = <String, int>{for (final f in allFiles) f.path: f.size};
    final totalBytes = allFiles.fold<int>(0, (a, f) => a + (f.size > 0 ? f.size : 0));

    final snapshotIds = <String>{};
    for (final f in allFiles) {
      if (!f.path.startsWith('snapshots/')) continue;
      final parts = f.path.split('/');
      if (parts.length >= 3 && parts[1].isNotEmpty) snapshotIds.add(parts[1]);
    }

    final snapshots = <BackupV3SnapshotInfo>[];
    final checks = <String, BackupV3SnapshotCheck>{};
    final invalid = <String>[];
    final blobCache = <String, bool>{};
    var index = 0;
    for (final id in snapshotIds) {
      index++;
      onProgress?.call(
        BackupV3Progress(
          stage: BackupV3Stage.verifying,
          current: index,
          total: snapshotIds.length,
          message: '检查 $id',
        ),
      );
      final snapPath = 'snapshots/$id/snapshot.json';
      final raw = await s.readBytes(snapPath);
      final commitRaw = await s.readBytes('snapshots/$id/commit.txt');
      if (raw == null || commitRaw == null) {
        invalid.add(id);
        continue;
      }
      final commitOk = _sha256Hex(raw) == utf8.decode(commitRaw, allowMalformed: true).trim();
      final info = BackupV3SnapshotInfo.tryParse(_decodeJsonAny(raw));
      if (!commitOk || info == null || info.id != id) {
        invalid.add(id);
        continue;
      }
      final check = await _checkSnapshot(
        s,
        info,
        fileSizes: fileSizes,
        deep: deep,
        checkRefs: deep,
        blobCache: blobCache,
      );
      snapshots.add(info);
      checks[id] = check;
    }
    snapshots.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return BackupV3FolderInspection(
      snapshots: snapshots,
      checks: checks,
      totalBytes: totalBytes,
      invalidSnapshotDirs: invalid,
    );
  }

  Future<BackupV3SnapshotCheck> checkSnapshot(
    BackupFolderStore store,
    BackupV3SnapshotInfo info, {
    bool deep = true,
    bool checkRefs = true,
  }) async {
    final files = await store.listFiles();
    final fileSizes = <String, int>{for (final f in files) f.path: f.size};
    return _checkSnapshot(
      store,
      info,
      fileSizes: fileSizes,
      deep: deep,
      checkRefs: checkRefs,
      blobCache: {},
    );
  }

  Future<BackupV3SnapshotCheck> _checkSnapshot(
    BackupFolderStore store,
    BackupV3SnapshotInfo info, {
    required Map<String, int> fileSizes,
    required bool deep,
    required bool checkRefs,
    required Map<String, bool> blobCache,
  }) async {
    final missingFiles = <String>[];
    final corruptFiles = <String>[];
    final missingBlobs = <String>[];
    final corruptBlobs = <String>[];
    final missingRefs = <String>[];
    Future<bool> blobOk(BackupV3ImageEntry img) async {
      final path = 'images/${img.hash}';
      final size = fileSizes[path];
      if (size == null) {
        missingBlobs.add(img.key);
        return false;
      }
      if (size != img.size) {
        corruptBlobs.add(img.key);
        return false;
      }
      if (!deep) return true;
      final cached = blobCache[img.hash];
      if (cached != null) {
        if (!cached) corruptBlobs.add(img.key);
        return cached;
      }
      final bytes = await store.readBytes(path);
      final ok = bytes != null && _sha256Hex(bytes) == img.hash;
      blobCache[img.hash] = ok;
      if (!ok) corruptBlobs.add(img.key);
      return ok;
    }

    for (final f in info.files) {
      final path = 'snapshots/${info.id}/${f.path}';
      final size = fileSizes[path];
      if (size == null) {
        missingFiles.add(f.path);
      } else if (size != f.size) {
        corruptFiles.add(f.path);
      } else if (deep) {
        final bytes = await store.readBytes(path);
        if (bytes == null || _sha256Hex(bytes) != f.sha256) {
          corruptFiles.add(f.path);
        }
      }
    }
    for (final img in info.images) {
      await blobOk(img);
    }

    if (checkRefs && info.components.images) {
      final known = {for (final i in info.images) i.key, ...info.missingImages};
      BackupV3FileEntry? dataFile;
      for (final f in info.files) {
        if (f.path == 'data.json') {
          dataFile = f;
          break;
        }
      }
      if (info.components.database && dataFile != null && !missingFiles.contains('data.json') && !corruptFiles.contains('data.json')) {
        final raw = await store.readBytes('snapshots/${info.id}/data.json');
        final payload = raw == null ? null : _decodeJsonAny(raw);
        if (payload is Map) {
          final expected = _expectedImageKeys(payload);
          for (final k in expected) {
            if (!known.contains(k)) missingRefs.add(k);
          }
        }
      }
      for (final c in info.customIcons) {
        if (!known.contains('custom_icons/${c.id}')) {
          missingRefs.add('custom_icons/${c.id}');
        }
      }
    }
    return BackupV3SnapshotCheck(
      snapshotId: info.id,
      committed: true,
      missingFiles: missingFiles,
      corruptFiles: corruptFiles,
      missingImageBlobs: missingBlobs,
      corruptImageBlobs: corruptBlobs,
      missingImageRefs: missingRefs,
      declaredMissingImages: info.missingImages,
    );
  }

  Set<String> _expectedImageKeys(Object payload) {
    final out = <String>{};
    if (payload is! Map) return out;
    final books = payload['books'];
    if (books is! List) return out;
    for (final rawBook in books) {
      if (rawBook is! Map) continue;
      final book = Map<String, Object?>.from(rawBook);
      final bookId = book['id'];
      final data = book['data'];
      if (bookId is! String || data is! Map) continue;
      final photos = data['bill_photos'];
      if (photos is List) {
        for (final p in photos) {
          if (p is Map && p['path'] is String) {
            out.add('bill_photos/$bookId/${p['path']}');
          }
        }
      }
      final wishes = data['wishes'];
      if (wishes is List) {
        for (final w in wishes) {
          if (w is Map && w['imagePath'] is String && (w['imagePath'] as String).isNotEmpty) {
            out.add(w['imagePath'] as String);
          }
        }
      }
    }
    return out;
  }

  static Object? _decodeJsonAny(Uint8List? raw) {
    if (raw == null) return null;
    try {
      return jsonDecode(utf8.decode(raw));
    } catch (_) {
      return null;
    }
  }

  static Map<String, Object?>? _decodeJsonMap(Uint8List? raw) {
    final decoded = _decodeJsonAny(raw);
    if (decoded is Map) return Map<String, Object?>.from(decoded);
    return null;
  }

  // ---------- 清理 ----------

  Future<void> _deleteSnapshotFiles(BackupFolderStore store, String id) async {
    for (final f in await store.listFiles(dir: 'snapshots/$id')) {
      await store.deleteFile(f.path);
    }
  }

  Future<void> deleteSnapshot(String id) async {
    await _runExclusive(() async {
      final store = await _openConfiguredStore();
      await _deleteSnapshotFiles(store, id);
      await _gcImages(store);
    });
  }

  Future<void> enforceRetention(BackupFolderStore store, int keep) async {
    final k = keep.clamp(1, kBackupV3MaxRetention);
    final inspection = await inspectFolder(store: store);
    final sorted = [...inspection.snapshots]
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    final removeCount = sorted.length - k;
    if (removeCount > 0) {
      for (final snap in sorted.take(removeCount)) {
        await _deleteSnapshotFiles(store, snap.id);
      }
    }
    await _gcImages(store);
  }

  Future<void> _gcImages(BackupFolderStore store) async {
    final inspection = await inspectFolder(store: store);
    final referenced = <String>{};
    for (final s in inspection.snapshots) {
      for (final i in s.images) {
        referenced.add(i.hash);
      }
    }
    for (final f in await store.listFiles(dir: 'images')) {
      final name = f.path.split('/').last;
      if (!referenced.contains(name)) {
        try {
          await store.deleteFile(f.path);
        } catch (_) {}
      }
    }
  }

  // ---------- 换位置 ----------

  Future<BackupLocationChoice?> pickNewLocation() => pickBackupV3Location();

  Future<void> changeLocation(
    BackupLocationChoice choice, {
    void Function(BackupV3Progress)? onProgress,
  }) async {
    await _runExclusive(() async {
      final prefs = await SharedPreferences.getInstance();
      final currentToken = BackupV3Prefs.locationFromPrefs(prefs);
      BackupFolderStore? old;
      try {
        old = await _openConfiguredStore();
      } on BackupV3Exception catch (e) {
        // 还没配置过位置（如 Web 首次选择）可以跳过旧数据；已配置却打不开就
        // 不能直接切换，否则新位置会缺少旧历史。
        if (e.message.contains('还没有选择备份文件夹')) {
          old = null;
        } else if (currentToken != null && currentToken.isNotEmpty) {
          rethrow;
        } else {
          old = null;
        }
      } catch (_) {
        if (currentToken != null && currentToken.isNotEmpty) rethrow;
        old = null;
      }
      if (old != null) {
        final files = await old.listFiles();
        var i = 0;
        for (final f in files) {
          onProgress?.call(
            BackupV3Progress(
              stage: BackupV3Stage.copying,
              current: i,
              total: files.length,
              message: f.path,
            ),
          );
          final bytes = await old.readBytes(f.path);
          if (bytes == null) {
            throw BackupV3Exception('读取旧备份失败：${f.path}');
          }
          await choice.store.writeBytes(f.path, bytes);
          final back = await choice.store.readBytes(f.path);
          if (back == null ||
              back.length != bytes.length ||
              _sha256Hex(back) != _sha256Hex(bytes)) {
            throw BackupV3Exception('新位置校验失败：${f.path}');
          }
          i++;
        }
        // 复制完成后确认新位置快照都能被识别（旧位置还没建立过格式时跳过）。
        if (files.any((f) => f.path == 'format.json')) {
          await inspectFolder(store: choice.store);
        }
      }
      await choice.persist();
      await prefs.setString(BackupV3Prefs.dir, choice.token);
    });
  }

  Future<void> setLocation(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(BackupV3Prefs.dir, token);
  }

  // ---------- 自动备份 ----------

  Future<BackupV3RunResult?> maybeRunAuto() async {
    if (BackupV3Lock.busy) return null;
    if (backupV3OnIOS) return null;
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(AutoBackupService.kEnabled) != true) return null;
    final last = prefs.getInt(BackupV3Prefs.lastSuccessAt) ??
        BackupReminderStore.readLastSuccessAt(prefs);
    final now = DateTime.now().millisecondsSinceEpoch;
    if (last > 0 && now - last < interval.inMilliseconds) return null;
    try {
      return await runBackup(trigger: BackupV3Trigger.auto);
    } catch (_) {
      return null;
    }
  }
}

class _ImageSource {
  const _ImageSource({required this.key, required this.read});
  final String key;
  final Future<Uint8List?> Function() read;
}

class _CustomIconSource {
  const _CustomIconSource({
    required this.id,
    required this.createdAt,
    required this.updatedAt,
    required this.read,
  });
  final String id;
  final int createdAt;
  final int updatedAt;
  final Future<Uint8List?> Function() read;
}

class _CollectedImages {
  const _CollectedImages({required this.files, required this.icons});
  final List<_ImageSource> files;
  final List<_CustomIconSource> icons;
}
