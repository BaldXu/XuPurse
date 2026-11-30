/// 三级定位的统一结果模型。
///
/// 之所以不直接用 geolocator 的 `Position`：IP 城市级结果没有精度、没有
/// 真实坐标，两者必须放在同一个类型里比较质量、一起交给明细页。
///
/// 约定：
/// - IP 级结果 `accuracy` 恒为 null（城市级，绝不伪造精度）。
/// - [capturedAt] 是「这一次定位实际发生的时间」，不是写库时间，
///   位置有强时效性，过期缓存不能当当前位置用。
class GeoFix {
  const GeoFix({
    this.lat,
    this.lng,
    this.accuracy,
    required this.source,
    required this.capturedAt,
    this.name,
    this.city,
    this.province,
  });

  /// 纬度（WGS-84）。IP 级可能为 null。
  final double? lat;

  /// 经度（WGS-84）。IP 级可能为 null。
  final double? lng;

  /// 系统估算的水平误差（米）。IP 级为 null。
  final double? accuracy;

  /// 来源，取值见 [LocationSource]。
  final String source;

  /// 实际定位时间。
  final DateTime capturedAt;

  /// 地点名（IP 城市名 / 手动输入），可能为 null。
  final String? name;

  /// 城市（IP 级才有）。
  final String? city;

  /// 省份（IP 级才有）。
  final String? province;

  /// 坐标是否在合法范围内。
  bool get hasCoords {
    final la = lat;
    final ln = lng;
    if (la == null || ln == null) return false;
    if (!la.isFinite || !ln.isFinite) return false;
    return la >= -90 && la <= 90 && ln >= -180 && ln <= 180;
  }

  /// 系统定位（第二 / 第三级）。
  bool get isSystem =>
      source == LocationSource.systemFast ||
      source == LocationSource.systemHigh;

  /// 是否有可展示的地名。
  bool get hasLabel => (name ?? '').trim().isNotEmpty;

  /// 是否明显过期（默认 30 分钟：再久就不能当作「当前消费位置」）。
  bool isStale({DateTime? now, Duration maxAge = const Duration(minutes: 30)}) {
    final t = now ?? DateTime.now();
    return t.difference(capturedAt) > maxAge;
  }

  /// 可作为「精确位置」使用：坐标有效 + 系统来源 + 未过期。
  bool isPreciseAt({DateTime? now}) =>
      isSystem && hasCoords && !isStale(now: now);

  /// 可作为「城市级位置」使用：有点名或有坐标，且未过期。
  bool isCoarseAt({DateTime? now}) {
    if (isStale(now: now)) return false;
    return hasCoords || hasLabel;
  }

  /// 精度文案，如「±45 米」/「±1.2 公里」；IP 级返回 null。
  String? get accuracyLabel {
    final a = accuracy;
    if (a == null || !a.isFinite) return null;
    if (a < 1000) return '±${a.round()} 米';
    return '±${(a / 1000).toStringAsFixed(1)} 公里';
  }

  /// 展示用地点文案：地名优先，其次城市，再退化成「当前定位」。
  String get displayLabel {
    final n = (name ?? '').trim();
    if (n.isNotEmpty) return n;
    final c = (city ?? '').trim();
    if (c.isNotEmpty) return c;
    return hasCoords ? '当前定位' : '';
  }

  /// 带精度的展示文案：「中国-深圳 · ±45 米」。
  String get displayLabelWithAccuracy {
    final acc = accuracyLabel;
    final label = displayLabel;
    if (label.isEmpty) return acc ?? '';
    if (acc == null) return label;
    return '$label · $acc';
  }

  GeoFix copyWith({
    double? lat,
    double? lng,
    double? accuracy,
    String? source,
    DateTime? capturedAt,
    String? name,
    String? city,
    String? province,
  }) => GeoFix(
    lat: lat ?? this.lat,
    lng: lng ?? this.lng,
    accuracy: accuracy ?? this.accuracy,
    source: source ?? this.source,
    capturedAt: capturedAt ?? this.capturedAt,
    name: name ?? this.name,
    city: city ?? this.city,
    province: province ?? this.province,
  );

  /// 从 [other] 借地名（典型场景：系统定位拿到了精确坐标，但地名只有
  /// IP 城市级能给）。只补空缺，不覆盖已有的。
  GeoFix withLabelsFrom(GeoFix? other) {
    if (other == null) return this;
    if (hasLabel) return this;
    final city = this.city ?? other.city;
    final name = other.displayLabel;
    return copyWith(
      name: name.isEmpty ? null : name,
      city: city,
      province: province ?? other.province,
    );
  }

  @override
  String toString() =>
      'GeoFix($source, lat=$lat, lng=$lng, accuracy=$accuracy, '
      'name=$name, at=$capturedAt)';
}

/// 定位来源枚举（写库用字符串，与 `bill_locations.source` 一致）。
abstract final class LocationSource {
  /// 第一级：IP 城市级。
  static const ip = 'ip';

  /// 第二级：快速系统定位。
  static const systemFast = 'system_fast';

  /// 第三级：高精度系统定位。
  static const systemHigh = 'system_high';

  /// 用户手动输入地点。
  static const manual = 'manual';

  /// 历史导入数据带回的坐标。
  static const import = 'import';

  /// 展示文案。
  static String labelOf(String source) => switch (source) {
    ip => 'IP 城市级',
    systemFast => '系统定位（快速）',
    systemHigh => '系统定位（高精度）',
    manual => '手动输入',
    import => '导入',
    _ => '未知来源',
  };
}

/// 两档定位结果的质量比较：返回「更适合当作当前位置」的那个。
///
/// 规则（刻意不按「级别」排序，级别高不等于更准）：
/// 1. 坐标无效 / 明显过期的一律出局；
/// 2. 系统定位优先于 IP / 手动（IP 坐标只是城市中心点，不能顶替真坐标）；
/// 3. 同为系统定位时比精度：accuracy 差 20% 以上直接取更准的，
///    接近时取更新的——所以「第二级 50 米 vs 第三级 500 米」会选第二级；
/// 4. 都只是城市级时取更新的，其次有坐标的。
GeoFix? pickBetterFix(GeoFix? a, GeoFix? b, {DateTime? now}) {
  if (a == null) return b;
  if (b == null) return a;
  final t = now ?? DateTime.now();

  final aPrecise = a.isPreciseAt(now: t);
  final bPrecise = b.isPreciseAt(now: t);
  if (aPrecise != bPrecise) return aPrecise ? a : b;

  if (aPrecise && bPrecise) {
    final aa = a.accuracy ?? 1e9;
    final ba = b.accuracy ?? 1e9;
    final better = aa <= ba ? a : b;
    final worse = aa <= ba ? b : a;
    final betterAcc = better.accuracy ?? 1e9;
    final worseAcc = worse.accuracy ?? 1e9;
    if (worseAcc > 0 && (worseAcc - betterAcc) / worseAcc > 0.2) {
      return better;
    }
    // 精度接近：新的优先。
    return better.capturedAt.isAfter(worse.capturedAt) ? better : worse;
  }

  // 都只是城市级 / 或都不可用：新的优先，其次有坐标的。
  final aCoarse = a.isCoarseAt(now: t);
  final bCoarse = b.isCoarseAt(now: t);
  if (aCoarse != bCoarse) return aCoarse ? a : b;
  if (a.capturedAt != b.capturedAt) {
    return a.capturedAt.isAfter(b.capturedAt) ? a : b;
  }
  if (a.hasCoords != b.hasCoords) return a.hasCoords ? a : b;
  return a;
}
