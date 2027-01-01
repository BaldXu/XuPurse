import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:xupurse/core/constants/enums.dart';
import 'package:xupurse/data/database/app_database.dart';
import 'package:xupurse/data/repositories/account_repository.dart';
import 'package:xupurse/data/repositories/ai_ledger_query_repository.dart';
import 'package:xupurse/data/repositories/bill_list_repository.dart';
import 'package:xupurse/data/repositories/category_repository.dart';
import 'package:xupurse/data/repositories/snapshot_repository.dart';
import 'package:xupurse/data/repositories/tag_repository.dart';
import 'package:xupurse/domain/ai/ai_scope.dart';
import 'package:xupurse/domain/ai/ai_types.dart';
import 'package:xupurse/domain/ai/tools/ai_date.dart';
import 'package:xupurse/domain/ai/tools/ai_ledger.dart';
import 'package:xupurse/domain/ai/tools/ai_tool.dart';
import 'package:xupurse/domain/ai/tools/ai_tool_dispatcher.dart';
import 'package:xupurse/domain/ai/tools/ai_tool_policy.dart';
import 'package:xupurse/domain/ai/tools/ai_tool_schema.dart';
import 'package:xupurse/domain/ai/tools/builtin/bill_tools.dart';
import 'package:xupurse/domain/budget/budget_service.dart';

AiScope _detailScope() => AiScope(
  enabled: true,
  range: AiScopeRange.m6,
  includeAssets: true,
  includeIncomeExpense: true,
  includeCategories: true,
  categoryTopN: 10,
  includeTags: false,
  includeRemarks: false,
  mode: AiDataMode.detail,
  detailRange: AiAnalysisRange.custom,
  detailCustomStart: DateTime(2026, 1, 1).millisecondsSinceEpoch,
  detailCustomEnd: DateTime(2026, 1, 31).millisecondsSinceEpoch,
  detailIncludeNotes: false,
  detailPrivacyAcked: true,
);

AiLedger _ledger(AppDatabase db) => AiLedger(
  query: AiLedgerQueryRepository(db),
  accountRepo: AccountRepository(db),
  categoryRepo: CategoryRepository(db),
  tagRepo: TagRepository(db),
  listRepo: BillListRepository(db),
  snapshotRepo: SnapshotRepository(db),
  budgetService: BudgetService(db),
  baseCurrency: 'CNY',
  rates: const {},
);

