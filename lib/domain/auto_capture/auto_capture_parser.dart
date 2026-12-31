/// 自动记账：统一交易解析器。
///
/// 输入是原生侧 dump 出来的「页面文字 + 屏幕坐标」，输出是候选账单。
/// 这里刻意不写死任何节点层级/XPath：只靠文本特征、关键词与阅读顺序打分，
/// 这样微信/支付宝改版、换分辨率、换字体大小都不会直接失效。
///
/// 解析不到就留空（missingFields），由 UI 标红让用户补 —— 宁可待确认，
/// 也不要猜一个错的金额入账。
library;

import '../../core/constants/enums.dart';
import '../../core/utils/amount.dart';
import 'auto_capture_models.dart';
import 'auto_capture_payment_method.dart';

class AutoCaptureParser {
  const AutoCaptureParser();

  /// 单条原始文本的长度上限（原始文本只用于人工核对，不做长期存储）。
  static const int _rawTextLimit = 2000;

  TransactionCandidate parse(NativeCaptureEvent event) {
    final ordered = _orderedTexts(event);
    final amount = _extractAmount(ordered);
    final merchant = _extractMerchant(ordered, amount?.index);
    final parsedTime = _extractTime(event.texts);
    final note = _extractNote(event.texts);
    // 页面里没有可读时间时回落到采集时刻：账单时间宁可粗略，也不能为空。
    final capturedAt = event.capturedAt == 0
        ? DateTime.now().millisecondsSinceEpoch
        : event.capturedAt;
    final time = parsedTime ?? capturedAt;
    final txId = _extractTxId(event.texts);
    // 原生侧拿不到应用名时会是包名（Android 11+ 包可见性限制），这里统一兜底。
    final appLabel = autoCaptureAppLabel(event.packageName, event.appLabel);
    final type = _extractType(
      event.texts,
      amountSign: amount?.sign ?? 0,
      hasAmount: amount != null,
    );
    final suggestion = _suggestCategory(
      sourceApp: event.packageName,
      appLabel: appLabel,
      type: type,
      merchant: merchant,
      note: note,
      texts: event.texts,
    );
    final paymentHint = AutoCapturePaymentMethod.detect(
      texts: event.texts,
      sourceApp: event.packageName,
      appLabel: appLabel,
    );

    final missing = <String>[
      if (amount == null) 'amount',
      if (merchant == null) 'merchant',
      if (parsedTime == null) 'time',
      if (txId == null) 'txId',
    ];

    var confidence = 40;
    if (amount != null) confidence += 30;
    if (merchant != null) confidence += 12;
    if (parsedTime != null) confidence += 10;
    if (txId != null) confidence += 8;
    if (type == 'unknown') confidence -= 10;
    if (confidence > 99) confidence = 99;
    if (confidence < 0) confidence = 0;

    final rawText = event.texts.join('\n');
    return TransactionCandidate(
      sourceApp: event.packageName,
      appLabel: appLabel,
      amount: amount?.value,
      merchant: merchant,
      time: time,
      type: type,
      txId: txId,
      rawText: rawText.length > _rawTextLimit
          ? rawText.substring(0, _rawTextLimit)
          : rawText,
      confidence: confidence,
      missingFields: missing,
      captureStatus: amount == null
          ? CaptureStatus.nodesUnreadable
          : event.status,
      capturedAt: capturedAt,
      amountSign: amount?.sign ?? 0,
      note: note,
      categoryName: suggestion?.name,
      categoryMatchScore: suggestion?.score ?? 0,
      paymentHint: paymentHint,
    );
  }

  // ---------- 阅读顺序 ----------

  /// 把节点按「从上到下、从左到右」排成阅读顺序。
  ///
  /// 节点快照里带坐标正是为了这一步：支付页的商户名与金额的上下关系，
  /// 是判断「哪个数字是实付金额」最稳的线索之一。
  List<_OrderedText> _orderedTexts(NativeCaptureEvent event) {
    final result = <_OrderedText>[];
    if (event.nodes.isNotEmpty) {
      final nodes = [...event.nodes]
        ..sort((a, b) {
          final dy = a.centerY.compareTo(b.centerY);
          return dy != 0 ? dy : a.left.compareTo(b.left);
        });
      for (var i = 0; i < nodes.length; i++) {
        final node = nodes[i];
        if (node.text.isEmpty) continue;
        result.add(_OrderedText(node.text, i, node.centerY, node.left));
      }
    }
    if (result.isEmpty) {
      for (var i = 0; i < event.texts.length; i++) {
        result.add(_OrderedText(event.texts[i], i, i * 10, 0));
      }
    }
    return result;
  }

