import 'package:flutter/material.dart';

import 'brand_icon.dart';

/// 品牌图标目录（唯一数据源）。
///
/// **只收录有真实 logo 资源的品牌**——每个条目都对应
/// `assets/brand_icons/<id>.svg`，不存在「画一个上去」的兜底图形。
/// 新增品牌：把 SVG 丢进 `assets/brand_icons/`，这里加一条即可。
///
/// 素材来源与授权见 `assets/brand_icons/NOTICE.md`；批量抓取用
/// `tool/fetch_brand_icons.ps1`。
///
/// 排序即选择器里的展示顺序：支付 → 银行 → 购物 → 生活 → 出行 → 影音 → AI → 其他。
const List<BrandIcon> brandIconList = [
  // ==================== 支付 / 卡组织 ====================
  BrandIcon(
    id: 'alipay',
    label: '支付宝',
    group: BrandGroup.pay,
    keywords: ['alipay', 'zfb', 'zhifubao', '支付', '花呗'],
  ),
  BrandIcon(
    id: 'wechat',
    label: '微信支付',
    group: BrandGroup.pay,
    keywords: ['wechat', 'weixin', 'wx', '微信', '零钱'],
  ),
  BrandIcon(
    id: 'unionpay',
    label: '云闪付',
    group: BrandGroup.pay,
    keywords: ['unionpay', 'yinlian', 'yl', '银联', '云闪付'],
    tileColor: Color(0xFFFFFFFF),
    inset: 0.1,
  ),
  BrandIcon(
    id: 'visa',
    label: 'Visa',
    group: BrandGroup.pay,
    keywords: ['visa', '维萨'],
    tileColor: Color(0xFFFFFFFF),
    inset: 0.14,
  ),
  BrandIcon(
    id: 'mastercard',
    label: '万事达',
    group: BrandGroup.pay,
    keywords: ['mastercard', 'mc', '万事达'],
  ),
  BrandIcon(
    id: 'paypal',
    label: 'PayPal',
    group: BrandGroup.pay,
    keywords: ['paypal', 'pp', '海外支付'],
  ),

  // ==================== 银行 ====================
  BrandIcon(
    id: 'icbc',
    label: '工商银行',
    group: BrandGroup.bank,
    keywords: ['icbc', 'gongshang', 'gsyh', '工行', '宇宙行'],
    mono: true,
    tileColor: Color(0xFFC7000B),
  ),
  BrandIcon(
    id: 'abc',
    label: '农业银行',
    group: BrandGroup.bank,
    keywords: ['abc', 'nongye', 'nyyh', '农行'],
    mono: true,
    tileColor: Color(0xFF009A44),
  ),
  BrandIcon(
    id: 'boc',
    label: '中国银行',
    group: BrandGroup.bank,
    keywords: ['boc', 'zhongguo', 'zgyh', '中行'],
    mono: true,
    tileColor: Color(0xFFB01F24),
  ),
  BrandIcon(
    id: 'ccb',
    label: '建设银行',
    group: BrandGroup.bank,
    keywords: ['ccb', 'jianshe', 'jsyh', '建行'],
    mono: true,
    tileColor: Color(0xFF0066B3),
  ),
  BrandIcon(
    id: 'cmb',
    label: '招商银行',
    group: BrandGroup.bank,
    keywords: ['cmb', 'zhaoshang', 'zsyh', '招行', '一卡通'],
    mono: true,
    tileColor: Color(0xFFC60C30),
  ),
  BrandIcon(
    id: 'shengjing_bank',
    label: '盛京银行',
    group: BrandGroup.bank,
    keywords: ['shengjing', '盛京'],
    mono: true,
    tileColor: Color(0xFFE60012),
  ),

  // ==================== 购物 ====================
  BrandIcon(
    id: 'taobao',
    label: '淘宝',
    group: BrandGroup.shop,
    keywords: ['taobao', 'tb', '淘宝', '天猫'],
    tileColor: Color(0xFFFFFFFF),
    inset: 0.14,
  ),
  BrandIcon(
    id: 'pinduoduo',
    label: '拼多多',
    group: BrandGroup.shop,
    keywords: ['pdd', 'pinduoduo', '拼多多', '百亿补贴'],
    mono: true,
    tileColor: Color(0xFFE22E2E),
  ),

  // ==================== 生活 ====================
  BrandIcon(
    id: 'meituan',
    label: '美团',
    group: BrandGroup.life,
    keywords: ['meituan', 'mt', '美团', '外卖', '点评'],
  ),
  BrandIcon(
    id: 'dianping',
    label: '大众点评',
    group: BrandGroup.life,
    keywords: ['dianping', 'dp', '点评', '口碑'],
    mono: true,
    tileColor: Color(0xFFFF6633),
  ),
  BrandIcon(
    id: 'luckin',
    label: '瑞幸咖啡',
    group: BrandGroup.life,
    keywords: ['luckin', 'ruixing', '瑞幸', '咖啡'],
    mono: true,
    tileColor: Color(0xFF0B2E8E),
  ),
  BrandIcon(
    id: 'mixue',
    label: '蜜雪冰城',
    group: BrandGroup.life,
    keywords: ['mixue', 'mxbc', '蜜雪', '奶茶', '饮品'],
  ),
  BrandIcon(
    id: 'starbucks',
    label: '星巴克',
    group: BrandGroup.life,
    keywords: ['starbucks', 'xbk', '星巴克', '咖啡'],
  ),
  BrandIcon(
    id: 'kfc',
    label: '肯德基',
    group: BrandGroup.life,
    keywords: ['kfc', 'kendeji', '肯德基'],
  ),
  BrandIcon(
    id: 'mcdonalds',
    label: '麦当劳',
    group: BrandGroup.life,
    keywords: ['mcdonalds', 'mcd', '麦当劳', '金拱门'],
  ),
  BrandIcon(
    id: 'burgerking',
    label: '汉堡王',
    group: BrandGroup.life,
    keywords: ['burgerking', 'bk', '汉堡王'],
    mono: true,
    tileColor: Color(0xFFF58220),
  ),
  BrandIcon(
    id: 'ikea',
    label: '宜家',
    group: BrandGroup.life,
    keywords: ['ikea', 'yijia', '宜家', '家居'],
    mono: true,
    tileColor: Color(0xFF0058A3),
  ),

  // ==================== 出行 ====================
  BrandIcon(
    id: 'didi',
    label: '滴滴出行',
    group: BrandGroup.travel,
    keywords: ['didi', 'chuxing', '滴滴', '打车', '网约车'],
    mono: true,
    tileColor: Color(0xFFFF7F41),
  ),
  BrandIcon(
    id: 'baidu_map',
    label: '百度地图',
    group: BrandGroup.travel,
    keywords: ['baidu', 'bdmap', '百度', '导航'],
    mono: true,
    tileColor: Color(0xFF2932E1),
  ),
  BrandIcon(
    id: 'ctrip',
    label: '携程',
    group: BrandGroup.travel,
    keywords: ['ctrip', 'xiecheng', '携程', '旅行', '机票', '酒店'],
    mono: true,
    tileColor: Color(0xFF2577E3),
  ),

  // ==================== 影音 ====================
  BrandIcon(
    id: 'bilibili',
    label: '哔哩哔哩',
    group: BrandGroup.media,
    keywords: ['bilibili', 'b站', 'bl', '哔哩哔哩', '小破站'],
  ),
  BrandIcon(
    id: 'netease_music',
    label: '网易云音乐',
    group: BrandGroup.media,
    keywords: ['netease', 'wyy', '网易云', '音乐'],
  ),
  BrandIcon(
    id: 'iqiyi',
    label: '爱奇艺',
    group: BrandGroup.media,
    keywords: ['iqiyi', 'aqy', '爱奇艺'],
    mono: true,
    tileColor: Color(0xFF00BE06),
  ),
  BrandIcon(
    id: 'youku',
    label: '优酷',
    group: BrandGroup.media,
    keywords: ['youku', 'yk', '优酷'],
    mono: true,
    tileColor: Color(0xFF1FB8F0),
  ),
  BrandIcon(
    id: 'qqmusic',
    label: 'QQ音乐',
    group: BrandGroup.media,
    keywords: ['qqmusic', 'qq音乐', '音乐'],
    mono: true,
    tileColor: Color(0xFF31C27C),
  ),
  BrandIcon(
    id: 'kuaishou',
    label: '快手',
    group: BrandGroup.media,
    keywords: ['kuaishou', 'ks', '快手'],
  ),
  BrandIcon(
    id: 'netflix',
    label: 'Netflix',
    group: BrandGroup.media,
    keywords: ['netflix', 'nf', '奈飞'],
  ),
  BrandIcon(
    id: 'spotify',
    label: 'Spotify',
    group: BrandGroup.media,
    keywords: ['spotify', '音乐'],
  ),

  // ==================== AI ====================
  BrandIcon(
    id: 'openai',
    label: 'ChatGPT',
    group: BrandGroup.ai,
    keywords: ['openai', 'chatgpt', 'gpt', 'ai'],
    darkAsset: 'openai_dark',
  ),
  BrandIcon(
    id: 'gemini',
    label: 'Gemini',
    group: BrandGroup.ai,
    keywords: ['gemini', 'google', '谷歌'],
  ),
  BrandIcon(
    id: 'claude',
    label: 'Claude',
    group: BrandGroup.ai,
    keywords: ['claude', 'anthropic'],
  ),
  BrandIcon(
    id: 'deepseek',
    label: 'DeepSeek',
    group: BrandGroup.ai,
    keywords: ['deepseek', 'ds', '深度求索'],
  ),
  BrandIcon(
    id: 'doubao',
    label: '豆包',
    group: BrandGroup.ai,
    keywords: ['doubao', 'db', '豆包', '字节'],
  ),
  BrandIcon(
    id: 'kimi',
    label: 'Kimi',
    group: BrandGroup.ai,
    keywords: ['kimi', 'moonshot', '月之暗面'],
  ),

  // ==================== 其他（数码 / 运营商 / 订阅） ====================
  BrandIcon(
    id: 'apple',
    label: 'Apple',
    group: BrandGroup.other,
    keywords: ['apple', '苹果', 'appstore'],
    mono: true,
    tileColor: Color(0xFF1D1D1F),
  ),
  BrandIcon(
    id: 'huawei',
    label: '华为',
    group: BrandGroup.other,
    keywords: ['huawei', 'hw', '华为', '鸿蒙'],
  ),
  BrandIcon(
    id: 'xiaomi',
    label: '小米',
    group: BrandGroup.other,
    keywords: ['xiaomi', 'mi', '小米', '米家'],
  ),
  BrandIcon(
    id: 'china_mobile',
    label: '中国移动',
    group: BrandGroup.other,
    keywords: ['cmcc', 'yidong', '移动', '话费'],
    mono: true,
    tileColor: Color(0xFF1E88E5),
  ),
  BrandIcon(
    id: 'china_unicom',
    label: '中国联通',
    group: BrandGroup.other,
    keywords: ['unicom', 'liantong', '联通', '话费'],
    mono: true,
    tileColor: Color(0xFFE60012),
  ),
  BrandIcon(
    id: 'china_telecom',
    label: '中国电信',
    group: BrandGroup.other,
    keywords: ['telecom', 'dianxin', '电信', '话费'],
    mono: true,
    tileColor: Color(0xFF0085D0),
  ),
  BrandIcon(
    id: 'steam',
    label: 'Steam',
    group: BrandGroup.other,
    keywords: ['steam', '游戏', 'store'],
  ),
  BrandIcon(
    id: 'zhihu',
    label: '知乎',
    group: BrandGroup.other,
    keywords: ['zhihu', 'zh', '知乎'],
  ),
  BrandIcon(
    id: 'xiaohongshu',
    label: '小红书',
    group: BrandGroup.other,
    keywords: ['xiaohongshu', 'xhs', '小红书', '红薯'],
  ),
];

