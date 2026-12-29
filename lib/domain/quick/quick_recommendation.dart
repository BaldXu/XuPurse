import '../../core/constants/enums.dart';
import '../../core/utils/amount.dart';
import '../recurring/recurrence.dart';
import 'quick_types.dart';

/// 推荐计算结果：两类推荐彼此独立，互不混用。
class QuickRecommendationResult {
  const QuickRecommendationResult({
    required this.quick,
    required this.recurring,
  });

  final List<QuickSuggestion> quick;
  final List<RecurringSuggestion> recurring;

  static const empty = QuickRecommendationResult(quick: [], recurring: []);
}

/// 基于历史账单的本地规则推荐（纯 Dart，无 IO / 无 Riverpod）。
///
/// 两条线相互独立：
/// - 高频消费 → 快捷记账（近 30 天次数 + 金额稳定度 + 一致性）；
/// - 周期消费 → 周期记账（长期相邻间隔 + 日期/星期稳定性，不看 30 天次数）。
class QuickRecommendationEngine {
  const QuickRecommendationEngine._();

  static const int highFrequencyWindowDays = 30;
  static const int highFrequencyLookbackDays = 90;

  /// 忽略记录保留天数（到期后可再次推荐）。
  static const int ignoreRetentionDays = 90;

  static QuickRecommendationResult compute({
    required List<RecommendationBill> bills,
    required DateTime now,
    List<String> existingQuickNames = const [],
    List<String> existingRecurringNames = const [],
    Set<String> ignoredFingerprints = const {},
  }) {
    final today = DateTime(now.year, now.month, now.day);
    final since30 = today
        .subtract(const Duration(days: highFrequencyWindowDays))
        .millisecondsSinceEpoch;
    final since90 = today
        .subtract(const Duration(days: highFrequencyLookbackDays))
        .millisecondsSinceEpoch;

    // 只统计支出：收入重复性弱，不在本次推荐范围。
    final groups = <String, List<RecommendationBill>>{};
    for (final b in bills) {
      if (b.billType != BillType.expense) continue;
      if (b.amount <= 0) continue;
      final raw = (b.comment?.trim().isNotEmpty ?? false)
          ? b.comment!.trim()
          : b.categoryName;
      final key = recommendationNameKey(raw);
      if (key.isEmpty) continue;
      groups.putIfAbsent(key, () => []).add(b);
    }
    for (final list in groups.values) {
      list.sort((a, b) => a.time.compareTo(b.time));
    }

    final quickKeys = {
      for (final n in existingQuickNames)
        if (recommendationNameKey(n).isNotEmpty) recommendationNameKey(n),
    };
    final recurringKeys = {
      for (final n in existingRecurringNames)
        if (recommendationNameKey(n).isNotEmpty) recommendationNameKey(n),
    };

    // 1) 先识别周期消费（长期历史）；命中周期的组不再作为高频消费推荐。
    final recurring = <RecurringSuggestion>[];
    final recurringFound = <String>{};
    for (final entry in groups.entries) {
      final key = entry.key;
      if (_matchesExisting(key, recurringKeys)) continue;
      if (ignoredFingerprints.contains('recurring:$key')) continue;
      final suggestion = _detectRecurring(key, entry.value, today);
      if (suggestion != null) {
        recurring.add(suggestion);
        recurringFound.add(key);
      }
    }

    // 2) 高频消费 → 快捷记账。
    final quick = <QuickSuggestion>[];
    for (final entry in groups.entries) {
      final key = entry.key;
      if (recurringFound.contains(key)) continue;
      if (_matchesExisting(key, quickKeys)) continue;
      if (ignoredFingerprints.contains('quick:$key')) continue;
      final suggestion = _detectHighFrequency(
        key,
        entry.value,
        today,
        since30,
        since90,
      );
      if (suggestion != null) quick.add(suggestion);
    }

    quick.sort((a, b) {
      final c = b.confidence.index.compareTo(a.confidence.index);
      return c != 0 ? c : b.count.compareTo(a.count);
    });
    recurring.sort((a, b) {
      final c = b.confidence.index.compareTo(a.confidence.index);
      return c != 0 ? c : b.count.compareTo(a.count);
    });

    return QuickRecommendationResult(quick: quick, recurring: recurring);
  }

  // ---------------------------------------------------------------------------
  // 高频消费
  // ---------------------------------------------------------------------------

