import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/brand/brand_icon.dart';

/// 品牌图标渲染：彩色原图，或「品牌色底 + 白色线稿」。
///
/// 尺寸即方块边长；图标不接受外部染色——染色会破坏品牌识别，
/// 也会让图标包切换逻辑串味。
class BrandIconView extends StatelessWidget {
  const BrandIconView({super.key, required this.icon, this.size = 40});

  final BrandIcon icon;

  /// 方块边长（完整外框尺寸，含衬底）。
  final double size;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(size * 0.24);

    final dark = Theme.of(context).brightness == Brightness.dark;
    final asset = dark ? icon.assetDark : icon.asset;
    final inner = icon.tileColor == null ? size : size * (1 - icon.inset * 2);
    final picture = icon.mono
        ? SvgPicture.asset(
            asset,
            width: inner,
            height: inner,
            colorFilter: const ColorFilter.mode(Colors.white, BlendMode.srcIn),
          )
        : SvgPicture.asset(asset, width: inner, height: inner);

    // 3) 彩色原图：直接铺满
    if (icon.tileColor == null) {
      return SizedBox.square(dimension: size, child: picture);
    }
    // 2) 衬底：品牌色/白底 + 图形
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: icon.tileColor, borderRadius: radius),
      child: picture,
    );
  }
}
