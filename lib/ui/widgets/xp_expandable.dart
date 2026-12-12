import 'package:flutter/material.dart';

import '../tokens/design_tokens.dart';

/// 「选中即向下展开」的轻量容器。
///
/// 展开时高度从 0 增长到内容高度（[AnimatedSize] 自带上缘裁剪，内容像被
/// 从上往下拉开）；收起时直接移除内容，只留高度回收动画。
///
/// 约定：**只在展开时才构建 [child]**——展开区里如果放了液态玻璃预览这类
/// 重内容，收起后必须停止构建/捕获，所以这里不用 AnimatedCrossFade
/// （它会把两个子节点都留在树上）。
///
/// 系统「减少动画」开启时零时长直接切换。
class XpExpandable extends StatelessWidget {
  const XpExpandable({
    super.key,
    required this.expanded,
    required this.child,
    this.duration = XpMotion.component,
  });

  /// 是否展开。
  final bool expanded;

  /// 展开区内容（收起时不构建）。
  final Widget child;

  final Duration duration;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return expanded ? child : const SizedBox.shrink();
    }
    return AnimatedSize(
      duration: duration,
      curve: XpMotion.easeOut,
      alignment: Alignment.topCenter,
      clipBehavior: Clip.hardEdge,
      child: expanded
          ? child
          : const SizedBox(width: double.infinity, height: 0),
    );
  }
}