  static QuickSuggestion? _detectHighFrequency(
    String key,
    List<RecommendationBill> items,
    DateTime today,
    int since30,
    int since90,
  ) {
    final recent30 = items.where((b) => b.time >= since30).toList();
    final recent90 = items.where((b) => b.time >= since90).toList();
    if (recent30.isEmpty) return null;

    // 最近 14 天没有消费的不再推荐（习惯可能已经断了）。
    final last = items.last.date;
    final lastDay = DateTime(last.year, last.month, last.day);
    if (today.difference(lastDay).inDays > 14) return null;

    final count30 = recent30.length;
    if (count30 < 4 && recent90.length < 8) return null;

    // 30 天不足 4 次但 90 天够多时，用 90 天窗口评估金额与一致性。
    final window = count30 >= 4 ? recent30 : recent90;
    final amounts = [for (final b in window) b.amount]..sort();
    final median = _median(amounts);
    if (median <= 0) return null;

    final stableShare =
        window
            .where((b) => (b.amount - median).abs() <= median * 0.1)
            .length /
        window.length;
    final fixedAmount = stableShare >= 0.8;

    final categoryId = _majority([for (final b in window) b.categoryId]);
    final accountId = _majority([for (final b in window) b.accountId]);
    final catBill = window.firstWhere(
      (b) => b.categoryId == categoryId,
      orElse: () => window.last,
    );

    final reasons = <String>[
      '近 30 天消费 $count30 次',
      if (fixedAmount)
        '金额基本一致（通常 ¥${formatYuan(median)}）'
      else
        '金额有波动，记账时可改',
      '分类多为「${catBill.categoryName}」',
    ];

    return QuickSuggestion(
      fingerprint: 'quick:$key',
      name: _displayName(items),
      icon: catBill.categoryIcon,
      categoryId: categoryId,
      accountId: accountId,
      comment: _displayName(items),
      amountMode: fixedAmount ? QuickAmountMode.fixed : QuickAmountMode.last,
      amount: fixedAmount ? median : items.last.amount,
      count: count30,
      reasons: reasons,
      confidence: count30 >= 8
          ? QuickConfidence.high
          : QuickConfidence.medium,
      matches: items.reversed.toList(),
    );
  }

  // ---------------------------------------------------------------------------
  // 周期消费
  // ---------------------------------------------------------------------------

