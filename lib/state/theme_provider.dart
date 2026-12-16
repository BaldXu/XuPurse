import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'icon_pack_provider.dart';

/// 卡片样式风格。
enum XpCardStyle { filled, outlined, elevated }

/// 主题定义:颜色(seed/背景/卡片)+ 可选定制维度(字体/卡片样式/动画)+
/// 完整外观(图标包/磨砂玻璃/转场动效)。
///
/// - 暗色模式是独立预设主题(preset_dark),系统暗色开关 = 切换到它;
///   用户自定义主题仅在浅色模式下生效,不参与暗色。
/// - 持久化 JSON 带 `v` 版本号:旧格式(无 v)按 v1 读取,新字段全部取默认,
///   用户已建主题无损迁移。
class AppTheme {
  const AppTheme({
    required this.id,
    required this.name,
    required this.seedColor,
    this.background,
    this.cardColor,
    this.sheetColor,
    this.fontFamily,
    this.fontScale = 1.0,
    this.cardStyle = XpCardStyle.filled,
    this.cardRadius,
    this.iconPack,
    this.frosted,
    this.transitionBlur,
    this.isDark = false,
  });

  final String id;
  final String name;
  final Color seedColor;
  final Color? background; // 页面背景覆盖(浅色)
  final Color? cardColor; // 卡片背景覆盖(浅色)
  final Color? sheetColor; // 弹窗背景覆盖(浅色；配置弹窗磨砂开启时固定为白色)

  /// 系统字体名(null = 平台默认);仅支持系统已装字体,不做字体文件导入。
  final String? fontFamily;

  /// 字号缩放(0.85 / 1.0 / 1.15)。
  final double fontScale;

  /// 卡片统一样式。
  final XpCardStyle cardStyle;

  /// 卡片圆角覆盖(null = 跟随 token 默认 12)。
  final double? cardRadius;

  /// 图标包覆盖(null = 跟随全局默认,见 [iconPackProvider])。
  /// 用户自建主题在此显式保存;内置预设为 null,恒跟随全局兜底值。
  final IconPack? iconPack;

  /// 磨砂玻璃覆盖(null = 跟随全局默认,见 [frostedGlassProvider])。
  final FrostedState? frosted;

  /// 转场实时模糊开关覆盖(null = 跟随全局默认,见 [transitionBlurProvider])。
  final bool? transitionBlur;

  /// 是否为暗色主题(暗色预设专用标记)。
  final bool isDark;

  /// 内置预设主题不可删除;用户自建主题 id 以 `user_` 开头。
  bool get isPreset => id.startsWith('preset_');

  static Color _color(String hex) {
    // 必须按 16 进制解析：缺 radix 会把 '#123456' 当十进制(123456=0x1E240)，
    // 导致重启后主题/背景/卡色全部错乱甚至回退默认色。
    final v = int.tryParse(hex.replaceFirst('#', ''), radix: 16);
    return Color(0xFF000000 | (v ?? 0xFF002FA7));
  }

  static String _hex(Color c) =>
      '#${c.toARGB32().toRadixString(16).substring(2).toUpperCase()}';

  static XpCardStyle _cardStyleOf(String? s) => XpCardStyle.values.firstWhere(
    (e) => e.name == s,
    orElse: () => XpCardStyle.filled,
  );

  Map<String, Object?> toJson() => {
    'v': 4,
    'id': id,
    'name': name,
    'seedColor': _hex(seedColor),
    if (background != null) 'background': _hex(background!),
    if (cardColor != null) 'cardColor': _hex(cardColor!),
    if (sheetColor != null) 'sheetColor': _hex(sheetColor!),
    if (fontFamily != null) 'fontFamily': fontFamily,
    if (fontScale != 1.0) 'fontScale': fontScale,
    if (cardStyle != XpCardStyle.filled) 'cardStyle': cardStyle.name,
    if (cardRadius != null) 'cardRadius': cardRadius,
    if (iconPack != null) 'iconPack': iconPack!.name,
    if (frosted != null)
      'frosted': {
        'enabled': frosted!.enabled,
        'appBar': frosted!.appBar,
        'card': frosted!.card,
        'sheet': frosted!.sheet,
      },
    if (transitionBlur != null) 'transitionBlur': transitionBlur,
    if (isDark) 'isDark': true,
  };

