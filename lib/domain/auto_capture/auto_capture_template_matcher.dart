/// 自动记账：模板匹配与应用。
///
/// 1. 先按「来源包名 + 页面锚点」找到最合适的模板（锚点命中一半以上）；
/// 2. 再用每个字段的标签别名 / 归一化区域从节点快照里找值；
/// 3. 只覆盖能确定的字段，其余保留通用解析器结果。
library;

import 'dart:math' as math;

import '../../core/utils/amount.dart';
import '../asset_ocr/asset_ocr_parser.dart';
import '../asset_ocr/asset_ocr_template.dart';
import 'auto_capture_models.dart';
import 'auto_capture_snapshot.dart';
import 'auto_capture_template.dart';

class AutoCaptureTemplateMatch {
  const AutoCaptureTemplateMatch({
    required this.template,
    required this.anchorHits,
  });

  final AutoCaptureTemplate template;
  final int anchorHits;
}

class AutoCaptureTemplateMatcher {
  const AutoCaptureTemplateMatcher._();

  /// 区域外扩容差（与识图调账模板同口径）。
  static const double regionTolerance = 0.02;

  /// 把一段金额文本解析成 App 单位（万分之元）；解析不到返回 null。
  static int? amountOfText(String text) => _parseAmountStrict(text)?.amount;

  static AutoCaptureTemplateMatch? find({
    required List<AutoCaptureTemplate> templates,
    required String packageName,
    required List<String> texts,
  }) {
    final lines = [for (final t in texts) AssetOcrParser.compact(t)];
    AutoCaptureTemplateMatch? best;
    var bestScore = -1;
    for (final template in templates) {
      if (template.packageName != packageName) continue;
      if (template.anchors.isEmpty) continue;
      final hits = _anchorHits(template.anchors, lines);
      final need = math.max(1, (template.anchors.length / 2).ceil());
      if (hits < need) continue;
      final newer =
          best != null && template.createdAt > best.template.createdAt;
      if (hits > bestScore || (hits == bestScore && newer)) {
        bestScore = hits;
        best = AutoCaptureTemplateMatch(template: template, anchorHits: hits);
      }
    }
    return best;
  }

  static int _anchorHits(List<String> anchors, List<String> lines) {
    var hits = 0;
    for (final anchor in anchors) {
      final needle = AssetOcrParser.compact(anchor);
      if (needle.isEmpty) continue;
      if (lines.any((line) => line.contains(needle))) hits++;
    }
    return hits;
  }

  static TransactionCandidate apply({
    required AutoCaptureTemplate template,
    required TransactionCandidate base,
    required AutoCaptureSnapshot snapshot,
  }) {
    final nodes =
        [
          for (final n in snapshot.nodes)
            if (n.text.trim().isNotEmpty) n,
        ]..sort((a, b) {
          final dy = a.top.compareTo(b.top);
          return dy != 0 ? dy : a.left.compareTo(b.left);
        });

    var amount = base.amount;
    var amountSign = base.amountSign;
    var merchant = base.merchant;
    var time = base.time;
    var txId = base.txId;
    var type = base.type;
    var categoryName = base.categoryName;
    var categoryScore = base.categoryMatchScore;
    var paymentHint = base.paymentHint;

    final missing = <String>{...base.missingFields};
    var bonus = 0;

    final amountRule = template.amount;
    if (amountRule != null) {
      final parsed = _pickAmount(nodes, amountRule, snapshot);
      if (parsed != null) {
        amount = parsed.amount;
        amountSign = parsed.sign;
        if (missing.remove('amount')) bonus += 8;
      }
    }
    final merchantRule = template.merchant;
    if (merchantRule != null) {
      final picked = _pickMerchant(nodes, merchantRule, snapshot);
      if (picked != null && picked.isNotEmpty) {
        merchant = picked;
        if (missing.remove('merchant')) bonus += 5;
      }
    }
    final timeRule = template.time;
    if (timeRule != null) {
      final picked = _pickTime(nodes, timeRule, snapshot);
      if (picked != null) {
        time = picked;
        if (missing.remove('time')) bonus += 4;
      }
    }
    final txIdRule = template.txId;
    if (txIdRule != null) {
      final picked = _pickTxId(nodes, txIdRule, snapshot);
      if (picked != null && picked.isNotEmpty) {
        txId = picked;
        if (missing.remove('txId')) bonus += 4;
      }
    }

    final defaultType = template.defaultType;
    if (defaultType != null && defaultType.isNotEmpty) {
      type = defaultType;
    }
    final defaultCategory = template.defaultCategoryName;
    if (defaultCategory != null && defaultCategory.isNotEmpty) {
      categoryName = defaultCategory;
      categoryScore = math.max(categoryScore, 80);
    }
    final defaultAccount = template.defaultAccountName;
    if (defaultAccount != null && defaultAccount.isNotEmpty) {
      paymentHint = defaultAccount;
    }

    final confidence = (base.confidence + bonus).clamp(0, 99);
    return base.copyWith(
      amount: amount,
      amountSign: amountSign,
      merchant: merchant,
      time: time,
      txId: txId,
      type: type,
      categoryName: categoryName,
      categoryMatchScore: categoryScore,
      paymentHint: paymentHint,
      confidence: confidence,
      missingFields: missing.toList(growable: false),
    );
  }

