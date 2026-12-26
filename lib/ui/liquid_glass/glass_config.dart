import 'dart:math' as math;

import 'package:flutter/foundation.dart';

/// 底部导航栏的形态。
enum GlassNavStyle {
  /// 悬浮胶囊（液态玻璃）。
  floating('悬浮导航栏'),

  /// 原来的横条底部导航栏。
  classic('横条导航栏');

  const GlassNavStyle(this.label);

  final String label;
}

/// 悬浮导航栏的玻璃质感：对应 `liquid_glass_widgets` 的磨砂（默认 iOS 27
/// 材质）与清透（`LiquidGlassSettings.clear`）两种预设。
enum NavGlassMaterial {
  /// 磨砂玻璃：带白雾与 frost 的默认 iOS 27 玻璃。
  frosted('磨砂玻璃'),

  /// 清透玻璃：无 frost、bodyMode clear、偏折射的清澈玻璃。
  clear('清透玻璃');

  const NavGlassMaterial(this.label);

  final String label;
}

/// 液态玻璃的统一配置（全局单份，持久化到 SharedPreferences）。
///
/// 悬浮导航栏现在由 `liquid_glass_widgets` 的 `GlassTabBar.bottom` 渲染，
/// [navBlur] / [navChromaticAberration] / [navLightAngle] /
/// [navRefractiveIndex] / [navWhiten] 是映射到该组件 `LiquidGlassSettings`
/// 的五个用户可调参数，只在导航栏液态玻璃开启时生效。
///
/// 保留下来的材质参数（[blur]、[tint]、[refraction] 等）仍供顶部标题栏
/// 与卡片的玻璃表面使用。
@immutable
class GlassConfig {
  const GlassConfig({
    this.enabled = true,
    this.navStyle = GlassNavStyle.floating,
    this.navGlassMaterial = NavGlassMaterial.frosted,
    this.navBlur = 0.6,
    this.navChromaticAberration = 0.1, // 拉满（滑块上限）
    this.navLightAngle = math.pi / 2,
    this.navRefractiveIndex = 2.0, // 拉满（滑块上限）
    this.navWhiten = 0.0,
    this.blur = 30,
    this.tint = 0.08,
    this.refraction = 0.50,
    this.dispersion = 0.25,
    this.surfaceProfile = 0,
    this.surfaceReflection = 0.55,
    this.reflectionRange = 0.55,
    this.appBarGlass = false,
    this.cardGlass = false,
    this.switchGlass = true,
    this.segmentedGlass = true,
    this.menuGlass = true,
    this.toastGlass = true,
    this.sliderGlass = true,
  });

  /// 默认值：悬浮胶囊 + 默认材质，浅色 UI 下白雾不重。
  static const GlassConfig defaults = GlassConfig();

  /// 用户可见的折射强度是 0..1，代码层实际上限是 150%。
  static const double refractionCap = 1.5;

  /// 用户可见的色散强度是 0..1，代码层实际上限是 200%。
  static const double dispersionCap = 2.0;

  /// 边缘高光固定值。
  static const double edgeHighlight = 0.70;

  final bool enabled;
  final GlassNavStyle navStyle;

  /// 导航栏玻璃质感：磨砂 / 清透。
  final NavGlassMaterial navGlassMaterial;

  /// 导航栏玻璃的模糊半径（映射 `LiquidGlassSettings.blur`）。
  final double navBlur;

  /// 导航栏玻璃的色差程度（映射 `LiquidGlassSettings.chromaticAberration`）。
  final double navChromaticAberration;

  /// 导航栏玻璃的光照角度，弧度（映射 `LiquidGlassSettings.lightAngle`）。
  final double navLightAngle;

  /// 导航栏玻璃的折射率（映射 `LiquidGlassSettings.refractiveIndex`）。
  final double navRefractiveIndex;

  /// 导航栏玻璃的偏白程度（映射 `LiquidGlassSettings.whitenStrength`）。
  final double navWhiten;

  /// 背景模糊半径（dp）。
  final double blur;

  /// 表面白雾不透明度（0 = 全透明玻璃）。
  final double tint;

  /// 折射强度（用户可见 0..1，代码层按 [refractionCap] 放大）。
  final double refraction;

  /// 色散强度（用户可见 0..1，代码层按 [dispersionCap] 放大）。
  final double dispersion;

