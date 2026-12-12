import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/amount_privacy_provider.dart';

/// 金额打码展示：隐藏态固定显示四个星号，单击星号只显示这一笔金额。
///
/// 典型用法：账户余额传 `amountKey: account.id`，总资产传
/// `amountKey: kTotalAmountKey`。只做展示层打码，不改变任何数据。
class XpHiddenAmount extends ConsumerWidget {
  const XpHiddenAmount({
    super.key,
    required this.amountKey,
    required this.masked,
    required this.child,
    this.style,
  });

  /// 该金额的唯一标识：账户 id，或总资产的 [kTotalAmountKey]。
  final String amountKey;

  /// 该金额是否属于开启了「金额隐藏」的账户；总资产用「任一账户开启」。
  final bool masked;

  /// 正常显示的金额组件（隐藏时整体替换为 ****）。
  final Widget child;

  /// 星号样式：一般传金额自身的样式，保持字号与行高一致。
  final TextStyle? style;

  /// 隐藏占位：固定四个星号。
  static const String placeholder = '****';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final revealed = ref.watch(revealedAmountsProvider).contains(amountKey);
    if (!masked || !ref.watch(amountsHiddenProvider) || revealed) return child;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        final notifier = ref.read(revealedAmountsProvider.notifier);
        notifier.state = {...notifier.state, amountKey};
      },
      child: Semantics(
        button: true,
        label: '金额已隐藏，点击显示',
        child: Text(placeholder, style: style),
      ),
    );
  }
}