  /// 兼容 v1(无 v 字段,仅三色)、v2、v3(含弹窗背景色)与 v4(含图标/磨砂/
  /// 转场)格式;缺失字段取默认。
  static AppTheme fromJson(Map<String, Object?> json) => AppTheme(
    id: json['id'] as String,
    name: json['name'] as String,
    seedColor: _color(json['seedColor'] as String),
    background: json['background'] == null
        ? null
        : _color(json['background'] as String),
    cardColor: json['cardColor'] == null
        ? null
        : _color(json['cardColor'] as String),
    sheetColor: json['sheetColor'] == null
        ? null
        : _color(json['sheetColor'] as String),
    fontFamily: json['fontFamily'] as String?,
    fontScale: (json['fontScale'] as num?)?.toDouble() ?? 1.0,
    cardStyle: _cardStyleOf(json['cardStyle'] as String?),
    cardRadius: (json['cardRadius'] as num?)?.toDouble(),
    iconPack: json['iconPack'] == null
        ? null
        : IconPack.fromName(json['iconPack'] as String),
    frosted: _frostedOf(json['frosted']),
    transitionBlur: json['transitionBlur'] as bool?,
    isDark: json['isDark'] as bool? ?? false,
  );

  /// 解析嵌套磨砂对象;结构异常时返回 null(跟随全局默认,不阻断加载)。
  static FrostedState? _frostedOf(Object? raw) {
    if (raw is! Map) return null;
    try {
      final m = raw.cast<String, Object?>();
      return FrostedState(
        enabled: m['enabled'] as bool? ?? false,
        appBar: m['appBar'] as bool? ?? true,
        card: m['card'] as bool? ?? false,
        sheet: m['sheet'] as bool? ?? false,
      );
    } catch (_) {
      return null;
    }
  }

  AppTheme copyWith({
    String? name,
    Color? seedColor,
    Color? background,
    bool clearBackground = false,
    Color? cardColor,
    bool clearCardColor = false,
    Color? sheetColor,
    bool clearSheetColor = false,
    String? fontFamily,
    bool clearFontFamily = false,
    double? fontScale,
    XpCardStyle? cardStyle,
    double? cardRadius,
    bool clearCardRadius = false,
    IconPack? iconPack,
    bool clearIconPack = false,
    FrostedState? frosted,
    bool clearFrosted = false,
    bool? transitionBlur,
    bool clearTransitionBlur = false,
  }) => AppTheme(
    id: id,
    name: name ?? this.name,
    seedColor: seedColor ?? this.seedColor,
    background: clearBackground ? null : (background ?? this.background),
    cardColor: clearCardColor ? null : (cardColor ?? this.cardColor),
    sheetColor: clearSheetColor ? null : (sheetColor ?? this.sheetColor),
    fontFamily: clearFontFamily ? null : (fontFamily ?? this.fontFamily),
    fontScale: fontScale ?? this.fontScale,
    cardStyle: cardStyle ?? this.cardStyle,
    cardRadius: clearCardRadius ? null : (cardRadius ?? this.cardRadius),
    iconPack: clearIconPack ? null : (iconPack ?? this.iconPack),
    frosted: clearFrosted ? null : (frosted ?? this.frosted),
    transitionBlur: clearTransitionBlur
        ? null
        : (transitionBlur ?? this.transitionBlur),
    isDark: isDark,
  );
}

/// 暗色主题预设(独立于用户自定义体系;系统暗色开关即切换到它)。
/// fromSeed 暗色派生自动提亮 primary、中性色带蓝灰调(深灰蓝背景),
/// 避免纯黑背景,符合设计稿要求；卡片样式/圆角与默认主题浅色保持一致。
const darkThemePreset = AppTheme(
  id: 'preset_dark',
  name: '暗色',
  seedColor: Color(0xFF002FA7),
  cardStyle: XpCardStyle.elevated,
  cardRadius: 21,
  isDark: true,
);

