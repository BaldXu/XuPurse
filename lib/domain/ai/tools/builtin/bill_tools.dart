import '../../../../data/database/app_database.dart';
import '../../../../data/repositories/ai_ledger_query_repository.dart';
import '../ai_date.dart';
import '../ai_tool.dart';

Map<String, dynamic> _prop(
  String type,
  String description, {
  List<String>? values,
  num? minimum,
  num? maximum,
  int? maxLength,
}) => {
  'type': type,
  'description': description,
  if (values != null) 'enum': values,
  if (minimum != null) 'minimum': minimum,
  if (maximum != null) 'maximum': maximum,
  if (maxLength != null) 'maxLength': maxLength,
};

Map<String, dynamic> _objectSchema(
  Map<String, dynamic> props,
  List<String> required,
) => {
  'type': 'object',
  'properties': props,
  if (required.isNotEmpty) 'required': required,
  'additionalProperties': false,
};

Map<String, dynamic> _dateProps() => {
  'start_date': _prop(
    'string',
    '开始日期，格式 YYYY-MM-DD（含当天，本地时区）',
  ),
  'end_date': _prop(
    'string',
    '结束日期，格式 YYYY-MM-DD（含当天，本地时区）',
  ),
};

Map<String, dynamic> _filterProps() => {
  'category': _prop(
    'string',
    '分类名，支持一级分类或「父/子」路径（如 餐饮/午餐）；可省略',
    maxLength: 60,
  ),
  'account': _prop('string', '账户名；可省略', maxLength: 60),
  'tag': _prop(
    'string',
    '标签名；可省略（需用户已开启标签授权）',
    maxLength: 60,
  ),
  'list_name': _prop('string', '消费清单名称；可省略', maxLength: 60),
  'min_amount': _prop(
    'number',
    '最小金额（元，>= 0，按账单原始金额过滤）；可省略',
    minimum: 0,
  ),
  'max_amount': _prop(
    'number',
    '最大金额（元，>= 0，按账单原始金额过滤）；可省略',
    minimum: 0,
  ),
  'keyword': _prop(
    'string',
    '备注关键词；可省略（需用户已开启备注授权）',
    maxLength: 60,
  ),
};

final AiTool queryBillsTool = AiTool(
  label: '查询账单',
  spec: AiToolSpec(
    name: 'query_bills',
    description:
        '按条件查询账本中的逐笔账单（只读，需用户处于详细模式）。'
        '可按日期、收支类型、分类、账户、标签、金额区间、备注关键词、消费清单筛选，'
        '分页返回。金额单位为元；支出为扣除退款后的净额。',
    parameters: _objectSchema(
      {
        ..._dateProps(),
        'type': _prop(
          'string',
          '收支类型，默认 all',
          values: ['expense', 'income', 'transfer', 'all'],
        ),
        'page': _prop('integer', '页码，从 1 开始，默认 1', minimum: 1, maximum: 1000),
        'page_size': _prop(
          'integer',
          '每页条数，默认 20，最大 50',
          minimum: 1,
          maximum: 50,
        ),
        ..._filterProps(),
      },
      ['start_date', 'end_date'],
    ),
  ),
  handler: _queryBillsHandler,
);

final AiTool statsBillsTool = AiTool(
  label: '统计账单',
  spec: AiToolSpec(
    name: 'stats_bills',
    description:
        '按条件统计本机账单（只读聚合）：指定时间范围内收入/支出合计、笔数、'
        '日均支出；可按分类、标签、月、日分组，并可计算上一周期（环比）或去年同期（同比）。'
        '金额单位为元；支出为扣除退款后的净额；不含「不计入收支」账单。',
    parameters: _objectSchema(
      {
        ..._dateProps(),
        'type': _prop(
          'string',
          '统计的收支类型，默认 expense',
          values: ['expense', 'income', 'all'],
        ),
        'group_by': _prop(
          'string',
          '分组方式，默认 none；category/tag 只能配合 expense 或 income',
          values: ['none', 'category', 'tag', 'month', 'day'],
        ),
        'compare': _prop(
          'string',
          '对比周期：none=不对比；previous=上一周期（自然日历对齐）；year_over_year=去年同期。默认 none',
          values: ['none', 'previous', 'year_over_year'],
        ),
        'limit': _prop(
          'integer',
          '分组结果最多返回条数，默认 20，最大 60',
          minimum: 1,
          maximum: 60,
        ),
        ..._filterProps(),
      },
      ['start_date', 'end_date'],
    ),
  ),
  handler: _statsBillsHandler,
);

