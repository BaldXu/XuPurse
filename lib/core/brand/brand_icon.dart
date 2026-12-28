import 'package:flutter/material.dart';

/// 品牌图标分组（选择器分组 chips 用）。
enum BrandGroup {
  /// 选择器里的「货币」分组：不是品牌，展示币种旗帜（`currency:CNY`）。
  currency('货币'),
  pay('支付'),
  bank('银行'),
  broker('券商'),
  shop('购物'),
  life('生活'),
  travel('出行'),
  media('影音'),
  ai('AI'),
  other('其他');

  const BrandGroup(this.label);

  final String label;
}

/// 一个「真实品牌」的应用图标。
///
/// 与 [iconRegistry]（Material 语义名，界面符号）和 twemoji 图标包是**并列的
/// 第三套体系**：前者描述「界面里画什么」，本类描述「这是哪个真实品牌」。
/// 因此品牌图标**不参与图标包切换**，始终按品牌自己的颜色渲染。
///
/// 两种形态：
/// 1. **[mono] 单色线稿**——资源是线稿（Arcticons），渲染时染白铺在品牌色底上；
/// 2. **彩色原图**——自带品牌色的整图（支付宝蓝底「支」、美团黄底），直接铺满。
///
/// 存库值统一为 `brand:<id>`（见 [ref]），账户 `icon` 字段和账单 `extra`
/// 都直接存这个字符串，无需新增列。
class BrandIcon {
  const BrandIcon({
    required this.id,
    required this.label,
    this.group = BrandGroup.other,
    this.keywords = const [],

    this.tileColor,
    this.mono = false,
    this.inset = 0.16,
    this.darkAsset,
  });

  /// 唯一标识，同时是资源文件名：`assets/brand_icons/<id>.svg`。
  final String id;

  /// 中文展示名（选择器里显示）。
  final String label;

  /// 分组。
  final BrandGroup group;

  /// 检索关键词：中文别名、英文名、拼音、首字母缩写（如 `zfb` / `zhifubao`）。
  final List<String> keywords;

  /// 衬底颜色：
  /// - [mono] 形态 = 底色（线稿染白铺在上面）；
  /// - 彩色原图但需要白底时（Visa、银联）= 白底；
  /// - 普通彩色原图 = 空。
  final Color? tileColor;

  /// 资源是单色线稿（`stroke="currentColor"`），渲染时需要染白。
  final bool mono;

  /// 衬底模式下图形相对方块的内缩比例。
  final double inset;

  /// 深色模式专用变体（如 OpenAI 的白色描边版）。
  ///
  /// 为空时两套主题共用 [asset]。有些品牌的 logo 本身是黑色/深色
  /// （OpenAI 黑结），在深色背景上不可见，必须换白色描边版本。
  final String? darkAsset;

  /// 存库前缀：账单 extra / 账户 icon 里存的就是 `brand:alipay`。
  static const String refPrefix = 'brand:';

  /// 存库用字符串。
  String get ref => '$refPrefix$id';

  /// 浅色模式资源。
  String get asset => 'assets/brand_icons/$id.svg';

  /// 深色模式资源（无变体时回落到 [asset]）。
  String get assetDark => 'assets/brand_icons/${darkAsset ?? id}.svg';

  /// 检索匹配：中文名 / id / 关键词，大小写不敏感。
  bool matches(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    if (label.toLowerCase().contains(q)) return true;
    if (id.contains(q)) return true;

    for (final k in keywords) {
      if (k.toLowerCase().contains(q)) return true;
    }
    return false;
  }
}
