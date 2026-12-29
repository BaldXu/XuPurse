/// 周期记账的日期引擎（纯 Dart，无 IO / 无 Riverpod）。
///
/// 设计约束（2026-12-10 定稿）：
/// - 一律用**本地日期组件**（年/月/日）推算，禁止 UTC 毫秒加减：跨时区/夏令时
///   都不会把已经发生的计划日期挪走。
/// - 每月 29/30/31 日在短月自动落到当月最后一天；每年 2 月 29 日在非闰年落到 2/28。
/// - 所有函数只处理「日期」；执行时刻（时:分）由调用方叠加，这样「改执行时间」
///   不会影响幂等键（幂等键是 ruleId + 本地日期）。
library;

import 'package:flutter/foundation.dart';

/// 周期类型。
enum RecurrenceFreq { daily, weekly, monthly, quarterly, yearly }

extension RecurrenceFreqX on RecurrenceFreq {
  String get label => switch (this) {
    RecurrenceFreq.daily => '每天',
    RecurrenceFreq.weekly => '每周',
    RecurrenceFreq.monthly => '每月',
    RecurrenceFreq.quarterly => '每季度',
    RecurrenceFreq.yearly => '每年',
  };

  static RecurrenceFreq parse(String? raw) {
    for (final f in RecurrenceFreq.values) {
      if (f.name == raw) return f;
    }
    return RecurrenceFreq.monthly;
  }
}

const List<String> kWeekdayLabels = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];

String weekdayLabel(int weekday) {
  final i = weekday - 1;
  if (i < 0 || i >= kWeekdayLabels.length) return '';
  return kWeekdayLabels[i];
}

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// 本地日期 → 自 1970-01-01 起的天数（用 UTC 构造规避夏令时 23/25 小时）。
int dayNumber(DateTime d) =>
    DateTime.utc(d.year, d.month, d.day).millisecondsSinceEpoch ~/ 86400000;

DateTime addDays(DateTime d, int days) {
  final base = DateTime.utc(d.year, d.month, d.day).add(Duration(days: days));
  return DateTime(base.year, base.month, base.day);
}

int lastDayOfMonth(int year, int month) => DateTime(year, month + 1, 0).day;

/// 周期配置值对象。与数据库行解耦，便于单测。
@immutable
class RecurrenceSpec {
  const RecurrenceSpec({
    required this.freq,
    this.intervalDays = 1,
    this.weekdays = const [],
    this.dayOfMonth = 1,
    this.monthOfYear = 1,
  });

  final RecurrenceFreq freq;

  /// daily：每 N 天（锚点 = 规则开始日期）。
  final int intervalDays;

  /// weekly：1=周一 … 7=周日，可多选。
  final List<int> weekdays;

  /// monthly / yearly：1..31（短月夹到月末）。
  final int dayOfMonth;

  /// yearly：1..12。
  final int monthOfYear;

  RecurrenceSpec normalized() {
    final wd = weekdays.where((d) => d >= 1 && d <= 7).toSet().toList()..sort();
    return RecurrenceSpec(
      freq: freq,
      intervalDays: intervalDays < 1 ? 1 : intervalDays,
      weekdays: wd,
      dayOfMonth: dayOfMonth.clamp(1, 31),
      monthOfYear: monthOfYear.clamp(1, 12),
    );
  }

  /// 人类可读描述，例如「每 2 天」「每周一、周三」「每月 15 日」「每年 3 月 1 日」。
  String describe() {
    final s = normalized();
    switch (s.freq) {
      case RecurrenceFreq.daily:
        return s.intervalDays <= 1 ? '每天' : '每 ${s.intervalDays} 天';
      case RecurrenceFreq.weekly:
        if (s.weekdays.isEmpty) return '每周';
        return '每${s.weekdays.map(weekdayLabel).join('、')}';
      case RecurrenceFreq.monthly:
        return '每月 ${s.dayOfMonth} 日';
      case RecurrenceFreq.quarterly:
        return '每季度 ${s.dayOfMonth} 日';
      case RecurrenceFreq.yearly:
        return '每年 ${s.monthOfYear} 月 ${s.dayOfMonth} 日';
    }
  }

