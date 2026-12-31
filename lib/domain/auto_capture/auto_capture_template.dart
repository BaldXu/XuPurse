/// 自动记账：用户教出来的页面模板（声明式 JSON，不是可执行脚本）。
///
/// 按「来源应用包名 + 页面锚点」隔离；每个字段只存文字标签别名与归一化
/// 区域，运行时既按标签找值、也按区域内文字找值。模板只决定候选字段，
/// 不自动入账。
library;

import '../asset_ocr/asset_ocr_template.dart';

class AutoCaptureRule {
  const AutoCaptureRule({this.labels = const [], this.regions = const []});

  /// 字段文字旁边的标签（如「实付款」「商家」）。
  final List<String> labels;

  /// 字段值文字的归一化区域（相对采集画面宽高，0~1）。
  final List<AssetOcrRegion> regions;

  bool get isEmpty => labels.isEmpty && regions.isEmpty;

  Map<String, dynamic> toJson() => {
    'labels': labels,
    'regions': [for (final r in regions) r.toJson()],
  };

  static AutoCaptureRule? tryParse(Object? raw) {
    if (raw is! Map) return null;
    final labels = <String>[];
    final rawLabels = raw['labels'];
    if (rawLabels is List) {
      for (final item in rawLabels) {
        final s = item?.toString().trim() ?? '';
        if (s.isNotEmpty && !labels.contains(s)) labels.add(s);
      }
    }
    final regions = <AssetOcrRegion>[];
    final rawRegions = raw['regions'];
    if (rawRegions is List) {
      for (final item in rawRegions) {
        final r = AssetOcrRegion.tryParse(item);
        if (r != null) regions.add(r);
      }
    }
    if (labels.isEmpty && regions.isEmpty) return null;
    return AutoCaptureRule(
      labels: List<String>.unmodifiable(labels),
      regions: List<AssetOcrRegion>.unmodifiable(regions),
    );
  }
}

class AutoCaptureTemplate {
  const AutoCaptureTemplate({
    required this.id,
    required this.name,
    required this.packageName,
    required this.anchors,
    required this.createdAt,
    this.amount,
    this.merchant,
    this.time,
    this.txId,
    this.defaultType,
    this.defaultCategoryName,
    this.defaultAccountName,
  });

  static const int formatVersion = 1;

  final String id;
  final String name;

  /// 模板只对来源应用生效。
  final String packageName;

  /// 页面固定出现的文字：命中一半以上才套用（也是原生放行门槛的锚点）。
  final List<String> anchors;

  final AutoCaptureRule? amount;
  final AutoCaptureRule? merchant;
  final AutoCaptureRule? time;
  final AutoCaptureRule? txId;

  /// 用户选的默认值：expense / income / refund。
  final String? defaultType;

  /// 默认分类名 / 账户名（账户名会作为 paymentHint 参与账户匹配）。
  final String? defaultCategoryName;
  final String? defaultAccountName;

  final int createdAt;

  Map<String, dynamic> toJson() => {
    'version': formatVersion,
    'id': id,
    'name': name,
    'packageName': packageName,
    'anchors': anchors,
    'amount': amount?.toJson(),
    'merchant': merchant?.toJson(),
    'time': time?.toJson(),
    'txId': txId?.toJson(),
    'defaultType': defaultType,
    'defaultCategoryName': defaultCategoryName,
    'defaultAccountName': defaultAccountName,
    'createdAt': createdAt,
  };

  static AutoCaptureTemplate? tryParse(Object? raw) {
    if (raw is! Map) return null;
    final id = (raw['id']?.toString() ?? '').trim();
    final name = (raw['name']?.toString() ?? '').trim();
    final packageName = (raw['packageName']?.toString() ?? '').trim();
    if (id.isEmpty || name.isEmpty || packageName.isEmpty) return null;
    final anchors = <String>[];
    final rawAnchors = raw['anchors'];
    if (rawAnchors is List) {
      for (final item in rawAnchors) {
        final s = item?.toString().trim() ?? '';
        if (s.isNotEmpty && !anchors.contains(s)) anchors.add(s);
      }
    }
    if (anchors.isEmpty) return null;
    final amount = AutoCaptureRule.tryParse(raw['amount']);
    final merchant = AutoCaptureRule.tryParse(raw['merchant']);
    final time = AutoCaptureRule.tryParse(raw['time']);
    final txId = AutoCaptureRule.tryParse(raw['txId']);
    if (amount == null && merchant == null && time == null && txId == null) {
      return null;
    }
    final defaultType = (raw['defaultType']?.toString() ?? '').trim();
    final category = (raw['defaultCategoryName']?.toString() ?? '').trim();
    final account = (raw['defaultAccountName']?.toString() ?? '').trim();
    return AutoCaptureTemplate(
      id: id,
      name: name,
      packageName: packageName,
      anchors: List<String>.unmodifiable(anchors),
      amount: amount,
      merchant: merchant,
      time: time,
      txId: txId,
      defaultType: defaultType.isEmpty ? null : defaultType,
      defaultCategoryName: category.isEmpty ? null : category,
      defaultAccountName: account.isEmpty ? null : account,
      createdAt: (raw['createdAt'] as num?)?.toInt() ?? 0,
    );
  }
}