  // ---------- 金额 ----------

  static final RegExp _amountWithSymbol = RegExp(
    r'[¥￥]\s*([0-9][0-9,]*(?:\.[0-9]{1,2})?)',
  );
  static final RegExp _amountWithYuan = RegExp(
    r'([0-9][0-9,]*(?:\.[0-9]{1,2})?)\s*元',
  );

  /// 支付宝/微信账单详情页的主金额带正负号：`+1,580.00` 是收入、`-25.00` 是支出。
  /// 符号是比"关键词"更可靠的方向依据（同一页里「交易成功」收支都出现）。
  static final RegExp _signedAmount = RegExp(
    r'^([+\-−＋－])?\s*[¥￥]?\s*([0-9][0-9,]*(?:\.[0-9]{1,2})?)$',
  );
  static final RegExp _plainDecimal = RegExp(r'^[0-9][0-9,]{0,8}\.[0-9]{2}$');

  /// 金额加分/减分词：付款金额类加，优惠/单号/日期类减。
  static const List<String> _amountBoost = [
    '实付',
    '付款金额',
    '支付金额',
    '交易金额',
    '合计',
    '总计',
    '金额',
    '支付',
  ];
  static const List<String> _amountPenalty = [
    '优惠',
    '立减',
    '红包',
    '抵扣',
    '积分',
    '手续费',
    '运费险',
    '单号',
    '订单号',
    '余额',
    '零钱',
    '年',
    '月',
    '日',
    '星期',
    '时间',
  ];

  _AmountMatch? _extractAmount(List<_OrderedText> ordered) {
    _AmountMatch? best;
    for (final item in ordered) {
      final text = item.text;
      if (text.isEmpty) continue;

      int score = 0;
      String? raw;
      int sign = 0;
      final trimmed = text.trim();
      final signed = _signedAmount.firstMatch(trimmed);
      final withSymbol = signed == null
          ? _amountWithSymbol.firstMatch(text)
          : null;
      final withYuan = signed == null ? _amountWithYuan.firstMatch(text) : null;
      final plain = signed == null && _plainDecimal.hasMatch(text);

      // 符号必须最先解析：普通 ¥ 匹配不能吞掉「+」或「-」。
      if (signed != null) {
        raw = signed.group(2);
        score += 4;
        final marker = signed.group(1);
        if (marker != null) sign = (marker == '+' || marker == '＋') ? 1 : -1;
      } else if (withSymbol != null) {
        raw = withSymbol.group(1);
        score += 3;
      } else if (withYuan != null) {
        raw = withYuan.group(1);
        score += 2;
      } else if (plain) {
        raw = text;
        score += 1;
      }
      if (raw == null) continue;

      // 正负号有时是独立节点（「-」「25.00」分成两个 View）：紧挨着的上一条
      // 是纯符号就把它当金额方向。支付宝账单详情/部分结果页是这种布局。
      if (sign == 0 && item.index > 0) {
        final prev = ordered[item.index - 1].text.trim();
        if (prev == '-' || prev == '−' || prev == '－') {
          sign = -1;
        } else if (prev == '+' || prev == '＋') {
          sign = 1;
        }
      }

      // 太长的文本里出现的数字多半不是"金额本身"（如账单流水段落）。
      if (text.length > 40) score -= 3;
      for (final kw in _amountBoost) {
        if (text.contains(kw)) {
          score += 2;
          break;
        }
      }
      for (final kw in _amountPenalty) {
        if (text.contains(kw)) {
          score -= 4;
          break;
        }
      }

      final value = _parseAmount(raw);
      if (value == null) continue;

      // 金额合理性：> 0 且 < 100 万元（超过基本是单号/卡号被误识别）。
      if (value <= 0 || value > 1000000 * 10000) continue;

      final candidate = _AmountMatch(
        value: value,
        index: item.index,
        score: score,
        sign: sign,
      );
      if (best == null || candidate.score > best.score) best = candidate;
    }
    // 分数太低的（比如只有一个裸数字）不采用，避免把"优惠 2.00"当实付。
    if (best != null && best.score <= 0) return null;
    return best;
  }

