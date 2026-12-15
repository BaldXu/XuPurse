/// 自动记账：从页面文字 / 来源应用推断「这笔钱是从哪个账户付的」。
///
/// 监听不再限制应用：在微信小程序里买东西可能用微信支付，在美团里也可能
/// 用支付宝付款，所以不能只看来源应用。优先读页面上的
/// 「支付方式 / 付款方式 / 扣款方式」字段，其次才看来源应用本身
/// （支付宝 / 微信 / 银行 App）。推不出来就返回 null，由调用方回落到
/// 用户设置的默认付款账户。
library;

import 'auto_capture_models.dart';

abstract final class AutoCapturePaymentMethod {
  static const String alipay = '支付宝';
  static const String wechat = '微信';
  static const String huabei = '花呗';
  static const String yuebao = '余额宝';

  /// 页面里表示「这笔钱从哪付」的标签。
  static const List<String> _paymentLabels = [
    '支付方式',
    '付款方式',
    '扣款方式',
    '付款账户',
    '支付账户',
  ];

  /// 银行简称 → 别名列表（第一个是规范名）。
  static const Map<String, List<String>> _banks = {
    '工商银行': ['工商银行', '工行'],
    '农业银行': ['农业银行', '农行'],
    '中国银行': ['中国银行', '中行'],
    '建设银行': ['建设银行', '建行'],
    '交通银行': ['交通银行', '交行'],
    '招商银行': ['招商银行', '招行'],
    '邮储银行': ['邮储银行', '邮政储蓄', '邮政银行'],
    '中信银行': ['中信银行'],
    '民生银行': ['民生银行'],
    '光大银行': ['光大银行'],
    '兴业银行': ['兴业银行'],
    '浦发银行': ['浦发银行', '浦发'],
    '平安银行': ['平安银行'],
    '广发银行': ['广发银行'],
    '华夏银行': ['华夏银行'],
    '浙商银行': ['浙商银行'],
    '渤海银行': ['渤海银行'],
    '北京银行': ['北京银行'],
    '上海银行': ['上海银行'],
    '宁波银行': ['宁波银行'],
    '江苏银行': ['江苏银行'],
    '南京银行': ['南京银行'],
    '杭州银行': ['杭州银行'],
    '成都银行': ['成都银行'],
    '重庆银行': ['重庆银行'],
    '徽商银行': ['徽商银行'],
    '上海农商银行': ['上海农商银行'],
    '北京农商银行': ['北京农商银行'],
  };

  /// 推断付款方式；推不出来返回 null。
  static String? detect({
    required List<String> texts,
    String? sourceApp,
    String? appLabel,
  }) {
    // 1) 先看页面明确标注的支付方式：最贴近这笔交易的实际扣款账户。
    for (final value in _labeledValues(texts)) {
      final hint = canonical(value);
      if (hint != null) return hint;
    }

    // 2) 来源应用本身就是支付宝 / 微信时，默认就是该平台的账户。
    final appType = targetOfPackage(sourceApp)?.accountType;
    if (appType == 'alipay') return alipay;
    if (appType == 'wechat') return wechat;

    // 3) 来源应用是银行 App：展示名里通常带银行名。
    final fromLabel = _bankIn(appLabel ?? '', strict: true);
    if (fromLabel != null) return fromLabel;

    // 4) 最后在页面文字里找明确的「XX银行」字样（覆盖银行 App 的支付结果页）。
    for (final text in texts) {
      final bank = _bankIn(text, strict: true);
      if (bank != null) return bank;
    }
    return null;
  }

