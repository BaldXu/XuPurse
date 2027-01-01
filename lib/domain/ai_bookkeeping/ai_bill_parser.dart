/// AI 返回的记账 JSON → 校验后的结构化草稿。
///
/// 纯函数、不碰数据库：金额（万分之元）、类型、币种、时间都做业务校验；
/// 分类 / 标签 / 账户只接受与当前账本严格匹配的项，匹配不上就留空并写明
/// 待确认原因 —— 不回落「其他」，也不编造。
library;

import 'dart:convert';

import '../../data/database/app_database.dart';
import 'ai_bill_draft.dart';

/// 解析所需的账本上下文。
class AiBillParseContext {
  const AiBillParseContext({
    required this.categories,
    required this.accounts,
    required this.tags,
    required this.baseCurrency,
    required this.nowMs,
  });

  final List<Category> categories;
  final List<Account> accounts;
  final List<Tag> tags;
  final String baseCurrency;
  final int nowMs;
}

/// AI 返回无法解析时抛出（界面提示「AI 返回格式不符合预期」）。
class AiBillFormatException implements Exception {
  const AiBillFormatException(this.message);

  final String message;

  @override
  String toString() => message;
}

abstract final class AiBillParser {
  static AiBookkeepingResult parse(
    String rawText, {
    required AiBillParseContext context,
  }) {
    final decoded = _decodeJson(rawText);
    if (decoded == null) {
      throw const AiBillFormatException('AI 返回的内容不是有效 JSON');
    }

    final List<dynamic> items;
    final bool isTransaction;
    var reason = '';
    if (decoded is List) {
      items = decoded;
      isTransaction = items.isNotEmpty;
    } else if (decoded is Map) {
      final rawItems =
          decoded['transactions'] ?? decoded['bills'] ?? decoded['items'];
      if (rawItems is List) {
        items = rawItems;
      } else if (decoded.containsKey('amount') || decoded.containsKey('type')) {
        items = [decoded];
      } else {
        items = const [];
      }
      final flag = decoded['isTransaction'];
      isTransaction = flag is bool ? flag : items.isNotEmpty;
      reason = _text(decoded['reason']) ?? '';
    } else {
      throw const AiBillFormatException('AI 返回结构不符合预期');
    }

    if (!isTransaction) {
      return AiBookkeepingResult(
        isTransaction: false,
        reason: reason.isEmpty ? '内容不像是已发生的交易' : reason,
        bills: const [],
        rawText: rawText,
      );
    }

    final bills = <AiBillDraft>[];
    for (final item in items) {
      if (item is Map) {
        bills.add(_draftFrom(Map<String, dynamic>.from(item), context));
      }
    }
    return AiBookkeepingResult(
      isTransaction: true,
      reason: reason,
      bills: List.unmodifiable(bills),
      rawText: rawText,
    );
  }

  static Object? _decodeJson(String raw) {
    var t = raw.trim();
    if (t.isEmpty) return null;
    if (t.startsWith('```')) {
      final firstLineEnd = t.indexOf('\n');
      t = firstLineEnd >= 0
          ? t.substring(firstLineEnd + 1).trim()
          : t.substring(3).trim();
      if (t.endsWith('```')) {
        t = t.substring(0, t.length - 3).trim();
      }
    }
    try {
      return jsonDecode(t);
    } catch (_) {
      // 继续尝试从夹带说明文字的输出里抠 JSON。
    }
    final arrayFirst = t.startsWith('[');
    Object? tryObject() {
      final s = t.indexOf('{');
      final e = t.lastIndexOf('}');
      if (s < 0 || e <= s) return null;
      try {
        return jsonDecode(t.substring(s, e + 1));
      } catch (_) {
        return null;
      }
    }

    Object? tryArray() {
      final s = t.indexOf('[');
      final e = t.lastIndexOf(']');
      if (s < 0 || e <= s) return null;
      try {
        return jsonDecode(t.substring(s, e + 1));
      } catch (_) {
        return null;
      }
    }

    return arrayFirst
        ? (tryArray() ?? tryObject())
        : (tryObject() ?? tryArray());
  }