/// id → 品牌，供 O(1) 查找。
final Map<String, BrandIcon> _brandById = {
  for (final b in brandIconList) b.id: b,
};

/// 按 id 查品牌（不带前缀）。
BrandIcon? brandIconById(String id) => _brandById[id];

/// 解析存库值（`brand:alipay`）；不是品牌引用时返回 null。
///
/// 与 [resolveIcon] 的分工：`brand:` 前缀走这里，其余语义名仍走
/// [iconRegistry]，两套互不干扰。
BrandIcon? brandIconOf(String? value) {
  if (value == null || !value.startsWith(BrandIcon.refPrefix)) return null;
  return _brandById[value.substring(BrandIcon.refPrefix.length)];
}

/// 关键词检索；query 为空时返回全部。
List<BrandIcon> searchBrandIcons(String query) =>
    brandIconList.where((b) => b.matches(query)).toList(growable: false);

/// 按账户名推荐品牌图标（分高的在前，最多 [limit] 个）。
///
/// 用于「新建账户」：用户输入「支付宝」，图标选择区直接把支付宝排到第一位。
/// 只做够用的模糊匹配——精确 / 包含 / 关键词命中给高分，中文按二元组
/// 重合度兜底（「招行信用卡」这类能蹭到「招行」），匹配不到返回空列表。
List<BrandIcon> suggestBrandIcons(String input, {int limit = 6}) {
  final q = _normalizeName(input);
  if (q.isEmpty) return const [];
  final scored = <(BrandIcon, int)>[];
  for (final b in brandIconList) {
    final score = _matchScore(b, q);
    if (score > 0) scored.add((b, score));
  }
  scored.sort((a, b) => b.$2.compareTo(a.$2));
  return scored.take(limit).map((e) => e.$1).toList(growable: false);
}

