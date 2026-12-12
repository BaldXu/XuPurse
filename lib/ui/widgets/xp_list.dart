import 'package:flutter/material.dart';

import '../tokens/design_tokens.dart';
import 'xp_card.dart';

/// 列表卡：把「一张圆角卡 + 若干行 + 行间统一分隔线」收成一个组件。
///
/// 全 App 列表分隔线的样式只有一个来源（[kXpListDividerInset] /
/// [xpDividerColor]）：以后要调边距、颜色、粗细，改基类即可，
/// 不用再逐页 grep `Divider(`。
///
/// 用法：
/// ```dart
/// XpListCard(
///   children: [ 行1, 行2, 行3 ], // 行间自动插分隔线
/// )
/// ```
///
/// 结构不规整（行与行之间还夹着说明文案、表头等）的卡片，继续用
/// [XpRowDivider] 手动落线，颜色/边距同样是全局统一的。
class XpListCard extends StatelessWidget {
  const XpListCard({
    super.key,
    required this.children,
    this.inset = kXpListDividerInset,
    this.dividerColor,
    this.padding,
    this.clipBehavior = Clip.antiAlias,
    this.cardColor,
    this.crossAxisAlignment = CrossAxisAlignment.center,
  });

  /// 卡内每一行；相邻两行之间自动插入 [XpRowDivider]。
  final List<Widget> children;

  /// 分隔线左右内缩（默认全局规范值）。
  final double inset;

  /// 覆盖分隔线颜色（默认 [xpDividerColor]）。
  final Color? dividerColor;

  /// 卡片内边距（默认 0，行自己带 padding）。
  final EdgeInsetsGeometry? padding;

  final Clip clipBehavior;

  /// 自定义卡底色（如主题色年分组卡）。
  final Color? cardColor;

  final CrossAxisAlignment crossAxisAlignment;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (i > 0) {
        rows.add(XpRowDivider(inset: inset, color: dividerColor));
      }
      rows.add(children[i]);
    }
    return XpCard(
      padding: padding ?? EdgeInsets.zero,
      clipBehavior: clipBehavior,
      color: cardColor,
      child: Column(crossAxisAlignment: crossAxisAlignment, children: rows),
    );
  }
}

/// 列表行间分隔线：左右对称内缩 + 统一的淡色。
///
/// 这是全 App 分隔线的唯一渲染实现。不要在页面里再直接写 `Divider(`，
/// 除非是 `VerticalDivider` / `PopupMenuDivider` / markdown 水平线这类特殊场景。
class XpRowDivider extends StatelessWidget {
  const XpRowDivider({
    super.key,
    this.inset = kXpListDividerInset,
    this.color,
  });

  final double inset;

  /// 覆盖颜色（默认 [xpDividerColor]）。
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Divider(
      height: 1,
      thickness: 1,
      indent: inset,
      endIndent: inset,
      color: color ?? xpDividerColor(Theme.of(context).colorScheme),
    );
  }
}
