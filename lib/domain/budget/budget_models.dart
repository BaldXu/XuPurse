/// 预算领域模型（纯数据，无 IO）。
library;

import '../../data/database/app_database.dart';
import 'budget_period.dart';

/// 保存分类分配时的入参。
class BudgetAllocationInput {
  const BudgetAllocationInput({
    required this.categoryId,
    required this.amount,
    this.sort = 0,
  });

  final String categoryId;
  final int amount;
  final int sort;
}

/// 一个月的「生效预算」（特殊月份优先，否则取对应默认配置版本）。
class EffectiveMonthBudget {
  const EffectiveMonthBudget({
    required this.year,
    required this.month,
    required this.amount,
    required this.isSpecial,
    required this.allocations,
  });

  final int year;
  final int month;
  final int amount;
  final bool isSpecial;

  /// 分类分配（已按 sort 排序）。
  final List<BudgetAllocation> allocations;

  int get allocatedTotal => allocations.fold(0, (sum, a) => sum + a.amount);

  int get unallocated => amount - allocatedTotal;
}

/// 整份预算配置（方案 + 所有版本 + 特殊月份 + 所有分配）。
class BudgetPlanData {
  const BudgetPlanData({
    required this.plan,
    required this.configs,
    required this.specials,
    required this.allocations,
  });

  final BudgetPlan plan;
  final List<BudgetConfig> configs;
  final List<BudgetMonth> specials;
  final List<BudgetAllocation> allocations;

  /// 最新一版默认配置（没有版本时返回 null）。
  BudgetConfig? get latestConfig =>
      configs.isEmpty ? null : _sortedConfigs.last;

  /// 当前默认月预算：取最新一版配置。
  int get latestDefaultAmount => latestConfig?.amount ?? plan.defaultAmount;

  List<BudgetConfig> get _sortedConfigs {
    final list = [...configs]
      ..sort((a, b) {
        final y = a.effectiveYear.compareTo(b.effectiveYear);
        return y != 0 ? y : a.effectiveMonth.compareTo(b.effectiveMonth);
      });
    return list;
  }

  /// 默认预算按生效月份版本解析：只从生效月起的月份使用该版本。
  ///
  /// 若目标月早于最早的生效版本，说明当时尚未设置预算，返回 0 且不带配置 ——
  /// 不回退到最早版本，避免当前设置回溯影响历史月份。只有配置整体缺失（异常
  /// 兜底）时才使用 plan.defaultAmount。
  ({int amount, BudgetConfig? config}) defaultConfigFor(int year, int month) {
    final sorted = _sortedConfigs;
    if (sorted.isEmpty) return (amount: plan.defaultAmount, config: null);
    final target = year * 12 + (month - 1);
    BudgetConfig? chosen;
    for (final c in sorted) {
      if (c.effectiveYear * 12 + (c.effectiveMonth - 1) <= target) {
        chosen = c;
      }
    }
    if (chosen == null) return (amount: 0, config: null);
    return (amount: chosen.amount, config: chosen);
  }

  List<BudgetAllocation> allocationsOf(String ownerId) {
    final list =
        [
          for (final a in allocations)
            if (a.ownerId == ownerId) a,
        ]..sort((a, b) {
          final s = a.sort.compareTo(b.sort);
          return s != 0 ? s : a.id.compareTo(b.id);
        });
    return list;
  }

  BudgetMonth? specialFor(int year, int month) {
    for (final m in specials) {
      if (m.year == year && m.month == month) return m;
    }
    return null;
  }

  /// 某月生效预算：特殊月份优先，否则取对应默认版本。
  EffectiveMonthBudget effectiveMonth(int year, int month) {
    final special = specialFor(year, month);
    if (special != null) {
      return EffectiveMonthBudget(
        year: year,
        month: month,
        amount: special.amount,
        isSpecial: true,
        allocations: allocationsOf(special.id),
      );
    }
    final resolved = defaultConfigFor(year, month);
    final config = resolved.config;
    return EffectiveMonthBudget(
      year: year,
      month: month,
      amount: resolved.amount,
      isSpecial: false,
      allocations: config == null
          ? const <BudgetAllocation>[]
          : allocationsOf(config.id),
    );
  }

  /// 分类分配的目标月（特殊月份存在时按其配置）。
  int monthBudget(int year, int month) => effectiveMonth(year, month).amount;

  /// 某月是否有预算（默认版本或特殊月份）；未设置预算的月份不计入年度统计。
  bool hasBudgetInMonth(int year, int month) {
    final eff = effectiveMonth(year, month);
    return eff.amount > 0 || eff.allocations.isNotEmpty;
  }

  /// 该年第一个有预算的月份（1-12）；整年都没有预算返回 null。
  int? firstBudgetedMonth(int year) {
    for (var m = 1; m <= 12; m++) {
      if (hasBudgetInMonth(year, m)) return m;
    }
    return null;
  }

  /// 年度预算 = 当年已设置预算月份的预算之和（自动包含特殊月份）。
  ///
  /// 未设置预算的月份按 0 计，不会把当前预算回溯套到更早的月份。
  int yearBudget(int year) {
    var total = 0;
    for (var m = 1; m <= 12; m++) {
      total += effectiveMonth(year, m).amount;
    }
    return total;
  }

  /// 自然周预算：把每月预算均摊到每一天，再把本周每天属于该月的部分相加。
  /// 跨月周分别取两个月的预算；周预算不是用户设置的，仅供展示。
  int weekBudget(DateTime weekStart) {
    var total = 0.0;
    for (var i = 0; i < 7; i++) {
      final d = DateTime(weekStart.year, weekStart.month, weekStart.day + i);
      final eff = effectiveMonth(d.year, d.month);
      total += eff.amount / daysInMonth(d.year, d.month);
    }
    return total.round();
  }