/// 归一化：小写、去空白与常见标点（「支付宝（尾号1234）」→「支付宝尾号1234」）。
String _normalizeName(String s) => s
    .toLowerCase()
    .replaceAll(RegExp(r'[\s\-_·・.,，。()（）\[\]【】]'), '')
    .trim();

int _matchScore(BrandIcon b, String q) {
  final label = _normalizeName(b.label);
  if (label == q) return 100;

  var best = 0;
  // 名称互相包含：「支付宝余额」命中「支付宝」，「招行信用卡」命中「招行」
  if (label.length >= 2 && (label.contains(q) || q.contains(label))) {
    best = 88;
  }
  for (final raw in b.keywords) {
    final k = _normalizeName(raw);
    if (k == q) return 96;
    // 前缀命中（「招行信用卡」以「招行」开头）比中间包含更可信——
    // 否则「信用卡」这类泛词会把 Visa 排到招行前面。
    if (k.length >= 2 && q.startsWith(k)) {
      if (best < 90) best = 90;
    } else if (k.length >= 2 && q.contains(k)) {
      if (best < 78) best = 78;
    } else if (k.length >= 2 && k.contains(q)) {
      if (best < 70) best = 70;
    }
  }
  if (best > 0) return best;
  // id 包含（英文输入，如「alipay vip」）
  if (q.length >= 3 && b.id.contains(q)) return 60;
  // 中文二元组重合度兜底：至少 2 个字重合才算数，避免单字乱配
  final overlap = _bigramOverlap(q, label);
  if (overlap >= 2) return 30 + overlap * 6;
  return 0;
}

/// 两个中文字符串的二元组交集大小。
int _bigramOverlap(String a, String b) {
  if (a.length < 2 || b.length < 2) return 0;
  final grams = <String>{};
  for (var i = 0; i < b.length - 1; i++) {
    grams.add(b.substring(i, i + 2));
  }
  var hit = 0;
  for (var i = 0; i < a.length - 1; i++) {
    if (grams.contains(a.substring(i, i + 2))) hit++;
  }
  return hit;
}