  // ---------- 字段提取 ----------

  static _ParsedAmount? _pickAmount(
    List<CaptureNode> nodes,
    AutoCaptureRule rule,
    AutoCaptureSnapshot snapshot,
  ) {
    for (final node in _regionHits(nodes, rule.regions, snapshot)) {
      final parsed =
          _parseLabelAmount(node.text, rule.labels) ??
          _parseAmountStrict(node.text);
      if (parsed != null) return parsed;
    }
    for (final node in _labelHits(nodes, rule.labels)) {
      final inline = _parseLabelAmount(node.text, rule.labels);
      if (inline != null) return inline;
      for (final next in _following(nodes, node)) {
        final parsed = _parseAmountStrict(next.text);
        if (parsed != null) return parsed;
      }
    }
    return null;
  }

  static String? _pickMerchant(
    List<CaptureNode> nodes,
    AutoCaptureRule rule,
    AutoCaptureSnapshot snapshot,
  ) {
    for (final node in _regionHits(nodes, rule.regions, snapshot)) {
      final text = _cleanFieldText(node.text, rule.labels);
      if (text != null && !_isNoiseValue(text)) return text;
    }
    for (final node in _labelHits(nodes, rule.labels)) {
      final inline = _cleanFieldText(
        node.text,
        rule.labels,
        allowSameLabel: false,
      );
      if (inline != null && !_isNoiseValue(inline)) return inline;
      for (final next in _following(nodes, node)) {
        final text = _cleanFieldText(next.text, rule.labels);
        if (text != null && !_isNoiseValue(text)) return text;
      }
    }
    return null;
  }

  static int? _pickTime(
    List<CaptureNode> nodes,
    AutoCaptureRule rule,
    AutoCaptureSnapshot snapshot,
  ) {
    for (final node in _regionHits(nodes, rule.regions, snapshot)) {
      final t = _parseTimeText(node.text);
      if (t != null) return t;
    }
    for (final node in _labelHits(nodes, rule.labels)) {
      final inline = _textAfterLabel(node.text, rule.labels);
      final t = _parseTimeText(inline ?? node.text);
      if (t != null) return t;
      for (final next in _following(nodes, node)) {
        final parsed = _parseTimeText(next.text);
        if (parsed != null) return parsed;
      }
    }
    return null;
  }

  static String? _pickTxId(
    List<CaptureNode> nodes,
    AutoCaptureRule rule,
    AutoCaptureSnapshot snapshot,
  ) {
    for (final node in _regionHits(nodes, rule.regions, snapshot)) {
      final v = _extractToken(
        _textAfterLabel(node.text, rule.labels) ?? node.text,
      );
      if (v != null) return v;
    }
    for (final node in _labelHits(nodes, rule.labels)) {
      final v = _extractToken(
        _textAfterLabel(node.text, rule.labels) ?? node.text,
      );
      if (v != null) return v;
      for (final next in _following(nodes, node)) {
        final token = _extractToken(next.text);
        if (token != null) return token;
      }
    }
    return null;
  }

