import 'package:colorful_iconify_flutter/icons/twemoji.dart' as tw;
import 'package:flutter/material.dart';

/// 货币展示元信息配置：旗帜（国旗/区旗）+ 中文名 + 专属颜色。
///
/// 资产页账户余额、汇率设置页等按币种着色时统一从这里取；
/// 新币种只需在 [currencies] 增一行（code → 旗帜 + 颜色）。
/// 颜色一律选深色系（保证文字可读性），避免过浅。
class XpCurrencyMeta {
  const XpCurrencyMeta({
    required this.flag,
    required this.flagSvg,
    required this.label,
    required this.color,
    this.keywords = const [],
  });

  /// 国家/地区旗帜 emoji（如 🇨🇳 🇺🇸 🇭🇰）。
  ///
  /// 仅作无图形环境下的兜底/语义用途；界面优先用 [flagSvg] 渲染，
  /// 避免 Windows/Web 上系统 emoji 字体把旗帜降级成「CN/US」两个字母。
  final String flag;

  /// Twemoji 的旗帜 SVG 源码（36×36，自带圆角），跨平台稳定显示真旗帜。
  final String flagSvg;

  /// 中文展示名（如「人民币」「港币」）。
  final String label;

  /// 该货币专属色（余额文字/图标着色）。
  final Color color;

  /// 检索关键词：国家/地区、英文名、拼音首字母等。
  final List<String> keywords;

  /// 名称/关键词匹配（币种代码由 [XpCurrencyMetaConfig.searchCurrencyCodes] 匹配）。
  bool matches(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return false;
    if (label.toLowerCase().contains(q)) return true;
    for (final k in keywords) {
      if (k.toLowerCase().contains(q)) return true;
    }
    return false;
  }
}

/// 货币配置表：code → 旗帜 + 中文名 + 颜色。
abstract final class XpCurrencyMetaConfig {
  static const Map<String, XpCurrencyMeta> currencies = {
    // 人民币：中国国旗 / 红
    'CNY': XpCurrencyMeta(
      flag: '🇨🇳',
      flagSvg: tw.Twemoji.flag_china,
      label: '人民币',
      color: Color(0xFFE0322D),
      keywords: ['rmb', 'cny', '中国', 'china', 'yuan'],
    ),
    // 美元：美国国旗 / 蓝
    'USD': XpCurrencyMeta(
      flag: '🇺🇸',
      flagSvg: tw.Twemoji.flag_united_states,
      label: '美元',
      color: Color(0xFF1F4FA3),
      keywords: ['usd', '美国', 'usa', 'dollar', '美金'],
    ),
    // 欧元：欧盟旗 / 深蓝
    'EUR': XpCurrencyMeta(
      flag: '🇪🇺',
      flagSvg: tw.Twemoji.flag_european_union,
      label: '欧元',
      color: Color(0xFF1D3A8F),
      keywords: ['eur', '欧盟', 'euro', 'eu'],
    ),
    // 日元：日本国旗 / 深红
    'JPY': XpCurrencyMeta(
      flag: '🇯🇵',
      flagSvg: tw.Twemoji.flag_japan,
      label: '日元',
      color: Color(0xFFC72B2B),
      keywords: ['jpy', '日本', 'japan', 'yen', '日圆'],
    ),
    // 港元：香港区旗 / 粉
    'HKD': XpCurrencyMeta(
      flag: '🇭🇰',
      flagSvg: tw.Twemoji.flag_hong_kong_sar_china,
      label: '港币',
      color: Color(0xFFE26BA8),
      keywords: ['hkd', '香港', 'hongkong', 'hk', '港元'],
    ),
    // 英镑：英国国旗 / 深蓝
    'GBP': XpCurrencyMeta(
      flag: '🇬🇧',
      flagSvg: tw.Twemoji.flag_united_kingdom,
      label: '英镑',
      color: Color(0xFF1B3A6B),
      keywords: ['gbp', '英国', 'uk', 'pound'],
    ),
    // 韩元：韩国国旗 / 蓝
    'KRW': XpCurrencyMeta(
      flag: '🇰🇷',
      flagSvg: tw.Twemoji.flag_south_korea,
      label: '韩元',
      color: Color(0xFF2E5FA3),
      keywords: ['krw', '韩国', 'korea', 'won'],
    ),
    // 新加坡元：新加坡国旗 / 红
    'SGD': XpCurrencyMeta(
      flag: '🇸🇬',
      flagSvg: tw.Twemoji.flag_singapore,
      label: '新加坡元',
      color: Color(0xFFE0443A),
      keywords: ['sgd', '新加坡', 'singapore', '新币'],
    ),
    // 澳元：澳大利亚国旗 / 藏蓝
    'AUD': XpCurrencyMeta(
      flag: '🇦🇺',
      flagSvg: tw.Twemoji.flag_australia,
      label: '澳元',
      color: Color(0xFF1B3A6B),
      keywords: ['aud', '澳大利亚', '澳洲', 'australia'],
    ),
    // 加元：加拿大国旗 / 红
    'CAD': XpCurrencyMeta(
      flag: '🇨🇦',
      flagSvg: tw.Twemoji.flag_canada,
      label: '加元',
      color: Color(0xFFD9443C),
      keywords: ['cad', '加拿大', 'canada'],
    ),
    // 泰铢：泰国国旗 / 深蓝
    'THB': XpCurrencyMeta(
      flag: '🇹🇭',
      flagSvg: tw.Twemoji.flag_thailand,
      label: '泰铢',
      color: Color(0xFF233B8F),
      keywords: ['thb', '泰国', 'thailand', 'baht'],
    ),
    // 新台币：台湾地区旗帜 / 深蓝
    'TWD': XpCurrencyMeta(
      flag: '🇹🇼',
      flagSvg: tw.Twemoji.flag_taiwan,
      label: '新台币',
      color: Color(0xFF1F4FA3),
      keywords: ['twd', '台湾', 'taiwan', '台币'],
    ),
    // 林吉特：马来西亚国旗 / 深蓝
    'MYR': XpCurrencyMeta(
      flag: '🇲🇾',
      flagSvg: tw.Twemoji.flag_malaysia,
      label: '林吉特',
      color: Color(0xFF1F3A93),
      keywords: ['myr', '马来西亚', 'malaysia', '马币', 'ringgit'],
    ),
    // 印度卢比：印度国旗 / 深蓝
    'INR': XpCurrencyMeta(
      flag: '🇮🇳',
      flagSvg: tw.Twemoji.flag_india,
      label: '印度卢比',
      color: Color(0xFF1B3A8F),
      keywords: ['inr', '印度', 'india', 'rupee'],
    ),
    // 卢布：俄罗斯国旗 / 深蓝
    'RUB': XpCurrencyMeta(
      flag: '🇷🇺',
      flagSvg: tw.Twemoji.flag_russia,
      label: '卢布',
      color: Color(0xFF29408F),
      keywords: ['rub', '俄罗斯', 'russia', 'ruble'],
    ),
  };