  static RecurringSuggestion? _detectRecurring(
    String key,
    List<RecommendationBill> items,
    DateTime today,
  ) {
    if (items.length < 2) return null;

    // 同一天多笔只取一条（一天记两顿午饭不应被当成周期）。
    final byDay = <int, RecommendationBill>{};
    for (final b in items) {
      final d = b.date;
      byDay[dayNumber(DateTime(d.year, d.month, d.day))] = b;
    }
    final dayList = byDay.keys.toList()..sort();
    if (dayList.length < 2) return null;

    final gaps = <int>[
      for (var i = 1; i < dayList.length; i++) dayList[i] - dayList[i - 1],
    ];
    final medGap = _median(gaps);
    if (medGap <= 0) return null;

    final spec = _classifyFreq(medGap);
    if (spec == null) return null;
    final freq = spec.freq;
    final span = dayList.last - dayList.first;
    if (dayList.length < spec.minCount || span < spec.minSpan) return null;
    // 相邻间隔大多要落在推测周期附近。
    final nearGaps = gaps
        .where((g) => (g - spec.expectDays).abs() <= spec.tolerance)
        .length;
    if (nearGaps / gaps.length < 0.7) return null;

    // dayNumber 是自 1970-01-01 的 UTC 天数，还原成 UTC 日期后
    // 年/月/日组件即原始本地日期（不受时区影响）。
    final days = [
      for (final d in dayList)
        DateTime.fromMillisecondsSinceEpoch(d * 86400000, isUtc: true),
    ];

    int? weekday;
    int? monthOfYear;
    var dayOfMonth = 1;
    var dateShare = 1.0;
    var conf = QuickConfidence.medium;

    switch (freq) {
      case RecurrenceFreq.daily:
        return null;
      case RecurrenceFreq.weekly:
        final weekdays = [for (final d in days) d.weekday];
        final top = _majority(weekdays);
        if (top == null) return null;
        dateShare = weekdays.where((w) => w == top).length / weekdays.length;
        if (dateShare < 0.6) return null;
        weekday = top;
        if (dayList.length >= 6 && dateShare >= 0.8) {
          conf = QuickConfidence.high;
        }
        break;
      case RecurrenceFreq.monthly:
        final result = _dayOfMonthAnchor(days);
        if (result == null || result.share < 0.6) return null;
        dayOfMonth = result.day;
        dateShare = result.share;
        if (dayList.length >= 4 && dateShare >= 0.75) {
          conf = QuickConfidence.high;
        }
        break;
      case RecurrenceFreq.quarterly:
        final result = _dayOfMonthAnchor(days);
        if (result == null || result.share < 0.6) return null;
        dayOfMonth = result.day;
        dateShare = result.share;
        // 季度：月份应落在同一季度序列（相差 3 个月）。
        final months = [for (final d in days) d.month];
        final mods = [for (final m in months) (m - 1) % 3];
        final topMod = _majority(mods);
        if (topMod == null) return null;
        final modShare = mods.where((m) => m == topMod).length / mods.length;
        if (modShare < 0.6) return null;
        if (dayList.length >= 4 && dateShare >= 0.75) {
          conf = QuickConfidence.high;
        }
        break;
      case RecurrenceFreq.yearly:
        final months = [for (final d in days) d.month];
        final topMonth = _majority(months);
        if (topMonth == null) return null;
        final monthShare =
            months.where((m) => m == topMonth).length / months.length;
        if (monthShare < 0.6) return null;
        final dayResult = _dayOfMonthAnchor(days);
        if (dayResult == null || dayResult.share < 0.6) return null;
        monthOfYear = topMonth;
        dayOfMonth = dayResult.day;
        if (dayList.length >= 3 && monthShare >= 0.8) {
          conf = QuickConfidence.high;
        }
        break;
    }

    final nextDate = _nextDate(
      freq,
      today,
      dayOfMonth,
      weekday,
      monthOfYear,
      days,
    );
    if (nextDate == null) return null;

    final window = items;
    final amounts = [for (final b in window) b.amount]..sort();
    final median = _median(amounts);
    final stableShare =
        window
            .where((b) => (b.amount - median).abs() <= median * 0.1)
            .length /
        window.length;
    final categoryId = _majority([for (final b in window) b.categoryId]);
    final accountId = _majority([for (final b in window) b.accountId]);
    final catBill = window.firstWhere(
      (b) => b.categoryId == categoryId,
      orElse: () => window.last,
    );

    final monthsSpan =
        (days.last.year - days.first.year) * 12 +
        (days.last.month - days.first.month) +
        1;
    final reasons = <String>[
      switch (freq) {
        RecurrenceFreq.weekly => '最近 ${dayList.length} 周有规律重复',
        RecurrenceFreq.monthly => '最近 $monthsSpan 个月均有记录',
        RecurrenceFreq.quarterly => '最近 $monthsSpan 个月里每 3 个月有一次',
        RecurrenceFreq.yearly => '每年约同一时间出现一次',
        RecurrenceFreq.daily => '',
      },
      switch (freq) {
        RecurrenceFreq.weekly => '常在${weekdayLabel(weekday ?? 1)}发生',
        RecurrenceFreq.monthly => '每月约 $dayOfMonth 日发生',
        RecurrenceFreq.quarterly => '每季度约 $dayOfMonth 日前后',
        RecurrenceFreq.yearly => '约在 ${monthOfYear ?? 1} 月 $dayOfMonth 日',
        RecurrenceFreq.daily => '',
      },
      if (stableShare >= 0.8)
        '金额基本一致（约 ¥${formatYuan(median)}）'
      else
        '金额有波动（常见 ¥${formatYuan(median)}）',
      '分类多为「${catBill.categoryName}」',
    ];

    return RecurringSuggestion(
      fingerprint: 'recurring:$key',
      name: _displayName(items),
      icon: catBill.categoryIcon,
      categoryId: categoryId,
      accountId: accountId,
      comment: _displayName(items),
      amount: median,
      freq: freq,
      dayOfMonth: dayOfMonth,
      weekday: weekday,
      monthOfYear: monthOfYear,
      nextDate: nextDate,
      count: dayList.length,
      reasons: reasons,
      confidence: conf,
      matches: items.reversed.toList(),
    );
  }

  // ---------------------------------------------------------------------------
  // 工具
  // ---------------------------------------------------------------------------

  static _FreqSpec? _classifyFreq(int medGap) {
    if (medGap >= 5 && medGap <= 9) {
      return const _FreqSpec(
        freq: RecurrenceFreq.weekly,
        expectDays: 7,
        tolerance: 3,
        minCount: 4,
        minSpan: 21,
      );
    }
    if (medGap >= 24 && medGap <= 38) {
      return const _FreqSpec(
        freq: RecurrenceFreq.monthly,
        expectDays: 30,
        tolerance: 6,
        minCount: 3,
        minSpan: 55,
      );
    }
    if (medGap >= 80 && medGap <= 105) {
      return const _FreqSpec(
        freq: RecurrenceFreq.quarterly,
        expectDays: 91,
        tolerance: 15,
        minCount: 3,
        minSpan: 160,
      );
    }
    if (medGap >= 320 && medGap <= 420) {
      return const _FreqSpec(
        freq: RecurrenceFreq.yearly,
        expectDays: 365,
        tolerance: 40,
        minCount: 2,
        minSpan: 320,
      );
    }
    return null;
  }

