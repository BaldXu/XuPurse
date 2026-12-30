import 'dart:async';

import 'package:geolocator/geolocator.dart';

import '../location/geo_fix.dart';

/// 系统定位权限/服务状态（把 geolocator 的多态收敛成 5 个值）。
enum GeoAccess {
  /// 已授权（精确或粗略，both 视为可用）。
  granted,

  /// 本次未授权，可以再申请一次。
  denied,

  /// 永久拒绝 / 被系统策略限制：不要再弹权限框。
  deniedForever,

  /// 用户关掉了系统定位服务。
  serviceDisabled,

  /// 平台不支持或插件不可用（如某些桌面环境）。
  unsupported,
}

/// 系统原生定位（第二 / 第三级）的薄封装。
///
/// 设计约束：
/// - 只用前台定位，不申请后台权限、不监听位置流；
/// - 任何异常都吞掉并返回 null，定位失败不是程序异常；
/// - 权限申请每次启动最多自动弹一次，避免反复骚扰（Android 连续拒绝后
///   系统会直接给 deniedForever，这里也不做任何引导弹窗）。
class SystemLocationService {
  /// 本次启动是否已经自动弹过权限框。
  static bool _autoAskedThisLaunch = false;

  /// 供 UI 判断「还要不要再自动申请」（例如用户手动点了重新定位才允许）。
  static bool get autoAskedThisLaunch => _autoAskedThisLaunch;

  /// 检查权限；[allowRequest] 为 true 且本次启动没问过时，会弹一次系统框。
  ///
  /// [forceRequest] 为 true 时忽略「本次启动已问过」限制，用于用户主动点
  /// 「现在定位」这类明确动作：没授权就再问一次。
  Future<GeoAccess> ensureAccess({
    bool allowRequest = true,
    bool forceRequest = false,
  }) async {
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) return GeoAccess.serviceDisabled;

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied && allowRequest) {
        if (forceRequest || !_autoAskedThisLaunch) {
          _autoAskedThisLaunch = true;
          permission = await Geolocator.requestPermission();
        }
      }
      return _map(permission);
    } catch (_) {
      return GeoAccess.unsupported;
    }
  }

  GeoAccess _map(LocationPermission permission) => switch (permission) {
    LocationPermission.always ||
    LocationPermission.whileInUse => GeoAccess.granted,
    LocationPermission.deniedForever => GeoAccess.deniedForever,
    LocationPermission.denied => GeoAccess.denied,
    LocationPermission.unableToDetermine => GeoAccess.unsupported,
  };

  /// 系统最后一次已知位置（可能很久以前，也可能为 null）。
  Future<GeoFix?> lastKnown() async {
    try {
      final pos = await Geolocator.getLastKnownPosition();
      return pos == null ? null : _toFix(pos);
    } catch (_) {
      return null;
    }
  }

  /// 请求一次新的系统定位；超时/异常返回 null。
  ///
  /// [accuracy] 只是「向系统提出的精度诉求」，实际拿到多少由系统决定，
  /// 所以结果一定带 accuracy，绝不假定 medium 就能到 100 米内。
  Future<GeoFix?> current({
    LocationAccuracy accuracy = LocationAccuracy.medium,
    Duration timeLimit = const Duration(seconds: 3),
  }) async {
    try {
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(
          accuracy: accuracy,
          timeLimit: timeLimit,
        ),
      ).timeout(timeLimit + const Duration(seconds: 2));
      return _toFix(pos);
    } catch (_) {
      return null;
    }
  }

  GeoFix _toFix(Position pos) => GeoFix(
    lat: pos.latitude,
    lng: pos.longitude,
    accuracy: pos.accuracy,
    source: LocationSource.systemFast,
    capturedAt: pos.timestamp,
  );
}
