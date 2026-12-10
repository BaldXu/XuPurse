import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/enums.dart';
import '../../../data/database/app_database.dart';
import '../../../domain/services/refund_service.dart';
import '../../../state/providers.dart';
import '../../tokens/design_tokens.dart';

/// 账单数据版本号:任何账单变化(记账、导入、调账、删除、清空、切换账本)
/// 都会 bump,统计页各分区 watch 它以及时重跑查询,不再依赖 IndexedStack
/// 重建或手动切换日期范围。
final statsDataVersionProvider = StreamProvider<int>((ref) {
  var version = 0;
  return ref.watch(billRepoProvider).watchAll().map((_) => ++version);
});

/// 分区可见性作用域（统计页 TabBarView 用）。
///
/// 历史问题：`TabBarView` 的 `PageView` 未开 `allowImplicitScrolling`，
/// `cacheExtent = 0`，所以**只有当前分区挂载**、切走即 `dispose`——
/// 每次切 Tab 都重新查询数据库 + 重建图表，且分区内状态（粒度选择等）丢失。
/// 修复方式：分区混入 `AutomaticKeepAliveClientMixin` 保活，并靠本作用域
/// 让分区知道自己是否可见——不可见时数据版本变化只标脏，不重查。
class StatsTabScope extends InheritedWidget {
  const StatsTabScope({
    super.key,
    required this.controller,
    required this.index,
    required super.child,
  });

  final TabController controller;
  final int index;

  /// 当前分区是否正处于可见 Tab（切 Tab 时 controller.index 变化）。
  bool get visible => controller.index == index;

  @override
  bool updateShouldNotify(StatsTabScope oldWidget) =>
      oldWidget.controller != controller || oldWidget.index != index;
}

/// 统计分区刷新 mixin：watch [statsDataVersionProvider]，数据变化时回调
/// [onDataVersionChanged]，分区重跑自己的查询。与 didUpdateWidget（日期范围）
/// 正交，两者都触发重载。
///
/// 保活后的可见性闸门（关键）：分区被 `AutomaticKeepAliveClientMixin` 保活
/// 后仍会随账单表变化收到版本号，但**不可见时不再重查数据库**（只置脏标记），
/// 等切回可见时由 TabController 监听统一补一次。否则记账一次就会让
/// 5 个后台分区各查一次库。
@optionalTypeArgs
mixin StatsSectionRefresh<W extends ConsumerStatefulWidget>
    on ConsumerState<W> {
  int? _lastVersion;
  bool _dirty = false;
  TabController? _tabs;

  void onDataVersionChanged();

  /// 所属分区 Tab 作用域（非统计页场景为 null → 恒可见）。
  StatsTabScope? get _scope {
    final el = context.getElementForInheritedWidgetOfExactType<StatsTabScope>();
    return el?.widget as StatsTabScope?;
  }

  bool get _visible => _scope?.visible ?? true;

  @override
  void initState() {
    super.initState();
    // initState 里不能 ref.listen，改用首帧后订阅
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _lastVersion = ref.read(statsDataVersionProvider).value;
      ref.listenManual(statsDataVersionProvider, (prev, next) {
        final v = next.value;
        if (v == null) return;
        if (_lastVersion != null && v != _lastVersion) {
          _lastVersion = v;
          // 不可见（保活的其它分区）只标脏，切回可见时再补查。
          if (!_visible) {
            _dirty = true;
            return;
          }
          // ref.listenManual 只做副作用监听，不会触发重建；必须 setState，
          // 否则 _future 换新对象 FutureBuilder 也不会重建，数据永远陈旧。
          if (mounted) setState(onDataVersionChanged);
        } else {
          _lastVersion = v;
        }
      });
      // 保活分区：切回本分区时补上后台积压的数据变更。
      _tabs = _scope?.controller;
      _tabs?.addListener(_onTabsChanged);
    });
  }

  void _onTabsChanged() {
    if (!mounted || !_dirty || !_visible) return;
    _dirty = false;
    setState(onDataVersionChanged);
  }

  @override
  void dispose() {
    _tabs?.removeListener(_onTabsChanged);
    super.dispose();
  }
}