  static AiBillDraft _draftFrom(
    Map<String, dynamic> json,
    AiBillParseContext ctx,
  ) {
    final reasons = <String>[];

    final type = _typeOf(
      json['type'] ?? json['direction'] ?? json['transactionType'],
    );
    if (type == 'unknown') reasons.add('交易方向待确认');

    final amount = _amountOf(json['amount'] ?? json['total'] ?? json['money']);
    if (amount == null) reasons.add('金额未识别');

    final currency = _currencyOf(json['currency'] ?? json['currencyCode']);
    if (currency != null && currency != ctx.baseCurrency) {
      reasons.add('币种 $currency 与账本本位币 ${ctx.baseCurrency} 不一致');
    }

    final time = _timeOf(
      json['time'] ?? json['dateTime'] ?? json['date'],
      ctx.nowMs,
    );
    if (time == null) reasons.add('时间未识别');

    final merchant = _text(
      json['merchant'] ?? json['payee'] ?? json['shop'] ?? json['counterparty'],
    );

    String? categoryId;
    String? categoryPath;
    final rawCategory = _valueText(
      json['category'] ?? json['categoryName'] ?? json['categoryId'],
    );
    if (type == 'expense' || type == 'income') {
      if (rawCategory == null) {
        reasons.add('分类未识别');
      } else {
        final resolved = _resolveCategory(rawCategory, type, ctx.categories);
        if (resolved == null) {
          reasons.add('分类「$rawCategory」未匹配到现有分类');
        } else {
          categoryId = resolved.id;
          categoryPath = resolved.path;
        }
      }
    }

    final tagIds = <String>[];
    final unresolvedTags = <String>[];
    final rawTags = json['tags'];
    if (rawTags is List) {
      for (final item in rawTags) {
        final name = _valueText(item);
        if (name == null) continue;
        final tag = _resolveTag(name, ctx.tags);
        if (tag == null) {
          if (!unresolvedTags.contains(name)) unresolvedTags.add(name);
        } else if (!tagIds.contains(tag.id)) {
          tagIds.add(tag.id);
        }
      }
    }
    if (unresolvedTags.isNotEmpty) {
      reasons.add('标签未匹配：${unresolvedTags.join('、')}');
    }

    String? accountId;
    final rawAccount = _valueText(
      json['account'] ??
          json['accountName'] ??
          json['accountId'] ??
          json['payment'],
    );
    if (rawAccount != null) {
      accountId = _resolveAccount(rawAccount, ctx.accounts);
      if (accountId == null) {
        reasons.add('账户「$rawAccount」未匹配，入账时使用默认账户');
      }
    }

    final needs = <String>[];
    final rawNeeds = json['needsConfirm'] ?? json['needs_confirm'];
    if (rawNeeds is List) {
      for (final item in rawNeeds) {
        final s = _text(item);
        if (s != null && !needs.contains(s)) needs.add(s);
      }
    }
    for (final r in reasons) {
      if (!needs.contains(r)) needs.add(r);
    }

    return AiBillDraft(
      type: type,
      amount: amount,
      currencyCode: currency,
      time: time,
      merchant: merchant,
      categoryId: categoryId,
      categoryName: categoryPath,
      tagIds: List.unmodifiable(tagIds),
      accountId: accountId,
      note: _text(json['note'] ?? json['memo'] ?? json['remark']),
      evidence: _text(
        json['evidence'] ?? json['sourceText'] ?? json['source'] ?? json['raw'],
      ),
      txId: _text(
        json['txId'] ??
            json['transactionId'] ??
            json['orderNo'] ??
            json['orderId'],
      ),
      needsConfirm: List.unmodifiable(needs),
      confidence: _confidenceOf(json['confidence']),
    );
  }