/// 内置预设主题（不可删除）：唯一预设「默认主题」。
/// 浅色模式配色：主题色 #5E91FB、页面背景 #EDEDED、卡片/弹窗纯白；
/// 浅色与深色统一使用浮起卡片样式 + 21 圆角。
///
/// 命名说明：它同时是「默认主题」和「暗色主题」的浅色形态——暗色不再是独立可选
/// 预设，而是同一套默认主题的一种颜色状态（见 [ThemeBrightnessMode]）。
const presetThemes = <AppTheme>[
  AppTheme(
    id: 'preset_klein',
    name: '默认主题',
    seedColor: Color(0xFF5E91FB),
    background: Color(0xFFEDEDED), // 页面背景
    cardColor: Color(0xFFFFFFFF), // 白色卡片背景
    sheetColor: Color(0xFFFFFFFF), // 白色弹窗背景
    cardStyle: XpCardStyle.elevated,
    cardRadius: 21,
  ),
];

/// 默认主题的「颜色切换」三种状态。
///
/// - [system]：跟随系统（默认）
/// - [light]：始终浅色
/// - [dark]：始终深色
///
/// 只对默认主题有意义；用户自建主题沿用「浅色设计 + 系统深色时切暗色」的旧行为。
enum ThemeBrightnessMode {
  system('跟随系统'),
  light('浅色'),
  dark('深色');

  const ThemeBrightnessMode(this.label);

  final String label;

  static ThemeBrightnessMode fromName(String? name) =>
      ThemeBrightnessMode.values.firstWhere(
        (e) => e.name == name,
        orElse: () => ThemeBrightnessMode.system,
      );
}

/// 主题状态：当前主题 id + 用户自建主题列表 + 默认主题的颜色状态（预设固定内置）。
class ThemeState {
  const ThemeState({
    required this.currentId,
    required this.userThemes,
    this.brightnessMode = ThemeBrightnessMode.system,
  });

  final String currentId;
  final List<AppTheme> userThemes;

  /// 默认主题的颜色状态（跟随系统/浅色/深色）。
  final ThemeBrightnessMode brightnessMode;

  /// 全部可选主题（默认主题 + 用户自建；暗色已并入默认主题，不再单列）。
  List<AppTheme> get allThemes => [...presetThemes, ...userThemes];

  AppTheme get current => allThemes.firstWhere(
    (t) => t.id == currentId,
    orElse: () => presetThemes.first,
  );
}

/// 主题状态（当前主题 + 用户自建列表），持久化到 SharedPreferences。
final themeProvider = NotifierProvider<ThemeNotifier, ThemeState>(
  ThemeNotifier.new,
);

/// 系统深色模式状态：只在变化时更新，供「跟随系统」实时联动。
///
/// 不能像旧实现那样在 Provider 里直接读一次 `platformBrightness`——那样系统
/// 切换深色时不会重建，App 要等下次别的原因重建才跟上（甚至一直不跟）。
class PlatformBrightnessNotifier extends Notifier<Brightness> {
  @override
  Brightness build() {
    final observer = _BrightnessObserver((next) {
      if (next != state) state = next;
    });
    WidgetsBinding.instance.addObserver(observer);
    ref.onDispose(() => WidgetsBinding.instance.removeObserver(observer));
    return WidgetsBinding.instance.platformDispatcher.platformBrightness;
  }
}

final platformBrightnessProvider =
    NotifierProvider<PlatformBrightnessNotifier, Brightness>(
      PlatformBrightnessNotifier.new,
    );

class _BrightnessObserver with WidgetsBindingObserver {
  _BrightnessObserver(this.onChanged);

  final ValueChanged<Brightness> onChanged;

  @override
  void didChangePlatformBrightness() {
    onChanged(WidgetsBinding.instance.platformDispatcher.platformBrightness);
  }
}

/// 当前生效的亮度。
///
/// - 默认主题：由「颜色切换」决定（跟随系统/浅色/深色）；
/// - 用户自建主题：沿用旧行为——浅色设计，系统深色时切到暗色主题。
final resolvedBrightnessProvider = Provider<Brightness>((ref) {
  final state = ref.watch(themeProvider);
  final platformBrightness = ref.watch(platformBrightnessProvider);
  if (state.current.isPreset) {
    return switch (state.brightnessMode) {
      ThemeBrightnessMode.light => Brightness.light,
      ThemeBrightnessMode.dark => Brightness.dark,
      ThemeBrightnessMode.system => platformBrightness,
    };
  }
  return platformBrightness;
});

/// 当前生效主题（带亮度解析：深色时返回暗色主题的配置）。
final currentThemeProvider = Provider<AppTheme>((ref) {
  final dark = ref.watch(resolvedBrightnessProvider) == Brightness.dark;
  if (dark) return darkThemePreset;
  return ref.watch(themeProvider).current;
});

