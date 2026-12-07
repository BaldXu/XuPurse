import 'package:flutter/foundation.dart';

/// 液态玻璃的材质预设。
enum GlassStyle {
  /// 清透：低模糊、强折射，最接近 iOS 26 的 clear 玻璃。
  clear('清透'),

  /// 磨砂：高模糊、弱折射，接近原来的磨砂栏。
  frosted('磨砂');

  const GlassStyle(this.label);

  final String label;
}

/// 底部导航栏的形态。
enum GlassNavStyle {
  /// 悬浮胶囊（液态玻璃）。
  floating('悬浮导航栏'),

  /// 原来的横条底部导航栏。
  classic('横条导航栏');

  const GlassNavStyle(this.label);

  final String label;
}

/// 液态玻璃的统一配置（全局单份，持久化到 SharedPreferences）。
@immutable
class GlassConfig {
  const GlassConfig({
    this.enabled = true,
    this.navStyle = GlassNavStyle.floating,
    this.style = GlassStyle.clear,
    this.blur = 30,
    this.tint = 0.08,
    this.refraction = 0.50,
    this.dispersion = 0.25,
    this.highlight = 0.50,
    this.lensRefraction = 0.90,
    this.lensDispersion = 0.35,
    this.lensHighlight = 0.60,
    this.lens = true,
    this.deform = 0.60,
    this.surfaceProfile = 0,
    this.surfaceReflection = 0.55,
    this.reflectionRange = 0.55,
    this.spring = 1.0,
    this.haptics = true,
    this.appBarGlass = false,
    this.cardGlass = false,
  });

  /// 默认值：悬浮 + 清透玻璃，浅色 UI 下白雾不重。
  static const GlassConfig defaults = GlassConfig();

  final bool enabled;
  final GlassNavStyle navStyle;
  final GlassStyle style;

  /// 背景模糊半径（dp）。
  final double blur;

  /// 表面白雾不透明度（0 = 全透明玻璃）。
  final double tint;

  /// 边缘折射强度（0..1）。
  final double refraction;

  /// 边缘色散强度（0..1）。
  final double dispersion;

  /// 边缘高光强度（0..1）。
  final double highlight;

  /// 液滴（选中镜片）的折射强度。
  final double lensRefraction;

  /// 液滴的色散强度。
  final double lensDispersion;

  /// 液滴的边缘高光强度。
  final double lensHighlight;

  /// 是否绘制选中镜片。
  final bool lens;

  /// 镜片拉伸/挤压幅度（0 = 刚体）。
  final double deform;

  /// 曲面轮廓（0..100）。
  ///
  /// 0 = 现在自研的圆弧形；越大中间越平、弯曲越集中在边缘，
  /// 100 = 明显平顶的液滴。只改变曲面形状，不改变折射强度上限。
  final double surfaceProfile;

  /// 表面反射强度（0..1）。
  ///
  /// 与曲面轮廓共用同一套斜面数据：圆弧档反射带较宽，平顶档收在边缘。
  final double surfaceReflection;

  /// 表面反射范围（0..1）：越大反射越往平台内侧铺开。
  final double reflectionRange;

  /// 弹簧刚度倍率（0.6..1.6）。
  final double spring;

  /// 跨 tab 时是否触感反馈。
  final bool haptics;

  /// 顶部标题栏是否使用液态玻璃。
  final bool appBarGlass;

  /// 卡片是否使用液态玻璃。
  final bool cardGlass;

