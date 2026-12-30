/// 识图调账：网页端 AI 输出的 JSON → 本地可保存的模板。
///
/// 解析只做 schema 校验；构建模板时用当前截图的本地 OCR 金额框校准 AI 给的
/// 近似区域（没匹配到本地金额时才退回 AI 近似框），并把 AI 标签与 OCR 标签
/// 合并成别名。账户必须能按名字对上现有账户，否则报错让用户改 JSON。
library;

import 'dart:convert';

import 'asset_ocr_parser.dart';
import 'asset_ocr_template.dart';

class AssetOcrAccountRef {
  const AssetOcrAccountRef({required this.id, required this.name});

  final String id;
  final String name;
}

class AssetOcrAiFieldDraft {
  const AssetOcrAiFieldDraft({
    required this.accountName,
    required this.label,
    required this.amountText,
    this.approxRegion,
  });

  final String accountName;
  final String label;
  final String amountText;
  final AssetOcrRegion? approxRegion;
}

class AssetOcrAiDraft {
  const AssetOcrAiDraft({
    required this.name,
    required this.anchors,
    required this.fields,
  });

  final String name;
  final List<String> anchors;
  final List<AssetOcrAiFieldDraft> fields;
}

/// 从用户粘贴的文本里解析 AI 输出；不是合法 schema 返回 null。
AssetOcrAiDraft? parseAssetOcrAiDraft(String input) {
  var text = _stripFence(input);
  if (text.isEmpty) return null;
  Object? decoded;
  try {
    decoded = jsonDecode(text);
  } catch (_) {
    final start = text.indexOf('{');
    final end = text.lastIndexOf('}');
    if (start < 0 || end <= start) return null;
    try {
      decoded = jsonDecode(text.substring(start, end + 1));
    } catch (_) {
      return null;
    }
  }
  if (decoded is! Map) return null;

  final name = (decoded['name']?.toString() ?? '').trim();
  final anchors = <String>[];
  final rawAnchors = decoded['anchors'];
  if (rawAnchors is List) {
    for (final item in rawAnchors) {
      final s = item?.toString().trim() ?? '';
      if (s.isNotEmpty && !anchors.contains(s)) anchors.add(s);
    }
  }

  final fields = <AssetOcrAiFieldDraft>[];
  final rawFields = decoded['fields'];
  if (rawFields is List) {
    for (final item in rawFields) {
      if (item is! Map) continue;
      final accountName =
          (item['accountName'] ?? item['account'])?.toString().trim() ?? '';
      if (accountName.isEmpty) continue;
      final label = item['label']?.toString().trim() ?? '';
      final amountText =
          (item['amountText'] ?? item['amount'])?.toString().trim() ?? '';
      final approx = AssetOcrRegion.tryParse(
        item['approxRegion'] ?? item['region'],
      );
      fields.add(
        AssetOcrAiFieldDraft(
          accountName: accountName,
          label: label,
          amountText: amountText,
          approxRegion: approx,
        ),
      );
    }
  }
  if (fields.isEmpty) return null;
  return AssetOcrAiDraft(name: name, anchors: anchors, fields: fields);
}

class AssetOcrAiBuildResult {
  AssetOcrAiBuildResult({
    this.template,
    required this.errors,
    required this.preview,
  });

  final AssetOcrTemplate? template;
  final List<String> errors;
  final List<String> preview;

  bool get ok => template != null;
}

/// AI 草稿 + 当前本地 OCR 结果 → 可保存模板（或错误说明）。
AssetOcrAiBuildResult buildAiTemplate({
  required AssetOcrAiDraft draft,
  required List<AssetOcrAccountRef> accounts,
  required List<AssetAmountCandidate> candidates,
  required int imageWidth,
  required int imageHeight,
  required String id,
  required int nowMs,
}) {
  final errors = <String>[];
  final preview = <String>[];
  final accountByName = <String, AssetOcrAccountRef>{
    for (final account in accounts)
      AssetOcrParser.compact(account.name): account,
  };
  final usedAccounts = <String>{};
  final fields = <AssetOcrField>[];

  for (var i = 0; i < draft.fields.length; i++) {
    final field = draft.fields[i];
    final no = i + 1;
    final account = accountByName[AssetOcrParser.compact(field.accountName)];
    if (account == null) {
      errors.add('第 $no 项：账户不存在「${field.accountName}」');
      continue;
    }
    if (!usedAccounts.add(account.id)) {
      errors.add('第 $no 项：同一账户重复匹配「${account.name}」');
      continue;
    }

    final labels = <String>[];
    if (field.label.isNotEmpty) labels.add(field.label);

    final cents = AssetOcrParser.amountCents(field.amountText);
    AssetAmountCandidate? matched;
    if (cents != null) {
      for (final candidate in candidates) {
        if (candidate.cents == cents) {
          matched = candidate;
          break;
        }
      }
    }
    if (matched != null) {
      for (final label in matched.labels) {
        if (label.isNotEmpty && !labels.contains(label)) labels.add(label);
      }
    }

    final regions = <AssetOcrRegion>[];
    var regionSource = '';
    if (matched != null && imageWidth > 0 && imageHeight > 0) {
      for (final occurrence in matched.occurrences) {
        final region = AssetOcrRegion.fromPixels(
          left: occurrence.left,
          top: occurrence.top,
          right: occurrence.right,
          bottom: occurrence.bottom,
          imageWidth: imageWidth,
          imageHeight: imageHeight,
        );
        if (region.isValid) regions.add(region);
      }
      if (regions.isNotEmpty) regionSource = 'OCR 精确框';
    }
    if (regions.isEmpty && field.approxRegion != null) {
      regions.add(field.approxRegion!);
      regionSource = 'AI 近似框';
    }
    if (labels.isEmpty && regions.isEmpty) {
      errors.add('第 $no 项：没有可用的标签或区域');
      continue;
    }

    fields.add(
      AssetOcrField(
        accountId: account.id,
        accountName: account.name,
        labelAliases: List<String>.unmodifiable(labels),
        regions: List<AssetOcrRegion>.unmodifiable(regions),
      ),
    );
    final shown = labels.isEmpty ? '（无标签）' : labels.join(' / ');
    final source = regionSource.isEmpty ? '仅标签' : regionSource;
    final amount = field.amountText.isEmpty ? '' : ' · ${field.amountText}';
    preview.add('${account.name} ← $shown · $source$amount');
  }

  if (errors.isNotEmpty) {
    return AssetOcrAiBuildResult(errors: errors, preview: preview);
  }
  if (fields.isEmpty) {
    return AssetOcrAiBuildResult(errors: const ['没有可导入的字段'], preview: const []);
  }
  final name = draft.name.trim().isEmpty ? 'AI 模板' : _trim(draft.name.trim());
  return AssetOcrAiBuildResult(
    template: AssetOcrTemplate(
      id: id,
      name: name,
      anchors: List<String>.unmodifiable(draft.anchors),
      fields: List<AssetOcrField>.unmodifiable(fields),
      createdAt: nowMs,
    ),
    errors: const [],
    preview: List<String>.unmodifiable(preview),
  );
}

String _stripFence(String input) {
  var text = input.trim();
  if (text.startsWith('```')) {
    final firstLineEnd = text.indexOf('\n');
    text = firstLineEnd >= 0
        ? text.substring(firstLineEnd + 1)
        : text.substring(3);
    text = text.trim();
    if (text.endsWith('```')) {
      text = text.substring(0, text.length - 3).trim();
    }
  }
  return text;
}

String _trim(String value) {
  if (value.length <= 30) return value;
  return '${value.substring(0, 30)}…';
}