/// 当前生效图标包：主题级覆盖 > 全局兜底。
///
/// UI 层统一通过 [AppIcon] 消费；切换主题即整套切换图标风格。
/// 定义在本文件以复用 [currentThemeProvider]，避免与
/// icon_pack_provider.dart 形成循环 import。
final iconPackProvider = Provider<IconPack>((ref) {
  final iconPack = ref.watch(currentThemeProvider).iconPack;
  if (iconPack != null) return iconPack;
  return ref.watch(legacyIconPackProvider);
});

class ThemeNotifier extends Notifier<ThemeState> {
  static const _currentKey = 'theme_current_id';
  static const _userThemesKey = 'theme_user_themes';
  static const _brightnessModeKey = 'theme_brightness_mode';

  static SharedPreferences? _prefsCache;

  /// main 启动时调用，预热 SharedPreferences 缓存（build 需要同步读取）。
  static Future<void> init() async {
    _prefsCache = await SharedPreferences.getInstance();
  }

  @override
  ThemeState build() {
    final userThemes = _loadUserThemes();
    final currentId = _prefsCache?.getString(_currentKey);
    final valid = [
      ...presetThemes,
      ...userThemes,
    ].any((t) => t.id == currentId);
    return ThemeState(
      currentId: valid ? currentId! : presetThemes.first.id,
      userThemes: userThemes,
      brightnessMode: ThemeBrightnessMode.fromName(
        _prefsCache?.getString(_brightnessModeKey),
      ),
    );
  }

