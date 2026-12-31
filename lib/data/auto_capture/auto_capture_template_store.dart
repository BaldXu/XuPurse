/// 自动记账模板存储：SharedPreferences 里的一个 JSON。
///
/// 键名不带备份排除前缀，会随「应用设置」一起进备份/恢复。
library;

import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/auto_capture/auto_capture_template.dart';

class AutoCaptureTemplateStore {
  const AutoCaptureTemplateStore();

  static const String storageKey = 'auto_capture_templates';

  Future<List<AutoCaptureTemplate>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(storageKey);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      final list = decoded is Map ? decoded['templates'] : decoded;
      if (list is! List) return const [];
      final out = <AutoCaptureTemplate>[];
      for (final item in list) {
        final template = AutoCaptureTemplate.tryParse(item);
        if (template != null) out.add(template);
      }
      return out;
    } catch (_) {
      return const [];
    }
  }

  Future<void> save(List<AutoCaptureTemplate> templates) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      storageKey,
      jsonEncode({
        'version': AutoCaptureTemplate.formatVersion,
        'templates': [for (final t in templates) t.toJson()],
      }),
    );
  }

  /// 同一「包名 + 名称」覆盖旧模板；否则追加。
  Future<List<AutoCaptureTemplate>> upsert(AutoCaptureTemplate template) async {
    final current = await load();
    final out = List<AutoCaptureTemplate>.of(current);
    final index = out.indexWhere(
      (t) =>
          t.id == template.id ||
          (t.packageName == template.packageName && t.name == template.name),
    );
    if (index >= 0) {
      out[index] = template;
    } else {
      out.add(template);
    }
    await save(out);
    return out;
  }

  Future<List<AutoCaptureTemplate>> remove(String id) async {
    final current = await load();
    final out = current.where((t) => t.id != id).toList(growable: false);
    await save(out);
    return out;
  }
}
