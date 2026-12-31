/// 自动记账：网页端 AI 输出的模板 JSON → 本地可保存的自动记账模板。
///
/// 复用识图调账的「复制提示词 → 网页端带图 AI → 粘贴 JSON」模式；解析只做
/// schema 校验，构建模板时用当前页面快照里的本地文字框校准 AI 给的近似区域。
library;

import 'dart:convert';

import '../asset_ocr/asset_ocr_parser.dart';
import '../asset_ocr/asset_ocr_template.dart';
import 'auto_capture_snapshot.dart';
import 'auto_capture_template.dart';
import 'auto_capture_template_matcher.dart';

class AutoCaptureAiField {
  const AutoCaptureAiField({
    required this.label,
    required this.text,
    this.approxRegion,
  });

  final String label;
  final String text;
  final AssetOcrRegion? approxRegion;
}

class AutoCaptureAiDraft {
  const AutoCaptureAiDraft({
    required this.name,
    required this.anchors,
    this.amount,
    this.merchant,
    this.time,
    this.txId,
    this.defaultType,
    this.categoryName,
    this.accountName,
  });

  final String name;
  final List<String> anchors;
  final AutoCaptureAiField? amount;
  final AutoCaptureAiField? merchant;
  final AutoCaptureAiField? time;
  final AutoCaptureAiField? txId;
  final String? defaultType;
  final String? categoryName;
  final String? accountName;
}

class AutoCaptureAiBuildResult {
  AutoCaptureAiBuildResult({
    this.template,
    required this.errors,
    required this.preview,
  });

  final AutoCaptureTemplate? template;
  final List<String> errors;
  final List<String> preview;

  bool get ok => template != null;
}

/// 提示词：让网页端 AI 返回自动记账模板 JSON。
String buildAutoCaptureAiPrompt({
  required String appLabel,
  required String packageName,
  required List<String> categories,
  required List<String> accounts,
}) {
  final categoryText = categories.isEmpty ? '（无）' : categories.join('、');
  final accountText = accounts.isEmpty ? '（无）' : accounts.join('、');
  return '''
你是账单截图结构化助手。请识别这张${appLabel.isEmpty ? '' : '「$appLabel」'}截图里的交易信息，只输出 JSON，不要输出解释、Markdown 代码块或任何多余文字。
JSON 结构：
{
  "name": "页面名称（如 美团订单详情）",
  "anchors": ["页面固定出现的标题1", "页面固定出现的标题2"],
  "amount": { "label": "金额旁边/上方的标签，如 实付款", "text": "金额原文，如 25.50", "approxRegion": { "x": 0, "y": 0, "w": 0, "h": 0 } },
  "merchant": { "label": "商家/店铺标签，如 商家", "text": "商家原文", "approxRegion": { "x": 0, "y": 0, "w": 0, "h": 0 } },
  "time": { "label": "时间标签，如 下单时间", "text": "时间原文", "approxRegion": { "x": 0, "y": 0, "w": 0, "h": 0 } },
  "txId": { "label": "单号标签，如 订单编号", "text": "单号原文", "approxRegion": { "x": 0, "y": 0, "w": 0, "h": 0 } },
  "defaultType": "expense",
  "categoryName": "分类名",
  "accountName": "账户名"
}
要求：
- 来源应用包名：$packageName。
- anchors 写页面上稳定出现的标题文字，至少 1 个。
- approxRegion 是字段所在位置的近似矩形，坐标用 0~1 的归一化值（x/y 左上角，w/h 宽高），没有把握就省略。
- amount 必填；merchant/time/txId 看不清就省略该字段。
- defaultType 只能是 expense / income / refund 之一。
- categoryName 只能从这些现有分类里选：$categoryText。
- accountName 只能从这些现有账户里选：$accountText。
- 只输出 JSON。
''';
}

/// 从用户粘贴的文本里解析 AI 输出；不是合法 schema 返回 null。
AutoCaptureAiDraft? parseAutoCaptureAiDraft(String input) {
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

  AutoCaptureAiField? field(Object? raw, {bool isAmount = false}) {
    if (raw is! Map) return null;
    final label = (raw['label']?.toString() ?? '').trim();
    final value =
        ((isAmount ? raw['amountText'] ?? raw['text'] : raw['text'])
                    ?.toString() ??
                '')
            .trim();
    final region = AssetOcrRegion.tryParse(
      raw['approxRegion'] ?? raw['region'],
    );
    if (label.isEmpty && value.isEmpty && region == null) return null;
    return AutoCaptureAiField(label: label, text: value, approxRegion: region);
  }

  final amount = field(decoded['amount'], isAmount: true);
  final merchant = field(decoded['merchant']);
  final time = field(decoded['time']);
  final txId = field(decoded['txId']);
  if (amount == null && merchant == null && time == null && txId == null) {
    return null;
  }
  String? str(Object? v) {
    final s = (v?.toString() ?? '').trim();
    return s.isEmpty ? null : s;
  }

  return AutoCaptureAiDraft(
    name: name,
    anchors: List<String>.unmodifiable(anchors),
    amount: amount,
    merchant: merchant,
    time: time,
    txId: txId,
    defaultType: str(decoded['defaultType']),
    categoryName: str(decoded['categoryName']),
    accountName: str(decoded['accountName']),
  );
}