  int? _parseAmount(String raw) {
    final cleaned = raw.replaceAll(',', '').trim();
    final value = double.tryParse(cleaned);
    if (value == null || value.isNaN || value.isInfinite) return null;
    return yuanToAmount(value);
  }

  // ---------- 商户 ----------

  static final List<RegExp> _merchantPatterns = [
    RegExp(
      r'(?:付款给|转账给|收款方|收款人|商户名称|商户|商家名称|商家|店铺名称|店铺|卖家)[:：\s]*([^\s，,。]{2,24})',
    ),
    RegExp(r'向\s*([^\s，,。]{2,24})\s*付款'),
  ];

  /// 个人收款/转账结果页的对方昵称形态：「小号（**鑫）」。
  static final RegExp _personalNamePattern = RegExp(
    r'^.{1,20}[（(]\*{2}[^）)]*[)）]$',
  );

  static const List<String> _merchantBoost = [
    '店',
    '公司',
    '超市',
    '餐厅',
    '餐饮',
    '咖啡',
    '便利',
    '商城',
    '科技',
    '网络',
    '平台',
    '集团',
    '药房',
    '酒店',
    '书店',
    '影城',
    '加油',
    '奶茶',
    '食品',
  ];

  static const List<String> _merchantPenalty = [
    '支付成功',
    '付款成功',
    '交易成功',
    '支付完成',
    '已支付',
    '退款',
    '微信支付',
    '支付宝',
    '零钱',
    '银行卡',
    '余额',
    '支付方式',
    '交易单号',
    '订单号',
    '账单',
    '详情',
    '完成',
    '时间',
    '收款',
    '转账',
  ];

  String? _extractMerchant(List<_OrderedText> ordered, int? amountIndex) {
    // 0) 标签与值分行：支付宝账单详情里「商户名称」「收款方」是独立一行，
    //    值在下一行。只靠正则（要求同一行）会漏掉这种最常见的布局。
    const splitLabels = [
      '商户名称',
      '商户全称',
      '收款方',
      '收款人',
      '商户',
      '商家名称',
      '商家',
      '店铺名称',
      '店铺',
      '卖家',
    ];
    for (var i = 0; i + 1 < ordered.length; i++) {
      final label = ordered[i].text.trim().replaceAll(RegExp(r'[:：]$'), '');
      if (!splitLabels.contains(label)) continue;
      final raw = ordered[i + 1].text.trim();
      // 下一行是状态词/单号/时间就不当商户（避免把「交易成功」当商户）。
      if (_merchantPenalty.any(raw.contains)) continue;
      if (RegExp(r'[0-9]').hasMatch(raw) && raw.length > 12) continue;
      final value = _cleanMerchant(raw);
      if (value != null) return value;
    }

    // 1) 明确标签优先（付款给 / 收款方 …）。
    for (final item in ordered) {
      for (final pattern in _merchantPatterns) {
        final m = pattern.firstMatch(item.text);
        if (m == null) continue;
        final value = _cleanMerchant(m.group(1));
        if (value != null) return value;
      }
    }

    // 2) 个人收款/转账结果页：对方显示为「小号（**鑫）」。
    for (final item in ordered) {
      final text = item.text.trim();
      if (_personalNamePattern.hasMatch(text)) return text;
    }

    // 3) 打分兜底：像商户名的短中文文本。
    String? best;
    int bestScore = 0;
    for (final item in ordered) {
      final text = item.text.trim();
      if (text.length < 2 || text.length > 24) continue;
      if (!_hasCjk(text)) continue;
      if (_amountWithSymbol.hasMatch(text) ||
          _amountWithYuan.hasMatch(text) ||
          _plainDecimal.hasMatch(text)) {
        continue;
      }
      if (_merchantPenalty.any(text.contains)) continue;

      var score = 1;
      for (final kw in _merchantBoost) {
        if (text.contains(kw)) {
          score += 4;
          break;
        }
      }
      // 金额上方一行往往是商户名（微信支付结果页布局），但不同版本会变，
      // 只作为小幅加分，不作为唯一依据。
      if (amountIndex != null && item.index < amountIndex) score += 1;
      if (score > bestScore) {
        bestScore = score;
        best = _cleanMerchant(text);
      }
    }
    return bestScore >= 3 ? best : null;
  }

