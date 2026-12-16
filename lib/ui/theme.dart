import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:animations/animations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../state/theme_provider.dart';
import 'tokens/design_tokens.dart';
import 'widgets/xp_card.dart';

/// XuPurse 主题:Material 3,由 [AppTheme] 配置驱动。
///
/// - 颜色:seedColor 生成 ColorScheme;background/cardColor 为浅色覆盖;
///   暗色主题(preset_dark)不使用用户覆盖色,完全由派生色构成。
/// - 字体:fontFamily + fontScale 作用于全局 textTheme。
/// - 卡片:样式(filled/outlined/elevated)+ 圆角由主题统一定制,页面不得绕过。
/// - 动画:pageTransitionsTheme / 弹窗等固定开启,仅系统「减少动画」
///   (MediaQuery.disableAnimations,main 层强制关闭时)走零时长。
/// 关闭转场动画时的零时长 builder(Flutter SDK 无 NoTransition 内建实现)。
class _ZeroTransitionPageTransitionsBuilder extends PageTransitionsBuilder {
  const _ZeroTransitionPageTransitionsBuilder();

  @override
  Duration get transitionDuration => Duration.zero;

  @override
  Duration get reverseTransitionDuration => Duration.zero;

  @override
  Widget buildTransitions<T>(
    PageRoute<T>? route,
    BuildContext? context,
    Animation<double> animation,
    Animation<double>? secondaryAnimation,
    Widget child,
  ) {
    return child;
  }
}

/// 页面转场：官方 `animations` 包的 SharedAxis（Material Motion 共享轴）。
///
/// 横向共享轴：新页沿 x 轴从右推进 + 淡入，旧页同时向左退出 + 淡出，
/// 两页共用一条轴线，视觉上像"同一平面里滑动"。
///
/// 时长：进场 [XpMotion.pageEnter]（650ms）、返回 [XpMotion.pageExit]（500ms）。
/// 曲线由 `XpRoute` 的 [XpMotion.pageCurve]（easeInOutCubic）提供。
class _XpSharedAxisPageTransitionsBuilder extends PageTransitionsBuilder {
  const _XpSharedAxisPageTransitionsBuilder();

  @override
  Duration get transitionDuration => XpMotion.pageEnter;

  @override
  Duration get reverseTransitionDuration => XpMotion.pageExit;

  @override
  Widget buildTransitions<T>(
    PageRoute<T>? route,
    BuildContext? context,
    Animation<double> animation,
    Animation<double>? secondaryAnimation,
    Widget child,
  ) {
    return SharedAxisTransition(
      animation: animation,
      secondaryAnimation:
          secondaryAnimation ?? const AlwaysStoppedAnimation<double>(0),
      transitionType: SharedAxisTransitionType.horizontal,
      // 加大推进距离：SharedAxis 内建位移只有 30dp（太含蓄），这里再叠一段，
      // 让"新页推入"有实感。只跟随本页 animation（旧页 animation 恒为 1，
      // 附加位移为 0，不影响旧页）。
      child: _SharedAxisSlideBoost(animation: animation, child: child),
    );
  }
}

/// 在 SharedAxis 的 30dp 之上再叠加一段横向位移（进场向右归位、退场向右离开）。
class _SharedAxisSlideBoost extends AnimatedWidget {
  const _SharedAxisSlideBoost({
    required Animation<double> animation,
    required this.child,
  }) : super(listenable: animation);

  /// 附加位移（dp）。合计位移 ≈ 30 + 该值。
  static const double _extraDp = 48;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final v = (listenable as Animation<double>).value;
    return Transform.translate(
      offset: Offset(_extraDp * (1 - v), 0),
      child: child,
    );
  }
}

/// ── 旧版转场（保留作回滚路径，当前未启用）──────────────────────────
///
/// 2026-12-08 起生效的是上方 [_XpSharedAxisPageTransitionsBuilder]；
/// 这套自研「双层级」转场（新页滑入 + 旧页缩小后退 + 变暗 + 模糊）实测在
/// 1080p@3x 上 push 20.4ms / pop 34.9ms（一帧预算 16.7ms），旧页逐帧缩放会
/// 强制整屏重栅格化，已停用。回滚方式：把 `pageTransitionsTheme` 里的 builder
/// 换回 [XpPageTransitionsBuilder]。
///
/// 说明（保留原文）：
/// - 新页（本路由 animation）：整页从右滑入（含 AppBar，消除旧版「栏先闪现、
///   内容后滑」的割裂感）+ 轻微放大（0.98→1.0，前景靠近感）。
/// - 旧页（secondaryAnimation，本路由被新页覆盖时）：Scale 1.0→0.96 + 轻微左移
///   + 变暗遮罩 + 轻微模糊，产生「旧页后退、新页进入前景」的空间层级感。
/// - 返回 / 系统返回 / App 返回按钮都走同一 animation 反向，视觉天然一致。
/// - 动画关闭（设置 / 系统 reduce-motion）时 theme 选用
///   [_ZeroTransitionPageTransitionsBuilder]：零时长零移动。

