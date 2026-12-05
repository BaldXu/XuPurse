import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/database/app_database.dart';
import '../../../domain/services/refund_service.dart';
import '../../../state/providers.dart';

/// 首页单日账单分组（按日聚合的不可变结果）。
///
/// 历史问题：这份分组原先直接写在 `HomePage.build` 的 `_buildBillSliver`
/// 里——每个 tab 切换、任意 provider 变化都会把**全部账单**重扫一遍
/// （O(n)，且 n 随账龄线性增长），是「切回首页仍然卡」的主因。
/// 现在分组抽到 [homeDaySectionsProvider] 缓存，build 只做 O(分组数) 的
/// entries 组装（折叠状态变化时才需要重算，那点成本可忽略）。
class HomeDaySection {
  const HomeDaySection({
    required this.dayStart,
    required this.day,
    required this.bills,
    required this.expense,
    required this.income,
  });

  /// 当日 00:00 的毫秒时间戳（分组 key，跨时区/夏令时也稳定）。
  final int dayStart;

  /// 当日 00:00 的本地日期（展示用）。
  final DateTime day;

  /// 当日账单（时间倒序，与入参一致）。
  final List<Bill> bills;

  /// 当日支出小计（已按退款净额扣减）。
  final int expense;

  /// 当日收入小计。
  final int income;
}

/// 纯函数：把时间倒序账单按自然日分组，顺带累计当日收支。
///
/// 独立成顶层函数（不依赖 BuildContext / State）——便于单测，
/// 也便于将来若实测证明有必要时直接迁到 Isolate。
List<HomeDaySection> buildHomeDaySections(
  List<Bill> bills,
  Map<String, int> refundTotals,
) {
  if (bills.isEmpty) return const [];
  final dayStarts = <int>[];
  final days = <DateTime>[];
  final grouped = <List<Bill>>[];
  final expenses = <int>[];
  final incomes = <int>[];

  for (final bill in bills) {
    final dt = DateTime.fromMillisecondsSinceEpoch(bill.time);
    final dayStart = DateTime(
      dt.year,
      dt.month,
      dt.day,
    ).millisecondsSinceEpoch;
    if (dayStarts.isEmpty || dayStarts.last != dayStart) {
      dayStarts.add(dayStart);
      days.add(DateTime(dt.year, dt.month, dt.day));
      grouped.add(<Bill>[bill]);
      expenses.add(0);
      incomes.add(0);
    } else {
      grouped.last.add(bill);
    }
    final last = grouped.length - 1;
    if (bill.type == 'expense') {
      expenses[last] += netAmountOf(bill, refundTotals);
    } else if (bill.type == 'income') {
      incomes[last] += bill.amount;
    }
  }

  return [
    for (var i = 0; i < grouped.length; i++)
      HomeDaySection(
        dayStart: dayStarts[i],
        day: days[i],
        bills: List<Bill>.unmodifiable(grouped[i]),
        expense: expenses[i],
        income: incomes[i],
      ),
  ];
}

/// 首页按日分组数据（Riverpod 缓存层）。
///
/// 依赖只有两个：范围/类型筛选后的账单流（[billsProvider]）与退款净额
/// （[refundTotalsProvider]）。折叠状态、外观开关、磨砂开关等变化都不会
/// 让它重算——这正是把 O(n) 从 build 路径移出去的意义。
final homeDaySectionsProvider = Provider.autoDispose<List<HomeDaySection>>((
  ref,
) {
  final bills = ref.watch(billsProvider).value;
  if (bills == null || bills.isEmpty) return const [];
  final refundTotals =
      ref.watch(refundTotalsProvider).value ?? const <String, int>{};
  return buildHomeDaySections(bills, refundTotals);
});
