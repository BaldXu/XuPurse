import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:xupurse/data/backup/backup_v3_models.dart';
import 'package:xupurse/data/backup/backup_v3_restore.dart';
import 'package:xupurse/data/backup/backup_v3_service.dart';
import 'package:xupurse/data/backup/backup_v3_store_base.dart';
import 'package:xupurse/data/database/database_manager.dart';
import 'package:xupurse/data/database/global_database.dart';

class _MemStore implements BackupFolderStore {
  final Map<String, Uint8List> files = {};

  @override
  String get label => 'mem';

  @override
  Future<void> writeBytes(String path, List<int> bytes) async {
    files[path] = Uint8List.fromList(bytes);
  }

  @override
  Future<Uint8List?> readBytes(String path) async => files[path];

  @override
  Future<void> deleteFile(String path) async {
    files.remove(path);
  }

  @override
  Future<List<BackupStoreFile>> listFiles({String dir = ''}) async {
    final prefix = dir.isEmpty ? '' : (dir.endsWith('/') ? dir : '$dir/');
    return [
      for (final e in files.entries)
        if (prefix.isEmpty || e.key.startsWith(prefix))
          BackupStoreFile(path: e.key, size: e.value.length),
    ];
  }

  @override
  Future<void> ensureDir(String dir) async {}
}

void main() {
  late DatabaseManager mgr;

  setUp(() async {
    SharedPreferences.setMockInitialValues({
      'theme_current_id': 'preset_klein',
      'ai_configs': jsonEncode([
        {'id': 'a1', 'apiKey': 'very-secret-key', 'model': 'm1'},
      ]),
    });
    mgr = DatabaseManager.inMemory();
    await mgr.createBook(name: '甲');
    final now = DateTime.now().millisecondsSinceEpoch;
    final global = await mgr.global();
    await global
        .into(global.customIcons)
        .insert(
          CustomIconsCompanion.insert(
            id: 'icon-1',
            imageBase64: base64Encode([1, 2, 3, 4]),
            createdAt: now,
            updatedAt: now,
          ),
        );
  });

  tearDown(() async {
    await mgr.dispose();
  });

  test('V3：写入快照、敏感配置剔除、完整性检查、缺失图片识别、清理', () async {
    final service = BackupV3Service(mgr);
    final store = _MemStore();

    final snap = await service.writeSnapshotToStore(
      store: store,
      components: BackupV3Components.all,
      trigger: BackupV3Trigger.manual,
      includeSecretsInConfig: false,
    );

    expect(store.files.keys.any((k) => k == 'format.json'), isTrue);
    expect(store.files.keys.any((k) => k == 'snapshots/${snap.id}/commit.txt'), isTrue);
    expect(snap.images, hasLength(1));
    expect(snap.customIcons, hasLength(1));

    final configRaw = utf8.decode(
      store.files['snapshots/${snap.id}/config.json']!,
    );
    expect(configRaw, isNot(contains('very-secret-key')));
    final cfg = jsonDecode(configRaw) as Map<String, dynamic>;
    expect(cfg['theme_current_id'], 'preset_klein');
    // AI 模型配置整个不备份（不只是删 apiKey 字段）
    expect(cfg.containsKey('ai_configs'), isFalse);
    expect(cfg.containsKey('ai_current_id'), isFalse);
    expect(cfg.containsKey('ai_capabilities_v1'), isFalse);

    final inspection = await service.inspectFolder(store: store, deep: true);
    expect(inspection.snapshots, hasLength(1));
    expect(inspection.checks[snap.id]!.ok, isTrue);

    // 删掉图片 blob：完整性检查应识别出来
    final hash = snap.images.single.hash;
    store.files.remove('images/$hash');
    final check = await service.checkSnapshot(
      store,
      inspection.snapshots.single,
      deep: true,
    );
    expect(check.missingImageBlobs, [snap.images.single.key]);
    expect(check.ok, isFalse);

    // 第二个快照，图片仍去重只存一份；保留数量 1 时旧快照被清、图片仍在
    final snap2 = await service.writeSnapshotToStore(
      store: store,
      components: BackupV3Components.all,
      trigger: BackupV3Trigger.manual,
    );
    expect(store.files.keys.where((k) => k.startsWith('images/')), hasLength(1));
    await service.enforceRetention(store, 1);
    final after = await service.inspectFolder(store: store, deep: true);
    expect(after.snapshots, hasLength(1));
    expect(after.snapshots.single.id, snap2.id);
    expect(store.files.keys.any((k) => k.startsWith('images/')), isTrue);
  });

  test('V3：恢复覆盖当前数据，并保留本机 API Key', () async {
    final service = BackupV3Service(mgr);
    final store = _MemStore();
    final rollback = _MemStore();
    final snap = await service.writeSnapshotToStore(
      store: store,
      components: BackupV3Components.all,
      trigger: BackupV3Trigger.manual,
    );

    await mgr.createBook(name: '乙');
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('theme_current_id', 'preset_dark');

    final restore = BackupV3RestoreService(
      mgr,
      rollbackStoreFactory: () async => rollback,
    );
    final result = await restore.restoreSnapshot(
      store,
      (await service.inspectFolder(store: store, deep: true)).snapshots.single,
    );

    expect(result.restoredBooks, 1);
    expect((await mgr.listBooks()).map((b) => b.name), ['甲']);
    final global = await mgr.global();
    final icons = await global.select(global.customIcons).get();
    expect(icons.map((e) => e.id), contains('icon-1'));
    expect(prefs.getString('theme_current_id'), 'preset_klein');
    expect(prefs.getString('ai_configs'), contains('very-secret-key'));
    expect(prefs.getString(BackupV3Prefs.restoreMarker), isNull);
    final afterRollback = await BackupV3Service(
      mgr,
    ).inspectFolder(store: rollback);
    expect(afterRollback.snapshots, isEmpty);
    expect(snap.id, isNotEmpty);
  });

  test('V3：恢复前快照失败回滚，能整体退回', () async {
    final rollback = _MemStore();
    final guard = await BackupV3RestoreGuard.begin(mgr, store: rollback);
    await mgr.createBook(name: '回滚前的临时账本');
    expect((await mgr.listBooks()).length, 2);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(BackupV3Prefs.restoreMarker), isNotNull);

    await guard.rollback();

    expect((await mgr.listBooks()).map((b) => b.name), ['甲']);
    expect(prefs.getString(BackupV3Prefs.restoreMarker), isNull);
  });
}