  /// 未收录币种的兜底：地球旗帜 + 主文字色。
  static const XpCurrencyMeta fallback = XpCurrencyMeta(
    flag: '🌐',
    flagSvg: tw.Twemoji.globe_with_meridians,
    label: '未知币种',
    color: Color(0xFF18212B),
  );

  /// 取币种元信息（未收录走 [fallback]）。
  static XpCurrencyMeta metaOf(String code) => currencies[code] ?? fallback;

  /// 取币种中文名。
  static String labelOf(String code) => metaOf(code).label;

  /// 取币种国旗 emoji。
  static String flagOf(String code) => metaOf(code).flag;

  /// 取币种专属色。
  static Color colorOf(String code) => metaOf(code).color;

  /// 全部内置币种代码（按配置顺序，CNY 在前）。
  static List<String> get currencyCodes =>
      currencies.keys.toList(growable: false);

  /// 按代码 / 中文名 / 国家地区 / 英文关键词搜索币种；空查询返回全部。
  static List<String> searchCurrencyCodes(String query) {
    final q = query.trim();
    if (q.isEmpty) return currencyCodes;
    final lower = q.toLowerCase();
    return [
      for (final e in currencies.entries)
        if (e.key.toLowerCase().contains(lower) || e.value.matches(q)) e.key,
    ];
  }
}

/// 图标引用前缀：账户 `icon` 字段存 `currency:CNY` 这类值，
/// 由 [AppIcon] 统一渲染成对应旗帜，不依赖图标包切换。
const String kCurrencyIconPrefix = 'currency:';

/// 构造币种图标引用（如 `CNY` → `currency:CNY`）。
String currencyIconRef(String code) => '$kCurrencyIconPrefix$code';

/// 解析币种图标引用；不是币种引用时返回 null。
String? currencyCodeOfIconRef(String? ref) {
  if (ref == null || !ref.startsWith(kCurrencyIconPrefix)) return null;
  final code = ref.substring(kCurrencyIconPrefix.length).trim().toUpperCase();
  return code.isEmpty ? null : code;
}