  List<AppTheme> _loadUserThemes() {
    final raw = _prefsCache?.getString(_userThemesKey);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return [
        // 读取时兜底:历史版本允许保存过深背景/卡色(浅色主题渲染会文字全糊),
        // 加载时把过深色置 null 回退默认,与保存时校验形成双保险。
        for (final e in list)
          _sanitizeTheme(AppTheme.fromJson((e as Map).cast<String, Object?>())),
      ];
    } catch (_) {
      return const [];
    }
  }

  /// 浅色主题的背景/卡色/弹窗色亮度兜底:亮度 < 0.15(近黑)视为脏数据置 null。
  /// seedColor 不校验(主题色允许深色,如克莱因蓝)。
  static AppTheme _sanitizeTheme(AppTheme theme) {
    final bgOk =
        theme.background == null ||
        theme.background!.computeLuminance() >= 0.15;
    final cardOk =
        theme.cardColor == null || theme.cardColor!.computeLuminance() >= 0.15;
    final sheetOk =
        theme.sheetColor == null ||
        theme.sheetColor!.computeLuminance() >= 0.15;
    if (bgOk && cardOk && sheetOk) return theme;
    return AppTheme(
      id: theme.id,
      name: theme.name,
      seedColor: theme.seedColor,
      background: bgOk ? theme.background : null,
      cardColor: cardOk ? theme.cardColor : null,
      sheetColor: sheetOk ? theme.sheetColor : null,
      fontFamily: theme.fontFamily,
      fontScale: theme.fontScale,
      cardStyle: theme.cardStyle,
      cardRadius: theme.cardRadius,
      // v4 主题级覆盖必须原样保留，否则亮度兜底会静默重置它们。
      iconPack: theme.iconPack,
      frosted: theme.frosted,
      transitionBlur: theme.transitionBlur,
      isDark: theme.isDark,
    );
  }

  Future<void> _persist(ThemeState next) {
    // 串行化落盘：连续操作按调用顺序写入，避免并发写交错导致磁盘态不一致
    // （内存态已即时更新，磁盘只保证最终一致）。
    final run = _pendingPersist.then((_) async {
      final prefs = await SharedPreferences.getInstance();
      _prefsCache = prefs;
      await prefs.setString(_currentKey, next.currentId);
      await prefs.setString(_brightnessModeKey, next.brightnessMode.name);
      await prefs.setString(
        _userThemesKey,
        jsonEncode([for (final t in next.userThemes) t.toJson()]),
      );
    });
    // 返回值同样吞掉异常：内存态始终是权威状态，落盘失败由下一次
    // 落盘自动带上当前内存态重试，调用方（保存/离开）不应被中断。
    // 至少记录日志，避免「已保存」与实际未落盘完全静默。
    final safe = run.catchError((Object e) {
      debugPrint('主题持久化失败（内存态保留，下次落盘自动重试）: $e');
    });
    _pendingPersist = safe;
    return safe;
  }

  Future<void> _pendingPersist = Future<void>.value();

  /// 生成新状态：未显式指定的字段沿用当前值。
  /// 统一走这里，避免各处 ThemeState(...) 漏传 brightnessMode 时被静默重置
  /// 回「默认」（切个主题就把颜色切换设置清掉的坑）。
  ThemeState _next({
    String? currentId,
    List<AppTheme>? userThemes,
    ThemeBrightnessMode? brightnessMode,
  }) => ThemeState(
    currentId: currentId ?? state.currentId,
    userThemes: userThemes ?? state.userThemes,
    brightnessMode: brightnessMode ?? state.brightnessMode,
  );

  /// 切换默认主题的颜色状态（默认/深色/跟随系统）并持久化。
  Future<void> setBrightnessMode(ThemeBrightnessMode mode) async {
    if (state.brightnessMode == mode) return;
    final next = _next(brightnessMode: mode);
    state = next;
    await _persist(next);
  }

  /// 仅更新内存态、不落盘（主题页「预览」模式用，保存时统一 flushPersist）。
  void setBrightnessModeSilent(ThemeBrightnessMode mode) {
    if (state.brightnessMode == mode) return;
    state = _next(brightnessMode: mode);
  }

  /// 选择并应用主题。实际生效的亮度由「颜色切换」/系统深色决定
  /// (见 [resolvedBrightnessProvider])。
  Future<void> select(String id) async {
    if (state.currentId == id) return;
    final next = _next(currentId: id);
    // 先同步赋内存态再持久化：连续快速操作不会基于旧 state 计算丢失更新。
    state = next;
    await _persist(next);
  }

  /// 仅更新内存态、不落盘（主题页「预览」模式用，保存时统一 flushPersist）。
  void selectSilent(String id) {
    if (state.currentId == id) return;
    state = _next(currentId: id);
  }

  /// 新增用户自建主题并应用（成为当前主题）。
  Future<void> addUserTheme(AppTheme theme) async {
    final next = _next(
      currentId: theme.id,
      userThemes: [...state.userThemes, theme],
    );
    state = next;
    await _persist(next);
  }

  /// 仅更新内存态、不落盘（主题页「预览」模式用）。
  void addUserThemeSilent(AppTheme theme) {
    state = _next(
      currentId: theme.id,
      userThemes: [...state.userThemes, theme],
    );
  }

  /// 删除用户自建主题；内置预设或当前使用中的主题不可删，返回是否删除成功。
  Future<bool> deleteUserTheme(String id) async {
    if (!state.userThemes.any((t) => t.id == id)) return false; // 内置预设
    if (state.currentId == id) return false; // 当前使用中
    final next = _next(
      userThemes: state.userThemes.where((t) => t.id != id).toList(),
    );
    state = next;
    await _persist(next);
    return true;
  }

  /// 仅更新内存态、不落盘（主题页「预览」模式用）。
  bool deleteUserThemeSilent(String id) {
    if (!state.userThemes.any((t) => t.id == id)) return false; // 内置预设
    if (state.currentId == id) return false; // 当前使用中
    state = _next(
      userThemes: state.userThemes.where((t) => t.id != id).toList(),
    );
    return true;
  }

  /// 更新当前主题的定制维度(字体/卡片样式/动画)并持久化。
  /// 仅用户自建主题可改;预设主题不可变,返回是否成功。
  Future<bool> updateCurrentTheme(AppTheme updated) async {
    if (updated.isPreset) return false;
    final next = _next(
      userThemes: [
        for (final t in state.userThemes)
          if (t.id == updated.id) updated else t,
      ],
    );
    state = next;
    await _persist(next);
    return true;
  }

  /// 仅更新内存态、不落盘（滑动条拖动等高频预览场景用）。
  ///
  /// 拖动过程每 tick 只改内存驱动实时预览，拖动结束由 [flushPersist]
  /// 一次性落盘，避免几十次全量序列化 + SharedPreferences 写入。
  /// 注意：后续任何落盘操作（updateCurrentTheme 等）都会带上本次内存态，
  /// 因此唯一需要在「无其他落盘操作」时手动 flush 的路径是离开页面。
  void updateCurrentThemeSilent(AppTheme updated) {
    if (updated.isPreset) return;
    state = _next(
      userThemes: [
        for (final t in state.userThemes)
          if (t.id == updated.id) updated else t,
      ],
    );
  }

  /// 把当前内存态落盘（配合 [updateCurrentThemeSilent] 使用）。
  Future<void> flushPersist() => _persist(state);

  /// 设置当前主题的图标包（仅用户自建主题可改）。
  Future<bool> setIconPack(IconPack pack) async {
    final cur = state.current;
    if (cur.isPreset) return false;
    return updateCurrentTheme(cur.copyWith(iconPack: pack));
  }

  /// 仅更新内存态、不落盘（主题页「预览」模式用，图标子页「确认」返回后
  /// 由主题页「保存」统一落盘）。
  bool setIconPackSilent(IconPack pack) {
    final cur = state.current;
    if (cur.isPreset) return false;
    updateCurrentThemeSilent(cur.copyWith(iconPack: pack));
    return true;
  }

  /// 设置当前主题的磨砂玻璃配置（仅用户自建主题可改）。
  Future<bool> setFrosted(FrostedState frosted) async {
    final cur = state.current;
    if (cur.isPreset) return false;
    return updateCurrentTheme(cur.copyWith(frosted: frosted));
  }

  /// 设置当前主题的转场实时模糊开关（仅用户自建主题可改）。
  Future<bool> setTransitionBlur(bool value) async {
    final cur = state.current;
    if (cur.isPreset) return false;
    return updateCurrentTheme(cur.copyWith(transitionBlur: value));
  }
}

