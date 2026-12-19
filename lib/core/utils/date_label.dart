const List<String> _weekdays = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];

/// 账单/快照日分组标题：`6月19日 周五 · 今天`。
///
/// 跨年时补上年份，避免在长列表中把去年和今年的同一天混淆。
String formatDayLabel(DateTime day, {DateTime? now}) {
  final today = now ?? DateTime.now();
  final sameYear = day.year == today.year;
  final sameDay = sameYear && day.month == today.month && day.day == today.day;
  final prefix = sameYear ? '' : '${day.year}年';
  return '$prefix${day.month}月${day.day}日 ${_weekdays[day.weekday - 1]}'
      '${sameDay ? ' · 今天' : ''}';
}
