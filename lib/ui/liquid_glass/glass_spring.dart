import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/scheduler.dart';

/// 可重定向的弹簧值。
///
/// 关键点：`AnimationController.animateWith` 每次重定向都会重启 ticker，
/// 而 ticker 的首帧不读取经过时间，手指持续移动时值会被"定住"。这里自己
/// 维护一个持续运转的 ticker，重定向只换模拟器的起点、保留当前速度。
class GlassSpring extends ChangeNotifier {
  GlassSpring(TickerProvider vsync, double initial) : _value = initial {
    _ticker = vsync.createTicker(_tick);
  }

  late final Ticker _ticker;

  double _value;
  double _target = 0;
  double _now = 0;
  double _start = 0;
  SpringSimulation? _simulation;
  SpringDescription? _spring;

  double get value => _value;

  double get target => _simulation == null ? _value : _target;

  double get velocity => _simulation?.dx(_now - _start) ?? 0;

  double get acceleration {
    final spring = _spring;
    if (_simulation == null || spring == null) {
      return 0;
    }
    return (spring.stiffness * (_target - _value) - spring.damping * velocity) /
        spring.mass;
  }

  void springTo(double target, SpringDescription spring) {
    final tolerance = Tolerance(
      distance: 1e-3,
      velocity: 1e-3 * math.sqrt(spring.stiffness / spring.mass),
    );
    _simulation = SpringSimulation(
      spring,
      _value,
      target,
      velocity,
      tolerance: tolerance,
    );
    _spring = spring;
    _target = target;
    if (_ticker.isActive) {
      _start = _now;
      return;
    }
    _now = 0;
    _start = 0;
    _ticker.start();
  }

  void jumpTo(double value) {
    _simulation = null;
    _ticker.stop();
    _value = value;
    notifyListeners();
  }

  void _tick(Duration elapsed) {
    _now = elapsed.inMicroseconds / Duration.microsecondsPerSecond;
    final simulation = _simulation;
    if (simulation == null) {
      _ticker.stop();
      return;
    }
    final time = _now - _start;
    if (simulation.isDone(time)) {
      _value = _target;
      _simulation = null;
      _ticker.stop();
    } else {
      _value = simulation.x(time);
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }
}