  static String _typeOf(Object? raw) {
    final t = (raw ?? '').toString().trim().toLowerCase();
    if (t.isEmpty) return 'unknown';
    bool has(List<String> keys) => keys.any(t.contains);
    if (has(const ['refund', '退款', '退货', '退回'])) return 'refund';
    if (has(const ['transfer', '转账', '还款', 'repay', '转出', '转入'])) {
      return 'transfer';
    }
    if (has(const ['income', '收入', '收款', '进账', '入账'])) return 'income';
    if (has(const ['expense', '支出', '消费', '付款', '支付', '花销', 'spend'])) {
      return 'expense';
    }
    return 'unknown';
  }

  static int? _amountOf(Object? raw) {
    if (raw == null) return null;
    var s = raw.toString().trim();
    if (s.isEmpty) return null;
    s = s
        .replaceAll(RegExp(r'[¥￥$,，\s]'), '')
        .replaceAll('元', '')
        .replaceAll('−', '-')
        .replaceAll('＋', '+')
        .replaceAll('－', '-');
    if (s.startsWith('-') || s.startsWith('+')) s = s.substring(1);
    if (!RegExp(r'^\d+(?:\.\d+)?$').hasMatch(s)) return null;
    final v = double.tryParse(s);
    if (v == null || v.isNaN || v.isInfinite || v <= 0) return null;
    return (v * 10000).round();
  }

  static String? _currencyOf(Object? raw) {
    final s = (raw ?? '').toString().trim().toUpperCase();
    if (!RegExp(r'^[A-Z]{3}$').hasMatch(s)) return null;
    return s;
  }

  static int? _timeOf(Object? raw, int nowMs) {
    final t = _text(raw);
    if (t == null) return null;
    final cleaned = t
        .replaceAll('年', '-')
        .replaceAll('月', '-')
        .replaceAll('日', ' ')
        .replaceAll('/', '-')
        .replaceAll('T', ' ')
        .trim();

    DateTime? parseYmdhm(String s) {
      final m = RegExp(
        r'^(\d{4})-(\d{1,2})-(\d{1,2})(?:[ ]+(\d{1,2}):(\d{2})(?::(\d{2}))?)?',
      ).firstMatch(s);
      if (m == null) return null;
      final y = int.parse(m.group(1)!);
      final mo = int.parse(m.group(2)!);
      final d = int.parse(m.group(3)!);
      final hh = int.tryParse(m.group(4) ?? '') ?? 0;
      final mm = int.tryParse(m.group(5) ?? '') ?? 0;
      final ss = int.tryParse(m.group(6) ?? '') ?? 0;
      if (mo < 1 || mo > 12 || d < 1 || d > 31) return null;
      if (hh < 0 || hh > 23 || mm < 0 || mm > 59 || ss < 0 || ss > 59) {
        return null;
      }
      final dt = DateTime(y, mo, d, hh, mm, ss);
      if (dt.month != mo || dt.day != d) return null;
      return dt;
    }

    final full = parseYmdhm(cleaned);
    if (full != null) return full.millisecondsSinceEpoch;

    final now = DateTime.fromMillisecondsSinceEpoch(nowMs);
    final md = RegExp(
      r'^(\d{1,2})-(\d{1,2})(?:[ ]+(\d{1,2}):(\d{2})(?::(\d{2}))?)?',
    ).firstMatch(cleaned);
    if (md != null) {
      final mo = int.parse(md.group(1)!);
      final d = int.parse(md.group(2)!);
      final hh = int.tryParse(md.group(3) ?? '') ?? 0;
      final mm = int.tryParse(md.group(4) ?? '') ?? 0;
      if (mo >= 1 && mo <= 12 && d >= 1 && d <= 31 && hh <= 23 && mm <= 59) {
        final dt = DateTime(now.year, mo, d, hh, mm);
        if (dt.month == mo && dt.day == d) {
          final isFuture = dt.millisecondsSinceEpoch > nowMs + 86400000;
          if (isFuture) {
            final fixed = DateTime(now.year - 1, mo, d, hh, mm);
            if (fixed.month == mo && fixed.day == d) {
              return fixed.millisecondsSinceEpoch;
            }
          }
          return dt.millisecondsSinceEpoch;
        }
      }
    }

    final hm = RegExp(r'^(\d{1,2}):(\d{2})(?::(\d{2}))?$').firstMatch(cleaned);
    if (hm != null) {
      final hh = int.parse(hm.group(1)!);
      final mm = int.parse(hm.group(2)!);
      if (hh <= 23 && mm <= 59) {
        return DateTime(
          now.year,
          now.month,
          now.day,
          hh,
          mm,
        ).millisecondsSinceEpoch;
      }
    }
    return null;
  }

