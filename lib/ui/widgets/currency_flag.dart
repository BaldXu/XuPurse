import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../tokens/currency_meta.dart';

/// 币种旗帜：直接渲染 Twemoji 的国旗/区旗 SVG。
///
/// 不使用系统 emoji 字体——Windows/Web 上旗帜 emoji 会被降级成
/// 「CN / US」两个字母，这里保证任何平台都显示真正的旗帜。
class CurrencyFlagView extends StatelessWidget {
  const CurrencyFlagView({super.key, required this.code, this.size = 24});

  final String code;
  final double size;

  @override
  Widget build(BuildContext context) {
    final meta = XpCurrencyMetaConfig.metaOf(code);
    return Semantics(
      label: meta.label,
      child: SvgPicture.string(meta.flagSvg, width: size, height: size),
    );
  }
}
