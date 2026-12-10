import 'package:flutter/material.dart';

import '../tokens/design_tokens.dart';

/// 状态胶囊：动态中心「未读 / 待办」提示（红 / 橙，白字 + 白色描边）。
///
/// 胶囊不显示数量（用户定），只表达「有没有」。与 [XpBadgeDot] 的分工：
/// 胶囊用于入口卡片，圆点用于底部导航图标。
class XpStatusPill extends StatelessWidget {
  const XpStatusPill({
    super.key,
    required this.text,
    required this.color,
  });

  /// 未读：红
  factory XpStatusPill.unread() => const XpStatusPill(
    text: '未读',
    color: XpSemanticColors.expenseStrong,
  );

  /// 待办：橙
  factory XpStatusPill.pending() => const XpStatusPill(
    text: '待办',
    color: XpSemanticColors.warning,
  );

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(XpRadius.pill),
        border: Border.all(color: Colors.white.withValues(alpha: 0.9), width: 1),
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.w700,
          fontSize: 10,
          height: 1.2,
        ),
      ),
    );
  }
}

/// 未读小圆点（底部导航图标右上角，叠放不参与布局）。
class XpBadgeDot extends StatelessWidget {
  const XpBadgeDot({super.key, this.size = 7, this.color});

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color ?? XpSemanticColors.expenseStrong,
        shape: BoxShape.circle,
        // 白色描边让圆点在深色/毛玻璃底上都清晰。
        border: Border.all(color: Colors.white, width: 1.2),
      ),
    );
  }
}

/// 给任意图标叠一个右上角未读圆点（**不改变布局尺寸**）。
///
/// [Positioned] + `Clip.none`：圆点画在图标框外，父级 Row/Expanded 的测量
/// 不受影响，因此三套导航形态（横条 / 宽屏 Rail / 液态玻璃胶囊）都能直接复用。
class XpDotOverlay extends StatelessWidget {
  const XpDotOverlay({
    super.key,
    required this.child,
    required this.show,
    this.offset = const Offset(4, -2),
  });

  final Widget child;
  final bool show;
  final Offset offset;

  @override
  Widget build(BuildContext context) {
    if (!show) return child;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        child,
        Positioned(right: offset.dx, top: offset.dy, child: const XpBadgeDot()),
      ],
    );
  }
}