/// 旧版整页双层级转场（停用，见上）。
class XpPageTransitionsBuilder extends PageTransitionsBuilder {
  const XpPageTransitionsBuilder();

  @override
  Duration get transitionDuration => XpMotion.page;

  @override
  Duration get reverseTransitionDuration => XpMotion.page;

  @override
  Widget buildTransitions<T>(
    PageRoute<T>? route,
    BuildContext? context,
    Animation<double> animation,
    Animation<double>? secondaryAnimation,
    Widget child,
  ) {
    return _XpPageTransition(
      animation: animation,
      secondaryAnimation:
          secondaryAnimation ?? const AlwaysStoppedAnimation<double>(0),
      child: child,
    );
  }
}

/// 双层级转场渲染：由「本路由进入动画」与「上方路由动画」共同驱动。
class _XpPageTransition extends StatefulWidget {
  const _XpPageTransition({
    required this.animation,
    required this.secondaryAnimation,
    required this.child,
  });

  /// 本路由的进入动画（[XpRoute] 已套 easeOutCubic 曲线）。
  final Animation<double> animation;

  /// 上方路由的动画（本路由被覆盖为「旧页」时随之推进）。
  final Animation<double> secondaryAnimation;

  final Widget child;

  @override
  State<_XpPageTransition> createState() => _XpPageTransitionState();
}

class _XpPageTransitionState extends State<_XpPageTransition> {
  late Listenable _merged;

  @override
  void initState() {
    super.initState();
    _merged = Listenable.merge([widget.animation, widget.secondaryAnimation]);
  }

  @override
  void didUpdateWidget(_XpPageTransition oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.animation != widget.animation ||
        oldWidget.secondaryAnimation != widget.secondaryAnimation) {
      _merged = Listenable.merge([widget.animation, widget.secondaryAnimation]);
    }
  }

  @override
  Widget build(BuildContext context) {
    // 实时模糊动效开关：关闭时 pageExitBlur 有效值归零，转场退化为
    // 纯位移 + 缩放 + 变暗（不再逐帧重算模糊快照，更省 GPU）。
    final blurOn = ProviderScope.containerOf(
      context,
      listen: true,
    ).read(transitionBlurProvider);
    return AnimatedBuilder(
      animation: _merged,
      // 页面本体作为 child 复用，动画帧只重建变换层，不重建页面。
      child: widget.child,
      builder: (context, child) {
        final enter = widget.animation.value;
        final back = widget.secondaryAnimation.value;
        Widget result = child!;

        // ── 本页被新页覆盖（旧页）：后退——缩放 + 轻微左移 + 模糊 + 变暗 ──
        if (back > 0) {
          result = Transform.translate(
            offset: Offset(-XpMotion.pageExitShift * back, 0),
            child: Transform.scale(
              scale: 1 - (1 - XpMotion.pageExitScaleTo) * back,
              child: result,
            ),
          );
          final blur = (blurOn ? XpMotion.pageExitBlur : 0.0) * back;
          if (blur > 0) {
            result = ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
              child: result,
            );
          }
          final dim = XpMotion.pageExitDim * back;
          if (dim > 0.01) {
            result = Stack(
              fit: StackFit.expand,
              children: [
                result,
                // 变暗遮罩铺满本路由区域（含缩放后露出的边缘），位于上方
                // 新页之下，把视觉焦点让给新页。
                IgnorePointer(
                  child: ColoredBox(color: Colors.black.withValues(alpha: dim)),
                ),
              ],
            );
          }
        }

        // ── 本页作为新页进入：整页滑入 + 轻微放大（靠近感）──
        if (enter < 1) {
          result = ScaleTransition(
            scale: Tween<double>(
              begin: XpMotion.pageEnterScaleFrom,
              end: 1.0,
            ).animate(widget.animation),
            child: result,
          );
          result = SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(1, 0),
              end: Offset.zero,
            ).animate(widget.animation),
            child: result,
          );
        }
        return result;
      },
    );
  }
}

