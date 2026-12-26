// 统计页「日期范围选择」液态菜单展开/收起帧耗时采集（仅 profile 模式）：
//   flutter run --profile -t lib/main_profile_menu.dart -d <serial>
//
// 输出 `XPPERF|` 前缀行，含每窗口 total/build/raster 分位、超 1×/2× 帧预算帧数。
// 生产代码不引用本文件。
import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import 'main.dart' as app;
import 'ui/pages/main_shell.dart';
import 'ui/pages/statistics/stats_shared.dart';
import 'ui/widgets/xp_glass_menu.dart';

Future<void> main() async {
  await app.main();
  await _MenuHarness().run();
}

class _MenuHarness {
  final List<FrameTiming> _frames = [];
  double _budget = 8.3;

  Future<void> run() async {
    SchedulerBinding.instance.addTimingsCallback((ts) => _frames.addAll(ts));
    await Future<void>.delayed(const Duration(seconds: 8));

    final context = app.appNavigatorKey.currentContext;
    if (context == null) {
      debugPrint('HARNESS_FAIL: navigator context 不可用');
      exit(2);
    }
    // ignore: use_build_context_synchronously
    final refresh = View.of(context).display.refreshRate;
    _budget = 1000 / refresh;
    debugPrint(
      'XPMETA|refresh=${refresh.toStringAsFixed(1)}Hz '
      'budget=${_budget.toStringAsFixed(2)}ms profile=$kProfileMode',
    );

    final shell = MainShell.debugKey.currentState;
    if (shell == null) {
      debugPrint('HARNESS_FAIL: MainShell.debugKey 未挂载');
      exit(2);
    }
    shell.debugSelectTab(2); // 统计页
    await Future<void>.delayed(const Duration(milliseconds: 2500));

    final menu = _findMenuElement();
    if (menu == null) {
      debugPrint('HARNESS_FAIL: 未找到 XpGlassMenu<StatsRangePreset>');
      exit(2);
    }
    final box = menu.findRenderObject();
    if (box is! RenderBox || !box.hasSize) {
      debugPrint('HARNESS_FAIL: 菜单触发区 RenderBox 不可用');
      exit(2);
    }
    final topLeft = box.localToGlobal(Offset.zero);
    final triggerCenter = topLeft + box.size.center(Offset.zero);
    // ignore: use_build_context_synchronously
    final view = View.of(context);
    final size = view.physicalSize / view.devicePixelRatio;
    final dismissPoint = Offset(size.width * 0.5, size.height * 0.86);
    debugPrint(
      'XPMETA|triggerRect=${topLeft.dx.toStringAsFixed(1)},'
      '${topLeft.dy.toStringAsFixed(1)} '
      '${box.size.width.toStringAsFixed(1)}x${box.size.height.toStringAsFixed(1)} '
      'center=${triggerCenter.dx.toStringAsFixed(1)},'
      '${triggerCenter.dy.toStringAsFixed(1)} '
      'screen=${size.width.toStringAsFixed(0)}x${size.height.toStringAsFixed(0)}',
    );

    // 预热 2 轮，避免首开 shader / 懒构建干扰统计。
    for (var i = 0; i < 2; i++) {
      await _openOnce(triggerCenter, pointer: 40 + i * 2);
      await _closeOnce(dismissPoint, pointer: 41 + i * 2);
      await Future<void>.delayed(const Duration(milliseconds: 300));
    }

    const rounds = 8;
    for (var i = 0; i < rounds; i++) {
      final p = 100 + i * 4;
      await _window('open_$i', () => _openOnce(triggerCenter, pointer: p));
      await _window('close_$i', () => _closeOnce(dismissPoint, pointer: p + 1));
    }

    // 关掉菜单并打印尾帧。
    await _closeOnce(dismissPoint, pointer: 900);
    debugPrint('=== MENU REPORT END ===');
    await Future<void>.delayed(const Duration(milliseconds: 500));
    exit(0);
  }