  /// 第一个不早于 [from] 的计划日期；没有（超出结束日期 / 配置无效）返回 null。
  ///
  /// [start] 是规则开始日期（含当天），[end] 是结束日期（含当天）。
  DateTime? nextOnOrAfter(
    DateTime from, {
    required DateTime start,
    DateTime? end,
  }) {
    final s = normalized();
    final startDay = dateOnly(start);
    final endDay = end == null ? null : dateOnly(end);
    var cursor = dateOnly(from);
    if (cursor.isBefore(startDay)) cursor = startDay;
    if (endDay != null && cursor.isAfter(endDay)) return null;

    DateTime? found;
    switch (s.freq) {
      case RecurrenceFreq.daily:
        if (!cursor.isAfter(startDay)) {
          found = startDay;
        } else {
          final diff = dayNumber(cursor) - dayNumber(startDay);
          final steps = (diff / s.intervalDays).ceil();
          found = addDays(startDay, steps * s.intervalDays);
        }
      case RecurrenceFreq.weekly:
        if (s.weekdays.isEmpty) return null;
        // 一周内必然命中（星期集合非空），最多看 7 天。
        for (var i = 0; i <= 7; i++) {
          final candidate = addDays(cursor, i);
          if (s.weekdays.contains(candidate.weekday)) {
            found = candidate;
            break;
          }
        }
      case RecurrenceFreq.monthly:
        var y = cursor.year;
        var m = cursor.month;
        for (var i = 0; i < 1200; i++) {
          final day = s.dayOfMonth.clamp(1, lastDayOfMonth(y, m));
          final candidate = DateTime(y, m, day);
          if (!candidate.isBefore(cursor) && !candidate.isBefore(startDay)) {
            found = candidate;
            break;
          }
          m++;
          if (m > 12) {
            m = 1;
            y++;
          }
        }
      case RecurrenceFreq.quarterly:
        found = _nextQuarterly(s.dayOfMonth, cursor, startDay);
      case RecurrenceFreq.yearly:
        for (var i = 0; i < 400; i++) {
          final y = cursor.year + i;
          final day = s.dayOfMonth.clamp(1, lastDayOfMonth(y, s.monthOfYear));
          final candidate = DateTime(y, s.monthOfYear, day);
          if (!candidate.isBefore(cursor) && !candidate.isBefore(startDay)) {
            found = candidate;
            break;
          }
        }
    }

    if (found == null) return null;
    if (found.isBefore(startDay)) return null;
    if (endDay != null && found.isAfter(endDay)) return null;
    return found;
  }

  /// 第一个严格晚于 [after] 的计划日期。
  DateTime? nextAfter(
    DateTime after, {
    required DateTime start,
    DateTime? end,
  }) {
    final next = nextOnOrAfter(addDays(after, 1), start: start, end: end);
    return next;
  }

  /// 接下来 [count] 次计划日期（从 [from] 当天算起，含当天）。
  ///
  /// 用于编辑页实时预览「接下来 5 次」，也用于测试。
  List<DateTime> upcoming(
    DateTime from, {
    required DateTime start,
    DateTime? end,
    int count = 5,
  }) {
    final result = <DateTime>[];
    DateTime? cursor = dateOnly(from);
    for (var i = 0; i < count; i++) {
      final next = nextOnOrAfter(cursor!, start: start, end: end);
      if (next == null) break;
      result.add(next);
      // 同一天不会重复（nextOnOrAfter 返回当天）；下一轮从次日开始。
      cursor = addDays(next, 1);
    }
    return result;
  }
}

/// 把 minute-of-day 叠加到日期上，得到最终账单时间。
DateTime atMinuteOfDay(DateTime day, int minuteOfDay) {
  final m = minuteOfDay.clamp(0, 23 * 60 + 59);
  return DateTime(day.year, day.month, day.day, m ~/ 60, m % 60);
}

/// 生成幂等键：本地日期 `yyyyMMdd`。
int dayKeyOf(DateTime day) => day.year * 10000 + day.month * 100 + day.day;

/// 每季度：以开始日期的月份为锚点，每 3 个月的同一天；短月夹到当月最后一天。
DateTime? _nextQuarterly(int dayOfMonth, DateTime cursor, DateTime startDay) {
  var y = cursor.year;
  var m = cursor.month;
  for (var i = 0; i < 400; i++) {
    final diff = (y - startDay.year) * 12 + (m - startDay.month);
    if (diff >= 0 && diff % 3 == 0) {
      final day = dayOfMonth.clamp(1, lastDayOfMonth(y, m));
      final candidate = DateTime(y, m, day);
      if (!candidate.isBefore(cursor) && !candidate.isBefore(startDay)) {
        return candidate;
      }
    }
    m++;
    if (m > 12) {
      m = 1;
      y++;
    }
  }
  return null;
}