  String? _cleanMerchant(String? raw) {
    if (raw == null) return null;
    var value = raw.trim();
    // 去掉尾部标点与常见后缀噪声。
    value = value.replaceAll(RegExp(r'[，,。.：:；;]+$'), '').trim();
    if (value.length < 2 || value.length > 24) return null;
    return value;
  }

  bool _hasCjk(String text) => RegExp(r'[\u4e00-\u9fa5]').hasMatch(text);

  // ---------- 时间 ----------

  static final RegExp _fullDateTime = RegExp(
    r'(20\d{2})[-/年](\d{1,2})[-/月](\d{1,2})日?\s*(\d{1,2}):(\d{2})(?::(\d{2}))?',
  );
  static final RegExp _monthDayTime = RegExp(
    r'(\d{1,2})月(\d{1,2})日\s*(\d{1,2}):(\d{2})',
  );
  static final RegExp _createdDateTime = RegExp(
    r'(?:创建时间|交易时间|付款时间|收款时间|转账时间)[:：]?\s*(20\d{2})[-/.年](\d{1,2})[-/.月](\d{1,2})日?\s*(\d{1,2}):(\d{2})(?::(\d{2}))?',
  );
  static final RegExp _createdDateTimeSplitLabel = RegExp(
    r'^(?:创建时间|交易时间|付款时间|收款时间|转账时间)$',
  );

  int? _extractTime(List<String> texts) {
    for (var i = 0; i < texts.length; i++) {
      final text = texts[i];
      final tagged = _createdDateTime.firstMatch(text);
      if (tagged != null) {
        final parsed = _buildTime(
          int.tryParse(tagged.group(1) ?? ''),
          int.tryParse(tagged.group(2) ?? ''),
          int.tryParse(tagged.group(3) ?? ''),
          int.tryParse(tagged.group(4) ?? ''),
          int.tryParse(tagged.group(5) ?? ''),
          int.tryParse(tagged.group(6) ?? '0'),
        );
        if (parsed != null) return parsed;
      }
      if (_createdDateTimeSplitLabel.hasMatch(text.trim()) &&
          i + 1 < texts.length) {
        final next = _fullDateTime.firstMatch(texts[i + 1]);
        if (next != null) {
          final parsed = _buildTime(
            int.tryParse(next.group(1) ?? ''),
            int.tryParse(next.group(2) ?? ''),
            int.tryParse(next.group(3) ?? ''),
            int.tryParse(next.group(4) ?? ''),
            int.tryParse(next.group(5) ?? ''),
            int.tryParse(next.group(6) ?? '0'),
          );
          if (parsed != null) return parsed;
        }
      }
      final m = _fullDateTime.firstMatch(text);
      if (m != null) {
        final parsed = _buildTime(
          int.tryParse(m.group(1) ?? ''),
          int.tryParse(m.group(2) ?? ''),
          int.tryParse(m.group(3) ?? ''),
          int.tryParse(m.group(4) ?? ''),
          int.tryParse(m.group(5) ?? ''),
          int.tryParse(m.group(6) ?? '0'),
        );
        if (parsed != null) return parsed;
      }
      final md = _monthDayTime.firstMatch(text);
      if (md != null) {
        final parsed = _buildTime(
          DateTime.now().year,
          int.tryParse(md.group(1) ?? ''),
          int.tryParse(md.group(2) ?? ''),
          int.tryParse(md.group(3) ?? ''),
          int.tryParse(md.group(4) ?? ''),
          0,
        );
        if (parsed != null) return parsed;
      }
    }
    return null;
  }

