/// 识图调账：方案匹配引擎。
///
/// 每个字段两个独立证据：
/// - 标签别名命中（OCR 认出了金额上方的文字）；
/// - 金额框中心落在方案保存的归一化区域内（标签没认出来时兜底）。
///
/// 两条都指向同一金额 = 高置信；只有一条成立也建议；互相冲突/多候选 → 不建议，
/// 交回原本的手动选账户流程。这里只产出建议，不写账。
library;

import '../auto_capture/auto_capture_models.dart';
import 'asset_ocr_parser.dart';
import 'asset_ocr_template.dart';

class AssetOcrMatchResult {
  const AssetOcrMatchResult({
    required this.template,
    required this.suggestions,
    required this.anchorHits,
  });

  final AssetOcrTemplate template;

  /// 候选金额 → 建议字段（按候选对象 identity 关联）。
  final Map<AssetAmountCandidate, AssetOcrField> suggestions;

  final int anchorHits;
}

class AssetOcrMatcher {
  const AssetOcrMatcher._();

  /// 区域外扩容差（相对整图宽高）。同一页面布局下 OCR 框中心基本重合。
  static const double regionTolerance = 0.02;

  static AssetOcrMatchResult? match({
    required List<AssetOcrTemplate> templates,
    required List<AssetAmountCandidate> candidates,
    required List<CaptureNode> lines,
    required int imageWidth,
    required int imageHeight,
  }) {
    if (templates.isEmpty || imageWidth <= 0 || imageHeight <= 0) return null;
    final normalizedLines = [
      for (final line in lines) AssetOcrParser.normalize(line.text),
    ];

    AssetOcrMatchResult? best;
    var bestScore = 0;
    for (final template in templates) {
      final anchorHits = _anchorHits(template.anchors, normalizedLines);
      if (template.anchors.isNotEmpty) {
        final required = (template.anchors.length / 2).ceil();
        if (anchorHits < required) continue;
      }
      final suggestions = _matchFields(
        template,
        candidates,
        imageWidth,
        imageHeight,
      );
      final score = suggestions.length * 100 + anchorHits;
      if (score <= 0) continue;
      final newer =
          best != null && template.createdAt > best.template.createdAt;
      if (score > bestScore || (score == bestScore && newer)) {
        bestScore = score;
        best = AssetOcrMatchResult(
          template: template,
          suggestions: suggestions,
          anchorHits: anchorHits,
        );
      }
    }
    return best;
  }

  /// 直接用指定方案匹配（导入/保存后立即套用当前截图）。
  static AssetOcrMatchResult matchTemplate({
    required AssetOcrTemplate template,
    required List<AssetAmountCandidate> candidates,
    required List<CaptureNode> lines,
    required int imageWidth,
    required int imageHeight,
  }) {
    final normalizedLines = [
      for (final line in lines) AssetOcrParser.normalize(line.text),
    ];
    return AssetOcrMatchResult(
      template: template,
      suggestions: _matchFields(template, candidates, imageWidth, imageHeight),
      anchorHits: _anchorHits(template.anchors, normalizedLines),
    );
  }

  static int _anchorHits(List<String> anchors, List<String> normalizedLines) {
    if (anchors.isEmpty) return 0;
    var hits = 0;
    for (final anchor in anchors) {
      final needle = AssetOcrParser.compact(anchor);
      if (needle.isEmpty) continue;
      if (normalizedLines.any(
        (line) => AssetOcrParser.compact(line).contains(needle),
      )) {
        hits++;
      }
    }
    return hits;
  }

  static Map<AssetAmountCandidate, AssetOcrField> _matchFields(
    AssetOcrTemplate template,
    List<AssetAmountCandidate> candidates,
    int imageWidth,
    int imageHeight,
  ) {
    final out = <AssetAmountCandidate, AssetOcrField>{};
    for (final field in template.fields) {
      final labelHits = <AssetAmountCandidate>[];
      final regionHits = <AssetAmountCandidate>[];
      for (final candidate in candidates) {
        if (_labelHits(field.labelAliases, candidate.labels)) {
          labelHits.add(candidate);
        }
        if (_regionHits(
          field.regions,
          candidate.occurrences,
          imageWidth,
          imageHeight,
        )) {
          regionHits.add(candidate);
        }
      }

      AssetAmountCandidate? chosen;
      if (labelHits.length == 1) {
        // 标签唯一命中，但如果区域指向的是另一个金额，视为冲突不自动建议。
        if (regionHits.isEmpty || regionHits.contains(labelHits.single)) {
          chosen = labelHits.single;
        }
      } else if (labelHits.isEmpty) {
        if (regionHits.length == 1) chosen = regionHits.single;
      } else {
        final both = labelHits.where(regionHits.contains).toList();
        if (both.length == 1) chosen = both.single;
      }
      if (chosen == null) continue;
      if (out.containsKey(chosen)) continue;
      out[chosen] = field;
    }
    return out;
  }

  static bool _labelHits(List<String> aliases, List<String> labels) {
    if (aliases.isEmpty || labels.isEmpty) return false;
    for (final alias in aliases) {
      final a = AssetOcrParser.compact(alias);
      if (a.length < 2) continue;
      for (final label in labels) {
        final b = AssetOcrParser.compact(label);
        if (b.length < 2) continue;
        if (a == b || a.contains(b) || b.contains(a)) return true;
      }
    }
    return false;
  }

  static bool _regionHits(
    List<AssetOcrRegion> regions,
    List<AssetOcrRect> occurrences,
    int imageWidth,
    int imageHeight,
  ) {
    if (regions.isEmpty || occurrences.isEmpty) return false;
    if (imageWidth <= 0 || imageHeight <= 0) return false;
    for (final region in regions) {
      for (final occurrence in occurrences) {
        final nx = occurrence.centerX / imageWidth;
        final ny = occurrence.centerY / imageHeight;
        if (region.containsPoint(nx, ny, tolerance: regionTolerance)) {
          return true;
        }
      }
    }
    return false;
  }
}