class _FilterBuild {
  const _FilterBuild({this.filter, this.error});

  final AiBillFilter? filter;
  final String? error;
}

Future<_FilterBuild> _buildFilter({
  required Map<String, dynamic> args,
  required AiToolContext ctx,
  required int start,
  required int end,
  String? type,
  bool includeTransfers = false,
}) async {
  final keyword = (args['keyword'] as String?)?.trim();
  if (keyword != null &&
      keyword.isNotEmpty &&
      !ctx.policy.allowKeywordFilter) {
    return _FilterBuild(
      error: '用户未授权按备注关键词查询（需先在「数据范围设置」开启备注授权）。',
    );
  }
  final tagName = (args['tag'] as String?)?.trim();
  if (tagName != null && tagName.isNotEmpty && !ctx.policy.allowTags) {
    return _FilterBuild(
      error: '用户未授权按标签查询（需先在「数据范围设置」开启标签）。',
    );
  }
  final cat = await ctx.ledger.resolveCategoryIds(
    args['category'] as String?,
    type: type == 'transfer' ? null : type,
  );
  if (cat.error != null) return _FilterBuild(error: cat.error!);
  final acc = await ctx.ledger.resolveAccountIds(args['account'] as String?);
  if (acc.error != null) return _FilterBuild(error: acc.error!);
  final tag = await ctx.ledger.resolveTagIds(tagName);
  if (tag.error != null) return _FilterBuild(error: tag.error!);
  final list = await ctx.ledger.resolveListIds(args['list_name'] as String?);
  if (list.error != null) return _FilterBuild(error: list.error!);
  final minAmount = _yuanToFen4(args['min_amount'] as num?);
  final maxAmount = _yuanToFen4(args['max_amount'] as num?);
  if (minAmount != null && maxAmount != null && minAmount > maxAmount) {
    return const _FilterBuild(error: 'min_amount 不能大于 max_amount');
  }
  return _FilterBuild(
    filter: AiBillFilter(
      start: start,
      end: end,
      type: type,
      categoryIds: cat.ids,
      accountIds: acc.ids,
      tagIds: tag.ids,
      listIds: list.ids,
      minAmount: minAmount,
      maxAmount: maxAmount,
      keyword: (keyword == null || keyword.isEmpty) ? null : keyword,
      includeTransfers: includeTransfers,
    ),
  );
}

