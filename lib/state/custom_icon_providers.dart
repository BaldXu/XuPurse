import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/database/global_database.dart';
import '../data/repositories/custom_icon_repository.dart';
import 'providers.dart';

/// 自定义图标本地仓储（全局库，不随备份导出）。
final customIconRepositoryProvider = Provider<CustomIconRepository>((ref) {
  return CustomIconRepository(ref.watch(databaseManagerProvider));
});

/// 全部自定义图标（按创建时间倒序）。
final customIconsProvider = StreamProvider<List<CustomIcon>>((ref) async* {
  final manager = ref.watch(databaseManagerProvider);
  final db = await manager.global();
  List<CustomIcon> sort(List<CustomIcon> rows) =>
      [...rows]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  yield sort(await db.select(db.customIcons).get());
  yield* db.select(db.customIcons).watch().map(sort);
});

/// 单个自定义图标的 PNG 字节；不存在或数据损坏时为 null。
final customIconBytesProvider = Provider.family<Uint8List?, String>((ref, id) {
  final icons = ref.watch(customIconsProvider).valueOrNull;
  if (icons == null) return null;
  for (final icon in icons) {
    if (icon.id != id) continue;
    try {
      return base64Decode(icon.imageBase64);
    } catch (_) {
      return null;
    }
  }
  return null;
});
