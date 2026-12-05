// 页面切换 / 转场性能基线采集入口 —— 仅 profile 模式运行，不进生产构建：
//   flutter run --profile -t lib/main_profile.dart -d <serial>
//
// 采集对象（每个窗口输出一行 `XPPERF|` 前缀，便于前后 diff）：
//   1. theme_page_push / pop      —— Navigator 转场（旧页模糊 + 缩放位移）
//   2. bookkeeping_open / close   —— 重页面 push + 底部弹窗
//   3. A* 首页 ↔ 资产（首次 / 重复）
//   4. B* 首页 ↔ 统计（首次 / 重复）
//   5. C* 统计内部分区切换（总览/分类/趋势/预算/标签：首次 / 重复）
//   6. D* 首页大数据量滚动后切走再回来 / 连续快速切换（打断路径）
//
// 指标：total / build / raster 的 p50·p95·p99·worst + 超 1×/2× 帧预算帧数 +
// 切换起始前 3 帧峰值（尖峰帧，比平均值更能反映卡顿）。
// 帧预算按设备实际刷新率算（60Hz=16.7ms / 90Hz=11.1ms / 120Hz=8.3ms）。
//
// 输出 REPORT 后自动退出。生产代码不引用本文件。
import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'main.dart' as app;
import 'state/providers.dart';
import 'state/theme_provider.dart';
import 'ui/layout/xp_page_scaffold_mixin.dart';
import 'ui/pages/bookkeeping_page.dart';
import 'ui/pages/main_shell.dart';
import 'ui/pages/statistics_page.dart';
import 'ui/pages/theme_settings_page.dart';

Future<void> main() async {
  await app.main();
  await _Harness().run();
}

/// 一次采集窗口：场景名 + 是否首次访问 + 该窗口内的全部帧。
class _Win {
  _Win(this.name, this.first, this.frames);
  final String name;
  final int first;
  final List<FrameTiming> frames;
}

class _Harness {
  final List<FrameTiming> _frames = [];
  final List<_Win> _windows = [];
  double _budget = 16.7;
  late BuildContext _context;

  Future<void> run() async {
    SchedulerBinding.instance.addTimingsCallback((ts) => _frames.addAll(ts));

    // 等启动与首页数据流稳定（含首次骨架→内容切换）。
    await Future<void>.delayed(const Duration(seconds: 8));

    final context = app.appNavigatorKey.currentContext;
    if (context == null) {
      debugPrint('HARNESS_FAIL: navigator context 不可用');
      exit(2);
    }
    _context = context;
    // ignore: use_build_context_synchronously
    final container = ProviderScope.containerOf(context);
    // ignore: use_build_context_synchronously
    final refresh = View.of(context).display.refreshRate;
    _budget = 1000 / refresh;
    final frosted = container.read(frostedGlassProvider);
    final blur = container.read(transitionBlurProvider);
    final billCount = await container
        .read(billRepoProvider)
        .countInRange(0, 4102444800000);
    final shell = MainShell.debugKey.currentState;

    debugPrint('=== XUPURSE PAGE-SWITCH BASELINE ===');
    debugPrint('XPMETA|platform=${Platform.operatingSystemVersion}');
    debugPrint(
      'XPMETA|refresh=${refresh.toStringAsFixed(0)}Hz '
      'budget=${_budget.toStringAsFixed(1)}ms profile=$kProfileMode',
    );
    // context 来自全局 key，app 运行期始终 mounted；采集场景为误报。
    // ignore: use_build_context_synchronously
    final view = View.of(context);
    final size = view.physicalSize / view.devicePixelRatio;
    debugPrint(
      'XPMETA|screen=${size.width.toStringAsFixed(0)}x'
      '${size.height.toStringAsFixed(0)} '
      'bills=$billCount '
      'frosted=${frosted.enabled}/${frosted.appBar}/${frosted.card}/'
      '${frosted.sheet} transitionBlur=$blur',
    );
    if (shell == null) {
      debugPrint('HARNESS_FAIL: MainShell.debugKey 未挂载（main.dart 是否已接 key？）');
      exit(2);
    }

    // ── 场景 1/2：保留原有转场基线（Navigate push/pop + 记账弹窗）──
    // ignore: use_build_context_synchronously
    final nav = Navigator.of(context);
    for (var i = 1; i <= 3; i++) {
      await _window('legacy_theme_push_r$i', () async {
        unawaited(
          nav.push(XpRoute<void>(builder: (_) => const ThemeSettingsPage())),
        );
      }, settleMs: 1600);
      await _window(
        'legacy_theme_pop_r$i',
        () async => nav.pop(),
        settleMs: 1400,
      );
    }
    for (var i = 1; i <= 3; i++) {
      await _window('legacy_bookkeeping_open_r$i', () async {
        unawaited(BookkeepingPage.push(_context));
      }, settleMs: 2200);
      await _window('legacy_bookkeeping_close_r$i', () async {
        // 弹窗 + 页面两层：逐层 pop，只在 canPop 时弹（第二层可能已随页面
        // 一起出栈，盲 pop 会抛 Navigator 断言并中断整轮采集）。
        if (nav.canPop()) nav.pop();
        await Future<void>.delayed(const Duration(milliseconds: 320));
        if (nav.canPop()) nav.pop();
      }, settleMs: 1600);
    }

    // ── 场景 A：首页 ↔ 资产 ──
    await _window(
      'A_first_home_to_accounts',
      () async {
        shell.debugSelectTab(1);
      },
      settleMs: 1500,
      first: 1,
    );
    for (var i = 1; i <= 3; i++) {
      await _window('A_${i}_accounts_to_home', () async {
        shell.debugSelectTab(0);
      }, settleMs: 1200);
      await _window('A_${i}_home_to_accounts', () async {
        shell.debugSelectTab(1);
      }, settleMs: 1200);
    }

    // ── 场景 B：首页 ↔ 统计 ──
    await _window(
      'B_first_home_to_stats',
      () async {
        shell.debugSelectTab(2);
      },
      settleMs: 1800,
      first: 1,
    );
    for (var i = 1; i <= 3; i++) {
      await _window('B_${i}_stats_to_home', () async {
        shell.debugSelectTab(0);
      }, settleMs: 1200);
      await _window('B_${i}_home_to_stats', () async {
        shell.debugSelectTab(2);
      }, settleMs: 1600);
    }

    // ── 场景 C：统计内部分区 ──
    shell.debugSelectTab(2);
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    final stats = StatisticsPage.debugKey.currentState;
    if (stats == null) {
      debugPrint('HARNESS_FAIL: StatisticsPage.debugKey 未挂载');
    } else {
      for (var i = 1; i <= 4; i++) {
        await _window(
          'C_first_tab$i',
          () async {
            stats.debugSelectSection(i);
          },
          settleMs: 1500,
          first: 1,
        );
      }
      await _window(
        'C_first_back_tab0',
        () async {
          stats.debugSelectSection(0);
        },
        settleMs: 1500,
        first: 1,
      );
      for (var round = 1; round <= 2; round++) {
        for (var i = 0; i <= 4; i++) {
          await _window('C_r${round}_tab$i', () async {
            stats.debugSelectSection(i);
          }, settleMs: 1100);
        }
      }
    }

    // ── 场景 D：首页滚动后切走再回来 + 连续快速切换 ──
    shell.debugSelectTab(0);
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    await _window(
      'D1_home_scroll',
      () => _dragUp(420),
      settleMs: 1200,
      first: 1,
    );
    await _window('D2_scrolled_to_accounts', () async {
      shell.debugSelectTab(1);
    }, settleMs: 1200);
    await _window('D3_back_to_scrolled_home', () async {
      shell.debugSelectTab(0);
    }, settleMs: 1400);
    await _window('D4_rapid_switch_8x', () async {
      for (var i = 0; i < 8; i++) {
        shell.debugSelectTab(i.isEven ? 1 : 0);
        await Future<void>.delayed(const Duration(milliseconds: 250));
      }
    }, settleMs: 1600);

    // ── 输出 ──
    for (final w in _windows) {
      debugPrint('XPPERF|${w.name}|first=${w.first}|${_fmt(w.frames)}');
    }
    debugPrint('=== REPORT END ===');
    await Future<void>.delayed(const Duration(milliseconds: 600));
    exit(0);
  }