  int? _buildTime(
    int? year,
    int? month,
    int? day,
    int? hour,
    int? minute,
    int? second,
  ) {
    if (year == null ||
        month == null ||
        day == null ||
        hour == null ||
        minute == null) {
      return null;
    }
    if (year < 2000 || year > 2100) return null;
    if (month < 1 || month > 12) return null;
    if (day < 1 || day > 31) return null;
    if (hour < 0 || hour > 23 || minute < 0 || minute > 59) return null;
    final dt = DateTime(year, month, day, hour, minute, second ?? 0);
    // 明显不合理的未来时间（超过 1 天）视为识别错误。
    if (dt.millisecondsSinceEpoch >
        DateTime.now().millisecondsSinceEpoch + 86400000) {
      return null;
    }
    return dt.millisecondsSinceEpoch;
  }

  // ---------- 交易单号 ----------

  static final RegExp _txIdLabeled = RegExp(
    r'(?:交易单号|订单编号|订单号|商户单号|流水号|交易号)[:：\s]*([0-9A-Za-z-]{8,40})',
  );
  static final RegExp _txIdBare = RegExp(
    r'(?:^|[^0-9])([0-9]{18,32})(?:[^0-9]|$)',
  );

  String? _extractTxId(List<String> texts) {
    for (final text in texts) {
      final m = _txIdLabeled.firstMatch(text);
      if (m != null) return m.group(1);
    }
    for (final text in texts) {
      // 裸长数字风险较高（可能是卡号/时间戳），只接受纯数字且长度足够的整条文本。
      final trimmed = text.trim();
      if (trimmed.length < 18 || trimmed.length > 32) continue;
      if (!RegExp(r'^[0-9]+$').hasMatch(trimmed)) continue;
      final m = _txIdBare.firstMatch(trimmed);
      if (m != null) return m.group(1);
    }
    return null;
  }

  // ---------- 类型 ----------

  // 「退款」单独出现太宽泛（支付结果页的「申请退款」入口也会命中），
  // 只认明确的退款结果词。
  static const List<String> _refundWords = [
    '退款成功',
    '已退款',
    '原路退回',
    '退款到账',
    '退款金额',
  ];
  static const List<String> _incomeWords = [
    '收款成功',
    '已收款',
    '收款到账',
    '到账',
    '入账',
    '收到转账',
    '转账给你',
    '已存入零钱',
  ];

  String? _extractNote(List<String> texts) {
    const labels = ['转账备注', '转账说明', '备注', '附言', '说明'];
    for (final text in texts) {
      final value = text.trim();
      for (final label in labels) {
        final pattern = RegExp(
          '^${RegExp.escape(label)}'
          r'\s*[:：]?\s*(.+)$',
        );
        final match = pattern.firstMatch(value);
        if (match != null) {
          final note = match.group(1)?.trim();
          if (note != null && note.isNotEmpty && !_isPlaceholder(note)) {
            return note;
          }
        }
      }
    }
    // 有些详情把标签和值拆成两个节点；标签后的下一行作为备注候选。
    for (var i = 0; i + 1 < texts.length; i++) {
      if (!labels.any((label) => texts[i].trim() == label)) continue;
      final value = texts[i + 1].trim();
      if (value.isNotEmpty && !_isPlaceholder(value) && value.length <= 120) {
        return value;
      }
    }
    // 转账详情明确标为「转账备注」，但老版/安全脱敏页可能只有「转账」一行。
    if (texts.any((text) => text.trim() == '转账')) return '转账';
    return null;
  }

  bool _isPlaceholder(String text) =>
      const {'无', '无备注', '暂无', '未填写', '添加', '点击添加'}.contains(text);

  String _extractType(
    List<String> texts, {
    required int amountSign,
    required bool hasAmount,
  }) {
    // 金额符号是最可靠的依据：账单详情上「交易成功」收支都出现。
    // 负数一律看作支出——「已退款」的原支出详情页也带退款字样，别误判成退款。
    if (amountSign < 0) return BillType.expense.dbName;
    if (_hasAny(texts, _refundWords)) return 'refund';
    if (amountSign > 0) return BillType.income.dbName;

    // 账单详情/结果页会把「收入」「支出」单独放一个标签节点。
    for (final text in texts) {
      final value = text.trim();
      if (value == '收入' || value == '入账') return BillType.income.dbName;
      if (value == '支出') return BillType.expense.dbName;
    }
    if (_hasAny(texts, _incomeWords)) return BillType.income.dbName;
    // 出现"支付/付款"语义才敢判支出。
    for (final text in texts) {
      if (text.contains('支付成功') ||
          text.contains('付款成功') ||
          text.contains('交易成功') ||
          text.contains('已支付') ||
          text.contains('付款')) {
        return BillType.expense.dbName;
      }
    }
    // 没有符号时，仅由明确收入语义判收入；剩余交给用户确认前的默认值。
    if (hasAmount) return BillType.expense.dbName;
    return 'unknown';
  }