/// FutureBuilder 统一淡入门:loading 骨架 ↔ 完成内容 交叉淡变
/// (XpMotion.component)。key 随 connectionState 变化,AnimatedSwitcher
/// 只在 loading → data/error 时动画。
Widget xpFadeGate<T>(AsyncSnapshot<T> snap, Widget Function() build) {
  return AnimatedSwitcher(
    duration: XpMotion.component,
    switchInCurve: XpMotion.easeOut,
    switchOutCurve: XpMotion.easeOut,
    child: KeyedSubtree(
      key: ValueKey<bool>(snap.connectionState == ConnectionState.done),
      child: build(),
    ),
  );
}

/// 预设时间范围（统计页日期范围下拉共用）。
///
/// 周期口径一律「左闭右开 [start, end)」：本周 = 周一 00:00 → 下周一 00:00，
/// 本月 = 1 日 00:00 → 次月 1 日 00:00，本年同法（周起始日固定周一）。
enum StatsRangePreset {
  thisWeek('本周'),
  thisMonth('本月'),
  lastMonth('上月'),
  thisYear('本年'),
  lastYear('去年'),
  custom('自定义范围');

  const StatsRangePreset(this.label);

  final String label;

  /// 该范围是否有「上一周期」可比（自定义范围不提供周期对比）。
  bool get hasComparison => this != StatsRangePreset.custom;

  /// 当前周期的人话称呼。
  String get periodWord => switch (this) {
    StatsRangePreset.thisWeek => '本周',
    StatsRangePreset.thisMonth => '本月',
    StatsRangePreset.lastMonth => '上月',
    StatsRangePreset.thisYear => '本年',
    StatsRangePreset.lastYear => '去年',
    StatsRangePreset.custom => '本周期',
  };

  /// 上一周期的人话称呼。
  String get prevPeriodWord => switch (this) {
    StatsRangePreset.thisWeek => '上周',
    StatsRangePreset.thisMonth => '上月',
    StatsRangePreset.lastMonth => '上上月',
    StatsRangePreset.thisYear => '去年',
    StatsRangePreset.lastYear => '前年',
    StatsRangePreset.custom => '上一周期',
  };
}

/// 趋势聚合粒度。
enum StatsGranularity { day, week, month }

/// 日期格式化（统计页范围说明共用）。
String fmtDate(DateTime d) =>
    '${d.year}/${d.month.toString().padLeft(2, '0')}/${d.day.toString().padLeft(2, '0')}';

/// 趋势粒度：随范围天数自适应（≤14 天按日、≤62 天按周、其余按月）。
StatsGranularity granularityFor(int start, int end) {
  final days = (end - start) / 86400000;
  if (days <= 14) return StatsGranularity.day;
  if (days <= 62) return StatsGranularity.week;
  return StatsGranularity.month;
}

String granularityLabel(StatsGranularity g, BillType type) {
  final dir = type == BillType.expense ? '支出' : '收入';
  return switch (g) {
    StatsGranularity.day => '每日$dir趋势',
    StatsGranularity.week => '每周$dir趋势',
    StatsGranularity.month => '每月$dir趋势',
  };
}

/// 把区间内支出账单按日/周/月聚合为趋势序列。
List<({String label, int amount})> aggregateTrend(
  List<Bill> bills, {
  required StatsGranularity granularity,
  Map<String, int> refundTotals = const {},
}) {
  final map = <int, int>{};
  final labels = <int, String>{};
  for (final b in bills) {
    final dt = DateTime.fromMillisecondsSinceEpoch(b.time);
    final int key;
    final String label;
    switch (granularity) {
      case StatsGranularity.day:
        key = DateTime(dt.year, dt.month, dt.day).millisecondsSinceEpoch;
        label = '${dt.month}/${dt.day}';
      case StatsGranularity.week:
        final ws = dt.subtract(Duration(days: dt.weekday - 1));
        final wk = DateTime(ws.year, ws.month, ws.day);
        key = wk.millisecondsSinceEpoch;
        label = '${wk.month}/${wk.day}';
      case StatsGranularity.month:
        key = DateTime(dt.year, dt.month).millisecondsSinceEpoch;
        label = '${dt.month}月';
    }
    map[key] = (map[key] ?? 0) + netAmountOf(b, refundTotals);
    labels[key] = label;
  }
  final keys = map.keys.toList()..sort();
  return [for (final k in keys) (label: labels[k]!, amount: map[k]!)];
}

String spanLabel(int spanMs) {
  final days = spanMs / 86400000;
  if (days >= 360) return '${(days / 365).round()}年';
  if (days >= 30) return '${(days / 30).round()}个月';
  return '${days.round()}天';
}