/// 磨砂玻璃配置（独立于具体主题）：
/// 总开关 + 三个子项——标题栏/导航栏磨砂、卡片磨砂、配置弹窗磨砂。
///
/// 历史版本只有单个总开关（即现在的 [enabled]），迁移时
/// 子项默认 appBar=true、card=false、sheet=false，保持旧行为不变。
class FrostedState {
  const FrostedState({
    required this.enabled,
    required this.appBar,
    required this.card,
    required this.sheet,
  });

  /// 磨砂总开关：关掉后所有子项全部失效。
  final bool enabled;

  /// 子项 1：标题栏 / 导航栏磨砂（AppBar 与一级页底部导航栏的白色高斯模糊）。
  final bool appBar;

  /// 子项 2：卡片磨砂（卡片表面真实高斯模糊，σ10 / α0.55，见 XpCard.frost*）。
  final bool card;

  /// 子项 3：配置弹窗磨砂（底部配置弹窗表面白色磨砂，σ10 / α0.7）。
  final bool sheet;

  /// 标题栏/导航栏磨砂是否实际生效。
  bool get barsOn => enabled && appBar;

  /// 卡片磨砂是否实际生效。
  ///
  /// Release 强制关闭：卡片磨砂的真实模糊快照（BackdropFilter 对未就绪
  /// 图层 readback）存在闪灰黑问题，正式版不开放该效果；
  /// debug/profile 保留以便排查（设置页开关同步隐藏）。
  bool get cardsOn => !kReleaseMode && enabled && card;

  /// 配置弹窗磨砂是否实际生效。
  bool get sheetOn => enabled && sheet;
}

/// 磨砂玻璃全局兜底配置，持久化到 SharedPreferences。
///
/// 仅当当前主题未配置磨砂(内置预设恒为 null)时生效，作为迁移/默认值兜底；
/// 用户自建主题的磨砂以 [AppTheme.frosted] 为准。
final legacyFrostedGlassProvider =
    NotifierProvider<FrostedGlassNotifier, FrostedState>(
      FrostedGlassNotifier.new,
    );

/// 当前生效磨砂玻璃配置：主题级覆盖 > 全局兜底。
///
/// 消费端(栏/卡/弹窗)全部经本 provider 读取，切换主题即整套切换磨砂外观。
final frostedGlassProvider = Provider<FrostedState>((ref) {
  final frosted = ref.watch(currentThemeProvider).frosted;
  if (frosted != null) return frosted;
  return ref.watch(legacyFrostedGlassProvider);
});