  /// 冲刷上一窗口 → 标记起点 → 执行动作 → 等动画+稳定 → 收集窗口内帧。
  Future<void> _window(
    String name,
    Future<void> Function() act, {
    required int settleMs,
    int first = 0,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
    final start = _frames.length;
    // 单个场景失败不得中断整轮采集（历史：记账页第二层 pop 抛断言，
    // 导致后续 A/B/C/D 场景全部缺失）。
    try {
      await act();
    } catch (e) {
      debugPrint('XPWARN|$name|act 抛错（继续下一个场景）: $e');
    }
    await Future<void>.delayed(Duration(milliseconds: settleMs));
    final frames = List<FrameTiming>.unmodifiable(
      _frames.getRange(start, _frames.length),
    );
    final w = _Win(name, first, frames);
    _windows.add(w);
    // 实时回声：采集过程可见（runner 输出被截断时仍能定位进度）。
    debugPrint('XPPERF|${w.name}|first=$first|${_fmt(frames)}');
  }

  /// 合成一次上滑手势（用于「滚动后切走」场景，避免依赖具体 Scrollable 引用）。
  Future<void> _dragUp(double dy) async {
    final view = View.of(_context);
    final size = view.physicalSize / view.devicePixelRatio;
    final start = Offset(size.width / 2, size.height * 0.62);
    const pointer = 100;
    GestureBinding.instance.handlePointerEvent(
      PointerDownEvent(
        pointer: pointer,
        position: start,
        kind: PointerDeviceKind.touch,
      ),
    );
    for (var i = 1; i <= 12; i++) {
      final delta = Offset(0, -dy / 12);
      GestureBinding.instance.handlePointerEvent(
        PointerMoveEvent(
          pointer: pointer,
          position: start + Offset(0, -dy * i / 12),
          delta: delta,
          kind: PointerDeviceKind.touch,
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 16));
    }
    GestureBinding.instance.handlePointerEvent(
      PointerUpEvent(
        pointer: pointer,
        position: start + Offset(0, -dy),
        kind: PointerDeviceKind.touch,
      ),
    );
  }

  /// 刷新率自适应阈值：>1×/>2× 帧预算才是跨刷新率可比的掉帧指标。
  String _fmt(List<FrameTiming> fs) {
    if (fs.isEmpty) return 'frames=0';
    List<double> ms(Duration Function(FrameTiming) pick) =>
        [for (final f in fs) pick(f).inMicroseconds / 1000]..sort();
    final total = ms((f) => f.totalSpan);
    final build = ms((f) => f.buildDuration);
    final raster = ms((f) => f.rasterDuration);
    double pct(List<double> v, double p) => v[((v.length - 1) * p).round()];
    double avg(List<double> v) => v.reduce((a, b) => a + b) / v.length;
    final peak3 = fs
        .take(3)
        .map((f) => f.totalSpan.inMicroseconds / 1000)
        .fold<double>(0, (a, b) => a > b ? a : b);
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
        '>2x=${total.where((t) => t > 2 * _budget).length} '
        'peak3=${peak3.toStringAsFixed(1)}';
  }
}
