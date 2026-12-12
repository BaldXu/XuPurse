import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../../state/liquid_glass_provider.dart';
import '../liquid_glass/glass_quality_map.dart';

/// 统一 toast 入口：视觉换成 liquid_glass_widgets 的液态玻璃胶囊（GlassToast）。
///
/// 仍然是 ScaffoldMessenger 通道，不做 Overlay 自绘，理由：
///  - 定位/避让交给 Scaffold（自动浮在底部导航栏、FAB 之上，键盘弹出也会让位）；
///  - `hideCurrentSnackBar` 前置保证同屏只有一个，避免 Hero tag 冲突与旧实现
///    「两条 toast 叠在一起」；
///  - 全库 130 处调用点签名不变，只换皮不换接口。
///
/// SnackBar 自身的外观全部抹平（透明底 / 零内边距 / 零圆角 / 零阴影），
/// 屏幕上只看得到那枚玻璃胶囊。
void showXpSnack(BuildContext context, String message, {bool error = false}) {
  final glassOn = ProviderScope.containerOf(
    context,
    listen: false,
  ).read(liquidGlassProvider).toastGlass;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Align(
          alignment: Alignment.center,
          child: GlassToast(
            message: message,
            type: error ? GlassToastType.error : GlassToastType.success,
            quality: glassQualityFor(glassOn),
          ),
        ),
        behavior: SnackBarBehavior.floating,
        backgroundColor: Colors.transparent,
        elevation: 0,
        padding: EdgeInsets.zero,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        shape: const RoundedRectangleBorder(),
        duration: error
            ? const Duration(seconds: 4)
            : const Duration(seconds: 2),
      ),
    );
}
