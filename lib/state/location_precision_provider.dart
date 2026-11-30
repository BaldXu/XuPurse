import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 记账时记录位置的精度档位（我的 → 设置 → 记录位置）。
///
/// 一档一级往上叠加，不是互斥的四选一：
/// - [off]：完全不定位（默认，与传统版本行为一致）；
/// - [city]：只做 IP 城市级；
/// - [fast]：城市级 + 进明细页后台快速系统定位；
/// - [high]：再叠加保存时的高精度定位（会弹等待框）。
enum LocationPrecision {
  off,
  city,
  fast,
  high;

  /// 档位名（设置页右侧值 / 单选标题）。
  String get label => switch (this) {
    LocationPrecision.off => '关闭',
    LocationPrecision.city => '仅城市级（IP）',
    LocationPrecision.fast => '快速定位',
    LocationPrecision.high => '高精度',
  };

  /// 一句话说明（单选副标题 / 设置页 subtitle）。
  String get hint => switch (this) {
    LocationPrecision.off => '不记录位置',
    LocationPrecision.city => '用 IP 估算城市，不申请系统定位权限',
    LocationPrecision.fast => '进明细页后台定位，最多等约 3 秒',
    LocationPrecision.high => '保存时再等最多约 18 秒，尽量拿更准的位置',
  };

  /// 是否开启（非 off）。
  bool get isOn => this != LocationPrecision.off;

  /// 是否使用系统定位（需要权限）。
  bool get usesSystem =>
      this == LocationPrecision.fast || this == LocationPrecision.high;

  /// 保存时是否需要弹出高精度等待框。
  bool get waitsOnSave => this == LocationPrecision.high;
}

/// 位置精度档位（持久化）。
final locationPrecisionProvider =
    NotifierProvider<LocationPrecisionNotifier, LocationPrecision>(
      LocationPrecisionNotifier.new,
    );

class LocationPrecisionNotifier extends Notifier<LocationPrecision> {
  static const _key = 'ui_location_precision';

  /// 旧版「记账自动识别位置」布尔开关（true 等价于「仅城市级」）。
  static const _legacyKey = 'ui_location_auto';

  static SharedPreferences? _prefs;

  /// main 启动时调用（与其它轻量偏好同模式）。
  static Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  @override
  LocationPrecision build() {
    final prefs = _prefs;
    if (prefs == null) return LocationPrecision.off;
    final raw = prefs.getString(_key);
    if (raw != null) {
      for (final v in LocationPrecision.values) {
        if (v.name == raw) return v;
      }
    }
    // 旧数据兼容：老开关为开时按旧行为落到「仅城市级」。
    return (prefs.getBool(_legacyKey) ?? false)
        ? LocationPrecision.city
        : LocationPrecision.off;
  }

  Future<void> set(LocationPrecision value) async {
    state = value;
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    _prefs = prefs;
    await prefs.setString(_key, value.name);
  }
}
