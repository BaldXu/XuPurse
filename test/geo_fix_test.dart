import 'package:flutter_test/flutter_test.dart';
import 'package:xupurse/domain/location/geo_fix.dart';

GeoFix _system({
  required double accuracy,
  String source = LocationSource.systemFast,
  Duration age = Duration.zero,
  double lat = 22.54,
  double lng = 114.06,
}) => GeoFix(
  lat: lat,
  lng: lng,
  accuracy: accuracy,
  source: source,
  capturedAt: DateTime.now().subtract(age),
);

GeoFix _ip({Duration age = Duration.zero}) => GeoFix(
  lat: 22.5,
  lng: 114.0,
  source: LocationSource.ip,
  capturedAt: DateTime.now().subtract(age),
  name: '中国-深圳',
  city: '深圳',
);

void main() {
  group('pickBetterFix 质量比较', () {
    test('第三级更准 → 取第三级', () {
      final fast = _system(accuracy: 200);
      final high = _system(accuracy: 20, source: LocationSource.systemHigh);
      expect(pickBetterFix(fast, high), same(high));
      expect(pickBetterFix(high, fast), same(high));
    });

    test('第三级明显更差 → 仍取第二级（级别高不等于更准）', () {
      final fast = _system(accuracy: 50);
      final high = _system(accuracy: 500, source: LocationSource.systemHigh);
      expect(pickBetterFix(fast, high), same(fast));
      expect(pickBetterFix(high, fast), same(fast));
    });

    test('精度接近时取更新的', () {
      final older = _system(accuracy: 50, age: const Duration(minutes: 2));
      final newer = _system(accuracy: 55);
      expect(pickBetterFix(older, newer), same(newer));
    });

    test('系统定位优先于 IP 城市级', () {
      final ip = _ip();
      final sys = _system(accuracy: 800);
      expect(pickBetterFix(ip, sys), same(sys));
    });

    test('系统定位明显过期时不作为当前位置（退回较新的 IP）', () {
      final staleSys = _system(
        accuracy: 20,
        age: const Duration(hours: 2),
      );
      final freshIp = _ip();
      expect(pickBetterFix(staleSys, freshIp), same(freshIp));
    });

    test('坐标非法的结果不参与比较', () {
      final bad = _system(accuracy: 5, lat: 999);
      final good = _system(accuracy: 300);
      expect(pickBetterFix(bad, good), same(good));
      expect(bad.hasCoords, isFalse);
    });

    test('null 处理', () {
      final fix = _system(accuracy: 30);
      expect(pickBetterFix(null, fix), same(fix));
      expect(pickBetterFix(fix, null), same(fix));
      expect(pickBetterFix(null, null), isNull);
    });
  });

  test('地名从 IP 结果补到系统定位结果上', () {
    final sys = _system(accuracy: 20);
    final merged = sys.withLabelsFrom(_ip());
    expect(merged.city, '深圳');
    expect(merged.displayLabel, '中国-深圳');
    expect(merged.accuracy, 20);
  });

  test('精度文案', () {
    expect(_system(accuracy: 45).accuracyLabel, '±45 米');
    expect(_system(accuracy: 1200).accuracyLabel, '±1.2 公里');
    expect(_ip().accuracyLabel, isNull);
  });
}
