import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 首页日期条（日期 + 当日小计那一行）的背景色模式。
///
/// 默认 [transparent] = 不叠色，直接用卡片底色。
enum DateHeaderTintMode {
  transparent('透明'),
  theme('使用主题色'),
  random('随机多彩色'),
  custom('自定义色');

  const DateHeaderTintMode(this.label);

  /// 设置页与主题外观入口副标题里的名称。
  final String label;

  static DateHeaderTintMode fromName(String? name) =>
      DateHeaderTintMode.values.firstWhere(
        (e) => e.name == name,
        orElse: () => DateHeaderTintMode.transparent,
      );
}

/// 日期条背景色配置（全局一份，立即生效并持久化）。
@immutable
class DateHeaderTintSetting {
  const DateHeaderTintSetting({
    this.mode = DateHeaderTintMode.transparent,
    this.customColor,
  });

  final DateHeaderTintMode mode;

  /// 自定义色基色（仅 [DateHeaderTintMode.custom] 使用）；null = 回退主题色。
  final Color? customColor;

  DateHeaderTintSetting copyWith({
    DateHeaderTintMode? mode,
    Color? customColor,
  }) => DateHeaderTintSetting(
    mode: mode ?? this.mode,
    customColor: customColor ?? this.customColor,
  );
}

/// 日期条底色统一叠加透明度：主题色 / 随机多彩 / 自定义色都用这一档，
/// 叠在卡片表面上形成低饱和柔和底色（浅色/暗色主题都成立）。
const double kDateHeaderTintAlpha = 0.14;

/// 随机多彩模式的候选基色（低饱和彩色：绿/蓝/红/琥珀/紫/青，不含黑白）。
const List<Color> kDateHeaderTintPalette = <Color>[
  Color(0xFF2E9E6B), // 绿
  Color(0xFF3B6FE0), // 蓝
  Color(0xFFE0524D), // 红
  Color(0xFFD98A2B), // 琥珀
  Color(0xFF8B5CF6), // 紫
  Color(0xFF1FA6A0), // 青
];

/// 按日历日序号做伪随机取色（同一日期永远同一色，重建不闪色）。
int dateHeaderTintSeed(DateTime day) {
  final dayNumber =
      DateTime.utc(day.year, day.month, day.day).millisecondsSinceEpoch ~/
      Duration.millisecondsPerDay;
  return ((dayNumber * 2654435761) & 0x7fffffff) %
      kDateHeaderTintPalette.length;
}

/// 解析某一天日期条实际叠加的底色（返回 null = 透明，直接用卡片底色）。
///
/// [themePrimary] 为当前主题主色；[previous] 为列表里相邻日期条已用的
/// 叠加色——仅随机多彩模式用它保证相邻两天不同色。
Color? resolveDateHeaderTint(
  DateHeaderTintSetting setting, {
  required DateTime day,
  required Color themePrimary,
  Color? previous,
}) {
  switch (setting.mode) {
    case DateHeaderTintMode.transparent:
      return null;
    case DateHeaderTintMode.theme:
      return themePrimary.withValues(alpha: kDateHeaderTintAlpha);
    case DateHeaderTintMode.custom:
      return (setting.customColor ?? themePrimary).withValues(
        alpha: kDateHeaderTintAlpha,
      );
    case DateHeaderTintMode.random:
      var index = dateHeaderTintSeed(day);
      var color = kDateHeaderTintPalette[index].withValues(
        alpha: kDateHeaderTintAlpha,
      );
      if (previous != null && color == previous) {
        index = (index + 1) % kDateHeaderTintPalette.length;
        color = kDateHeaderTintPalette[index].withValues(
          alpha: kDateHeaderTintAlpha,
        );
      }
      return color;
  }
}

/// 日期条背景色全局配置，持久化到 SharedPreferences。
final dateHeaderTintProvider =
    NotifierProvider<DateHeaderTintNotifier, DateHeaderTintSetting>(
      DateHeaderTintNotifier.new,
    );

class DateHeaderTintNotifier extends Notifier<DateHeaderTintSetting> {
  static const _modeKey = 'ui_date_header_tint_mode';
  static const _colorKey = 'ui_date_header_tint_color';

  static SharedPreferences? _prefsCache;

  /// main 启动时调用，预热 SharedPreferences 缓存（build 需要同步读取）。
  static Future<void> init() async {
    _prefsCache = await SharedPreferences.getInstance();
  }

  @override
  DateHeaderTintSetting build() {
    final rawColor = _prefsCache?.getInt(_colorKey);
    return DateHeaderTintSetting(
      mode: DateHeaderTintMode.fromName(_prefsCache?.getString(_modeKey)),
      customColor: rawColor == null ? null : Color(rawColor),
    );
  }

  Future<void> setMode(DateHeaderTintMode mode) async {
    if (state.mode == mode) return;
    state = state.copyWith(mode: mode);
    await _persist();
  }

  /// 选定自定义色：同时切到自定义色模式并记住颜色。
  Future<void> setCustomColor(Color color) async {
    state = state.copyWith(mode: DateHeaderTintMode.custom, customColor: color);
    await _persist();
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    _prefsCache = prefs;
    await prefs.setString(_modeKey, state.mode.name);
    final color = state.customColor;
    if (color != null) await prefs.setInt(_colorKey, color.toARGB32());
  }
}
