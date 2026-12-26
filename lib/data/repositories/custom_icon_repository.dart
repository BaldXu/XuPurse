import 'dart:convert';
import 'dart:typed_data';

import '../../core/utils/ids.dart';
import '../database/database_manager.dart';
import '../database/global_database.dart';

/// 用户自定义分类图标的本地存储（全局库，不进入备份）。
class CustomIconRepository {
  CustomIconRepository(this._manager);

  final DatabaseManager _manager;

  Future<GlobalDatabase> get _db => _manager.global();

  /// 保存裁剪后的 PNG，返回自定义图标 id。
  Future<String> create(Uint8List pngBytes) async {
    final db = await _db;
    final id = genId();
    final now = nowMs();
    await db
        .into(db.customIcons)
        .insert(
          CustomIconsCompanion.insert(
            id: id,
            imageBase64: base64Encode(pngBytes),
            createdAt: now,
            updatedAt: now,
          ),
        );
    return id;
  }

  Future<void> delete(String id) async {
    final db = await _db;
    await (db.delete(db.customIcons)..where((t) => t.id.equals(id))).go();
  }
}