  static int _confidenceOf(Object? raw) {
    double v = 0;
    if (raw is num) {
      v = raw.toDouble();
    } else if (raw is String) {
      final t = raw.trim();
      if (t.endsWith('%')) {
        v = (double.tryParse(t.substring(0, t.length - 1)) ?? 0) / 100;
      } else {
        v = double.tryParse(t) ?? 0;
      }
    }
    if (v.isNaN || v.isInfinite || v < 0) v = 0;
    if (v <= 1) v = v * 100;
    return v.round().clamp(0, 100);
  }

  static String? _text(Object? v) {
    if (v == null) return null;
    final t = v.toString().trim();
    if (t.isEmpty) return null;
    final lower = t.toLowerCase();
    if (lower == 'null' || lower == 'none' || lower == 'n/a') return null;
    return t;
  }

  /// 值可能是字符串，也可能是 `{"name": ..., "id": ...}` 这类对象。
  static String? _valueText(Object? v) {
    if (v is Map) {
      return _text(v['path'] ?? v['name'] ?? v['id'] ?? v['value']);
    }
    return _text(v);
  }

  static _ResolvedCategory? _resolveCategory(
    String raw,
    String type,
    List<Category> categories,
  ) {
    final byId = <String, Category>{for (final c in categories) c.id: c};
    final rawId = raw.trim();
    final direct = byId[rawId];
    if (direct != null && direct.type == type) {
      return _ResolvedCategory(direct.id, categoryPathOf(direct, byId));
    }

    final scoped = categories.where((c) => c.type == type).toList();
    final key = _categoryKey(raw);

    final pathMatches = <Category>[];
    for (final c in scoped) {
      if (_categoryKey(categoryPathOf(c, byId)) == key) pathMatches.add(c);
    }
    if (pathMatches.length == 1) {
      return _ResolvedCategory(
        pathMatches.first.id,
        categoryPathOf(pathMatches.first, byId),
      );
    }
    if (pathMatches.length > 1) return null;

    final nameMatches = scoped
        .where((c) => _categoryKey(c.name) == key)
        .toList();
    if (nameMatches.length == 1) {
      return _ResolvedCategory(
        nameMatches.first.id,
        categoryPathOf(nameMatches.first, byId),
      );
    }
    return null;
  }

  /// 分类完整路径（父/子）；找不到父级时退回自身名字。
  static String categoryPathOf(Category c, Map<String, Category> byId) {
    final names = <String>[c.name];
    var parentId = c.parentId;
    var guard = 0;
    while (parentId != null && guard < 8) {
      final parent = byId[parentId];
      if (parent == null) break;
      names.insert(0, parent.name);
      parentId = parent.parentId;
      guard++;
    }
    return names.join('/');
  }

  static String _categoryKey(String s) =>
      s.replaceAll(RegExp(r'[\s>＞→\-—／/\\]+'), '').toLowerCase();

  static Tag? _resolveTag(String raw, List<Tag> tags) {
    final rawId = raw.trim();
    for (final t in tags) {
      if (t.id == rawId) return t;
    }
    final key = _categoryKey(raw);
    for (final t in tags) {
      if (_categoryKey(t.name) == key) return t;
    }
    return null;
  }

  static String? _resolveAccount(String raw, List<Account> accounts) {
    final rawTrim = raw.trim();
    for (final a in accounts) {
      if (a.id == rawTrim) return a.id;
    }
    final key = _categoryKey(raw);
    for (final a in accounts) {
      if (_categoryKey(a.name) == key) return a.id;
    }
    return null;
  }
}

class _ResolvedCategory {
  const _ResolvedCategory(this.id, this.path);

  final String id;
  final String path;
}
