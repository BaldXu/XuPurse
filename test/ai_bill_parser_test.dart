import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:xupurse/data/database/app_database.dart';
import 'package:xupurse/domain/ai_bookkeeping/ai_bill_parser.dart';

Category _cat(String id, String type, String name, {String? parentId}) =>
    Category(
      id: id,
      type: type,
      name: name,
      parentId: parentId,
      customName: false,
      defaultSelect: false,
      sort: 0,
      createdAt: 0,
      updatedAt: 0,
    );

Account _acc(String id, String name) => Account(
  id: id,
  name: name,
  category: 'fund',
  type: 'alipay',
  initialBalance: 0,
  currentBalance: 0,
  currency: 'CNY',
  includeInAssets: true,
  enabled: true,
  hideAmount: false,
  createdAt: 0,
  updatedAt: 0,
);

Tag _tag(String id, String name) =>
    Tag(id: id, name: name, sort: 0, createdAt: 0, updatedAt: 0);

void main() {
  final ctx = AiBillParseContext(
    categories: [
      _cat('c-food', 'expense', '餐饮'),
      _cat('c-drink', 'expense', '饮品', parentId: 'c-food'),
      _cat('c-coffee', 'expense', '咖啡', parentId: 'c-food'),
      _cat('c-other', 'expense', '其他'),
      _cat('c-income', 'income', '工资', parentId: 'c-in'),
      _cat('c-in', 'income', '收入'),
    ],
    accounts: [_acc('a-hb', '花呗'), _acc('a-alipay', '支付宝')],
    tags: [_tag('t-travel', '出差')],
    baseCurrency: 'CNY',
    nowMs: DateTime(2026, 1, 1, 20).millisecondsSinceEpoch,
  );

  test('完整支出：金额/时间/分类/标签/账户/置信度', () {
    final raw = jsonEncode({
      'isTransaction': true,
      'transactions': [
        {
          'type': 'expense',
          'amount': '¥12.50',
          'currency': 'CNY',
          'time': '2026-01-01 12:30',
          'merchant': '瑞幸咖啡',
          'category': '餐饮>饮品',
          'tags': ['出差'],
          'account': '花呗',
          'txId': 'T123',
          'note': '拿铁',
          'evidence': '支付成功 ¥12.50',
          'confidence': 0.86,
          'needsConfirm': [],
        },
      ],
    });
    final r = AiBillParser.parse(raw, context: ctx);
    expect(r.isTransaction, isTrue);
    expect(r.bills, hasLength(1));
    final b = r.bills.single;
    expect(b.type, 'expense');
    expect(b.amount, 125000);
    expect(b.currencyCode, 'CNY');
    expect(b.time, DateTime(2026, 1, 1, 12, 30).millisecondsSinceEpoch);
    expect(b.merchant, '瑞幸咖啡');
    expect(b.categoryId, 'c-drink');
    expect(b.categoryName, '餐饮/饮品');
    expect(b.tagIds, ['t-travel']);
    expect(b.accountId, 'a-hb');
    expect(b.confidence, 86);
    expect(b.needsConfirm, isEmpty);
  });

  test('金额/分类缺失不编造，写待确认原因', () {
    final raw = jsonEncode({
      'transactions': [
        {'type': 'expense', 'amount': 'abc', 'category': '不存在', 'tags': ['无此标签']},
      ],
    });
    final r = AiBillParser.parse(raw, context: ctx);
    final b = r.bills.single;
    expect(b.amount, isNull);
    expect(b.categoryId, isNull);
    expect(b.tagIds, isEmpty);
    expect(b.needsConfirm, contains('金额未识别'));
    expect(b.needsConfirm.any((e) => e.contains('分类')), isTrue);
    expect(b.needsConfirm.any((e) => e.contains('标签未匹配')), isTrue);
    expect(b.needsConfirm, contains('时间未识别'));
  });

  test('非交易内容', () {
    final raw = jsonEncode({
      'isTransaction': false,
      'reason': '这是商品浏览页，尚未下单',
      'transactions': [],
    });
    final r = AiBillParser.parse(raw, context: ctx);
    expect(r.isTransaction, isFalse);
    expect(r.bills, isEmpty);
    expect(r.reason, contains('商品浏览'));
  });

  test('退款/转账/还款方向 + 信用卡还款不算消费', () {
    final raw = jsonEncode({
      'transactions': [
        {'type': '退款', 'amount': 10},
        {'type': '还款', 'amount': 100},
      ],
    });
    final r = AiBillParser.parse(raw, context: ctx);
    expect(r.bills[0].type, 'refund');
    expect(r.bills[0].amount, 100000);
    expect(r.bills[1].type, 'transfer');
  });

  test('非 JSON 抛格式异常', () {
    expect(
      () => AiBillParser.parse('抱歉，我看不清这张图', context: ctx),
      throwsA(isA<AiBillFormatException>()),
    );
  });
}