  /// 把一段支付方式文案归一成规范名（支付宝 / 微信 / 花呗 / 余额宝 / XX银行）。
  static String? canonical(String? value) {
    if (value == null) return null;
    final normalized = value.replaceAll(RegExp(r'\s+'), '');
    if (normalized.isEmpty) return null;

    if (normalized.contains(huabei)) return huabei;
    if (normalized.contains(yuebao)) return yuebao;
    if (normalized.contains('微信') ||
        normalized.contains('财付通') ||
        normalized.contains('零钱')) {
      return wechat;
    }
    if (normalized.contains(alipay) || normalized.contains('账户余额')) {
      return alipay;
    }
    final bank = _bankIn(normalized, strict: false);
    if (bank != null) return bank;

    // 页面写的是其它钱包/支付方式（云闪付、美团支付、京东白条…）时，
    // 原样保留，确认入账时按账户名匹配；匹配不到仍回落默认账户。
    final cleaned = normalized.replaceAll(RegExp(r'[（(].*?[)）]'), '');
    if (cleaned.length >= 2 &&
        cleaned.length <= 16 &&
        !RegExp(r'[0-9]').hasMatch(cleaned) &&
        !_genericValues.contains(cleaned) &&
        !_noiseWords.any(cleaned.contains)) {
      return cleaned;
    }
    return null;
  }

  static const List<String> _noiseWords = [
    '时间',
    '方式',
    '单号',
    '详情',
    '成功',
    '失败',
    '金额',
  ];

  static const Set<String> _genericValues = {
    '修改',
    '更多',
    '更改',
    '管理',
    '添加',
    '选择',
    '查看',
    '换卡',
    '更换',
    '默认',
    '银行卡',
    '信用卡',
    '储蓄卡',
    '账户',
    '余额',
  };

  /// 把规范名 / 别名映射为某个账户名是否匹配。
  static bool matchesAccountName(String hint, String accountName) {
    final normalizedName = accountName.replaceAll(RegExp(r'\s+'), '');
    if (normalizedName.isEmpty) return false;
    final lowerName = normalizedName.toLowerCase();
    final lowerHint = hint.toLowerCase();

    switch (hint) {
      case alipay:
        return normalizedName.contains('支付宝') ||
            normalizedName.contains('花呗') ||
            normalizedName.contains('余额宝');
      case wechat:
        return normalizedName.contains('微信') ||
            normalizedName.contains('零钱') ||
            normalizedName.contains('财付通');
      case huabei:
      case yuebao:
        return normalizedName.contains(hint);
      default:
        if (lowerName.contains(lowerHint)) return true;
        for (final alias in _aliasesOf(hint)) {
          if (normalizedName.contains(alias)) return true;
        }
        return false;
    }
  }

  /// 账户类型是否与付款方式匹配（支付宝 / 微信）。
  static String? accountTypeOf(String hint) => switch (hint) {
    alipay => 'alipay',
    wechat => 'wechat',
    _ => null,
  };

  static List<String> _aliasesOf(String hint) => _banks[hint] ?? [hint];

  static String? _bankIn(String text, {required bool strict}) {
    final normalized = text.replaceAll(RegExp(r'\s+'), '');
    if (normalized.isEmpty) return null;
    for (final entry in _banks.entries) {
      for (final alias in entry.value) {
        // 页面通篇扫描（strict）只认完整银行名，避免商户名/普通词误伤。
        if (strict && !alias.contains('银行')) continue;
        if (normalized.contains(alias)) return entry.key;
      }
    }
    return null;
  }

  /// 取页面里「支付方式 / 付款方式 …」标签后的值。
  static Iterable<String> _labeledValues(List<String> texts) sync* {
    for (var i = 0; i < texts.length; i++) {
      final text = texts[i].trim();
      if (text.isEmpty) continue;
      for (final label in _paymentLabels) {
        if (text == label) {
          if (i + 1 < texts.length) yield texts[i + 1];
          continue;
        }
        if (!text.startsWith(label)) continue;
        final rest = text
            .substring(label.length)
            .replaceFirst(RegExp(r'^[\s:：]+'), '')
            .trim();
        if (rest.isNotEmpty) yield rest;
      }
    }
  }
}