  /// 球体受平面挤压的程度（0..100）。
  final double surfaceProfile;

  /// 表面反射强度（0..1）。
  final double surfaceReflection;

  /// 表面反射范围（0..1）：越大反射越往平台内侧铺开。
  final double reflectionRange;

  /// 顶部标题栏是否使用液态玻璃。
  final bool appBarGlass;

  /// 卡片是否使用液态玻璃。
  final bool cardGlass;

  /// 设置里的开关是否使用液态玻璃（关 = 降级成纯磨砂）。
  final bool switchGlass;

  /// 分段选择器（全部 / 支出 / 收入 这类滑块单选栏）是否使用液态玻璃。
  final bool segmentedGlass;

  /// 下拉选择菜单是否使用液态玻璃（关 = 不透明纯色面板，保留形变动画）。
  final bool menuGlass;

  /// 底部提示条（toast）是否使用液态玻璃。
  final bool toastGlass;

  /// 滑动选择条（slider）是否使用液态玻璃。
  final bool sliderGlass;

  /// 底栏/标题栏的实际折射强度（0..1.5）。
  double get refractionStrength => refraction * refractionCap;

  /// 底栏/标题栏的实际色散强度（0..2）。
  double get dispersionStrength => dispersion * dispersionCap;

  GlassConfig copyWith({
    bool? enabled,
    GlassNavStyle? navStyle,
    NavGlassMaterial? navGlassMaterial,
    double? navBlur,
    double? navChromaticAberration,
    double? navLightAngle,
    double? navRefractiveIndex,
    double? navWhiten,
    double? blur,
    double? tint,
    double? refraction,
    double? dispersion,
    double? surfaceProfile,
    double? surfaceReflection,
    double? reflectionRange,
    bool? appBarGlass,
    bool? cardGlass,
    bool? switchGlass,
    bool? segmentedGlass,
    bool? menuGlass,
    bool? toastGlass,
    bool? sliderGlass,
  }) {
    return GlassConfig(
      enabled: enabled ?? this.enabled,
      navStyle: navStyle ?? this.navStyle,
      navGlassMaterial: navGlassMaterial ?? this.navGlassMaterial,
      navBlur: navBlur ?? this.navBlur,
      navChromaticAberration:
          navChromaticAberration ?? this.navChromaticAberration,
      navLightAngle: navLightAngle ?? this.navLightAngle,
      navRefractiveIndex: navRefractiveIndex ?? this.navRefractiveIndex,
      navWhiten: navWhiten ?? this.navWhiten,
      blur: blur ?? this.blur,
      tint: tint ?? this.tint,
      refraction: refraction ?? this.refraction,
      dispersion: dispersion ?? this.dispersion,
      surfaceProfile: surfaceProfile ?? this.surfaceProfile,
      surfaceReflection: surfaceReflection ?? this.surfaceReflection,
      reflectionRange: reflectionRange ?? this.reflectionRange,
      appBarGlass: appBarGlass ?? this.appBarGlass,
      cardGlass: cardGlass ?? this.cardGlass,
      switchGlass: switchGlass ?? this.switchGlass,
      segmentedGlass: segmentedGlass ?? this.segmentedGlass,
      menuGlass: menuGlass ?? this.menuGlass,
      toastGlass: toastGlass ?? this.toastGlass,
      sliderGlass: sliderGlass ?? this.sliderGlass,
    );
  }

  Map<String, Object?> toJson() => {
    'enabled': enabled,
    'navStyle': navStyle.name,
    'navGlassMaterial': navGlassMaterial.name,
    'navBlur': navBlur,
    'navChromaticAberration': navChromaticAberration,
    'navLightAngle': navLightAngle,
    'navRefractiveIndex': navRefractiveIndex,
    'navWhiten': navWhiten,
    'blur': blur,
    'tint': tint,
    'refraction': refraction,
    'dispersion': dispersion,
    'surfaceProfile': surfaceProfile,
    'surfaceReflection': surfaceReflection,
    'reflectionRange': reflectionRange,
    'appBarGlass': appBarGlass,
    'cardGlass': cardGlass,
    'switchGlass': switchGlass,
    'segmentedGlass': segmentedGlass,
    'menuGlass': menuGlass,
    'toastGlass': toastGlass,
    'sliderGlass': sliderGlass,
  };