void main() {
  group('日期工具', () {
    test('解析 YYYY-MM-DD 与含首尾的区间', () {
      expect(parseAiDay('2026-1-5'), DateTime(2026, 1, 5));
      expect(parseAiDay('2026-02-30'), isNull);
      expect(parseAiDay('bad'), isNull);
      final r = parseAiDateRange('2026-01-01', '2026-01-31')!;
      expect(r.start, DateTime(2026, 1, 1).millisecondsSinceEpoch);
      expect(r.end, DateTime(2026, 2, 1).millisecondsSinceEpoch);
      expect(parseAiDateRange('2026-02-01', '2026-01-01'), isNull);
    });

    test('上一周期按自然日历对齐', () {
      final month = aiPreviousCalendarRange(
        DateTime(2026, 9).millisecondsSinceEpoch,
        DateTime(2026, 10).millisecondsSinceEpoch,
      );
      expect(month.start, DateTime(2026, 8).millisecondsSinceEpoch);
      expect(month.end, DateTime(2026, 9).millisecondsSinceEpoch);

      final year = aiPreviousCalendarRange(
        DateTime(2026).millisecondsSinceEpoch,
        DateTime(2027).millisecondsSinceEpoch,
      );
      expect(year.start, DateTime(2025).millisecondsSinceEpoch);
      expect(year.end, DateTime(2026).millisecondsSinceEpoch);

      final plain = aiPreviousCalendarRange(
        DateTime(2026, 6, 15).millisecondsSinceEpoch,
        DateTime(2026, 7, 15).millisecondsSinceEpoch,
      );
      expect(plain.start, DateTime(2026, 5, 16).millisecondsSinceEpoch);
      expect(plain.end, DateTime(2026, 6, 15).millisecondsSinceEpoch);
    });

    test('去年同期平移一年', () {
      final y = aiYearOverYearRange(
        DateTime(2026, 3, 1).millisecondsSinceEpoch,
        DateTime(2026, 4, 1).millisecondsSinceEpoch,
      );
      expect(y.start, DateTime(2025, 3, 1).millisecondsSinceEpoch);
      expect(y.end, DateTime(2025, 4, 1).millisecondsSinceEpoch);
    });
  });

  group('工具参数校验', () {
    final schema = <String, dynamic>{
      'type': 'object',
      'properties': {
        'start': {'type': 'string'},
        'limit': {'type': 'integer', 'minimum': 1, 'maximum': 50},
        'kind': {
          'type': 'string',
          'enum': ['a', 'b'],
        },
      },
      'required': ['start'],
      'additionalProperties': false,
    };

    test('必填 / 类型 / 范围 / 枚举 / 多余字段', () {
      expect(validateAiToolArgs(schema, {}), contains('缺少必填'));
      expect(validateAiToolArgs(schema, {'start': 1}), contains('字符串'));
      expect(
        validateAiToolArgs(schema, {'start': 'x', 'limit': 51}),
        contains('不能大于'),
      );
      expect(
        validateAiToolArgs(schema, {'start': 'x', 'kind': 'c'}),
        contains('只能取'),
      );
      expect(
        validateAiToolArgs(schema, {'start': 'x', 'extra': 1}),
        contains('不支持的参数'),
      );
      expect(validateAiToolArgs(schema, {'start': 'x', 'limit': 20}), isNull);
      expect(
        validateAiToolArgs(schema, {'start': 'x', 'limit': 2.5}),
        contains('整数'),
      );
    });
  });

  group('权限策略', () {
    test('标准模式与详细模式派生开关', () {
      const summaryOff = AiScope(
        enabled: false,
        range: AiScopeRange.m6,
        includeAssets: false,
        includeIncomeExpense: false,
        includeCategories: false,
        categoryTopN: 10,
        includeTags: false,
        includeRemarks: false,
      );
      final p = AiToolPolicy(summaryOff);
      expect(p.dataEnabled, isFalse);
      expect(p.allowDetailBills, isFalse);
      expect(p.allowAggregates, isFalse);

      final detail = _detailScope();
      final dp = AiToolPolicy(detail);
      expect(dp.dataEnabled, isTrue);
      expect(dp.allowDetailBills, isTrue);
      expect(dp.allowNotes, isFalse);
      expect(dp.allowTags, isFalse);
    });
  });

  group('账单工具（内存库）', () {
    late AppDatabase db;

    setUp(() async {
      db = AppDatabase.memory();
      final t = DateTime(2026).millisecondsSinceEpoch;
      await db
          .into(db.categories)
          .insert(
            CategoriesCompanion.insert(
              id: 'cat-food',
              type: BillType.expense.name,
              name: '餐饮',
              createdAt: t,
              updatedAt: t,
            ),
          );
      await db
          .into(db.accounts)
          .insert(
            AccountsCompanion.insert(
              id: 'acc',
              name: '现金',
              category: 'fund',
              type: 'cash',
              createdAt: t,
              updatedAt: t,
            ),
          );
      Future<void> addBill(
        String id,
        int amount,
        DateTime time, {
        String? extra,
      }) => db
          .into(db.bills)
          .insert(
            BillsCompanion.insert(
              id: id,
              type: BillType.expense.name,
              categoryId: 'cat-food',
              amount: amount,
              accountId: const Value('acc'),
              time: time.millisecondsSinceEpoch,
              createdAt: t,
              updatedAt: t,
              extra: Value(extra),
            ),
          );
      await addBill('b1', 1000000, DateTime(2026, 1, 15)); // 100 元
      await addBill('b2', 500000, DateTime(2026, 1, 20)); // 50 元
      await addBill(
        'b3',
        2000000,
        DateTime(2026, 1, 21),
        extra: '{"excludeFromStats":true}',
      );
    });

    tearDown(() async {
      await db.close();
    });

    test('stats_bills：排除不计入收支、分类分组与金额', () async {
      final ctx = AiToolContext(
        ledger: _ledger(db),
        policy: AiToolPolicy(_detailScope()),
        now: DateTime(2026, 1, 31),
      );
      final dispatcher = AiToolDispatcher(tools: [statsBillsTool], context: ctx);
      final exec = await dispatcher.execute(
        const AiToolCall(
          id: 'c1',
          name: 'stats_bills',
          arguments: {
            'start_date': '2026-01-01',
            'end_date': '2026-01-31',
            'type': 'expense',
            'group_by': 'category',
          },
        ),
      );
      expect(exec.ok, isTrue);
      final body = jsonDecode(exec.content) as Map<String, dynamic>;
      final data = body['data'] as Map<String, dynamic>;
      final totals = data['totals'] as Map<String, dynamic>;
      expect((totals['expense'] as num).toDouble(), 150.0);
      final buckets = data['buckets'] as List<dynamic>;
      expect(buckets.length, 1);
      expect((buckets.first as Map)['name'], '餐饮');
      expect(((buckets.first as Map)['amount'] as num).toDouble(), 150.0);
    });

    test('query_bills：逐笔返回、分页与合计', () async {
      final ctx = AiToolContext(
        ledger: _ledger(db),
        policy: AiToolPolicy(_detailScope()),
        now: DateTime(2026, 1, 31),
      );
      final dispatcher = AiToolDispatcher(tools: [queryBillsTool], context: ctx);
      final exec = await dispatcher.execute(
        const AiToolCall(
          id: 'c2',
          name: 'query_bills',
          arguments: {
            'start_date': '2026-01-01',
            'end_date': '2026-01-31',
            'type': 'expense',
            'page_size': 10,
          },
        ),
      );
      expect(exec.ok, isTrue);
      final data =
          (jsonDecode(exec.content) as Map<String, dynamic>)['data']
              as Map<String, dynamic>;
      expect(data['total_matching'], 2);
      final items = data['items'] as List<dynamic>;
      expect(items.length, 2);
      expect((items.first as Map)['category'], '餐饮');
    });

    test('超出授权范围 / 未授权逐笔（标准模式）', () async {
      final ctx = AiToolContext(
        ledger: _ledger(db),
        policy: AiToolPolicy(_detailScope()),
        now: DateTime(2026, 1, 31),
      );
      final dispatcher = AiToolDispatcher(tools: [queryBillsTool], context: ctx);
      final exec = await dispatcher.execute(
        const AiToolCall(
          id: 'c3',
          name: 'query_bills',
          arguments: {
            'start_date': '2025-12-01',
            'end_date': '2025-12-31',
          },
        ),
      );
      expect(exec.ok, isFalse);
      expect(exec.trace.error, contains('超出已授权'));

      const summary = AiScope(
        enabled: true,
        range: AiScopeRange.m6,
        includeAssets: true,
        includeIncomeExpense: true,
        includeCategories: true,
        categoryTopN: 10,
        includeTags: false,
        includeRemarks: false,
      );
      final ctx2 = AiToolContext(
        ledger: _ledger(db),
        policy: const AiToolPolicy(summary),
        now: DateTime(2026, 1, 31),
      );
      final dispatcher2 = AiToolDispatcher(
        tools: [queryBillsTool],
        context: ctx2,
      );
      final exec2 = await dispatcher2.execute(
        const AiToolCall(
          id: 'c4',
          name: 'query_bills',
          arguments: {
            'start_date': '2026-01-01',
            'end_date': '2026-01-31',
          },
        ),
      );
      expect(exec2.ok, isFalse);
      expect(exec2.trace.error, contains('标准'));
    });

    test('未知工具与参数校验失败的结构化错误', () async {
      final ctx = AiToolContext(
        ledger: _ledger(db),
        policy: AiToolPolicy(_detailScope()),
        now: DateTime(2026, 1, 31),
      );
      final dispatcher = AiToolDispatcher(tools: [statsBillsTool], context: ctx);
      final unknown = await dispatcher.execute(
        const AiToolCall(id: 'x', name: 'no_such_tool', arguments: {}),
      );
      expect(unknown.ok, isFalse);
      expect(unknown.trace.error, contains('未知工具'));

      final missing = await dispatcher.execute(
        const AiToolCall(id: 'y', name: 'stats_bills', arguments: {}),
      );
      expect(missing.ok, isFalse);
      expect(missing.trace.error, contains('缺少必填'));
    });
  });
}
