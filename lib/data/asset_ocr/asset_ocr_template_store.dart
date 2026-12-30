/// 识图调账方案存储：SharedPreferences 里的一个小 JSON。
///
/// 键名不带备份排除前缀，所以会随「应用设置」一起进备份/恢复。
library;

import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/asset_ocr/asset_ocr_template.dart';

class AssetOcrTemplateStore {
  const AssetOcrTemplateStore();

  static const String storageKey = 'asset_ocr_templates';

  Future<List<AssetOcrTemplate>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(storageKey);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      final list = decoded is Map ? decoded['templates'] : decoded;
      if (list is! List) return const [];
      final out = <AssetOcrTemplate>[];
      for (final item in list) {
        final template = AssetOcrTemplate.tryParse(item);
        if (template != null) out.add(template);
      }
      return out;
    } catch (_) {
      return const [];
    }
  }

  Future<void> save(List<AssetOcrTemplate> templates) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      storageKey,
      jsonEncode({
        'version': AssetOcrTemplate.formatVersion,
        'templates': [for (final t in templates) t.toJson()],
      }),
    );
  }
}
