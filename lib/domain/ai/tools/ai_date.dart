// AI 工具用的日期/区间工具（本地时区、按自然日对齐）。

/// 解析 `YYYY-MM-DD`（也容忍 `YYYY/MM/DD` 与冒号/斜杠变体中的 '-' / '/'）。
DateTime? parseAiDay(String? raw) {
  if (raw == null) return null;
  final s = raw.trim();
  final m = RegExp(r'^(\d{4})[-/](\d{1,2})[-/](\d{1,2})$').firstMatch(s);
  if (m == null) return null;
  final y = int.parse(m.group(1)!);
  final mo = int.parse(m.group(2)!);
  final d = int.parse(m.group(3)!);
  final dt = DateTime(y, mo, d);
  if (dt.year != y || dt.month != mo || dt.day != d) return null;
  return dt;
}

/// 两个自然日（含首尾）→ `[startDay, endDay+1)` 毫秒区间。
({int start, int end})? parseAiDateRange(String? startRaw, String? endRaw) {
  final s = parseAiDay(startRaw);
  final e = parseAiDay(endRaw);
  if (s == null || e == null) return null;
  if (e.isBefore(s)) return null;
  return (
    start: s.millisecondsSinceEpoch,
    end: DateTime(e.year, e.month, e.day + 1).millisecondsSinceEpoch,
  );
}

String formatAiDate(int ms) {
  final d = DateTime.fromMillisecondsSinceEpoch(ms);
  final mm = d.month.toString().padLeft(2, '0');
  final dd = d.day.toString().padLeft(2, '0');
  return '${d.year}-$mm-$dd';
}

String formatAiDateTime(int ms) {
  final d = DateTime.fromMillisecondsSinceEpoch(ms);
  final mm = d.month.toString().padLeft(2, '0');
  final dd = d.day.toString().padLeft(2, '0');
  final hh = d.hour.toString().padLeft(2, '0');
  final mi = d.minute.toString().padLeft(2, '0');
  return '${d.year}-$mm-$dd $hh:$mi';
}

/// 日历对齐的上一周期（整月→上月、整年→去年、整周→上周；
/// 其余按日历平移同样天数）。与统计页 `prevCalendarRange` 同语义。
({int start, int end}) aiPreviousCalendarRange(int start, int end) {
  final s = DateTime.fromMillisecondsSinceEpoch(start);
  final e = DateTime.fromMillisecondsSinceEpoch(end);
  final startIsMidnight = s.hour == 0 && s.minute == 0 && s.second == 0;
  if (startIsMidnight &&
      s.day == 1 &&
      e.day == 1 &&
      e.year == (s.month == 12 ? s.year + 1 : s.year) &&
      e.month == (s.month == 12 ? 1 : s.month + 1)) {
    return (
      start: DateTime(s.year, s.month - 1).millisecondsSinceEpoch,
      end: DateTime(s.year, s.month).millisecondsSinceEpoch,
    );
  }
  if (startIsMidnight &&
      e.year == s.year + 1 &&
      e.month == s.month &&
      e.day == s.day) {
    return (
      start: DateTime(s.year - 1, s.month, s.day).millisecondsSinceEpoch,
      end: DateTime(e.year - 1, e.month, e.day).millisecondsSinceEpoch,
    );
  }
  if (startIsMidnight &&
      !e.isAfter(s.add(const Duration(days: 7))) &&
      e.weekday == DateTime.monday &&
      s.weekday == DateTime.monday) {
    return (
      start: s.add(const Duration(days: -7)).millisecondsSinceEpoch,
      end: e.add(const Duration(days: -7)).millisecondsSinceEpoch,
    );
  }
  final shiftDays = e.difference(s).inDays;
  return (
    start: s.subtract(Duration(days: shiftDays)).millisecondsSinceEpoch,
    end: e.subtract(Duration(days: shiftDays)).millisecondsSinceEpoch,
  );
}

/// 去年同期（按自然年平移；2/29 落到 2/28 时自动修正）。
({int start, int end}) aiYearOverYearRange(int start, int end) {
  final s = DateTime.fromMillisecondsSinceEpoch(start);
  final e = DateTime.fromMillisecondsSinceEpoch(end);
  DateTime shift(DateTime d) => DateTime(d.year - 1, d.month, d.day);
  return (
    start: shift(s).millisecondsSinceEpoch,
    end: shift(e).millisecondsSinceEpoch,
  );
}

/// 两个日期区间相差的自然天数（向下取整，至少 1）。
int aiDaySpan(int start, int end) {
  final s = DateTime.fromMillisecondsSinceEpoch(start);
  final e = DateTime.fromMillisecondsSinceEpoch(end);
  final days = DateTime(e.year, e.month, e.day)
      .difference(DateTime(s.year, s.month, s.day))
      .inDays;
  return days < 1 ? 1 : days;
}