  static GlassConfig fromJson(Map<String, Object?> json) {
    double number(String key, double fallback) {
      final value = json[key];
      return value is num && value.isFinite ? value.toDouble() : fallback;
    }

    return GlassConfig(
      enabled: json['enabled'] as bool? ?? defaults.enabled,
      navStyle: GlassNavStyle.values.firstWhere(
        (item) => item.name == json['navStyle'],
        orElse: () => defaults.navStyle,
      ),
      navGlassMaterial: NavGlassMaterial.values.firstWhere(
        (item) => item.name == json['navGlassMaterial'],
        orElse: () => defaults.navGlassMaterial,
      ),
      navBlur: number('navBlur', defaults.navBlur).clamp(0, 8),
      navChromaticAberration: number(
        'navChromaticAberration',
        defaults.navChromaticAberration,
      ).clamp(0, 0.1),
      navLightAngle: number(
        'navLightAngle',
        defaults.navLightAngle,
      ).clamp(0, math.pi * 2),
      navRefractiveIndex: number(
        'navRefractiveIndex',
        defaults.navRefractiveIndex,
      ).clamp(1.0, 2.0),
      navWhiten: number('navWhiten', defaults.navWhiten).clamp(0, 1),
      blur: number('blur', defaults.blur).clamp(0, 40),
      tint: number('tint', defaults.tint).clamp(0, 0.6),
      // 旧版本存过 0..2 的「加强档」；UI 已改回 0..1，
      // 读取时统一收回 0..1，强度上限由代码层倍率负责。
      refraction: number('refraction', defaults.refraction).clamp(0, 1),
      dispersion: number('dispersion', defaults.dispersion).clamp(0, 1),
      surfaceProfile: number(
        'surfaceProfile',
        defaults.surfaceProfile,
      ).clamp(0, 100),
      surfaceReflection: number(
        'surfaceReflection',
        defaults.surfaceReflection,
      ).clamp(0, 1),
      reflectionRange: number(
        'reflectionRange',
        defaults.reflectionRange,
      ).clamp(0, 1),
      appBarGlass: json['appBarGlass'] as bool? ?? defaults.appBarGlass,
      cardGlass: json['cardGlass'] as bool? ?? defaults.cardGlass,
      switchGlass: json['switchGlass'] as bool? ?? defaults.switchGlass,
      segmentedGlass:
          json['segmentedGlass'] as bool? ?? defaults.segmentedGlass,
      menuGlass: json['menuGlass'] as bool? ?? defaults.menuGlass,
      toastGlass: json['toastGlass'] as bool? ?? defaults.toastGlass,
      sliderGlass: json['sliderGlass'] as bool? ?? defaults.sliderGlass,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is GlassConfig &&
      other.enabled == enabled &&
      other.navStyle == navStyle &&
      other.navGlassMaterial == navGlassMaterial &&
      other.navBlur == navBlur &&
      other.navChromaticAberration == navChromaticAberration &&
      other.navLightAngle == navLightAngle &&
      other.navRefractiveIndex == navRefractiveIndex &&
      other.navWhiten == navWhiten &&
      other.blur == blur &&
      other.tint == tint &&
      other.refraction == refraction &&
      other.dispersion == dispersion &&
      other.surfaceProfile == surfaceProfile &&
      other.surfaceReflection == surfaceReflection &&
      other.reflectionRange == reflectionRange &&
      other.appBarGlass == appBarGlass &&
      other.cardGlass == cardGlass &&
      other.switchGlass == switchGlass &&
      other.segmentedGlass == segmentedGlass &&
      other.menuGlass == menuGlass &&
      other.toastGlass == toastGlass &&
      other.sliderGlass == sliderGlass;

  @override
  int get hashCode => Object.hashAll([
    enabled,
    navStyle,
    navGlassMaterial,
    navBlur,
    navChromaticAberration,
    navLightAngle,
    navRefractiveIndex,
    navWhiten,
    blur,
    tint,
    refraction,
    dispersion,
    surfaceProfile,
    surfaceReflection,
    reflectionRange,
    appBarGlass,
    cardGlass,
    switchGlass,
    segmentedGlass,
    menuGlass,
    toastGlass,
    sliderGlass,
  ]);
}
