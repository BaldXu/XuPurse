import 'dart:async';

import 'package:geolocator/geolocator.dart' show LocationAccuracy;

import '../location/geo_fix.dart';
import 'location_service.dart';
import 'system_location_service.dart';

/// 三级定位调度器：明细页只跟它打交道。
///
/// 三级分工（都不阻塞记账）：
/// 1. [ipFix]：IP 城市级，兜底，失败就 null；
/// 2. [fastFix]：进明细页后台跑，最多等 [fastBudget]，先复用新鲜系统缓存；
/// 3. [highFix]：保存后按需跑，高精度 + 长超时，可被用户随时取消。
///
/// 质量比较在 [pickBetterFix]（geo_fix.dart），这里只负责「取」和「不抛异常」。
class LocationCoordinator {
  LocationCoordinator({
    LocationService? ipService,
    SystemLocationService? systemService,
  }) : _ip = ipService ?? LocationService(),
       _system = systemService ?? SystemLocationService();

  final LocationService _ip;
  final SystemLocationService _system;

  /// 快速定位的总预算（需求要求约 2~3 秒）。
  static const Duration fastBudget = Duration(seconds: 3);

  /// 高精度定位的上限（15~30 秒区间取中位，用户可提前结束）。
  static const Duration highTimeout = Duration(seconds: 18);

  /// 系统缓存可直接复用的门槛：不旧于 2 分钟且精度 ≤100 米。
  static const Duration cacheMaxAge = Duration(minutes: 2);
  static const double cacheMaxAccuracy = 100;

  /// 新定位失败时，退而求其次接受的缓存上限（不再新鲜，但仍可参考）。
  static const Duration fallbackMaxAge = Duration(minutes: 30);

  Completer<void>? _highCancel;

  bool get highRunning => _highCancel != null;

  /// 权限/服务状态（详情页只在需要时调用，不会重复弹框）。
  ///
  /// [forceRequest] 用于用户主动触发的定位动作（如批量修改里的「现在定位」）：
  /// 未授权时即使本次启动已经问过一次，也会再发起一次权限询问。
  Future<GeoAccess> access({
    bool allowRequest = true,
    bool forceRequest = false,
  }) => _system.ensureAccess(
    allowRequest: allowRequest,
    forceRequest: forceRequest,
  );

  /// 「现在定位」：权限已确认后请求一次新的系统定位，不读取旧缓存位置。
  Future<GeoFix?> currentFix({
    Duration timeout = const Duration(seconds: 8),
  }) async {
    try {
      final state = await _system.ensureAccess(allowRequest: false);
      if (state != GeoAccess.granted) return null;
      final pos = await _system.current(
        accuracy: LocationAccuracy.medium,
        timeLimit: timeout,
      );
      if (pos == null) return null;
      return pos.copyWith(source: LocationSource.systemFast);
    } catch (_) {
      return null;
    }
  }

  /// 第一级：IP 城市级。
  ///
  /// IP 结果不带 accuracy（城市级，不伪造精度）；坐标是 IP 库里的城市中心点，
  /// 只在没有系统定位时兜底展示。
  Future<GeoFix?> ipFix({bool force = false}) async {
    try {
      final place = await _ip.currentCity(force: force);
      if (place == null) return null;
      return GeoFix(
        lat: place.lat,
        lng: place.lng,
        source: LocationSource.ip,
        capturedAt: DateTime.now(),
        name: place.label,
        city: place.city,
        province: place.province,
      );
    } catch (_) {
      return null;
    }
  }

  /// 第二级：快速系统定位。
  ///
  /// 顺序：权限检查 → 最后一次已知位置（够新鲜够准就直接用）→
  /// 请求一次 medium 精度新定位（[fastBudget] 超时）→ 新定位失败时
  /// 退回 30 分钟内、精度尚可的缓存（带 accuracy，不冒充高精度）。
  Future<GeoFix?> fastFix({bool allowRequest = true}) async {
    try {
      final state = await _system.ensureAccess(allowRequest: allowRequest);
      if (state != GeoAccess.granted) return null;

      final cached = await _system.lastKnown();
      final now = DateTime.now();
      if (cached != null &&
          now.difference(cached.capturedAt) <= cacheMaxAge &&
          (cached.accuracy ?? double.infinity) <= cacheMaxAccuracy) {
        return cached.copyWith(source: LocationSource.systemFast);
      }

      final fresh = await _system.current(
        accuracy: LocationAccuracy.medium,
        timeLimit: fastBudget,
      );
      if (fresh != null) {
        return fresh.copyWith(source: LocationSource.systemFast);
      }

      if (cached != null &&
          now.difference(cached.capturedAt) <= fallbackMaxAge) {
        return cached.copyWith(source: LocationSource.systemFast);
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  /// 第三级：高精度系统定位（保存后按需调用）。
  ///
  /// 可被 [cancelHigh] 立即中止：取消后本条请求立刻返回 null，之后迟到的
  /// 系统结果不会再影响任何东西。超时/无权限/异常同样返回 null。
  Future<GeoFix?> highFix({Duration timeout = highTimeout}) async {
    final cancel = Completer<void>();
    _highCancel = cancel;
    try {
      final result = await Future.any<GeoFix?>([
        _requestHigh(timeout),
        cancel.future.then((_) => null),
      ]);
      return result;
    } catch (_) {
      return null;
    } finally {
      if (identical(_highCancel, cancel)) _highCancel = null;
    }
  }

  Future<GeoFix?> _requestHigh(Duration timeout) async {
    try {
      // 高精度阶段允许再申请一次权限（用户已经在主动等待了）。
      final state = await _system.ensureAccess(allowRequest: true);
      if (state != GeoAccess.granted) return null;
      final pos = await _system.current(
        accuracy: LocationAccuracy.high,
        timeLimit: timeout,
      );
      if (pos == null) return null;
      return pos.copyWith(source: LocationSource.systemHigh);
    } catch (_) {
      return null;
    }
  }

  /// 取消进行中的高精度定位（幂等）。用户点「使用当前最佳位置」时调用。
  void cancelHigh() {
    final pending = _highCancel;
    _highCancel = null;
    if (pending != null && !pending.isCompleted) pending.complete();
  }
}
