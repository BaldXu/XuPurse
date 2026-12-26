/// 预算周期：自然周（周一至周日）/ 自然月 / 自然年。
///
/// 预算页面只切换「查看哪个周期」，周预算与年度预算均由月度预算自动推算，
/// 不单独存储。这里只负责「根据一个锚点日期算出周期范围和稳定 key」。
library;

/// 预算周期粒度。
enum BudgetScope { week, month, year }

extension BudgetScopeX on BudgetScope {
  /// 动态中心/详情页里的周期前缀（本周 / 本月 / 本年）。
  String get label => switch (this) {
    BudgetScope.week => '本周',
    BudgetScope.month => '本月',
    BudgetScope.year => '本年',
  };

  /// 周期单位（用于「本周预算」之类短标签）。
  String get unit => switch (this) {
    BudgetScope.week => '周',
    BudgetScope.month => '月',
    BudgetScope.year => '年',
  };

  String get dbName => name;

  static BudgetScope parse(String? raw) {
    for (final s in BudgetScope.values) {
      if (s.name == raw) return s;
    }
    return BudgetScope.month;
  }
}

String _two(int v) => v.toString().padLeft(2, '0');

/// 一个具体预算周期。[start] 含，[end] 不含（本地时区）。
class BudgetPeriod {
  const BudgetPeriod({
    required this.scope,
    required this.start,
    required this.end,
    required this.key,
  });

  final BudgetScope scope;
  final DateTime start;
  final DateTime end;

  /// 稳定指纹：周 = 周一日期（yyyy-MM-dd），月 = yyyy-MM，年 = yyyy。
  final String key;

  int get startMs => start.millisecondsSinceEpoch;
  int get endMs => end.millisecondsSinceEpoch;

  /// 周期自然天数（周 7 / 月 28-31 / 年 365-366）。
  int get totalDays {
    if (scope == BudgetScope.year) {
      return DateTime(start.year + 1).difference(start).inDays;
    }
    return end.difference(start).inDays;
  }

  String get label => switch (scope) {
    BudgetScope.week => _weekLabel(start),
    BudgetScope.month => '${start.year}年${start.month}月',
    BudgetScope.year => '${start.year}年',
  };

  /// 根据锚点日期取它所在的周期。
  static BudgetPeriod of(BudgetScope scope, DateTime anchor) {
    final day = DateTime(anchor.year, anchor.month, anchor.day);
    switch (scope) {
      case BudgetScope.week:
        final monday = DateTime(
          day.year,
          day.month,
          day.day - (day.weekday - DateTime.monday),
        );
        final end = DateTime(monday.year, monday.month, monday.day + 7);
        return BudgetPeriod(
          scope: scope,
          start: monday,
          end: end,
          key:
              '${_two4(monday.year)}-${_two(monday.month)}-${_two(monday.day)}',
        );
      case BudgetScope.month:
        final start = DateTime(day.year, day.month);
        final end = DateTime(day.year, day.month + 1);
        return BudgetPeriod(
          scope: scope,
          start: start,
          end: end,
          key: '${_two4(start.year)}-${_two(start.month)}',
        );
      case BudgetScope.year:
        final start = DateTime(day.year);
        final end = DateTime(day.year + 1);
        return BudgetPeriod(
          scope: scope,
          start: start,
          end: end,
          key: _two4(start.year),
        );
    }
  }

  /// 由 scope + periodKey 还原周期（动态中心的历史消息跳转用）；解析失败返回 null。
  static BudgetPeriod? tryParse(BudgetScope scope, String key) {
    try {
      switch (scope) {
        case BudgetScope.week:
          final d = DateTime.parse(key);
          return of(scope, DateTime(d.year, d.month, d.day));
        case BudgetScope.month:
          final parts = key.split('-');
          if (parts.length != 2) return null;
          return of(scope, DateTime(int.parse(parts[0]), int.parse(parts[1])));
        case BudgetScope.year:
          return of(scope, DateTime(int.parse(key)));
      }
    } catch (_) {
      return null;
    }
  }
}

String _two4(int v) => v.toString().padLeft(4, '0');

String _weekLabel(DateTime monday) {
  final sunday = DateTime(monday.year, monday.month, monday.day + 6);
  final sameMonth = monday.month == sunday.month;
  if (sameMonth) {
    return '${monday.month}月${monday.day}日 - ${sunday.month}月${sunday.day}日';
  }
  if (monday.year == sunday.year) {
    return '${monday.month}月${monday.day}日 - ${sunday.month}月${sunday.day}日';
  }
  return '${monday.year}年${monday.month}月${monday.day}日 - '
      '${sunday.year}年${sunday.month}月${sunday.day}日';
}

/// 某月总天数。
int daysInMonth(int year, int month) => DateTime(year, month + 1, 0).day;
