import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/theme_provider.dart';
import '../tokens/design_tokens.dart';
import 'xp_card.dart';

/// 统一 FAB:按下微缩放(micro 170ms),尊重系统 reduce-motion。
/// 外观(shape/icon 尺寸/extended)与 FloatingActionButton 默认一致;
/// [label] 非空时渲染 FloatingActionButton.extended。
class XpFab extends StatefulWidget {
  const XpFab({
    super.key,
    required this.onPressed,
    this.onLongPress,
    this.icon,
    this.pressedIcon,
    this.label,
    this.tooltip,
    this.heroTag,
    this.backgroundColor,
    this.foregroundColor,
  }) : assert(icon != null || label != null, 'icon 与 label 至少提供一个');

  final VoidCallback? onPressed;

  /// 可选长按回调（如「记一笔」长按语音记账）；null = 不响应长按。
  final VoidCallback? onLongPress;

  /// 图标(icon-only FAB 时必传,label 传 null)。
  final Widget? icon;

  /// 可选：手指按下时显示的临时图标（松开/取消后恢复 [icon]）。
  final Widget? pressedIcon;

  /// 标签(非空 = FloatingActionButton.extended)。
  final Widget? label;

  final String? tooltip;
  final Object? heroTag;

  /// 可选覆盖底色（如页面主操作传主题主色）。禁用态固定为实心灰，忽略此值。
  final Color? backgroundColor;

  /// 可选覆盖前景色（如配合主色底传 onPrimary）。
  final Color? foregroundColor;

  @override
  State<XpFab> createState() => _XpFabState();
}

class _XpFabState extends State<XpFab> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    // 卡片化按钮：背景跟随卡片主题（磨砂/卡片颜色选择），图标用主题色。
    // 与「由卡片包裹」的要求一致——FAB 与卡片共享同一套表面。
    final scheme = Theme.of(context).colorScheme;
    final cardColor = Theme.of(context).cardTheme.color;
    // 卡片磨砂开启时：表面由下方真实模糊层提供（参数与 XpCard 卡片磨砂
    // 完全一致，保证 FAB 与卡片视觉统一），FAB 背景置透明避免双层白。
    final cardsOn = ProviderScope.containerOf(
      context,
      listen: false,
    ).read(frostedGlassProvider).cardsOn;

    // 磨砂时显式确定 shape 供 ClipPath 裁剪（与 FAB M3 默认外观一致）。
    final ShapeBorder shape = widget.label != null
        ? const StadiumBorder()
        : Theme.of(context).floatingActionButtonTheme.shape ??
              const RoundedRectangleBorder(
                borderRadius: BorderRadius.all(Radius.circular(16)),
              );

    // 禁用态：SDK 的 FAB 在 onPressed 为 null 时不会自动变灰（官方注释
    // 明说要调用方自己改底色），这里统一用实心灰底白字（不透明、不叠磨砂），
    // 避免「看着能点、点了没反应」。启用态才允许底色/前景色覆盖。
    final disabled = widget.onPressed == null;
    final backgroundColor = disabled
        ? scheme.outline
        : (widget.backgroundColor ??
              (cardsOn ? Colors.transparent : cardColor));
    final foregroundColor = disabled
        ? Colors.white
        : (widget.foregroundColor ?? scheme.primary);

    // 长按语音入口与 Tooltip 默认的长按手势会抢事件：有 onLongPress 时
    // 不再给 FloatingActionButton 挂 tooltip，避免长按只弹 tooltip。
    final fabTooltip = widget.onLongPress != null ? null : widget.tooltip;
    final icon = (_pressed && !disabled && widget.pressedIcon != null)
        ? widget.pressedIcon
        : widget.icon;
    Widget fab;
    if (widget.label != null) {
      fab = FloatingActionButton.extended(
        heroTag: widget.heroTag,
        tooltip: fabTooltip,
        onPressed: widget.onPressed,
        backgroundColor: backgroundColor,
        foregroundColor: foregroundColor,
        elevation: cardsOn ? 0 : null,
        icon: icon,
        label: widget.label!,
      );
    } else {
      fab = FloatingActionButton(
        heroTag: widget.heroTag,
        tooltip: fabTooltip,
        onPressed: widget.onPressed,
        backgroundColor: backgroundColor,
        foregroundColor: foregroundColor,
        elevation: cardsOn ? 0 : null,
        shape: cardsOn ? shape : null,
        child: icon,
      );
    }

    // 按压缩放只作用于模糊层之上的内容层：磨砂表面固定不动，
    // BackdropFilter 采样区不随按压缩放 → 按压期间零模糊重算。
    // 按下图标切换与 reduce-motion 无关：始终监听指针状态。
    fab = Listener(
      onPointerDown: (_) => setState(() => _pressed = true),
      onPointerUp: (_) => setState(() => _pressed = false),
      onPointerCancel: (_) => setState(() => _pressed = false),
      child: reduceMotion
          ? fab
          : AnimatedScale(
              scale: _pressed ? 0.96 : 1.0,
              duration: XpMotion.micro,
              curve: XpMotion.easeOut,
              child: fab,
            ),
    );

    if (cardsOn && !disabled) {
      // 结构/参数对齐 XpCard._frostCard：普通 BackdropFilter + src、
      // RepaintBoundary（grouped 共享快照的闪灰黑问题见 xp_card.dart 注释）。
      fab = RepaintBoundary(child: _frostFab(fab, shape));
    }
    if (widget.onLongPress != null) {
      final onLongPress = widget.onLongPress!;
      fab = GestureDetector(
        onLongPress: () {
          HapticFeedback.mediumImpact();
          if (_pressed) setState(() => _pressed = false);
          onLongPress();
        },
        child: fab,
      );
    }
    return fab;
  }

  /// 磨砂表面：形状裁剪内做真实高斯模糊 + 半透明白（参数同 XpCard）。
  Widget _frostFab(Widget fab, ShapeBorder shape) {
    return ClipPath(
      clipper: ShapeBorderClipper(shape: shape),
      child: BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: XpCard.frostSigma,
          sigmaY: XpCard.frostSigma,
        ),
        blendMode: BlendMode.src,
        child: ColoredBox(
          color: Colors.white.withValues(alpha: XpCard.frostAlpha),
          child: fab,
        ),
      ),
    );
  }
}