  // ---------- 节点定位 ----------

  static List<CaptureNode> _regionHits(
    List<CaptureNode> nodes,
    List<AssetOcrRegion> regions,
    AutoCaptureSnapshot snapshot,
  ) {
    if (regions.isEmpty || !snapshot.isUsable) return const [];
    final out = <CaptureNode>[];
    for (final node in nodes) {
      final nx = (node.left + node.right) / 2 / snapshot.width;
      final ny = (node.top + node.bottom) / 2 / snapshot.height;
      if (regions.any(
        (r) => r.containsPoint(nx, ny, tolerance: regionTolerance),
      )) {
        out.add(node);
      }
    }
    return out;
  }

  static List<CaptureNode> _labelHits(
    List<CaptureNode> nodes,
    List<String> labels,
  ) {
    if (labels.isEmpty) return const [];
    final aliases = [
      for (final l in labels)
        if (AssetOcrParser.compact(l).isNotEmpty) AssetOcrParser.compact(l),
    ];
    if (aliases.isEmpty) return const [];
    final out = <CaptureNode>[];
    for (final node in nodes) {
      final text = AssetOcrParser.compact(node.text);
      if (text.isEmpty) continue;
      if (aliases.any((a) => text.contains(a))) out.add(node);
    }
    return out;
  }

  static Iterable<CaptureNode> _following(
    List<CaptureNode> nodes,
    CaptureNode node,
  ) sync* {
    final index = nodes.indexOf(node);
    if (index < 0) return;
    final end = math.min(nodes.length, index + 4);
    for (var i = index + 1; i < end; i++) {
      if (nodes[i].text.trim().isEmpty) continue;
      yield nodes[i];
    }
  }

  // ---------- 文本解析 ----------

  static String? _textAfterLabel(String text, List<String> labels) {
    for (final label in labels) {
      if (label.isEmpty) continue;
      final idx = text.indexOf(label);
      if (idx < 0) continue;
      final rest = text
          .substring(idx + label.length)
          .replaceFirst(RegExp(r'^[\s:：]+'), '')
          .trim();
      if (rest.isNotEmpty) return rest;
    }
    return null;
  }

  static String? _cleanFieldText(
    String raw,
    List<String> labels, {
    bool allowSameLabel = true,
  }) {
    var text = raw.trim();
    final after = _textAfterLabel(text, labels);
    if (after != null && after != text) {
      text = after;
    } else if (!allowSameLabel && labels.any((l) => text.contains(l))) {
      return null;
    }
    text = text.replaceAll(RegExp(r'^[\s:：\-—]+|[\s:：\-—]+$'), '').trim();
    if (text.isEmpty || text.length > 40) return null;
    return text;
  }

  static bool _isNoiseValue(String text) {
    if (_parseAmountStrict(text) != null) return true;
    const noise = [
      '支付成功',
      '付款成功',
      '交易成功',
      '订单详情',
      '交易详情',
      '账单详情',
      '查看',
      '复制',
      '已完成',
      '待收货',
      '已发货',
      '退款',
      '申请售后',
      '发票',
      '物流',
      '全部',
      '评价',
    ];
    return noise.any(text.contains);
  }

  static _ParsedAmount? _parseLabelAmount(String text, List<String> labels) {
    if (labels.isEmpty) return null;
    final rest = _textAfterLabel(text, labels);
    if (rest != null) {
      final parsed = _parseAmountStrict(rest);
      if (parsed != null) return parsed;
    }
    return _parseAmountStrict(text);
  }

  static final RegExp _currencyAmount = RegExp(
    r'([+\-])?\s*[¥￥]\s*([0-9][0-9,]*(?:\.[0-9]{1,2})?)',
  );
  static final RegExp _yuanAmount = RegExp(
    r'([+\-])?\s*([0-9][0-9,]*(?:\.[0-9]{1,2})?)\s*元',
  );
  static final RegExp _pureAmount = RegExp(
    r'^([+\-])?([0-9][0-9,]*(?:\.[0-9]{1,2})?)$',
  );
  static final RegExp _labelAmountInText = RegExp(
    r'([+\-])?\s*([0-9][0-9,]*(?:\.[0-9]{1,2})?)\s*(?:元)?$',
  );

