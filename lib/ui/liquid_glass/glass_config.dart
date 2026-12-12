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

/// 液态玻璃的统一配置（全局单份，持久化到 SharedPreferences）。
@immutable
class GlassConfig {
  const GlassConfig({
    this.enabled = true,
    this.navStyle = GlassNavStyle.floating,
    this.blur = 30,
    this.tint = 0.08,
    this.refraction = 0.50,
    this.dispersion = 0.25,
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
    this.switchGlass = true,
    this.segmentedGlass = true,
    this.toastGlass = true,
    this.sliderGlass = true,
  });

  /// 默认值：悬浮胶囊 + 默认材质，浅色 UI 下白雾不重。
  static const GlassConfig defaults = GlassConfig();

  /// 用户可见的折射强度是 0..1，代码层实际上限是 150%。
  static const double refractionCap = 1.5;

  /// 用户可见的色散强度是 0..1，代码层实际上限是 200%。
  static const double dispersionCap = 2.0;

  /// 边缘高光固定值（调节项已从设置页移除）。
  static const double edgeHighlight = 0.70;

  final bool enabled;
  final GlassNavStyle navStyle;

  /// 背景模糊半径（dp）。
  final double blur;

  /// 表面白雾不透明度（0 = 全透明玻璃）。
  final double tint;

  /// 折射强度（用户可见 0..1，代码层按 [refractionCap] 放大）。
  final double refraction;

  /// 色散强度（用户可见 0..1，代码层按 [dispersionCap] 放大）。
  final double dispersion;

  /// 液滴（选中镜片）的折射强度（用户可见 0..1）。
  final double lensRefraction;

  /// 液滴的色散强度（用户可见 0..1）。
  final double lensDispersion;

  /// 液滴的边缘高光强度。
  final double lensHighlight;

  /// 是否绘制选中镜片。
  final bool lens;

  /// 镜片拉伸/挤压幅度（0 = 刚体）。
  final double deform;

  /// 球体受平面挤压的程度（0..100）。
  ///
  /// 0 = 原始圆弧；数值越大，中央平坦区越大，过渡带按弹性球体受压的
  /// 轮廓重新计算（曲率连续、曲率集中到最外缘的圆角唇边）。只改变曲面
  /// 形状，不改变折射强度上限。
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

  /// 设置里的开关是否使用液态玻璃（关 = 降级成纯磨砂）。
  final bool switchGlass;

  /// 分段选择器（全部 / 支出 / 收入 这类滑块单选栏）是否使用液态玻璃。
  final bool segmentedGlass;

  /// 底部提示条（toast）是否使用液态玻璃。
  final bool toastGlass;

  /// 滑动选择条（slider）是否使用液态玻璃。
  final bool sliderGlass;

  /// 底栏/标题栏的实际折射强度（0..1.5）。
  double get refractionStrength => refraction * refractionCap;

  /// 底栏/标题栏的实际色散强度（0..2）。
  double get dispersionStrength => dispersion * dispersionCap;

  /// 液滴的实际折射强度（0..1.5）。
  double get lensRefractionStrength => lensRefraction * refractionCap;

  /// 液滴的实际色散强度（0..2）。
  double get lensDispersionStrength => lensDispersion * dispersionCap;

  GlassConfig copyWith({
    bool? enabled,
    GlassNavStyle? navStyle,
    double? blur,
    double? tint,
    double? refraction,
    double? dispersion,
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
    bool? switchGlass,
    bool? segmentedGlass,
    bool? toastGlass,
    bool? sliderGlass,
  }) {
    return GlassConfig(
      enabled: enabled ?? this.enabled,
      navStyle: navStyle ?? this.navStyle,
      blur: blur ?? this.blur,
      tint: tint ?? this.tint,
      refraction: refraction ?? this.refraction,
      dispersion: dispersion ?? this.dispersion,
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
      switchGlass: switchGlass ?? this.switchGlass,
      segmentedGlass: segmentedGlass ?? this.segmentedGlass,
      toastGlass: toastGlass ?? this.toastGlass,
      sliderGlass: sliderGlass ?? this.sliderGlass,
    );
  }

  Map<String, Object?> toJson() => {
    'enabled': enabled,
    'navStyle': navStyle.name,
    'blur': blur,
    'tint': tint,
    'refraction': refraction,
    'dispersion': dispersion,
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
    'switchGlass': switchGlass,
    'segmentedGlass': segmentedGlass,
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
      blur: number('blur', defaults.blur).clamp(0, 40),
      tint: number('tint', defaults.tint).clamp(0, 0.6),
      // 旧版本存过 0..2 的「加强档」；UI 已改回 0..1，
      // 读取时统一收回 0..1，强度上限由代码层倍率负责。
      refraction: number('refraction', defaults.refraction).clamp(0, 1),
      dispersion: number('dispersion', defaults.dispersion).clamp(0, 1),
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
      switchGlass: json['switchGlass'] as bool? ?? defaults.switchGlass,
      segmentedGlass:
          json['segmentedGlass'] as bool? ?? defaults.segmentedGlass,
      toastGlass: json['toastGlass'] as bool? ?? defaults.toastGlass,
      sliderGlass: json['sliderGlass'] as bool? ?? defaults.sliderGlass,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is GlassConfig &&
      other.enabled == enabled &&
      other.navStyle == navStyle &&
      other.blur == blur &&
      other.tint == tint &&
      other.refraction == refraction &&
      other.dispersion == dispersion &&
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
      other.cardGlass == cardGlass &&
      other.switchGlass == switchGlass &&
      other.segmentedGlass == segmentedGlass &&
      other.toastGlass == toastGlass &&
      other.sliderGlass == sliderGlass;

  @override
  int get hashCode => Object.hashAll([
    enabled,
    navStyle,
    blur,
    tint,
    refraction,
    dispersion,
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
    switchGlass,
    segmentedGlass,
    toastGlass,
    sliderGlass,
  ]);
}
