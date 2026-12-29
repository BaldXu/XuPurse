import 'package:flutter/material.dart';

import '../../../core/utils/amount.dart';
import '../../tokens/design_tokens.dart';

/// 资产模块图表配色与数字格式（低饱和青绿 / 灰蓝，贴合 XuPurse 浅色语言）。
abstract final class AssetChartColors {
  /// 净资产曲线：青绿
  static const Color net = Color(0xFF3E8E85);

  /// 总资产曲线：灰蓝
  static const Color total = Color(0xFF5B7C99);

  /// 瀑布图期初/期末水平柱：中性灰蓝
  static const Color level = Color(0xFF9AA9B8);

  /// 资产结构环形图调色板（低饱和、彼此易区分）。
  static const List<Color> allocationPalette = [
    Color(0xFF4E8C86), // 青绿
    Color(0xFF6B89A8), // 灰蓝
    Color(0xFFC3A46E), // 暖砂
    Color(0xFF8E97AC), // 雾蓝灰
    Color(0xFF8CA37E), // 苔绿
    Color(0xFFB88C8A), // 灰玫
    Color(0xFF9583B0), // 灰紫
    Color(0xFF7FA8A8), // 浅青
  ];

  static Color allocationAt(int index) =>
      allocationPalette[index % allocationPalette.length];
}

/// 带千分位的金额（万分之元 → 元）。
String formatYuanGrouped(int amount, {int fractionDigits = 2}) {
  final text = formatYuan(amount, fractionDigits: fractionDigits);
  final negative = text.startsWith('-');
  final body = negative ? text.substring(1) : text;
  final parts = body.split('.');
  final intPart = parts.first;
  final buf = StringBuffer();
  for (var i = 0; i < intPart.length; i++) {
    if (i > 0 && (intPart.length - i) % 3 == 0) buf.write(',');
    buf.write(intPart[i]);
  }
  final grouped = parts.length > 1 ? '$buf.${parts[1]}' : buf.toString();
  return negative ? '-$grouped' : grouped;
}

/// 金额符号排版：`¥1,234.00` / `-¥1,234.00`（负号在货币符号之前）。
String formatMoney(int amount) =>
    '${amount < 0 ? '-' : ''}¥${formatYuanGrouped(amount.abs())}';

/// 带符号金额：`+¥1,234.00` / `-¥1,234.00`。
String formatSignedYuan(int amount) =>
    '${amount >= 0 ? '+' : '-'}¥${formatYuanGrouped(amount.abs())}';

/// 紧凑金额（柱顶标签用）：元 → 43.85万 / 1.20亿 / 520。
///
/// 输入是万分之元：先除以 10000 得到元，再按「万 / 亿」缩位。
String formatCompactYuan(int amount) {
  final v = amount / 10000;
  final a = v.abs();
  if (a >= 100000000) return '${(v / 100000000).toStringAsFixed(2)}亿';
  if (a >= 10000) return '${(v / 10000).toStringAsFixed(2)}万';
  if (a >= 1) return v.toStringAsFixed(0);
  if (a == 0) return '0';
  return v.toStringAsFixed(2);
}

/// 趋势图纵坐标刻度：**不保留小数**，额度大时缩成万 / 亿，避免文本换行。
String formatAxisYuan(int amount) {
  final v = amount / 10000;
  final a = v.abs();
  if (a >= 100000000) return '${(v / 100000000).toStringAsFixed(0)}亿';
  if (a >= 10000) return '${(v / 10000).toStringAsFixed(0)}万';
  return v.toStringAsFixed(0);
}

/// 百分比文本：ratio 为 0~1 时按占比展示；带正负号的变动百分比另行调用。
String formatRatioPercent(double ratio) {
  final pct = ratio * 100;
  if (pct.abs() >= 100) return '${pct.toStringAsFixed(0)}%';
  return '${pct.toStringAsFixed(1)}%';
}

/// 变动百分比：`+1.23%` / `-0.45%`。
String formatSignedPercent(double percent) {
  final sign = percent > 0 ? '+' : '';
  return '$sign${percent.toStringAsFixed(percent.abs() >= 100 ? 0 : 2)}%';
}

/// 涨跌语义色（与账单列表一致：增=收入绿，减=支出红）。
Color assetChangeColor(BuildContext context, int amount) {
  if (amount == 0) return Theme.of(context).colorScheme.onSurfaceVariant;
  return amount > 0 ? XpSemanticColors.income : XpSemanticColors.expense;
}

/// 日期短标签：`12/29`。
String formatMonthDay(int ms) {
  final d = DateTime.fromMillisecondsSinceEpoch(ms);
  return '${d.month}/${d.day}';
}

/// 日期完整标签：`2026/12/29`。
String formatFullDate(int ms) {
  final d = DateTime.fromMillisecondsSinceEpoch(ms);
  return '${d.year}/${d.month}/${d.day}';
}
