import 'package:flutter/material.dart';

/// 预览背景场景高度（dp）；比预览卡高，供设置页上下拖动。
const double kLiquidGlassPreviewSceneHeight = 620;

/// 液态玻璃设置页的预览背景：彩色涂鸦图。
///
/// 整幅图按场景高度绘制，再由父级用 [Positioned] 上下平移，拖动时只移动
/// 图层，不重复解码图片。
class LiquidGlassPreviewBackdrop extends StatelessWidget {
  const LiquidGlassPreviewBackdrop({super.key, required this.offset});

  final double offset;

  static const String _asset = 'assets/images/liquid_glass_preview.jpg';

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 0,
            right: 0,
            top: -offset,
            height: kLiquidGlassPreviewSceneHeight,
            child: Image.asset(
              _asset,
              fit: BoxFit.cover,
              filterQuality: FilterQuality.medium,
              gaplessPlayback: true,
              excludeFromSemantics: true,
            ),
          ),
        ],
      ),
    );
  }
}