  /// 月内日期的稳定锚点（兼容月末：28~31 都算「月末」）。
  static _DayAnchor? _dayOfMonthAnchor(List<DateTime> days) {
    final raw = [for (final d in days) d.day]..sort();
    final monthEndVotes = raw.where((d) => d >= 28).length;
    if (monthEndVotes >= raw.length * 0.6) {
      return const _DayAnchor(day: 31, share: 0.9);
    }
    final anchor = _median(raw);
    final near = raw.where((d) => (d - anchor).abs() <= 4).length;
    return _DayAnchor(day: anchor.clamp(1, 31), share: near / raw.length);
  }

  /// 推测下一次执行日期（>= 今天），用于周期表单预填（避免历史补记）。
  static DateTime? _nextDate(
    RecurrenceFreq freq,
    DateTime today,
    int dayOfMonth,
    int? weekday,
    int? monthOfYear,
    List<DateTime> days,
  ) {
    switch (freq) {
      case RecurrenceFreq.daily:
        return null;
      case RecurrenceFreq.weekly:
        final wd = weekday;
        if (wd == null) return null;
        var d = today;
        for (var i = 0; i < 7; i++) {
          if (d.weekday == wd) return d;
          d = addDays(d, 1);
        }
        return null;
      case RecurrenceFreq.monthly:
        var y = today.year;
        var m = today.month;
        for (var i = 0; i < 24; i++) {
          final day = dayOfMonth.clamp(1, lastDayOfMonth(y, m));
          final candidate = DateTime(y, m, day);
          if (!candidate.isBefore(today)) return candidate;
          m++;
          if (m > 12) {
            m = 1;
            y++;
          }
        }
        return null;
      case RecurrenceFreq.quarterly:
        // 以最后一次出现的月份为锚，每次 +3 个月。
        final last = days.last;
        var y = last.year;
        var m = last.month;
        for (var i = 0; i < 40; i++) {
          final day = dayOfMonth.clamp(1, lastDayOfMonth(y, m));
          final candidate = DateTime(y, m, day);
          if (!candidate.isBefore(today)) return candidate;
          m += 3;
          while (m > 12) {
            m -= 12;
            y++;
          }
        }
        return null;
      case RecurrenceFreq.yearly:
        final mo = monthOfYear ?? today.month;
        for (var i = 0; i < 5; i++) {
          final y = today.year + i;
          final day = dayOfMonth.clamp(1, lastDayOfMonth(y, mo));
          final candidate = DateTime(y, mo, day);
          if (!candidate.isBefore(today)) return candidate;
        }
        return null;
    }
  }

  static bool _matchesExisting(String key, Set<String> existing) {
    for (final e in existing) {
      if (e == key) return true;
      if (e.length >= 2 && key.length >= 2) {
        if (e.contains(key) || key.contains(e)) return true;
      }
    }
    return false;
  }

  static String _displayName(List<RecommendationBill> items) {
    final counts = <String, int>{};
    for (final b in items) {
      final c = b.comment?.trim();
      if (c == null || c.isEmpty) continue;
      counts[c] = (counts[c] ?? 0) + 1;
    }
    if (counts.isEmpty) return items.last.categoryName;
    var best = '';
    var bestCount = 0;
    for (final entry in counts.entries) {
      if (entry.value > bestCount) {
        best = entry.key;
        bestCount = entry.value;
      }
    }
    return best;
  }

  static T? _majority<T>(List<T> values) {
    if (values.isEmpty) return null;
    final counts = <T, int>{};
    for (final v in values) {
      counts[v] = (counts[v] ?? 0) + 1;
    }
    T? best;
    var bestCount = 0;
    for (final entry in counts.entries) {
      if (entry.value > bestCount) {
        best = entry.key;
        bestCount = entry.value;
      }
    }
    return best;
  }

  static int _median(List<int> values) {
    if (values.isEmpty) return 0;
    final sorted = [...values]..sort();
    final mid = sorted.length ~/ 2;
    if (sorted.length.isOdd) return sorted[mid];
    return (sorted[mid - 1] + sorted[mid]) ~/ 2;
  }
}

class _FreqSpec {
  const _FreqSpec({
    required this.freq,
    required this.expectDays,
    required this.tolerance,
    required this.minCount,
    required this.minSpan,
  });

  final RecurrenceFreq freq;
  final int expectDays;
  final int tolerance;
  final int minCount;
  final int minSpan;
}

class _DayAnchor {
  const _DayAnchor({required this.day, required this.share});

  final int day;
  final double share;
}

/// 归一化消费名称：只保留中文 / 英文字母（小写），去掉数字、空白与标点。
///
/// 目的：让「地铁3元」「地铁 3」「地铁」归到同一消费习惯。
String recommendationNameKey(String raw) {
  final sb = StringBuffer();
  for (final r in raw.toLowerCase().runes) {
    if ((r >= 0x4e00 && r <= 0x9fff) || (r >= 0x61 && r <= 0x7a)) {
      sb.writeCharCode(r);
    }
  }
  return sb.toString();
}