  GlassConfig copyWith({
    bool? enabled,
    GlassNavStyle? navStyle,
    GlassStyle? style,
    double? blur,
    double? tint,
    double? refraction,
    double? dispersion,
    double? highlight,
    double? lensRefraction,
    double? lensDispersion,
    double? lensHighlight,
    bool? lens,
    double? deform,
    double? surfaceProfile,
    double? surfaceReflection,
    double? reflectionRange,
    double? spring,
    bool? haptics,
    bool? appBarGlass,
    bool? cardGlass,
  }) {
    return GlassConfig(
      enabled: enabled ?? this.enabled,
      navStyle: navStyle ?? this.navStyle,
      style: style ?? this.style,
      blur: blur ?? this.blur,
      tint: tint ?? this.tint,
      refraction: refraction ?? this.refraction,
      dispersion: dispersion ?? this.dispersion,
      highlight: highlight ?? this.highlight,
      lensRefraction: lensRefraction ?? this.lensRefraction,
      lensDispersion: lensDispersion ?? this.lensDispersion,
      lensHighlight: lensHighlight ?? this.lensHighlight,
      lens: lens ?? this.lens,
      deform: deform ?? this.deform,
      surfaceProfile: surfaceProfile ?? this.surfaceProfile,
      surfaceReflection: surfaceReflection ?? this.surfaceReflection,
      reflectionRange: reflectionRange ?? this.reflectionRange,
      spring: spring ?? this.spring,
      haptics: haptics ?? this.haptics,
      appBarGlass: appBarGlass ?? this.appBarGlass,
      cardGlass: cardGlass ?? this.cardGlass,
    );
  }

  Map<String, Object?> toJson() => {
    'enabled': enabled,
    'navStyle': navStyle.name,
    'style': style.name,
    'blur': blur,
    'tint': tint,
    'refraction': refraction,
    'dispersion': dispersion,
    'highlight': highlight,
    'lensRefraction': lensRefraction,
    'lensDispersion': lensDispersion,
    'lensHighlight': lensHighlight,
    'lens': lens,
    'deform': deform,
    'surfaceProfile': surfaceProfile,
    'surfaceReflection': surfaceReflection,
    'reflectionRange': reflectionRange,
    'spring': spring,
    'haptics': haptics,
    'appBarGlass': appBarGlass,
    'cardGlass': cardGlass,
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
      style: GlassStyle.values.firstWhere(
        (item) => item.name == json['style'],
        orElse: () => defaults.style,
      ),
      blur: number('blur', defaults.blur).clamp(0, 40),
      tint: number('tint', defaults.tint).clamp(0, 0.6),
      refraction: number('refraction', defaults.refraction).clamp(0, 1),
      dispersion: number('dispersion', defaults.dispersion).clamp(0, 1),
      highlight: number('highlight', defaults.highlight).clamp(0, 1),
      lensRefraction: number(
        'lensRefraction',
        defaults.lensRefraction,
      ).clamp(0, 1),
      lensDispersion: number(
        'lensDispersion',
        defaults.lensDispersion,
      ).clamp(0, 1),
      lensHighlight: number(
        'lensHighlight',
        defaults.lensHighlight,
      ).clamp(0, 1),
      lens: json['lens'] as bool? ?? defaults.lens,
      deform: number('deform', defaults.deform).clamp(0, 1),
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
      spring: number('spring', defaults.spring).clamp(0.6, 1.6),
      haptics: json['haptics'] as bool? ?? defaults.haptics,
      appBarGlass: json['appBarGlass'] as bool? ?? defaults.appBarGlass,
      cardGlass: json['cardGlass'] as bool? ?? defaults.cardGlass,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is GlassConfig &&
      other.enabled == enabled &&
      other.navStyle == navStyle &&
      other.style == style &&
      other.blur == blur &&
      other.tint == tint &&
      other.refraction == refraction &&
      other.dispersion == dispersion &&
      other.highlight == highlight &&
      other.lensRefraction == lensRefraction &&
      other.lensDispersion == lensDispersion &&
      other.lensHighlight == lensHighlight &&
      other.lens == lens &&
      other.deform == deform &&
      other.surfaceProfile == surfaceProfile &&
      other.surfaceReflection == surfaceReflection &&
      other.reflectionRange == reflectionRange &&
      other.spring == spring &&
      other.haptics == haptics &&
      other.appBarGlass == appBarGlass &&
      other.cardGlass == cardGlass;

  @override
  int get hashCode => Object.hash(
    enabled,
    navStyle,
    style,
    blur,
    tint,
    refraction,
    dispersion,
    highlight,
    lensRefraction,
    lensDispersion,
    lensHighlight,
    lens,
    deform,
    surfaceProfile,
    surfaceReflection,
    reflectionRange,
    spring,
    haptics,
    appBarGlass,
    cardGlass,
  );
}