/// 环比「上一周期」区间的日历对齐计算。
///
/// 不能用 `start - (end - start)` 滚动窗口：日历月天数不一（30/31/28），
/// 本月 9/1~10/1 的 span=30 天，滚回去是 8/2~9/1，把上月 8/1 的账单
/// 切掉（环比少算一整天的钱）。正确做法是按日历单位整体平移——
/// 上月就是上月、去年就是去年、上周就是上周。
({int start, int end}) prevCalendarRange(int start, int end) {
  final s = DateTime.fromMillisecondsSinceEpoch(start);
  final e = DateTime.fromMillisecondsSinceEpoch(end);
  // 端点都是当日 00:00 且 end 恰为 start 的「下个整月/整年」→ 日历月/年。
  final bool startIsMidnight = s.hour == 0 && s.minute == 0 && s.second == 0;
  // 月份分支必须同时校验「两端都是 1 号」：仅年/月相同会让任意跨整月边界
  // 的区间（如自定义 6/15~7/15、8/31~9/30）被误判为整月，错误对齐到月初。
  if (startIsMidnight &&
      s.day == 1 &&
      e.day == 1 &&
      e.year == (s.month == 12 ? s.year + 1 : s.year) &&
      e.month == (s.month == 12 ? 1 : s.month + 1)) {
    // 本月 → 上月（含 12 月跨年；DateTime(month:0) 自动落到上一年 12 月）。
    return (
      start: DateTime(s.year, s.month - 1).millisecondsSinceEpoch,
      end: DateTime(s.year, s.month).millisecondsSinceEpoch,
    );
  }
  if (startIsMidnight &&
      e.year == s.year + 1 &&
      e.month == s.month &&
      e.day == s.day) {
    // 本年 → 去年（平移一年）。
    return (
      start: DateTime(s.year - 1, s.month, s.day).millisecondsSinceEpoch,
      end: DateTime(e.year - 1, e.month, e.day).millisecondsSinceEpoch,
    );
  }
  if (startIsMidnight &&
      !e.isAfter(s.add(const Duration(days: 7))) &&
      e.weekday == DateTime.monday &&
      s.weekday == DateTime.monday) {
    // 整周（周一起）→ 上一周。
    return (
      start: s.add(const Duration(days: -7)).millisecondsSinceEpoch,
      end: e.add(const Duration(days: -7)).millisecondsSinceEpoch,
    );
  }
  // 其余（自定义范围/非对齐区间）：按天数平移，但用「当日同时刻」平移
  // 保证边界落在同一时刻（而非毫秒差），避免 DST/月末截断类错位。
  final shiftDays = e.difference(s).inDays;
  return (
    start: s.subtract(Duration(days: shiftDays)).millisecondsSinceEpoch,
    end: e.subtract(Duration(days: shiftDays)).millisecondsSinceEpoch,
  );
}

/// 当日 00:00（本地时区）。
DateTime dayStartOf(DateTime t) => DateTime(t.year, t.month, t.day);

/// 以周一为起始的本周区间 [周一 00:00, 下周一 00:00)。
///
/// 用「日期 + N 天」而不是 `Duration(days: 7)` 构造边界：跨夏令时的时区下
/// 加固定毫秒会把边界推到 23:00 / 01:00。
({int start, int end}) thisWeekRange(DateTime now) {
  final today = dayStartOf(now);
  final monday = DateTime(
    today.year,
    today.month,
    today.day - (today.weekday - 1),
  );
  return (
    start: monday.millisecondsSinceEpoch,
    end: DateTime(
      monday.year,
      monday.month,
      monday.day + 7,
    ).millisecondsSinceEpoch,
  );
}

/// 周期对比窗口：把「当前区间 + 上一周期」换算成可直接查库的两段区间。
///
/// 口径（见需求「同期比较」）：
/// - 正在进行的周期只统计**已经发生的自然日**：当前 [end] 截到今天 24:00；
/// - 上一周期只取**同一批自然日**：[prevEnd] 按相同天数从上周起截断；
/// - 已经结束的周期两段都取完整区间；
/// - [prevFullEnd] 始终是上一完整周期终点，供「上周全周」这类辅助参考。
class PeriodWindow {
  const PeriodWindow({
    required this.start,
    required this.end,
    required this.fullEnd,
    required this.prevStart,
    required this.prevEnd,
    required this.prevFullEnd,
    required this.days,
    required this.ongoing,
  });