  Future<void> _openOnce(Offset point, {required int pointer}) async {
    await _tapAt(point, pointer);
    await Future<void>.delayed(const Duration(milliseconds: 850));
    final open = _hasMenuItem();
    if (!open) {
      debugPrint('XPWARN|pointer=$pointer 展开后未检测到 GlassMenuItem');
    }
  }

  Future<void> _closeOnce(Offset point, {required int pointer}) async {
    await _tapAt(point, pointer);
    await Future<void>.delayed(const Duration(milliseconds: 850));
  }

  Future<void> _tapAt(Offset point, int pointer) async {
    GestureBinding.instance.handlePointerEvent(
      PointerDownEvent(
        pointer: pointer,
        position: point,
        kind: PointerDeviceKind.touch,
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 30));
    GestureBinding.instance.handlePointerEvent(
      PointerUpEvent(
        pointer: pointer,
        position: point,
        kind: PointerDeviceKind.touch,
      ),
    );
  }

  Future<void> _window(String name, Future<void> Function() action) async {
    await Future<void>.delayed(const Duration(milliseconds: 350));
    final start = _frames.length;
    await action();
    await Future<void>.delayed(const Duration(milliseconds: 250));
    final fs = List<FrameTiming>.unmodifiable(_frames.sublist(start));
    debugPrint('XPPERF|$name|${_fmt(fs)}');
    // 打掉明显掉帧帧的明细，便于定位 build / raster 哪边慢。
    for (final f in fs) {
      final total = f.totalSpan.inMicroseconds / 1000;
      if (total > _budget * 1.5) {
        debugPrint(
          'XPFRAME|$name|total=${total.toStringAsFixed(1)} '
          'build=${(f.buildDuration.inMicroseconds / 1000).toStringAsFixed(1)} '
          'raster=${(f.rasterDuration.inMicroseconds / 1000).toStringAsFixed(1)}',
        );
      }
    }
  }

  Element? _findMenuElement() {
    final root = WidgetsBinding.instance.rootElement;
    if (root == null) return null;
    Element? found;
    void visit(Element e) {
      if (found != null) return;
      final w = e.widget;
      if (w is XpGlassMenu<StatsRangePreset>) {
        found = e;
        return;
      }
      e.visitChildren(visit);
    }

    visit(root);
    return found;
  }

  bool _hasMenuItem() {
    final root = WidgetsBinding.instance.rootElement;
    if (root == null) return false;
    var found = false;
    void visit(Element e) {
      if (found) return;
      if (e.widget is GlassMenuItem) {
        found = true;
        return;
      }
      e.visitChildren(visit);
    }

    visit(root);
    return found;
  }

  String _fmt(List<FrameTiming> fs) {
    if (fs.isEmpty) return 'frames=0';
    List<double> ms(Duration Function(FrameTiming) pick) =>
        [for (final f in fs) pick(f).inMicroseconds / 1000]..sort();
    final total = ms((f) => f.totalSpan);
    final build = ms((f) => f.buildDuration);
    final raster = ms((f) => f.rasterDuration);
    double pct(List<double> v, double p) => v[((v.length - 1) * p).round()];
    double avg(List<double> v) => v.reduce((a, b) => a + b) / v.length;
    return 'frames=${fs.length} '
        'total[p50=${pct(total, .5).toStringAsFixed(1)} '
        'p95=${pct(total, .95).toStringAsFixed(1)} '
        'p99=${pct(total, .99).toStringAsFixed(1)} '
        'worst=${total.last.toStringAsFixed(1)} avg=${avg(total).toStringAsFixed(1)}] '
        'build[p50=${pct(build, .5).toStringAsFixed(1)} '
        'p95=${pct(build, .95).toStringAsFixed(1)} '
        'worst=${build.last.toStringAsFixed(1)}] '
        'raster[p50=${pct(raster, .5).toStringAsFixed(1)} '
        'p95=${pct(raster, .95).toStringAsFixed(1)} '
        'worst=${raster.last.toStringAsFixed(1)}] '
        '>1x=${total.where((t) => t > _budget).length} '
        '>2x=${total.where((t) => t > 2 * _budget).length}';
  }
}