// ── ThemeData 实例缓存 ────────────────────────────────────────────
// MaterialApp 内建 AnimatedTheme 按「ThemeData 实例是否变化」决定是否触发
// 200ms lerp + 全树 rebuild（输入相同实例则直接短路，不动画）。
// 不缓存时每次 XuPurseApp.build 都新建实例（fromSeed/全量对象树），
// 磨砂子项开关等与主题无关的 provider 波动也会被当成主题切换触发
// 假 lerp + 假 rebuild。按输入缓存后：无关波动零成本，真切换一次构建。
ThemeData? _cachedLight;
AppTheme? _lightKeyTheme;
bool? _lightKeyAnim;
bool? _lightKeyFrost;
ThemeData? _cachedDark;
bool? _darkKeyAnim;
bool? _darkKeyFrost;

ThemeData buildAppTheme(
  Brightness brightness,
  AppTheme theme, {
  bool? animationsEnabled,
  bool cardFrosted = false,
}) {
  final dark = brightness == Brightness.dark || theme.isDark;
  final animOn = animationsEnabled ?? true;
  if (!dark &&
      _cachedLight != null &&
      identical(theme, _lightKeyTheme) &&
      _lightKeyAnim == animOn &&
      _lightKeyFrost == cardFrosted) {
    return _cachedLight!;
  }
  if (dark &&
      _cachedDark != null &&
      _darkKeyAnim == animOn &&
      _darkKeyFrost == cardFrosted) {
    return _cachedDark!;
  }
  final data = _buildAppTheme(brightness, theme, animOn, cardFrosted);
  if (dark) {
    _cachedDark = data;
    _darkKeyAnim = animOn;
    _darkKeyFrost = cardFrosted;
  } else {
    _cachedLight = data;
    _lightKeyTheme = theme;
    _lightKeyAnim = animOn;
    _lightKeyFrost = cardFrosted;
  }
  return data;
}

/// 把 textTheme 每个槽位的 fontWeight 落到可变字体的 `wght` 轴上。
///
/// Flutter 不会用 fontWeight 自动驱动可变字体轴：不显式给 fontVariations 时，
/// 可变字体只渲染 fvar 的默认实例（OPPO Sans 4.0 默认 400 → 全站不加粗）。
/// 这里按每个字号槽位自带的字重固定一次；静态字体（金额用的 Plus Jakarta Sans）
/// 没有 wght 轴，会忽略这组 variation。
TextTheme _pinWeightVariations(TextTheme t) {
  TextStyle? pin(TextStyle? s) {
    if (s == null) return null;
    final weight = (s.fontWeight ?? FontWeight.w400).value.toDouble();
    return s.copyWith(
      fontVariations: <FontVariation>[FontVariation('wght', weight)],
    );
  }

  return t.copyWith(
    displayLarge: pin(t.displayLarge),
    displayMedium: pin(t.displayMedium),
    displaySmall: pin(t.displaySmall),
    headlineLarge: pin(t.headlineLarge),
    headlineMedium: pin(t.headlineMedium),
    headlineSmall: pin(t.headlineSmall),
    titleLarge: pin(t.titleLarge),
    titleMedium: pin(t.titleMedium),
    titleSmall: pin(t.titleSmall),
    bodyLarge: pin(t.bodyLarge),
    bodyMedium: pin(t.bodyMedium),
    bodySmall: pin(t.bodySmall),
    labelLarge: pin(t.labelLarge),
    labelMedium: pin(t.labelMedium),
    labelSmall: pin(t.labelSmall),
  );
}