  /// 当前周期起点（毫秒，含）。
  final int start;

  /// 当前周期已发生部分的终点（毫秒，不含）。
  final int end;

  /// 当前周期的原始终点（毫秒，不含；未结束周期也给出完整范围的终点）。
  final int fullEnd;

  /// 上一周期同期起点（毫秒，含）。
  final int prevStart;

  /// 上一周期同期终点（毫秒，不含）。
  final int prevEnd;

  /// 上一完整周期终点（毫秒，不含）。
  final int prevFullEnd;

  /// 当前周期已发生的自然日数（同时是上一周期同期的天数）。
  final int days;

  /// 当前周期是否尚未结束。
  final bool ongoing;

  /// 上一周期是否已经取满（取满时「同期」=「完整周期」）。
  bool get prevIsFull => prevEnd >= prevFullEnd;
}

int _spanDays(int start, int end) {
  final s = dayStartOf(DateTime.fromMillisecondsSinceEpoch(start));
  var days = 0;
  var cursor = s;
  while (cursor.millisecondsSinceEpoch < end) {
    days++;
    cursor = DateTime(cursor.year, cursor.month, cursor.day + 1);
  }
  return days;
}

/// 构造周期对比窗口（详见 [PeriodWindow]）。
PeriodWindow buildPeriodWindow(int start, int end, DateTime now) {
  final tomorrow = DateTime(now.year, now.month, now.day + 1);
  final ongoing = end > now.millisecondsSinceEpoch;
  final effectiveEnd = ongoing && end > tomorrow.millisecondsSinceEpoch
      ? tomorrow.millisecondsSinceEpoch
      : end;
  final days = _spanDays(start, effectiveEnd).clamp(1, 3660);

  final prev = prevCalendarRange(start, end);
  final prevStartDt = DateTime.fromMillisecondsSinceEpoch(prev.start);
  final syncEnd = DateTime(
    prevStartDt.year,
    prevStartDt.month,
    prevStartDt.day + days,
  ).millisecondsSinceEpoch;
  return PeriodWindow(
    start: start,
    end: effectiveEnd,
    fullEnd: end,
    prevStart: prev.start,
    prevEnd: syncEnd < prev.end ? syncEnd : prev.end,
    prevFullEnd: prev.end,
    days: days,
    ongoing: ongoing,
  );
}

/// 星期中文（周一=1 … 周日=7）。
const _weekdayCn = ['一', '二', '三', '四', '五', '六', '日'];

String cnWeekday(int weekday) => _weekdayCn[(weekday - 1) % 7];

/// 「同期」范围的人话描述（报告小字用）。
String prevSyncLabel(StatsRangePreset preset, PeriodWindow w) {
  switch (preset) {
    case StatsRangePreset.thisWeek:
      if (w.prevIsFull && w.days == 7) return '上周全周';
      final last = DateTime.fromMillisecondsSinceEpoch(w.prevEnd - 1).weekday;
      return w.days == 1 ? '上周一' : '上周一至周${cnWeekday(last)}';
    case StatsRangePreset.thisMonth:
      return w.prevIsFull ? '上月全月' : '上月 1–${w.days} 日';
    case StatsRangePreset.thisYear:
      return w.prevIsFull ? '去年全年' : '去年 1–${w.days} 日';
    case StatsRangePreset.lastMonth:
      return '上上月同期';
    case StatsRangePreset.lastYear:
      return '前年同期';
    case StatsRangePreset.custom:
      return '';
  }
}

/// 报告卡片副标题用的日期区间（如 `12/08 – 12/14`）。
String periodRangeDetail(int start, int end) {
  final s = DateTime.fromMillisecondsSinceEpoch(start);
  final e = DateTime.fromMillisecondsSinceEpoch(end - 1);
  String d(DateTime v) =>
      '${v.month.toString().padLeft(2, '0')}/${v.day.toString().padLeft(2, '0')}';
  return '${d(s)} – ${d(e)}';
}

/// 分类饼图 / 排行共用的图表调色板。
const piePalette = [
  Color(0xFF5470C6),
  Color(0xFF91CC75),
  Color(0xFFFAC858),
  Color(0xFFEE6666),
  Color(0xFF73C0DE),
  Color(0xFF3BA272),
  Color(0xFFEA7CCC),
  Color(0xFF9A60B4),
  Color(0xFFFC8452),
  Color(0xFFF472B6),
];
