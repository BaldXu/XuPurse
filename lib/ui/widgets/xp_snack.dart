import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../../state/liquid_glass_provider.dart';
import '../liquid_glass/glass_quality_map.dart';
import '../tokens/design_tokens.dart';

/// 统一 toast 入口：视觉是液态玻璃胶囊（纯文字，不带语义图标）。
///
/// 仍然是 ScaffoldMessenger 通道，不做 Overlay 自绘，理由：
///  - 定位/避让交给 Scaffold（自动浮在底部导航栏、FAB 之上，键盘弹出也会让位）；
///  - `hideCurrentSnackBar` 前置保证同屏只有一个，避免 Hero tag 冲突与旧实现
///    「两条 toast 叠在一起」；
///  - 全库 130 处调用点签名不变，只换皮不换接口。
///
/// SnackBar 自身的外观全部抹平（透明底 / 零内边距 / 零圆角 / 零阴影），
/// 屏幕上只看得到那枚玻璃胶囊。
///
/// 关于图标：早前直接用包里的 `GlassToast`，它按语义类型**默认**套一枚图标
/// （success → 绿色对勾、error → 红叉……），导致「已保存」「已切换」这类
/// 普通提示全被贴上一个绿勾，视觉很突兀。这里改成自绘胶囊：
/// 默认不带任何图标，只靠描边色区分 error（红）与普通提示（主题色）。
void showXpSnack(
  BuildContext context,
  String message, {
  bool error = false,
  String? actionLabel,
  VoidCallback? onAction,
  Duration? duration,
}) {
  final glassOn = ProviderScope.containerOf(
    context,
    listen: false,
  ).read(liquidGlassProvider).toastGlass;
  final hasAction = actionLabel != null && onAction != null;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Align(
          alignment: Alignment.center,
          child: _XpToastPill(
            message: message,
            error: error,
            quality: glassQualityFor(glassOn),
          ),
        ),
        action: hasAction
            ? SnackBarAction(
                label: actionLabel,
                textColor: Theme.of(context).colorScheme.primary,
                onPressed: onAction,
              )
            : null,
        behavior: SnackBarBehavior.floating,
        backgroundColor: Colors.transparent,
        elevation: 0,
        padding: EdgeInsets.zero,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        shape: const RoundedRectangleBorder(),
        duration:
            duration ??
            (error
                ? const Duration(seconds: 4)
                : hasAction
                ? const Duration(seconds: 6)
                : const Duration(seconds: 2)),
      ),
    );
}

/// 液态玻璃胶囊本体：只有文字，无图标。
class _XpToastPill extends StatelessWidget {
  const _XpToastPill({
    required this.message,
    required this.error,
    required this.quality,
  });

  final String message;
  final bool error;
  final GlassQuality quality;

  /// 与包内 GlassToast 保持同一套玻璃参数，观感延续。
  static const _settings = LiquidGlassSettings(
    thickness: 25.0,
    blur: 6.0,
    refractiveIndex: 1.15,
    saturation: 1.3,
  );

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = error ? XpSemanticColors.danger : scheme.primary;
    // classic 风格下玻璃层没有底色，补一层半透明填充保证文字可读。
    final bgColor = isDark
        ? Colors.black.withValues(alpha: 0.7)
        : Colors.white.withValues(alpha: 0.7);

    return AdaptiveLiquidGlassLayer(
      settings: _settings,
      quality: quality,
      child: AdaptiveGlass(
        shape: const LiquidRoundedSuperellipse(borderRadius: 24),
        settings: _settings,
        quality: quality,
        useOwnLayer: false,
        child: Container(
          constraints: const BoxConstraints(minHeight: 48, maxWidth: 400),
          padding: const EdgeInsets.symmetric(
            horizontal: XpSpacing.xl,
            vertical: XpSpacing.m,
          ),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: accent.withValues(alpha: 0.20)),
          ),
          child: Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: error ? accent : scheme.onSurface,
              fontSize: 15,
              fontWeight: FontWeight.w500,
              letterSpacing: -0.2,
              height: 1.3,
            ),
            maxLines: 4,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );
  }
}