  /// 本周各分类预算（同周预算的均摊口径）。
  Map<String, double> weekCategoryBudgets(DateTime weekStart) {
    final result = <String, double>{};
    for (var i = 0; i < 7; i++) {
      final d = DateTime(weekStart.year, weekStart.month, weekStart.day + i);
      final eff = effectiveMonth(d.year, d.month);
      final dim = daysInMonth(d.year, d.month);
      for (final a in eff.allocations) {
        result[a.categoryId] = (result[a.categoryId] ?? 0) + a.amount / dim;
      }
    }
    return result;
  }
}

/// 分类预算执行进度。
class BudgetCategoryProgress {
  const BudgetCategoryProgress({
    required this.categoryId,
    required this.budget,
    required this.spent,
    this.sort = 0,
  });

  final String categoryId;
  final int budget;
  final int spent;
  final int sort;

  int get remaining => budget - spent;

  double get usage => budget > 0 ? spent / budget : (spent > 0 ? 1.0 : 0.0);

  bool get over => budget > 0 && spent > budget;

  bool get near => !over && budget > 0 && spent >= budget * 0.9;
}

/// 预算健康状态。
enum BudgetHealth { normal, near, over }

extension BudgetHealthX on BudgetHealth {
  String get label => switch (this) {
    BudgetHealth.normal => '正常',
    BudgetHealth.near => '即将耗尽',
    BudgetHealth.over => '已超支',
  };

  static BudgetHealth of(int budget, int spent) {
    if (budget <= 0) return BudgetHealth.normal;
    if (spent > budget) return BudgetHealth.over;
    if (spent >= budget * 0.9) return BudgetHealth.near;
    return BudgetHealth.normal;
  }
}

/// 一个周期（周/月/年）的预算总览。
class BudgetPeriodView {
  const BudgetPeriodView({
    required this.scope,
    required this.period,
    required this.budget,
    required this.spent,
    required this.categories,
    required this.unallocatedBudget,
    required this.unallocatedSpent,
    required this.timeProgress,
    required this.isCurrent,
    required this.isFuture,
    required this.totalDays,
    required this.daysLeft,
    required this.dailyAvailable,
    required this.projectedSpend,
    required this.paceWarning,
    required this.health,
    this.includesSpecial = false,
    this.coveredCategoryIds = const {},
  });

  final BudgetScope scope;
  final BudgetPeriod period;
  final int budget;
  final int spent;
  final List<BudgetCategoryProgress> categories;

  /// 未分配预算 = 总预算 - 分类预算之和。
  final int unallocatedBudget;

  /// 未分配支出 = 没有设置分类预算的分类所产生的实际支出。
  final int unallocatedSpent;

  /// 当前周期的自然时间进度（0-1）。过去周期为 1，未来周期为 0。
  final double timeProgress;
  final bool isCurrent;
  final bool isFuture;
  final int totalDays;

  /// 距离周期结束还剩的自然天数（当前周期适用）。
  final int daysLeft;

  /// 剩余预算按剩余天数均摊的日均可用额度（仅当前/未来周期有值）。
  final int? dailyAvailable;

  /// 按当前消费速度线性外推的周期末总支出（估算，仅当前周期有值）。
  final int? projectedSpend;

  /// 消费速度明显快于时间进度。
  final bool paceWarning;

  final BudgetHealth health;

  /// 周期内是否包含已单独设置的特殊月份（用于「特殊预算」标注）。
  final bool includesSpecial;

  /// 已被分类预算覆盖的分类 id（含一级分类下的全部子分类）。
  /// 未分配支出 = 实际支出中不属于这些分类的部分。
  final Set<String> coveredCategoryIds;

  int get remaining => budget - spent;

  double get usage => budget > 0 ? spent / budget : 0.0;

  bool get hasBudget => budget > 0;
}

/// 消费趋势点：实际累计 vs 预算线性消耗进度。
class BudgetTrendPoint {
  const BudgetTrendPoint({
    required this.label,
    required this.actual,
    required this.planned,
    required this.actualCumulative,
    required this.plannedCumulative,
  });

  final String label;
  final int actual;
  final int planned;
  final int actualCumulative;
  final int plannedCumulative;
}

/// 预算关联账单（净额 = 原金额 − 关联退款）。
class BudgetBillItem {
  const BudgetBillItem({required this.bill, required this.netAmount});

  final Bill bill;
  final int netAmount;
}

/// 预算详情页完整数据。
class BudgetDetailData {
  const BudgetDetailData({
    required this.view,
    required this.trend,
    required this.bills,
  });

  final BudgetPeriodView view;
  final List<BudgetTrendPoint> trend;
  final List<BudgetBillItem> bills;
}

/// 动态中心消费的提醒数据。
class BudgetReminderCenterData {
  const BudgetReminderCenterData({required this.events, required this.mutes});

  const BudgetReminderCenterData.empty() : events = const [], mutes = const [];

  final List<BudgetReminderEvent> events;
  final List<BudgetMute> mutes;
}

/// 金额显示：去掉无意义的 .00 与末尾 0，同时保留小数精度。
String budgetYuanText(int amount) {
  final raw = (amount / 10000).toStringAsFixed(2);
  if (raw.endsWith('.00')) return raw.substring(0, raw.length - 3);
  if (raw.endsWith('0')) return raw.substring(0, raw.length - 1);
  return raw;
}

/// 使用率文本（最多两位小数，去掉末尾 0）。
String budgetPercentText(double ratio) {
  final pct = ratio * 100;
  var text = pct.toStringAsFixed(2);
  if (text.endsWith('.00')) {
    text = text.substring(0, text.length - 3);
  } else if (text.endsWith('0')) {
    text = text.substring(0, text.length - 1);
  }
  return '$text%';
}