  static _ParsedAmount? _parseAmountStrict(String raw) {
    var text = raw.trim();
    if (text.isEmpty) return null;
    text = text
        .replaceAll('−', '-')
        .replaceAll('＋', '+')
        .replaceAll('－', '-')
        .replaceAll('　', ' ');
    for (final pattern in [_currencyAmount, _yuanAmount]) {
      final m = pattern.firstMatch(text);
      if (m == null) continue;
      final value = _toAmount(m.group(2)!);
      if (value == null) continue;
      return _ParsedAmount(value, _signOf(m.group(1)));
    }
    final pure = _pureAmount.firstMatch(text.replaceAll(RegExp(r'\s+'), ''));
    if (pure != null) {
      final numText = pure.group(2)!;
      // 纯整数（无小数、无币符、无「元」）不猜，避免把件数/时间当金额。
      if (!numText.contains('.') && !numText.contains(',')) return null;
      final value = _toAmount(numText);
      if (value == null) return null;
      return _ParsedAmount(value, _signOf(pure.group(1)));
    }
    // 标签和金额挤在同一节点、金额在末尾（如「实付款 ¥25.00」已由上面覆盖，
    // 这里兜底「实付款 25.00」这种无币符写法）。
    final tail = _labelAmountInText.firstMatch(text);
    if (tail != null && tail.group(2)!.contains('.')) {
      final value = _toAmount(tail.group(2)!);
      if (value != null) return _ParsedAmount(value, _signOf(tail.group(1)));
    }
    return null;
  }

  static int? _toAmount(String numText) {
    final clean = numText.replaceAll(',', '');
    final v = double.tryParse(clean);
    if (v == null || v.isNaN || v.isInfinite || v <= 0) return null;
    return yuanToAmount(v);
  }

  static int _signOf(String? raw) {
    if (raw == null) return 0;
    if (raw == '-') return -1;
    if (raw == '+') return 1;
    return 0;
  }

  static final RegExp _fullDateTime = RegExp(
    r'(20\d{2})[-/.年](\d{1,2})[-/.月](\d{1,2})日?\s*(\d{1,2}):(\d{2})(?::(\d{2}))?',
  );
  static final RegExp _monthDayTime = RegExp(
    r'(\d{1,2})月(\d{1,2})日\s*(\d{1,2}):(\d{2})',
  );

  static int? _parseTimeText(String raw) {
    final full = _fullDateTime.firstMatch(raw);
    if (full != null) {
      final y = int.parse(full.group(1)!);
      final mo = int.parse(full.group(2)!);
      final d = int.parse(full.group(3)!);
      final h = int.parse(full.group(4)!);
      final mi = int.parse(full.group(5)!);
      final s = int.tryParse(full.group(6) ?? '') ?? 0;
      if (mo < 1 || mo > 12 || d < 1 || d > 31 || h > 23 || mi > 59) {
        return null;
      }
      return DateTime(y, mo, d, h, mi, s).millisecondsSinceEpoch;
    }
    final md = _monthDayTime.firstMatch(raw);
    if (md != null) {
      final mo = int.parse(md.group(1)!);
      final d = int.parse(md.group(2)!);
      final h = int.parse(md.group(3)!);
      final mi = int.parse(md.group(4)!);
      if (mo < 1 || mo > 12 || d < 1 || d > 31 || h > 23 || mi > 59) {
        return null;
      }
      return DateTime(DateTime.now().year, mo, d, h, mi).millisecondsSinceEpoch;
    }
    return null;
  }

  static final RegExp _txToken = RegExp(r'[0-9A-Za-z]{8,40}');

  static String? _extractToken(String raw) {
    final text = raw.trim();
    if (text.isEmpty) return null;
    if (_parseTimeText(text) != null) return null;
    final m = _txToken.firstMatch(text.replaceAll(RegExp(r'[\s:：-]+'), ' '));
    if (m == null) return null;
    final token = m.group(0)!;
    if (!RegExp(r'[0-9]').hasMatch(token)) return null;
    return token;
  }
}

class _ParsedAmount {
  const _ParsedAmount(this.amount, this.sign);

  final int amount;
  final int sign;
}
