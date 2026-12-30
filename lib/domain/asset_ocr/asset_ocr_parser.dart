/// 识图调账：从 OCR 行里挑出「让用户点选的金额」。
///
/// 这里不做字段 / 账户自动匹配——金额列表交给用户点选，所以规则优先保证召回：
/// 只排除明显不是余额的行（百分比、份数 / 只数、带正负号的收益等），其余留给
/// 用户判断。金额按「分」精确解析，再换算成 App 的万分之元。
library;

import 'dart:math' as math;

import '../auto_capture/auto_capture_models.dart';

/// 候选金额在 OCR 图上的像素矩形（供模板归一化 / 区域匹配）。
class AssetOcrRect {
  const AssetOcrRect({
    required this.left,
    required this.top,
    required this.right,
    required this.bottom,
  });

  final int left;
  final int top;
  final int right;
  final int bottom;

  int get width => right - left;
  int get height => bottom - top;
  double get centerX => (left + right) / 2;
  double get centerY => (top + bottom) / 2;
}

/// 一个可选余额候选（同值多次出现合并成一条）。
class AssetAmountCandidate {
  const AssetAmountCandidate({
    required this.cents,
    required this.raw,
    required this.label,
    required this.count,
    required this.top,
    required this.left,
    this.labels = const [],
    this.occurrences = const [],
  });

  /// 金额（分）：去重与精确计算都用它。
  final int cents;

  /// 首次出现位置的 OCR 原文（供核对）。
  final String raw;

  /// 数值上方（或同行前缀）最近的文本，多个来源用 " / " 连接。
  final String label;

  /// 每次出现对应的独立标签（模板匹配用；与 [label] 的 " / " 拼接不同）。
  final List<String> labels;

  /// 每次出现的像素矩形（模板区域匹配 / 保存模板用）。
  final List<AssetOcrRect> occurrences;

  /// 同一金额出现的次数。
  final int count;

  /// 首次出现位置：用于按截图从上到下排序。
  final int top;
  final int left;

  /// App 内部单位：万分之元（1 分 = 100 万分之元）。
  int get amount => cents * 100;
}

/// OCR 行 → 金额候选。
class AssetOcrParser {
  const AssetOcrParser._();

  /// 行尾金额：前缀 + 可选正负号 + 可选币符 + 数值 + 可选「元」。
  ///
  /// 数值允许「千分位用 . 或 ,」的 OCR 误读（`79.394.25`），由 [_toCents] 归一。
  static final RegExp _amountTail = RegExp(
    r'^(.*?)([+\-])?(?:[¥￥])?((?:\d{1,3}(?:[,.]\d{3})+|\d+)(?:[,.]\d{2})?)(?:元)?$',
  );

  /// 明确不是余额的行：百分比、份数 / 只数、年化、网速、理财分。
  static final RegExp _excluded = RegExp(r'[%％]|\d+份|\d+只|年化|KB/s|理财分');

  /// 宽松的「像钱/数字」判断，用于跳过符号后的数值与识别候选行。
  static final RegExp _looseMoney = RegExp(r'^[+\-]?[¥￥]?\d[\d,.]*[%％]?元?$');

  /// 日期样式的行（不是金额）。
  static final RegExp _dateLike = RegExp(
    r'^\d{2,4}[-/年]\d{1,2}([-/月]\d{1,2})?日?$',
  );

  /// 只有符号/标点的 token，不作为标签。
  static final RegExp _labelJunk = RegExp(r'^[¥￥+\-.,:：]+$');

  /// 这类文本作字段名太容易误导（收益、最高年化等），不拿来当标签。
  static final RegExp _ambiguousLabel = RegExp(r'年化|最高|理财分|家庭保障|昨日|收益|涨跌|盈亏');

  static final RegExp _numericish = RegExp(r'^[+\-]?[¥￥]?\d[\d,.]*[%％]?$');