class FrostedGlassNotifier extends Notifier<FrostedState> {
  /// 旧版总开关 key（迁移：写入/读取仍用它表示 enabled）。
  static const _key = 'ui_frosted_glass';
  static const _keyAppBar = 'ui_frosted_appbar';
  static const _keyCard = 'ui_frosted_card';
  static const _keySheet = 'ui_frosted_sheet';

  static SharedPreferences? _prefsCache;

  /// main 启动时调用，预热 SharedPreferences 缓存（build 需要同步读取）。
  static Future<void> init() async {
    _prefsCache = await SharedPreferences.getInstance();
  }

  @override
  FrostedState build() => FrostedState(
    // 默认关闭磨砂：当前磨砂方案（BackdropFilter 快照）在目标设备存在
    // 闪黑/磨砂不可见问题，未稳定前默认不启用，用户可在设置中手动打开。
    enabled: _prefsCache?.getBool(_key) ?? false,
    appBar: _prefsCache?.getBool(_keyAppBar) ?? true,
    card: _prefsCache?.getBool(_keyCard) ?? false,
    sheet: _prefsCache?.getBool(_keySheet) ?? false,
  );

  Future<void> _persist(FrostedState next) async {
    final prefs = await SharedPreferences.getInstance();
    _prefsCache = prefs;
    await prefs.setBool(_key, next.enabled);
    await prefs.setBool(_keyAppBar, next.appBar);
    await prefs.setBool(_keyCard, next.card);
    await prefs.setBool(_keySheet, next.sheet);
  }

  Future<void> setEnabled(bool value) async {
    if (state.enabled == value) return;
    final next = FrostedState(
      enabled: value,
      appBar: state.appBar,
      card: state.card,
      sheet: state.sheet,
    );
    // 先同步赋内存态再持久化，避免连续快速操作基于旧 state 丢失更新。
    state = next;
    await _persist(next);
  }

  Future<void> setAppBar(bool value) async {
    if (state.appBar == value) return;
    final next = FrostedState(
      enabled: state.enabled,
      appBar: value,
      card: state.card,
      sheet: state.sheet,
    );
    state = next;
    await _persist(next);
  }

  Future<void> setCard(bool value) async {
    if (state.card == value) return;
    final next = FrostedState(
      enabled: state.enabled,
      appBar: state.appBar,
      card: value,
      sheet: state.sheet,
    );
    state = next;
    await _persist(next);
  }

  Future<void> setSheet(bool value) async {
    if (state.sheet == value) return;
    final next = FrostedState(
      enabled: state.enabled,
      appBar: state.appBar,
      card: state.card,
      sheet: value,
    );
    state = next;
    await _persist(next);
  }
}

/// 实时模糊动效全局兜底开关：页面转场时旧页后退的实时高斯模糊
/// （design_tokens [XpMotion.pageExitBlur]，默认 3）。
///
/// 默认开启。关闭后转场退化为纯位移 + 缩放 + 变暗（pageExitBlur 有效值
/// 归零），不再逐帧重算模糊快照，低端机 / 省电场景可选。
/// 用户自建主题的转场开关以 [AppTheme.transitionBlur] 为准（null 时
/// 兜底回本全局值，内置预设恒走兜底）。
final legacyTransitionBlurProvider =
    NotifierProvider<TransitionBlurNotifier, bool>(TransitionBlurNotifier.new);

/// 当前生效实时模糊开关：主题级覆盖 > 全局兜底。
final transitionBlurProvider = Provider<bool>((ref) {
  final blur = ref.watch(currentThemeProvider).transitionBlur;
  if (blur != null) return blur;
  return ref.watch(legacyTransitionBlurProvider);
});

class TransitionBlurNotifier extends Notifier<bool> {
  static const _key = 'ui_transition_blur';

  static SharedPreferences? _prefsCache;

  /// main 启动时调用，预热 SharedPreferences 缓存（build 需要同步读取）。
  static Future<void> init() async {
    _prefsCache = await SharedPreferences.getInstance();
  }

  @override
  bool build() => _prefsCache?.getBool(_key) ?? true;

  Future<void> set(bool value) async {
    if (state == value) return;
    // 先同步赋内存态再持久化，避免连续快速操作丢失更新。
    state = value;
    final prefs = await SharedPreferences.getInstance();
    _prefsCache = prefs;
    await prefs.setBool(_key, value);
  }
}