  bool _hasAny(List<String> texts, List<String> words) {
    for (final text in texts) {
      for (final w in words) {
        if (text.contains(w)) return true;
      }
    }
    return false;
  }

  /// 规则型近似分类建议，只预填候选，不会自动确认入账。
  ///
  /// 评分依据：来源应用的交易类型、详情页标签/备注、商户关键词。
  /// 低于阈值不建议，保留页面默认的「其他」兜底，避免硬猜分类。
  _CategorySuggestion? _suggestCategory({
    required String sourceApp,
    required String appLabel,
    required String type,
    required String? merchant,
    required String? note,
    required List<String> texts,
  }) {
    final billType = switch (type) {
      'income' => BillType.income,
      'expense' => BillType.expense,
      _ => null,
    };
    if (billType == null) return null;

    final haystack = <String>[
      if (merchant != null) merchant,
      if (note != null) note,
      ...texts.take(40),
    ].join(' ').toLowerCase();
    final rules = billType == BillType.income
        ? _incomeCategoryRules
        : _expenseCategoryRules;

    String? bestName;
    var bestScore = 0;
    for (final entry in rules.entries) {
      var score = 0;
      for (final keyword in entry.value) {
        if (haystack.contains(keyword.toLowerCase())) {
          score += keyword.runes.length >= 3 ? 32 : 20;
        }
      }
      if (score > bestScore) {
        bestScore = score;
        bestName = entry.key;
      }
    }

    // 来源只作开关约束，不用它猜类型/分类。
    final isKnownApp =
        targetOfPackage(sourceApp) != null || appLabel.isNotEmpty;
    if (!isKnownApp || bestName == null || bestScore < 20) return null;
    return _CategorySuggestion(name: bestName, score: bestScore.clamp(0, 100));
  }

  static const Map<String, List<String>> _expenseCategoryRules = {
    '餐饮': ['餐厅', '餐饮', '咖啡', '奶茶', '外卖', '美团', '饿了么', '星巴克', '麦当劳', '肯德基'],
    '交通': ['地铁', '公交', '滴滴', '出租车', '打车', '高铁', '火车', '机票', '加油', '停车'],
    '购物': ['淘宝', '天猫', '京东', '拼多多', '超市', '便利店', '商场', '购物'],
    '红包': ['红包', '微信红包', '发红包'],
    '转出': ['转账', '转出', '转给'],
    '日用': ['日用品', '洗衣', '纸巾', '清洁'],
    '通讯网络': ['话费', '宽带', '流量', '通信'],
  };

  static const Map<String, List<String>> _incomeCategoryRules = {
    '转入': ['转账', '转入', '收款'],
    '工资': ['工资', '薪资', '薪水'],
    '兼职外快': ['兼职', '外快', '劳务'],
    '报销': ['报销'],
    '补贴': ['补贴', '津贴'],
    '理财盈利': ['理财', '收益', '利息'],
    '红包': ['红包', '收红包'],
  };
}

class _OrderedText {
  const _OrderedText(this.text, this.index, this.centerY, this.left);

  final String text;
  final int index;
  final int centerY;
  final int left;
}

class _AmountMatch {
  const _AmountMatch({
    required this.value,
    required this.index,
    required this.score,
    required this.sign,
  });

  final int value;
  final int index;
  final int score;
  final int sign;
}

/// 近似分类建议（名称 + 分数）。真正的分类 id 由确认弹层按当前账本解析。
class _CategorySuggestion {
  const _CategorySuggestion({required this.name, required this.score});

  final String name;
  final int score;
}