Future<AiToolResult> _queryBillsHandler(
  Map<String, dynamic> args,
  AiToolContext ctx,
) async {
  if (!ctx.policy.allowDetailBills) {
    return const AiToolResult.error(
      '当前是「标准」模式，仅允许聚合统计；逐笔账单需要用户先在「数据范围设置」切到「详细」模式。',
    );
  }
  final range = parseAiDateRange(
    args['start_date'] as String?,
    args['end_date'] as String?,
  );
  if (range == null) {
    return const AiToolResult.error('日期格式应为 YYYY-MM-DD，且结束日期不早于开始日期。');
  }
  final wErr = await checkAiToolWindow(ctx, range.start, range.end);
  if (wErr != null) return AiToolResult.error(wErr);
  final typeRaw = (args['type'] as String?) ?? 'all';
  if (!const {'expense', 'income', 'transfer', 'all'}.contains(typeRaw)) {
    return const AiToolResult.error('type 只能是 expense / income / transfer / all。');
  }
  final filterRes = await _buildFilter(
    args: args,
    ctx: ctx,
    start: range.start,
    end: range.end,
    type: typeRaw == 'all' ? null : typeRaw,
    includeTransfers: true,
  );
  if (filterRes.error != null) {
    return AiToolResult.error(filterRes.error!);
  }
  final filter = filterRes.filter!;
  final page = ((args['page'] as num?)?.toInt() ?? 1).clamp(1, 1000).toInt();
  final pageSize = ((args['page_size'] as num?)?.toInt() ?? 20)
      .clamp(1, 50)
      .toInt();
  final total = await ctx.ledger.query.countBills(filter);
  final rows = await ctx.ledger.query.queryBills(
    filter,
    limit: pageSize,
    offset: (page - 1) * pageSize,
  );

  final cats = await ctx.ledger.categories();
  final catPaths = _categoryPaths(cats);
  final accounts = await ctx.ledger.accounts();
  final accountName = {for (final a in accounts) a.id: a.name};
  final tags = await ctx.ledger.tags();
  final tagName = {for (final t in tags) t.id: t.name};

  final items = <Map<String, Object?>>[];
  for (final r in rows) {
    final isTransfer =
        r.incomeAccountId != null && r.incomeAccountId!.isNotEmpty;
    final from = accountName[r.accountId] ?? '未知账户';
    final item = <String, Object?>{
      'time': formatAiDateTime(r.time),
      'type': r.type,
      'amount': _yuan(r.netAmount),
      'category': isTransfer ? '转账' : (catPaths[r.categoryId] ?? '未知分类'),
      'account': isTransfer
          ? '$from→${accountName[r.incomeAccountId] ?? '未知账户'}'
          : from,
      if (r.refundAmount > 0) 'refund': _yuan(r.refundAmount),
    };
    final note = r.comment?.trim();
    if (ctx.policy.allowNotes && note != null && note.isNotEmpty) {
      item['note'] = _trimText(note, 120);
    }
    if (ctx.policy.allowTags && r.tagIds.isNotEmpty) {
      final names = [
        for (final id in r.tagIds)
          if (tagName[id] != null) tagName[id]!,
      ];
      if (names.isNotEmpty) item['tags'] = names;
    }
    items.add(item);
  }
  return AiToolResult.ok(
    {
      'total_matching': total,
      'page': page,
      'page_size': pageSize,
      'has_more': page * pageSize < total,
      'items': items,
      'note': '金额单位：元；支出为扣除退款后的净额；不含「不计入收支」账单',
    },
    summary: '共 $total 笔匹配，返回第 $page 页（${items.length} 笔）',
  );
}

