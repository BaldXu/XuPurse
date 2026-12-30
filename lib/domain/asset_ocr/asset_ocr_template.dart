/// 识图调账：用户自己的识别方案（声明式 JSON，不是可执行脚本）。
///
/// 字段 = 账户引用 + 标签别名 + 金额的归一化区域。运行时本地 OCR 先按标签匹配，
/// 标签没识别出来时按区域兜底；两者都命中同一金额时置信度最高。
library;

import 'dart:math' as math;

class AssetOcrRegion {
  const AssetOcrRegion({
    required this.x,
    required this.y,
    required this.w,
    required this.h,
  });

  /// 归一化坐标（相对 OCR 解码后的整张位图，0~1）。
  final double x;
  final double y;
  final double w;
  final double h;

  bool get isValid => w > 0 && h > 0;

  /// 像素框 → 归一化区域（保存模板用）。
  factory AssetOcrRegion.fromPixels({
    required int left,
    required int top,
    required int right,
    required int bottom,
    required int imageWidth,
    required int imageHeight,
  }) {
    final nx = (left / imageWidth).clamp(0.0, 1.0).toDouble();
    final ny = (top / imageHeight).clamp(0.0, 1.0).toDouble();
    final nw = ((right - left) / imageWidth).clamp(0.0, 1.0 - nx).toDouble();
    final nh = ((bottom - top) / imageHeight).clamp(0.0, 1.0 - ny).toDouble();
    return AssetOcrRegion(x: nx, y: ny, w: nw, h: nh);
  }

  /// 点是否落在区域内（外扩容差）。用于运行时「金额在旧区域里」的兜底匹配。
  bool containsPoint(double nx, double ny, {double tolerance = 0.02}) {
    return nx >= x - tolerance &&
        nx <= x + w + tolerance &&
        ny >= y - tolerance &&
        ny <= y + h + tolerance;
  }

  Map<String, dynamic> toJson() => {'x': x, 'y': y, 'w': w, 'h': h};

  static AssetOcrRegion? tryParse(Object? raw) {
    if (raw is! Map) return null;
    double? read(String key) => (raw[key] as num?)?.toDouble();
    final x = read('x');
    final y = read('y');
    final w = read('w');
    final h = read('h');
    if (x == null || y == null || w == null || h == null) return null;
    if (x.isNaN || y.isNaN || w.isNaN || h.isNaN) return null;
    final nx = x.clamp(0.0, 1.0).toDouble();
    final ny = y.clamp(0.0, 1.0).toDouble();
    final nw = w.clamp(0.0, 1.0).toDouble();
    final nh = h.clamp(0.0, 1.0).toDouble();
    if (nw < 0.001 || nh < 0.001) return null;
    final cw = math.min(nw, 1.0 - nx);
    final ch = math.min(nh, 1.0 - ny);
    if (cw <= 0 || ch <= 0) return null;
    return AssetOcrRegion(x: nx, y: ny, w: cw, h: ch);
  }
}

class AssetOcrField {
  const AssetOcrField({
    required this.accountId,
    required this.accountName,
    this.labelAliases = const [],
    this.regions = const [],
  });

  /// 账户引用：id 稳定，name 是快照（账户改名/删除时兜底展示）。
  final String accountId;
  final String accountName;

  /// 金额上方/同行前缀文本的别名（OCR 标签读到了就按它匹配）。
  final List<String> labelAliases;

  /// 金额框的归一化区域（标签没读到时按位置兜底；同值多处可存多个）。
  final List<AssetOcrRegion> regions;

  Map<String, dynamic> toJson() => {
    'accountId': accountId,
    'accountName': accountName,
    'labels': labelAliases,
    'regions': [for (final r in regions) r.toJson()],
  };

  static AssetOcrField? tryParse(Object? raw) {
    if (raw is! Map) return null;
    final accountId = (raw['accountId']?.toString() ?? '').trim();
    if (accountId.isEmpty) return null;
    final accountName = (raw['accountName']?.toString() ?? '').trim();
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
    return AssetOcrField(
      accountId: accountId,
      accountName: accountName,
      labelAliases: List<String>.unmodifiable(labels),
      regions: List<AssetOcrRegion>.unmodifiable(regions),
    );
  }
}

class AssetOcrTemplate {
  const AssetOcrTemplate({
    required this.id,
    required this.name,
    required this.anchors,
    required this.fields,
    required this.createdAt,
  });

  static const int formatVersion = 1;

  final String id;
  final String name;

  /// 页面固定标题（指纹）：命中一半以上才考虑套用这个方案；空 = 不限制。
  final List<String> anchors;

  final List<AssetOcrField> fields;
  final int createdAt;

  Map<String, dynamic> toJson() => {
    'version': formatVersion,
    'id': id,
    'name': name,
    'anchors': anchors,
    'fields': [for (final f in fields) f.toJson()],
    'createdAt': createdAt,
  };

  static AssetOcrTemplate? tryParse(Object? raw) {
    if (raw is! Map) return null;
    final id = (raw['id']?.toString() ?? '').trim();
    final name = (raw['name']?.toString() ?? '').trim();
    if (id.isEmpty || name.isEmpty) return null;
    final anchors = <String>[];
    final rawAnchors = raw['anchors'];
    if (rawAnchors is List) {
      for (final item in rawAnchors) {
        final s = item?.toString().trim() ?? '';
        if (s.isNotEmpty && !anchors.contains(s)) anchors.add(s);
      }
    }
    final fields = <AssetOcrField>[];
    final rawFields = raw['fields'];
    if (rawFields is List) {
      for (final item in rawFields) {
        final f = AssetOcrField.tryParse(item);
        if (f != null) fields.add(f);
      }
    }
    if (fields.isEmpty) return null;
    return AssetOcrTemplate(
      id: id,
      name: name,
      anchors: List<String>.unmodifiable(anchors),
      fields: List<AssetOcrField>.unmodifiable(fields),
      createdAt: (raw['createdAt'] as num?)?.toInt() ?? 0,
    );
  }
}