  /// 解析 OCR 行，输出按截图从上到下排序的金额候选。
  static List<AssetAmountCandidate> parse(List<CaptureNode> nodes) {
    final lines = <_Line>[];
    for (var i = 0; i < nodes.length; i++) {
      final text = _normalize(nodes[i].text);
      if (text.isEmpty) continue;
      lines.add(_Line(i, nodes[i], text));
    }

    final found = <_Found>[];
    final moneyLines = <int>{};
    for (final line in lines) {
      final tokens = _splitTokens(line.norm);
      if (tokens.isEmpty) continue;
      final lineHasCurrency =
          line.norm.contains('¥') || line.norm.contains('￥');
      final labelParts = <String>[];
      for (var i = 0; i < tokens.length; i++) {
        final token = tokens[i];
        // 独立的符号 + 紧跟的数值：收益 / 变动值，跳过这个数值。
        if (token == '+' || token == '-') {
          if (i + 1 < tokens.length && _isLooseMoney(tokens[i + 1])) {
            moneyLines.add(line.index);
            i++;
          }
          continue;
        }
        // 带正负号的 token（如 +1.76 / -40.54）是变动值，不是余额。
        if (token.startsWith('+') || token.startsWith('-')) {
          moneyLines.add(line.index);
          continue;
        }
        final parsed = _parseToken(token, lineHasCurrency: lineHasCurrency);
        if (parsed != null) {
          moneyLines.add(line.index);
          final inline = _cleanLabel(
            [
              labelParts.join(' '),
              parsed.inlineLabel,
            ].where((s) => s.isNotEmpty).join(' '),
          );
          found.add(
            _Found(cents: parsed.cents, line: line, inlineLabel: inline),
          );
          continue;
        }
        if (_isLooseMoney(token) ||
            _dateLike.hasMatch(token) ||
            _labelJunk.hasMatch(token)) {
          continue;
        }
        final cleaned = _cleanLabel(token);
        if (cleaned.isNotEmpty) labelParts.add(cleaned);
      }
      if (_isMoneyOnly(line.norm)) moneyLines.add(line.index);
    }
    if (found.isEmpty) return const [];

    final byCents = <int, List<_Found>>{};
    for (final f in found) {
      byCents.putIfAbsent(f.cents, () => []).add(f);
    }

    final out = <AssetAmountCandidate>[];
    for (final entry in byCents.entries) {
      final group = entry.value;
      final labels = <String>[];
      for (final f in group) {
        final label = f.inlineLabel.isNotEmpty
            ? f.inlineLabel
            : _labelAbove(f.line, lines, moneyLines);
        if (label.isNotEmpty && !labels.contains(label)) labels.add(label);
      }
      final first = group.first;
      out.add(
        AssetAmountCandidate(
          cents: entry.key,
          raw: first.line.node.text.trim(),
          label: _shorten(labels.join(' / ')),
          labels: List<String>.unmodifiable(labels),
          occurrences: List<AssetOcrRect>.unmodifiable([
            for (final f in group)
              AssetOcrRect(
                left: f.line.node.left,
                top: f.line.node.top,
                right: f.line.node.right,
                bottom: f.line.node.bottom,
              ),
          ]),
          count: group.length,
          top: first.line.node.top,
          left: first.line.node.left,
        ),
      );
    }
    out.sort((a, b) {
      final byTop = a.top.compareTo(b.top);
      return byTop != 0 ? byTop : a.left.compareTo(b.left);
    });
    return out;
  }

  /// OCR 文本规范化（全角数字/标点归一、折叠空白）；模板匹配复用同一口径。
  static String normalize(String input) => _normalize(input);

  /// 标签 / 锚点匹配用的紧凑文本：去空白、常见标点、大小写。
  static String compact(String text) => _normalize(
    text,
  ).replaceAll(RegExp(r'[\s\-_/·:：()（）\[\]【】]'), '').toLowerCase();

  /// 把一段金额文本解析成「分」；模板导入 / AI 输出校准用。
  ///
  /// 只接受纯金额（允许币符 / 千分位 / 两位小数），带正负号返回 null。
  static int? amountCents(String text) {
    final norm = _normalize(text).replaceAll(' ', '');
    if (norm.isEmpty) return null;
    final m = _amountTail.firstMatch(norm);
    if (m == null || m.group(2) != null) return null;
    final hasCurrency = norm.contains('¥') || norm.contains('￥');
    return _toCents(m.group(3)!, hasCurrency: hasCurrency);
  }

  static _ParsedToken? _parseToken(
    String token, {
    required bool lineHasCurrency,
  }) {
    if (token.isEmpty) return null;
    if (token.startsWith('+') || token.startsWith('-')) return null;
    if (_excluded.hasMatch(token)) return null;
    final m = _amountTail.firstMatch(token);
    if (m == null) return null;
    // 行尾金额前面（也就是行中间）带了正负号的，是收益 / 变动值。
    if (m.group(2) != null) return null;
    final number = m.group(3)!;
    final hasCurrency =
        lineHasCurrency || token.contains('¥') || token.contains('￥');
    final cents = _toCents(number, hasCurrency: hasCurrency);
    if (cents == null) return null;
    return _ParsedToken(cents, _cleanLabel(m.group(1) ?? ''));
  }

  /// `number` → 分。纯整数且无币符 / 无千分位 → 视为噪声（电量、次数等）。
  static int? _toCents(String number, {required bool hasCurrency}) {
    var intPart = number;
    var frac = '';
    final decimal = RegExp(r'^(.*?)[.,](\d{2})$').firstMatch(number);
    if (decimal != null) {
      intPart = decimal.group(1)!;
      frac = decimal.group(2)!;
    }
    final grouped = intPart.contains(',') || intPart.contains('.');
    if (frac.isEmpty && !grouped && !hasCurrency) return null;
    if (grouped) {
      final groups = intPart.split(RegExp(r'[,.]'));
      if (groups.first.isEmpty || groups.first.length > 3) return null;
      for (var i = 1; i < groups.length; i++) {
        if (groups[i].length != 3) return null;
      }
    }
    final digits = intPart.replaceAll(RegExp(r'[,.]'), '');
    if (!RegExp(r'^\d+$').hasMatch(digits)) return null;
    if (digits.length > 12) return null;
    final whole = int.tryParse(digits);
    if (whole == null) return null;
    final f = frac.isEmpty ? 0 : int.parse(frac);
    return whole * 100 + f;
  }