Future<AiToolResult> _statsBillsHandler(
  Map<String, dynamic> args,
  AiToolContext ctx,
) async {
  final range = parseAiDateRange(
    args['start_date'] as String?,
    args['end_date'] as String?,
  );
  if (range == null) {
    return const AiToolResult.error('日期格式应为 YYYY-MM-DD，且结束日期不早于开始日期。');
  }
  final wErr = await checkAiToolWindow(ctx, range.start, range.end);
  if (wErr != null) return AiToolResult.error(wErr);
  final typeRaw = (args['type'] as String?) ?? 'expense';
  if (!const {'expense', 'income', 'all'}.contains(typeRaw)) {
    return const AiToolResult.error('type 只能是 expense / income / all。');
  }
  final groupBy = (args['group_by'] as String?) ?? 'none';
  if (!const {'none', 'category', 'tag', 'month', 'day'}.contains(groupBy)) {
    return const AiToolResult.error(
      'group_by 只能是 none / category / tag / month / day。',
    );
  }
  if (groupBy == 'category') {
    if (typeRaw == 'all') {
      return const AiToolResult.error(
        'group_by=category 时 type 只能是 expense 或 income。',
      );
    }
    if (!ctx.policy.allowCategoryStats) {
      return const AiToolResult.error(
        '用户未授权分类统计（需在「数据范围设置」开启分类）。',
      );
    }
  } else if (groupBy == 'tag') {
    if (typeRaw == 'all') {
      return const AiToolResult.error(
        'group_by=tag 时 type 只能是 expense 或 income。',
      );
    }
    if (!ctx.policy.allowTags) {
      return const AiToolResult.error(
        '用户未授权标签统计（需在「数据范围设置」开启标签）。',
      );
    }
  } else if (!ctx.policy.allowIncomeExpenseStats) {
    return const AiToolResult.error(
      '用户未授权收支统计（需在「数据范围设置」开启收支）。',
    );
  }
  if ((args['category'] as String?)?.trim().isNotEmpty == true &&
      !ctx.policy.allowCategoryStats) {
    return const AiToolResult.error(
      '用户未授权分类筛选（需在「数据范围设置」开启分类）。',
    );
  }
  final filterRes = await _buildFilter(
    args: args,
    ctx: ctx,
    start: range.start,
    end: range.end,
    type: typeRaw == 'all' ? null : typeRaw,
  );
  if (filterRes.error != null) {
    return AiToolResult.error(filterRes.error!);
  }
  final filter = filterRes.filter!;
  final limit = ((args['limit'] as num?)?.toInt() ?? 20)
      .clamp(1, 60)
      .toInt();
  final totals = await ctx.ledger.query.totals(filter);

  final buckets = <Map<String, Object?>>[];
  if (groupBy == 'category') {
    final raw = await ctx.ledger.query.bucketByCategory(filter);
    final cats = await ctx.ledger.categories();
    final paths = _categoryPaths(cats);
    final named = [
      for (final b in raw)
        (name: paths[b.key] ?? '未知分类', amount: b.amount, count: b.count),
    ]..sort((a, b) => b.amount.compareTo(a.amount));
    for (final e in named.take(limit)) {
      buckets.add({
        'name': e.name,
        'amount': _yuan(e.amount),
        'count': e.count,
      });
    }
  } else if (groupBy == 'tag') {
    final raw = await ctx.ledger.query.bucketByTag(filter);
    final tags = await ctx.ledger.tags();
    final byId = {for (final t in tags) t.id: t.name};
    final named = [
      for (final b in raw)
        (name: byId[b.key] ?? '未知标签', amount: b.amount, count: b.count),
    ]..sort((a, b) => b.amount.compareTo(a.amount));
    for (final e in named.take(limit)) {
      buckets.add({
        'name': e.name,
        'amount': _yuan(e.amount),
        'count': e.count,
      });
    }
  } else if (groupBy == 'month' || groupBy == 'day') {
    final points = await ctx.ledger.query.timeSeries(filter);
    final map = <String, ({int expense, int income})>{};
    for (final p in points) {
      final d = DateTime.fromMillisecondsSinceEpoch(p.time);
      final mm = d.month.toString().padLeft(2, '0');
      final dd = d.day.toString().padLeft(2, '0');
      final key = groupBy == 'month'
          ? '${d.year}-$mm'
          : '${d.year}-$mm-$dd';
      final cur = map[key] ?? (expense: 0, income: 0);
      var e = cur.expense;
      var i = cur.income;
      if (p.type == 'expense') {
        e += p.amount;
      } else if (p.type == 'income') {
        i += p.amount;
      }
      map[key] = (expense: e, income: i);
    }
    final keys = map.keys.toList()..sort();
    final shown = keys.length > limit ? keys.sublist(keys.length - limit) : keys;
    for (final k in shown) {
      final v = map[k]!;
      buckets.add({
        groupBy == 'month' ? 'month' : 'date': k,
        if (typeRaw != 'income') 'expense': _yuan(v.expense),
        if (typeRaw != 'expense') 'income': _yuan(v.income),
        if (typeRaw == 'expense') 'amount': _yuan(v.expense),
        if (typeRaw == 'income') 'amount': _yuan(v.income),
      });
    }
  }

  final allowTotals = ctx.policy.allowIncomeExpenseStats;
  final compare = (args['compare'] as String?) ?? 'none';
  if (!const {'none', 'previous', 'year_over_year'}.contains(compare)) {
    return const AiToolResult.error(
      'compare 只能是 none / previous / year_over_year。',
    );
  }
  Map<String, Object?>? compareOut;
  if (compare != 'none' && !allowTotals) {
    compareOut = {
      'available': false,
      'reason': '未授权收支汇总对比（需在「数据范围设置」开启收支）。',
    };
  } else if (compare != 'none') {
    final prev = compare == 'previous'
        ? aiPreviousCalendarRange(range.start, range.end)
        : aiYearOverYearRange(range.start, range.end);
    final prevErr = await checkAiToolWindow(ctx, prev.start, prev.end);
    if (prevErr != null) {
      compareOut = {
        'available': false,
        'reason': '对比周期超出已授权数据范围，请让用户扩大数据范围后再试。',
      };
    } else {
      final prevFilter = AiBillFilter(
        start: prev.start,
        end: prev.end,
        type: typeRaw == 'all' ? null : typeRaw,
        categoryIds: filter.categoryIds,
        accountIds: filter.accountIds,
        tagIds: filter.tagIds,
        listIds: filter.listIds,
        minAmount: filter.minAmount,
        maxAmount: filter.maxAmount,
        keyword: filter.keyword,
      );
      final pt = await ctx.ledger.query.totals(prevFilter);
      compareOut = {
        'available': true,
        'previous_range':
            '${formatAiDate(prev.start)} ~ ${formatAiDate(prev.end - 1)}',
        'previous_expense': _yuan(pt.expense),
        'previous_income': _yuan(pt.income),
        'expense_delta': _yuan(totals.expense - pt.expense),
        'expense_delta_pct': _pct(totals.expense, pt.expense),
        'income_delta': _yuan(totals.income - pt.income),
        'income_delta_pct': _pct(totals.income, pt.income),
      };
    }
  }

  final days = aiDaySpan(range.start, range.end);
  return AiToolResult.ok(
    {
      'range': '${formatAiDate(range.start)} ~ ${formatAiDate(range.end - 1)}',
      'type': typeRaw,
      if (allowTotals) 'totals': {
        'expense': _yuan(totals.expense),
        'income': _yuan(totals.income),
        'net': _yuan(totals.income - totals.expense),
        'expense_count': totals.expenseCount,
        'income_count': totals.incomeCount,
      },
      if (allowTotals) 'days': days,
      if (allowTotals)
        'average_daily_expense': _yuan((totals.expense / days).round()),
      if (groupBy != 'none') 'group_by': groupBy,
      if (groupBy != 'none') 'buckets': buckets,
      if (compareOut != null) 'compare': compareOut,
      'note': '金额单位：元；支出为扣除退款后的净额；不含「不计入收支」账单；'
          '同比/环比按自然日历对齐',
    },
    summary: allowTotals
        ? '支出 ¥${_yuanText(totals.expense)}，收入 ¥${_yuanText(totals.income)}'
              '${buckets.isNotEmpty ? '，$groupBy 分组 ${buckets.length} 项' : ''}'
        : '$groupBy 分组 ${buckets.length} 项',
  );
}

Map<String, String> _categoryPaths(List<Category> cats) {
  final byId = {for (final c in cats) c.id: c};
  return {
    for (final c in cats)
      c.id:
          (c.parentId != null && byId[c.parentId] != null)
          ? '${byId[c.parentId]!.name}/${c.name}'
          : c.name,
  };
}

num _yuan(int fen4) => num.parse((fen4 / 10000).toStringAsFixed(2));

String _yuanText(int fen4) => (fen4 / 10000).toStringAsFixed(2);

int? _yuanToFen4(num? yuan) => yuan == null ? null : (yuan * 10000).round();

num? _pct(int current, int previous) => previous == 0
    ? null
    : num.parse(
        (((current - previous) * 100) / previous.abs()).toStringAsFixed(1),
      );

String _trimText(String s, int max) {
  final t = s.trim();
  return t.length <= max ? t : '${t.substring(0, max)}…';
}