/// AI 草稿 + 当前页面快照 → 可保存的自动记账模板（或错误说明）。
AutoCaptureAiBuildResult buildAutoCaptureAiTemplate({
  required AutoCaptureAiDraft draft,
  required String packageName,
  required AutoCaptureSnapshot snapshot,
  required List<String> categories,
  required List<String> accounts,
  required String id,
  required int nowMs,
}) {
  final errors = <String>[];
  final preview = <String>[];
  final anchors = draft.anchors.where((a) => a.trim().isNotEmpty).toList();
  if (anchors.isEmpty) {
    return AutoCaptureAiBuildResult(
      errors: const ['缺少 anchors：请让 AI 给出页面上稳定出现的标题文字'],
      preview: const [],
    );
  }

  AutoCaptureRule? buildRule(
    AutoCaptureAiField? field, {
    required String label,
    bool isAmount = false,
  }) {
    if (field == null) return null;
    final labels = <String>[];
    if (field.label.isNotEmpty) labels.add(field.label);

    final regions = <AssetOcrRegion>[];
    var regionSource = '';
    final needle = field.text;
    if (needle.isNotEmpty && snapshot.isUsable) {
      final wantAmount = isAmount
          ? AutoCaptureTemplateMatcher.amountOfText(needle)
          : null;
      for (final node in snapshot.nodes) {
        final matched = isAmount && wantAmount != null
            ? AutoCaptureTemplateMatcher.amountOfText(node.text) == wantAmount
            : AssetOcrParser.compact(
                node.text,
              ).contains(AssetOcrParser.compact(needle));
        if (!matched) continue;
        final region = AssetOcrRegion.fromPixels(
          left: node.left,
          top: node.top,
          right: node.right,
          bottom: node.bottom,
          imageWidth: snapshot.width,
          imageHeight: snapshot.height,
        );
        if (region.isValid && !regions.any((r) => _sameRegion(r, region))) {
          regions.add(region);
        }
      }
      if (regions.isNotEmpty) regionSource = '本地文字框';
    }
    if (regions.isEmpty && field.approxRegion != null) {
      regions.add(field.approxRegion!);
      regionSource = 'AI 近似框';
    }
    if (labels.isEmpty && regions.isEmpty) {
      errors.add('$label 字段没有可用的标签或区域');
      return null;
    }
    final text = needle.isEmpty ? '' : ' · $needle';
    preview.add(
      '$label ← ${labels.isEmpty ? '（无标签）' : labels.join(' / ')}'
      '${regionSource.isEmpty ? '' : ' · $regionSource'}$text',
    );
    return AutoCaptureRule(
      labels: List<String>.unmodifiable(labels),
      regions: List<AssetOcrRegion>.unmodifiable(regions),
    );
  }

  final amount = buildRule(draft.amount, label: '金额', isAmount: true);
  final merchant = buildRule(draft.merchant, label: '商户');
  final time = buildRule(draft.time, label: '时间');
  final txId = buildRule(draft.txId, label: '单号');
  if (amount == null) {
    errors.add('缺少金额字段（或金额没有可用的标签/区域）');
  }

  String? matchName(String? raw, List<String> valid) {
    final wanted = (raw ?? '').trim();
    if (wanted.isEmpty) return null;
    final key = AssetOcrParser.compact(wanted);
    for (final name in valid) {
      if (AssetOcrParser.compact(name) == key) return name;
    }
    for (final name in valid) {
      final n = AssetOcrParser.compact(name);
      if (n.isNotEmpty && (n.contains(key) || key.contains(n))) return name;
    }
    errors.add('「$wanted」不在现有列表里');
    return null;
  }

  final category = matchName(draft.categoryName, categories);
  final account = matchName(draft.accountName, accounts);
  var defaultType = draft.defaultType;
  if (defaultType != null &&
      !const {'expense', 'income', 'refund'}.contains(defaultType)) {
    errors.add('defaultType 只能是 expense / income / refund');
    defaultType = null;
  }

  if (errors.isNotEmpty) {
    return AutoCaptureAiBuildResult(errors: errors, preview: preview);
  }
  final name = draft.name.trim().isEmpty ? 'AI 模板' : _trim(draft.name.trim());
  return AutoCaptureAiBuildResult(
    template: AutoCaptureTemplate(
      id: id,
      name: name,
      packageName: packageName,
      anchors: List<String>.unmodifiable(anchors),
      amount: amount,
      merchant: merchant,
      time: time,
      txId: txId,
      defaultType: defaultType,
      defaultCategoryName: category,
      defaultAccountName: account,
      createdAt: nowMs,
    ),
    errors: const [],
    preview: List<String>.unmodifiable(preview),
  );
}

bool _sameRegion(AssetOcrRegion a, AssetOcrRegion b) =>
    (a.x - b.x).abs() < 0.002 &&
    (a.y - b.y).abs() < 0.002 &&
    (a.w - b.w).abs() < 0.002 &&
    (a.h - b.h).abs() < 0.002;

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