  /// 候选行上方、水平重叠、纵向最近的文本行。
  static String _labelAbove(
    _Line line,
    List<_Line> lines,
    Set<int> moneyLines,
  ) {
    final node = line.node;
    final h = math.max(1, node.bottom - node.top);
    _Line? best;
    var bestGap = 1 << 30;
    var bestOverlap = -1;
    for (final other in lines) {
      if (other.index == line.index) continue;
      if (moneyLines.contains(other.index)) continue;
      if (_ambiguousLabel.hasMatch(other.norm)) continue;
      final o = other.node;
      if (o.bottom > node.top + h * 0.3) continue;
      final gap = node.top - o.bottom;
      if (gap < 0 || gap > h * 1.8) continue;
      final int overlap =
          math.min<int>(node.right, o.right) - math.max<int>(node.left, o.left);
      if (overlap <= 0) continue;
      final minWidth = math.min(node.right - node.left, o.right - o.left);
      if (overlap < minWidth * 0.25) continue;
      if (gap < bestGap || (gap == bestGap && overlap > bestOverlap)) {
        best = other;
        bestGap = gap;
        bestOverlap = overlap;
      }
    }
    return best == null ? '' : _cleanLabel(best.norm);
  }

  static bool _isLooseMoney(String token) =>
      token.isNotEmpty && _looseMoney.hasMatch(token);

  /// 整行只有数字 / 符号（金额行、收益行等），不能拿来做字段名。
  static bool _isMoneyOnly(String norm) {
    final tokens = _splitTokens(norm);
    if (tokens.isEmpty) return false;
    var hasMoney = false;
    for (final token in tokens) {
      if (token == '+' || token == '-') continue;
      if (_isLooseMoney(token)) {
        hasMoney = true;
        continue;
      }
      return false;
    }
    return hasMoney;
  }

  /// 拆 token；OCR 可能把金额与收益粘成 `19,645.35-40.54`，在数字后的正负号处断开。
  static List<String> _splitTokens(String text) {
    final spaced = text.replaceAllMapped(
      RegExp(r'(\d)([+\-])'),
      (m) => '${m[1]} ${m[2]}',
    );
    return spaced
        .split(RegExp(r'\s+'))
        .where((t) => t.isNotEmpty)
        .toList(growable: false);
  }

  static String _cleanLabel(String text) {
    final cleaned = text
        .trim()
        .replaceAll(RegExp(r'^[\s:：]+|[\s:：]+$'), '')
        .trim();
    if (cleaned.isEmpty) return '';
    if (_numericish.hasMatch(cleaned)) return '';
    if (cleaned.length <= 24) return cleaned;
    return '${cleaned.substring(0, 24)}…';
  }

  static String _shorten(String text) {
    if (text.length <= 48) return text;
    return '${text.substring(0, 48)}…';
  }

  /// 全角数字 / 标点归一 + 折叠空白。
  static String _normalize(String input) {
    final buf = StringBuffer();
    for (final rune in input.runes) {
      if (rune >= 0xFF10 && rune <= 0xFF19) {
        buf.writeCharCode(0x30 + rune - 0xFF10);
      } else if (rune == 0xFF0C) {
        buf.write(',');
      } else if (rune == 0xFF0E) {
        buf.write('.');
      } else if (rune == 0xFF0B) {
        buf.write('+');
      } else if (rune == 0xFF0D) {
        buf.write('-');
      } else if (rune == 0xFF05) {
        buf.write('%');
      } else if (rune == 0x20 ||
          rune == 0xA0 ||
          rune == 0x3000 ||
          rune == 0x09 ||
          rune == 0x0A ||
          rune == 0x0D) {
        buf.write(' ');
      } else {
        buf.writeCharCode(rune);
      }
    }
    return buf.toString().trim().replaceAll(RegExp(r'\s+'), ' ');
  }
}

class _Line {
  const _Line(this.index, this.node, this.norm);

  final int index;
  final CaptureNode node;
  final String norm;
}

class _Found {
  const _Found({
    required this.cents,
    required this.line,
    required this.inlineLabel,
  });

  final int cents;
  final _Line line;
  final String inlineLabel;
}

class _ParsedToken {
  const _ParsedToken(this.cents, this.inlineLabel);

  final int cents;
  final String inlineLabel;
}
