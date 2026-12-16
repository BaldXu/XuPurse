import 'package:flutter/widgets.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import 'glass_config.dart';

/// 悬浮导航栏的玻璃参数：在磨砂（默认 iOS 27 材质）或清透
/// （`LiquidGlassSettings.clear`）预设的基础上，叠加「导航栏样式」页
/// 可调的五项（模糊、色差、光照角度、折射率、白雾）。
///
/// 白雾映射到 `whitenStrength`；暗色下关闭亮度门控，否则全黑背景上
/// 白雾会被直接门掉。
///
/// 只在液态玻璃开启时传入 `GlassTabBar.bottom(settings: ...)`；关闭时
/// 不传，底栏走 `GlassQuality.minimal` 的基础样式。
LiquidGlassSettings navGlassSettings(BuildContext context, GlassConfig config) {
  final theme = GlassTheme.maybeOf(context)?.data;
  final style = theme?.style ?? GlassStyle.ios27;
  final isDark = GlassTheme.brightnessOf(context) == Brightness.dark;

  final LiquidGlassSettings base;
  if (config.navGlassMaterial == NavGlassMaterial.clear) {
    base = LiquidGlassSettings.clear(context);
  } else {
    final frosted = switch (style) {
      GlassStyle.classic => LiquidGlassSettings.classic(context),
      GlassStyle.ios26 => LiquidGlassSettings.ios26(context),
      GlassStyle.ios27 => LiquidGlassSettings.ios27(context),
    };
    final override = theme?.settingsFor(context);
    if (override == null) {
      base = frosted;
    } else {
      final baseline = switch (style) {
        GlassStyle.classic =>
          isDark
              ? GlassThemeSettings.classicDark
              : GlassThemeSettings.classicLight,
        GlassStyle.ios26 =>
          isDark ? GlassThemeSettings.ios26Dark : GlassThemeSettings.ios26Light,
        GlassStyle.ios27 =>
          isDark ? GlassThemeSettings.ios27Dark : GlassThemeSettings.ios27Light,
      };
      base = override.applyDeltaTo(frosted, baseline);
    }
  }

  return base.copyWith(
    blur: config.navBlur,
    chromaticAberration: config.navChromaticAberration,
    lightAngle: config.navLightAngle,
    refractiveIndex: config.navRefractiveIndex,
    whitenStrength: config.navWhiten,
    whitenGated: !isDark,
  );
}