ThemeData _buildAppTheme(
  Brightness brightness,
  AppTheme theme,
  bool animOn,
  bool cardFrosted,
) {
  final dark = brightness == Brightness.dark || theme.isDark;
  ColorScheme scheme = ColorScheme.fromSeed(
    seedColor: theme.seedColor,
    brightness: dark ? Brightness.dark : Brightness.light,
  );
  // fromSeed 会把深色 seed 稀释成 tonal palette；浅色模式下恢复品牌原色
  // （如克莱因蓝 #002FA7），保证主色纯正。
  if (!dark && theme.seedColor.computeLuminance() < 0.35) {
    scheme = scheme.copyWith(primary: theme.seedColor, onPrimary: Colors.white);
  }
  // 暗色主题不应用用户的浅色背景/卡色覆盖(暗色 = 独立预设主题,已决策)。
  final background = dark ? null : theme.background;
  final cardColor = dark ? null : theme.cardColor;

  final baseTextTheme = dark
      ? Typography.material2021().white
      : Typography.material2021().black;
  final fontScale = theme.fontScale;
  // 挂载设计排印阶梯，再应用用户字体/缩放（apply 不覆盖 fontFeatures 等字段）。
  var textTheme = baseTextTheme.merge(
    const TextTheme(
      displayLarge: XpTextStyles.display,
      headlineMedium: XpTextStyles.h1,
      headlineSmall: XpTextStyles.h3,
      titleLarge: XpTextStyles.h2,
    ),
  );
  // 字体：用户主题显式指定优先，否则用全局字体（kAppFontFamily）；
  // fontScale 一并作用在字号上。
  textTheme = textTheme.apply(
    fontFamily: theme.fontFamily ?? kAppFontFamily,
    fontSizeFactor: fontScale,
  );
  textTheme = _pinWeightVariations(textTheme);

  final cardRadius = BorderRadius.circular(theme.cardRadius ?? XpRadius.m);
  final cardShape = XpShape.smooth(borderRadius: cardRadius);

  // 卡片磨砂：卡片表面换半透明白（α0.55），覆盖用户自定义卡色。
  // XpCard 在磨砂开启时自带真实高斯模糊层（σ10 + 白 0.55，见 XpCard.frost*），
  // 此处仅服务于内页原始 Card（统计/趋势等，无穿底内容、不叠真实模糊）。
  // 仅浅色模式生效：暗色下白色磨砂会让白字卡片内容不可读。
  final effectiveCardFrosted = cardFrosted && !dark;
  final frostCardColor = Colors.white.withValues(alpha: XpCard.frostAlpha);

  final CardThemeData cardTheme = switch (theme.cardStyle) {
    XpCardStyle.filled => CardThemeData(
      elevation: XpElevation.e0,
      color: effectiveCardFrosted
          ? frostCardColor
          : (cardColor ??
                scheme.surfaceContainerHighest.withValues(alpha: 0.5)),
      shape: cardShape,
      margin: EdgeInsets.zero,
    ),
    XpCardStyle.outlined => CardThemeData(
      elevation: XpElevation.e0,
      color: effectiveCardFrosted
          ? frostCardColor
          : (cardColor ?? scheme.surface),
      shape: cardShape.copyWith(side: BorderSide(color: scheme.outlineVariant)),
      margin: EdgeInsets.zero,
    ),
    XpCardStyle.elevated => CardThemeData(
      elevation: XpElevation.cardElevated,
      shadowColor: XpElevation.shadow.withValues(
        alpha: XpElevation.cardElevatedShadowAlpha,
      ),
      color: effectiveCardFrosted
          ? frostCardColor
          : (cardColor ?? scheme.surface),
      shape: cardShape,
      margin: EdgeInsets.zero,
      surfaceTintColor: Colors.transparent,
    ),
  };

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: background,
    textTheme: textTheme,
    appBarTheme: const AppBarTheme(centerTitle: false),
    cardTheme: cardTheme,
    inputDecorationTheme: InputDecorationTheme(
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(XpRadius.s),
      ),
      isDense: true,
    ),
    dialogTheme: DialogThemeData(
      // 主题若配置了弹窗背景色（默认主题浅色为纯白），弹窗同步使用该色。
      backgroundColor: theme.sheetColor,
      shape: XpShape.smooth(borderRadius: BorderRadius.circular(XpRadius.l)),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      shape: XpRadius.sheet,
      showDragHandle: true,
      backgroundColor: theme.sheetColor,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: XpShape.smooth(borderRadius: BorderRadius.circular(XpRadius.s)),
    ),
    dividerTheme: DividerThemeData(color: xpDividerColor(scheme), thickness: 1),
    pageTransitionsTheme: PageTransitionsTheme(
      builders: {
        for (final platform in TargetPlatform.values)
          platform: !animOn
              ? const _ZeroTransitionPageTransitionsBuilder()
              : const _XpSharedAxisPageTransitionsBuilder(),
      },
    ),
  );
}
