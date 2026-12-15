import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/amount_privacy_provider.dart';
import '../tokens/design_tokens.dart';

/// 打码星号：固定四个星号 + 轻微高斯模糊。
///
/// 模糊只作用在星号本身（1.8px，比 1.2 稍重一点，仍能看出是星号），避免
/// 占位符边缘太锐利显得突兀。想更糊改 [blurSigma]，不建议超过 2.5。
class XpBlurredStars extends StatelessWidget {
  const XpBlurredStars({super.key, this.style});

  final TextStyle? style;

  static const double blurSigma = 1.8;

  @override
  Widget build(BuildContext context) {
    return ImageFiltered(
      imageFilter: ui.ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
      child: Text(XpHiddenAmount.placeholder, style: style),
    );
  }
}

/// 金额打码展示：隐藏态固定显示四个星号，长按金额区域只显示这一笔金额。
///
/// 打码与明文之间用透明度交叉过渡（约 240ms），不会突然跳变。典型用法：
/// 账户余额传 `amountKey: account.id`，总资产传 `amountKey: kTotalAmountKey`。
/// 只做展示层打码，不改变任何数据。
class XpHiddenAmount extends ConsumerWidget {
  const XpHiddenAmount({
    super.key,
    required this.amountKey,
    required this.masked,
    required this.child,
    this.style,
    this.alignment = AlignmentDirectional.centerStart,
  });

  /// 该金额的唯一标识：账户 id，或总资产的 [kTotalAmountKey]。
  final String amountKey;

  /// 该金额是否属于开启了「金额隐藏」的账户；总资产用「任一账户开启」。
  final bool masked;

  /// 正常显示的金额组件（隐藏时整体替换为 ****）。
  final Widget child;

  /// 星号样式：一般传金额自身的样式，保持字号与行高一致。
  final TextStyle? style;

  /// 星号在「明文宽度」占位中的对齐方式，用于尽量保持金额位置不跳动。
  final AlignmentGeometry alignment;

  /// 隐藏占位：固定四个星号。
  static const String placeholder = '****';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 没开隐藏的账户不包过渡层，避免无谓的布局开销。
    if (!masked) return child;
    final revealed = ref.watch(revealedAmountsProvider).contains(amountKey);
    final hidden = ref.watch(amountsHiddenProvider) && !revealed;
    // 两层始终都参与布局（宽度 = 明文宽度），只做透明度交叉过渡：
    // 打码/解除时金额位置不会因为星号更窄而抖动。
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onLongPress: hidden
          ? () {
              final notifier = ref.read(revealedAmountsProvider.notifier);
              notifier.state = {...notifier.state, amountKey};
            }
          : null,
      child: Stack(
        alignment: alignment,
        children: [
          AnimatedOpacity(
            opacity: hidden ? 0 : 1,
            duration: XpMotion.component,
            curve: XpMotion.easeOut,
            child: child,
          ),
          IgnorePointer(
            ignoring: !hidden,
            child: AnimatedOpacity(
              opacity: hidden ? 1 : 0,
              duration: XpMotion.component,
              curve: XpMotion.easeOut,
              child: hidden
                  ? Semantics(
                      button: true,
                      label: '金额已隐藏，长按显示',
                      child: XpBlurredStars(style: style),
                    )
                  : XpBlurredStars(style: style),
            ),
          ),
        ],
      ),
    );
  }
}
