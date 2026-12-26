import 'package:drift/drift.dart';

import '../../core/constants/enums.dart';
import '../database/app_database.dart';
import 'bill_sql.dart';

/// 账单探索的排序方式。
enum BillSort {
  timeDesc('时间倒序'),
  timeAsc('时间正序'),
  amountDesc('金额从高到低'),
  amountAsc('金额从低到高'),
  createdDesc('最近新增');

  const BillSort(this.label);

  final String label;
}

/// 多标签匹配方式：任意一个 / 全部同时包含。
enum BillTagMatchMode { any, all }

/// 账单探索的统一查询条件。
///
/// 列表、汇总、分类、标签、趋势、金额分布全部使用同一份条件，
/// 不允许页面层再对已取出的账单做二次筛选。
class BillQuery {
  const BillQuery({
    this.keyword = '',
    this.type,
    this.start,
    this.end,
    this.categoryIds = const <String>{},
    this.tagIds = const <String>{},
    this.tagMatch = BillTagMatchMode.any,
    this.accountIds = const <String>{},
    this.minAmount,
    this.maxAmount,
  });

  final String keyword;
  final BillType? type;

  /// 时间范围 [start, end)，毫秒；null = 不限。
  final int? start;
  final int? end;

  /// 已经展开过子分类的分类 id 集合。
  final Set<String> categoryIds;

  /// 已经展开过子分类的分类 id 集合。
  final Set<String> tagIds;
  final BillTagMatchMode tagMatch;
  final Set<String> accountIds;

  /// 原始记账金额区间，万分之元；按需求不做退款净额换算。
  final int? minAmount;
  final int? maxAmount;

  bool get isEmpty =>
      keyword.trim().isEmpty &&
      type == null &&
      start == null &&
      end == null &&
      categoryIds.isEmpty &&
      tagIds.isEmpty &&
      accountIds.isEmpty &&
      minAmount == null &&
      maxAmount == null;

  BillQuery copyWith({
    String? keyword,
    BillType? type,
    bool clearType = false,
    int? start,
    int? end,
    bool clearRange = false,
    Set<String>? categoryIds,
    Set<String>? tagIds,
    BillTagMatchMode? tagMatch,
    Set<String>? accountIds,
    int? minAmount,
    int? maxAmount,
    bool clearMinAmount = false,
    bool clearMaxAmount = false,
  }) {
    return BillQuery(
      keyword: keyword ?? this.keyword,
      type: clearType ? null : (type ?? this.type),
      start: clearRange ? null : (start ?? this.start),
      end: clearRange ? null : (end ?? this.end),
      categoryIds: categoryIds ?? this.categoryIds,
      tagIds: tagIds ?? this.tagIds,
      tagMatch: tagMatch ?? this.tagMatch,
      accountIds: accountIds ?? this.accountIds,
      minAmount: clearMinAmount ? null : (minAmount ?? this.minAmount),
      maxAmount: clearMaxAmount ? null : (maxAmount ?? this.maxAmount),
    );
  }
}

/// 单个标签在筛选结果中的关联统计。
///
/// 多标签账单会在每个标签下各计一次，标签金额不能直接相加当成总支出。
class BillTagAgg {
  const BillTagAgg({
    required this.tagId,
    required this.count,
    required this.expense,
    required this.income,
  });

  final String tagId;
  final int count;
  final int expense;
  final int income;
}

class BillCategoryAgg {
  const BillCategoryAgg({
    required this.categoryId,
    required this.amount,
    required this.count,
  });

  final String categoryId;
  final int amount;
  final int count;
}

class BillCommentAgg {
  const BillCommentAgg({
    required this.comment,
    required this.amount,
    required this.count,
  });

  final String comment;
  final int amount;
  final int count;
}

class BillAmountBin {
  const BillAmountBin({
    required this.label,
    required this.count,
    required this.amount,
  });

  final String label;
  final int count;
  final int amount;
}

class BillDayTotals {
  const BillDayTotals({
    this.expense = 0,
    this.income = 0,
    this.transfer = 0,
    this.expenseCount = 0,
    this.incomeCount = 0,
    this.transferCount = 0,
  });

  final int expense;
  final int income;
  final int transfer;
  final int expenseCount;
  final int incomeCount;
  final int transferCount;

  int get transferTotal => transfer;
}

class BillTrendPoint {
  const BillTrendPoint({
    required this.bucketStart,
    required this.expense,
    required this.income,
    required this.transfer,
    required this.expenseCount,
    required this.incomeCount,
    required this.transferCount,
  });

  final int bucketStart;
  final int expense;
  final int income;
  final int transfer;
  final int expenseCount;
  final int incomeCount;
  final int transferCount;
}

class BillSummary {
  const BillSummary({
    this.expense = 0,
    this.income = 0,
    this.expenseCount = 0,
    this.incomeCount = 0,
    this.transferCount = 0,
    this.transferAmount = 0,
    this.maxExpense = 0,
    this.maxIncome = 0,
    this.maxTransfer = 0,
  });

  final int expense;
  final int income;
  final int expenseCount;
  final int incomeCount;
  final int transferCount;
  final int transferAmount;
  final int maxExpense;
  final int maxIncome;
  final int maxTransfer;

  int get statCount => expenseCount + incomeCount + transferCount;
  int get balance => income - expense;
}

class BillInsights {
  const BillInsights({
    required this.summary,
    required this.listCount,
    required this.trend,
    required this.dayTotals,
    required this.expenseCategories,
    required this.incomeCategories,
    required this.tags,
    required this.topComments,
    required this.amountBins,
    required this.trendGranularity,
  });

  final BillSummary summary;

  /// 列表口径总数（含「不计入收支」账单）。
  final int listCount;
  final List<BillTrendPoint> trend;
  final Map<int, BillDayTotals> dayTotals;
  final List<BillCategoryAgg> expenseCategories;
  final List<BillCategoryAgg> incomeCategories;
  final List<BillTagAgg> tags;
  final List<BillCommentAgg> topComments;
  final List<BillAmountBin> amountBins;
  final String trendGranularity;
}

/// 账单探索数据访问。
///
/// 只新增探索能力读取，不修改既有 BillRepository/BillService 的写口和业务规则。
class BillExploreRepository {
  BillExploreRepository(this._db);

  final AppDatabase _db;

  late final Set<ResultSetImplementation<dynamic, dynamic>> _readsFrom = {
    _db.bills,
    _db.billTags,
    _db.tags,
    _db.categories,
    _db.refunds,
  };

  /// 轻量数据版本：账单/标签/退款/分类变化时触发页面重查，
  /// 不把全量账单流进内存。
  Stream<int> watchVersion() {
    return _db
        .customSelect('''
SELECT
  (SELECT COUNT(*) FROM bills) AS bc,
  (SELECT COALESCE(MAX(updated_at), 0) FROM bills) AS bu,
  (SELECT COUNT(*) FROM bill_tags) AS tc,
  (SELECT COUNT(*) FROM refunds) AS rc,
  (SELECT COALESCE(MAX(updated_at), 0) FROM refunds) AS ru,
  (SELECT COUNT(*) FROM categories) AS cc,
  (SELECT COALESCE(MAX(updated_at), 0) FROM categories) AS cu,
  (SELECT COUNT(*) FROM tags) AS gc,
  (SELECT COALESCE(MAX(updated_at), 0) FROM tags) AS gu
''', readsFrom: _readsFrom)
        .watch()
        .map((rows) {
          final r = rows.first;
          return Object.hash(
            r.data['bc'],
            r.data['bu'],
            r.data['tc'],
            r.data['rc'],
            r.data['ru'],
            r.data['cc'],
            r.data['cu'],
            r.data['gc'],
            r.data['gu'],
          );
        });
  }

  /// 列表总数（含「不计入收支」；与列表完整分页数一致）。
  Future<int> countList(BillQuery query) async {
    final w = _where(query);
    final row = await _db
        .customSelect(
          'SELECT COUNT(*) AS c FROM bills b WHERE ${w.sql}',
          variables: w.vars,
          readsFrom: _readsFrom,
        )
        .getSingle();
    return row.data['c'] as int? ?? 0;
  }

  /// 列表分页（原始金额排序 / 时间排序 / 最近新增）。
  Future<List<Bill>> searchPage(
    BillQuery query, {
    required BillSort sort,
    int limit = 30,
    int offset = 0,
  }) async {
    final w = _where(query);
    final order = switch (sort) {
      BillSort.timeDesc => 'b.time DESC, b.id DESC',
      BillSort.timeAsc => 'b.time ASC, b.id ASC',
      BillSort.amountDesc => 'b.amount DESC, b.time DESC, b.id DESC',
      BillSort.amountAsc => 'b.amount ASC, b.time DESC, b.id DESC',
      BillSort.createdDesc => 'b.created_at DESC, b.id DESC',
    };
    final rows = await _db
        .customSelect(
          'SELECT b.* FROM bills b WHERE ${w.sql} '
          'ORDER BY $order LIMIT ? OFFSET ?',
          variables: [...w.vars, Variable(limit), Variable(offset)],
          readsFrom: _readsFrom,
        )
        .get();
    return [for (final row in rows) _billFromRow(row)];
  }

  Bill _billFromRow(QueryRow row) {
    final d = row.data;
    return Bill(
      id: d['id'] as String,
      type: d['type'] as String,
      categoryId: d['category_id'] as String,
      amount: d['amount'] as int,
      accountId: d['account_id'] as String?,
      incomeAccountId: d['income_account_id'] as String?,
      time: d['time'] as int,
      comment: d['comment'] as String?,
      locationLat: (d['location_lat'] as num?)?.toDouble(),
      locationLng: (d['location_lng'] as num?)?.toDouble(),
      images: d['images'] as String?,
      currencyCode: d['currency_code'] as String?,
      currencyAmount: d['currency_amount'] as int?,
      baseCurrency: d['base_currency'] as String?,
      extra: d['extra'] as String?,
      creatorId: d['creator_id'] as String?,
      createdAt: d['created_at'] as int,
      updatedAt: d['updated_at'] as int,
    );
  }

  /// 统计口径汇总：排除「不计入收支」与转账（收入/支出）；转账单列。
  Future<BillSummary> summary(BillQuery query) async {
    final w = _where(query, stats: true);
    final row = await _db
        .customSelect(
          '''
SELECT
  COALESCE(SUM(CASE WHEN b.type = 'expense' THEN $kBillNetSqlB ELSE 0 END), 0) AS expense,
  COALESCE(SUM(CASE WHEN b.type = 'income' THEN b.amount ELSE 0 END), 0) AS income,
  COALESCE(SUM(CASE WHEN b.type = 'expense' THEN 1 ELSE 0 END), 0) AS expense_count,
  COALESCE(SUM(CASE WHEN b.type = 'income' THEN 1 ELSE 0 END), 0) AS income_count,
  COALESCE(SUM(CASE WHEN b.type = 'transfer' THEN 1 ELSE 0 END), 0) AS transfer_count,
  COALESCE(SUM(CASE WHEN b.type = 'transfer' THEN b.amount ELSE 0 END), 0) AS transfer_amount,
  COALESCE(MAX(CASE WHEN b.type = 'expense' THEN $kBillNetSqlB END), 0) AS max_expense,
  COALESCE(MAX(CASE WHEN b.type = 'income' THEN b.amount END), 0) AS max_income,
  COALESCE(MAX(CASE WHEN b.type = 'transfer' THEN b.amount END), 0) AS max_transfer
FROM bills b WHERE ${w.sql}
''',
          variables: w.vars,
          readsFrom: _readsFrom,
        )
        .getSingle();
    return BillSummary(
      expense: row.data['expense'] as int? ?? 0,
      income: row.data['income'] as int? ?? 0,
      expenseCount: row.data['expense_count'] as int? ?? 0,
      incomeCount: row.data['income_count'] as int? ?? 0,
      transferCount: row.data['transfer_count'] as int? ?? 0,
      transferAmount: row.data['transfer_amount'] as int? ?? 0,
      maxExpense: row.data['max_expense'] as int? ?? 0,
      maxIncome: row.data['max_income'] as int? ?? 0,
      maxTransfer: row.data['max_transfer'] as int? ?? 0,
    );
  }

  /// 分类聚合（叶子分类；展示一级时由 UI 上溯归并）。
  Future<List<BillCategoryAgg>> categorySums(
    BillQuery query,
    BillType type,
  ) async {
    if (query.type != null && query.type != type) return const [];
    final w = _where(query, stats: true, includeType: false);
    final rows = await _db
        .customSelect(
          'SELECT b.category_id AS cid, '
          'COALESCE(SUM($kBillNetSqlB), 0) AS amount, COUNT(*) AS cnt '
          'FROM bills b WHERE ${w.sql} AND b.type = ? '
          'GROUP BY b.category_id ORDER BY amount DESC',
          variables: [...w.vars, Variable(type.name)],
          readsFrom: _readsFrom,
        )
        .get();
    return [
      for (final r in rows)
        BillCategoryAgg(
          categoryId: r.data['cid'] as String? ?? '',
          amount: r.data['amount'] as int? ?? 0,
          count: r.data['cnt'] as int? ?? 0,
        ),
    ];
  }

  /// 标签聚合。统计口径排除「不计入收支」；多标签账单在每个标签下各计一次。
  Future<List<BillTagAgg>> tagSums(BillQuery query) async {
    final w = _where(query, stats: true);
    final typeRestriction = query.type == null
        ? " AND b.type IN ('expense', 'income')"
        : '';
    final rows = await _db
        .customSelect(
          'SELECT bt.tag_id AS tid, COUNT(DISTINCT b.id) AS cnt, '
          'COALESCE(SUM(CASE WHEN b.type = \'expense\' THEN $kBillNetSqlB ELSE 0 END), 0) AS expense, '
          'COALESCE(SUM(CASE WHEN b.type = \'income\' THEN b.amount ELSE 0 END), 0) AS income '
          'FROM bills b JOIN bill_tags bt ON bt.bill_id = b.id '
          'WHERE ${w.sql}$typeRestriction GROUP BY bt.tag_id',
          variables: w.vars,
          readsFrom: _readsFrom,
        )
        .get();
    return [
      for (final r in rows)
        BillTagAgg(
          tagId: r.data['tid'] as String? ?? '',
          count: r.data['cnt'] as int? ?? 0,
          expense: r.data['expense'] as int? ?? 0,
          income: r.data['income'] as int? ?? 0,
        ),
    ];
  }

  /// 备注 TopN（仅收支类型；不是商户排行）。
  Future<List<BillCommentAgg>> commentSums(
    BillQuery query,
    BillType type, {
    int limit = 5,
  }) async {
    if (type != BillType.expense && type != BillType.income) return const [];
    if (query.type != null && query.type != type) return const [];
    final w = _where(query, stats: true, includeType: false);
    final rows = await _db
        .customSelect(
          'SELECT b.comment AS c, COALESCE(SUM($kBillNetSqlB), 0) AS amount, '
          'COUNT(*) AS cnt FROM bills b WHERE ${w.sql} AND b.type = ? '
          "AND b.comment IS NOT NULL AND b.comment != '' "
          'GROUP BY b.comment ORDER BY amount DESC LIMIT ?',
          variables: [...w.vars, Variable(type.name), Variable(limit)],
          readsFrom: _readsFrom,
        )
        .get();
    return [
      for (final r in rows)
        BillCommentAgg(
          comment: r.data['c'] as String? ?? '',
          amount: r.data['amount'] as int? ?? 0,
          count: r.data['cnt'] as int? ?? 0,
        ),
    ];
  }

  /// 金额区间分布（支出按净额、收入/转账按原额）。
  Future<List<BillAmountBin>> amountDistribution(
    BillQuery query,
    BillType type,
  ) async {
    final w = _where(query, stats: true, includeType: false);
    final amountExpr = type == BillType.expense ? kBillNetSqlB : 'b.amount';
    final thresholds = [500000, 1000000, 3000000, 5000000, 10000000];
    final labels = [
      '0-50元',
      '50-100元',
      '100-300元',
      '300-500元',
      '500-1000元',
      '1000元以上',
    ];
    final parts = <String>[
      'CASE',
      for (var i = 0; i < thresholds.length; i++)
        "WHEN $amountExpr < ${thresholds[i]} THEN $i",
      'ELSE ${thresholds.length} END',
    ];
    final rows = await _db
        .customSelect(
          "SELECT ${parts.join(' ')} AS bin, COUNT(*) AS cnt, "
          'COALESCE(SUM($amountExpr), 0) AS amount FROM bills b '
          'WHERE ${w.sql} AND b.type = ? GROUP BY bin ORDER BY bin',
          variables: [...w.vars, Variable(type.name)],
          readsFrom: _readsFrom,
        )
        .get();
    final byBin = <int, ({int count, int amount})>{};
    for (final r in rows) {
      byBin[r.data['bin'] as int? ?? 0] = (
        count: r.data['cnt'] as int? ?? 0,
        amount: r.data['amount'] as int? ?? 0,
      );
    }
    return [
      for (var i = 0; i < labels.length; i++)
        BillAmountBin(
          label: labels[i],
          count: byBin[i]?.count ?? 0,
          amount: byBin[i]?.amount ?? 0,
        ),
    ];
  }

  /// 按时间桶聚合（日/周/月）。返回桶起点为本地时区 00:00 的毫秒值。
  Future<({List<BillTrendPoint> points, Map<int, BillDayTotals> dayTotals})>
  trendAndDays(BillQuery query, String granularity) async {
    final w = _where(query, stats: true);
    final rows = await _db
        .customSelect(
          'SELECT b.time AS t, b.type AS ty, '
          'CASE WHEN b.type = \'expense\' THEN $kBillNetSqlB ELSE b.amount END AS amt '
          'FROM bills b WHERE ${w.sql}',
          variables: w.vars,
          readsFrom: _readsFrom,
        )
        .get();
    final days = <int, _MutableDay>{};
    final buckets = <int, _MutableBucket>{};
    for (final r in rows) {
      final time = r.data['t'] as int? ?? 0;
      final type = r.data['ty'] as String? ?? 'expense';
      final amt = r.data['amt'] as int? ?? 0;
      final dt = DateTime.fromMillisecondsSinceEpoch(time);
      final day = DateTime(dt.year, dt.month, dt.day).millisecondsSinceEpoch;
      final bucket = switch (granularity) {
        'day' => day,
        'week' => DateTime(
          dt.year,
          dt.month,
          dt.day - (dt.weekday - 1),
        ).millisecondsSinceEpoch,
        _ => DateTime(dt.year, dt.month).millisecondsSinceEpoch,
      };
      final d = days.putIfAbsent(day, _MutableDay.new);
      final b = buckets.putIfAbsent(bucket, _MutableBucket.new);
      if (type == 'expense') {
        d.expense += amt;
        d.expenseCount++;
        b.expense += amt;
        b.expenseCount++;
      } else if (type == 'income') {
        d.income += amt;
        d.incomeCount++;
        b.income += amt;
        b.incomeCount++;
      } else if (type == 'transfer') {
        d.transfer += amt;
        d.transferCount++;
        b.transfer += amt;
        b.transferCount++;
      }
    }
    final points = [
      for (final e
          in (buckets.entries.toList()..sort((a, b) => a.key.compareTo(b.key))))
        BillTrendPoint(
          bucketStart: e.key,
          expense: e.value.expense,
          income: e.value.income,
          transfer: e.value.transfer,
          expenseCount: e.value.expenseCount,
          incomeCount: e.value.incomeCount,
          transferCount: e.value.transferCount,
        ),
    ];
    return (
      points: points,
      dayTotals: {
        for (final e in days.entries)
          e.key: BillDayTotals(
            expense: e.value.expense,
            income: e.value.income,
            transfer: e.value.transfer,
            expenseCount: e.value.expenseCount,
            incomeCount: e.value.incomeCount,
            transferCount: e.value.transferCount,
          ),
      },
    );
  }

  /// 一次性加载分析数据。
  Future<BillInsights> loadInsights(
    BillQuery query, {
    required String granularity,
  }) async {
    final summary = await this.summary(query);
    final listCount = await countList(query);
    final trendData = await trendAndDays(query, granularity);
    final focus = _focusType(query, summary);
    var categories = (const <BillCategoryAgg>[], const <BillCategoryAgg>[]);
    if (query.type != BillType.transfer) {
      categories = (
        await categorySums(query, BillType.expense),
        await categorySums(query, BillType.income),
      );
    }
    final tags = query.type == BillType.transfer
        ? const <BillTagAgg>[]
        : await tagSums(query);
    final comments = focus == BillType.transfer
        ? const <BillCommentAgg>[]
        : await commentSums(query, focus);
    final bins = await amountDistribution(query, focus);

    return BillInsights(
      summary: summary,
      listCount: listCount,
      trend: trendData.points,
      dayTotals: trendData.dayTotals,
      expenseCategories: categories.$1,
      incomeCategories: categories.$2,
      tags: tags,
      topComments: comments,
      amountBins: bins,
      trendGranularity: granularity,
    );
  }

  BillType _focusType(BillQuery query, BillSummary summary) {
    if (query.type != null) return query.type!;
    if (summary.expenseCount == 0 && summary.incomeCount > 0) {
      return BillType.income;
    }
    if (summary.expenseCount == 0 && summary.incomeCount == 0) {
      return BillType.transfer;
    }
    return BillType.expense;
  }

  String _escapeLike(String value) => value
      .replaceAll(r'\', r'\\')
      .replaceAll('%', r'\%')
      .replaceAll('_', r'\_');

  _SqlWhere _where(
    BillQuery query, {
    bool stats = false,
    bool includeType = true,
  }) {
    final clauses = <String>['1 = 1'];
    final vars = <Variable<Object>>[];
    if (query.start != null) {
      clauses.add('b.time >= ?');
      vars.add(Variable(query.start!));
    }
    if (query.end != null) {
      clauses.add('b.time < ?');
      vars.add(Variable(query.end!));
    }
    if (includeType && query.type != null) {
      clauses.add('b.type = ?');
      vars.add(Variable(query.type!.name));
    }
    if (query.minAmount != null) {
      clauses.add('b.amount >= ?');
      vars.add(Variable(query.minAmount!));
    }
    if (query.maxAmount != null) {
      clauses.add('b.amount <= ?');
      vars.add(Variable(query.maxAmount!));
    }
    final keyword = query.keyword.trim();
    if (keyword.isNotEmpty) {
      final pattern = '%${_escapeLike(keyword)}%';
      clauses.add(
        "(COALESCE(b.comment, '') LIKE ? ESCAPE '\\' "
        "OR EXISTS (SELECT 1 FROM categories c "
        'LEFT JOIN categories p ON p.id = c.parent_id '
        "WHERE c.id = b.category_id AND (c.name LIKE ? ESCAPE '\\' "
        "OR p.name LIKE ? ESCAPE '\\')) "
        'OR EXISTS (SELECT 1 FROM bill_tags bt '
        'JOIN tags t ON t.id = bt.tag_id '
        'WHERE bt.bill_id = b.id '
        "AND t.name LIKE ? ESCAPE '\\'))",
      );
      vars.addAll([
        Variable(pattern),
        Variable(pattern),
        Variable(pattern),
        Variable(pattern),
      ]);
    }
    if (query.accountIds.isNotEmpty) {
      final marks = List.filled(query.accountIds.length, '?').join(', ');
      clauses.add(
        '(b.account_id IN ($marks) OR b.income_account_id IN ($marks))',
      );
      for (final id in query.accountIds) {
        vars.add(Variable(id));
      }
      for (final id in query.accountIds) {
        vars.add(Variable(id));
      }
    }
    if (query.categoryIds.isNotEmpty) {
      final marks = List.filled(query.categoryIds.length, '?').join(', ');
      clauses.add('b.category_id IN ($marks)');
      for (final id in query.categoryIds) {
        vars.add(Variable(id));
      }
    }
    if (query.tagIds.isNotEmpty) {
      if (query.tagMatch == BillTagMatchMode.any) {
        final marks = List.filled(query.tagIds.length, '?').join(', ');
        clauses.add(
          'EXISTS (SELECT 1 FROM bill_tags bt WHERE bt.bill_id = b.id '
          'AND bt.tag_id IN ($marks))',
        );
        for (final id in query.tagIds) {
          vars.add(Variable(id));
        }
      } else {
        for (final id in query.tagIds) {
          clauses.add(
            'EXISTS (SELECT 1 FROM bill_tags bt WHERE bt.bill_id = b.id '
            'AND bt.tag_id = ?)',
          );
          vars.add(Variable(id));
        }
      }
    }
    if (stats) clauses.add(kNotExcludedCondB);
    return _SqlWhere(clauses.join(' AND '), vars);
  }
}

class _SqlWhere {
  const _SqlWhere(this.sql, this.vars);

  final String sql;
  final List<Variable<Object>> vars;
}

class _MutableDay {
  int expense = 0;
  int income = 0;
  int transfer = 0;
  int expenseCount = 0;
  int incomeCount = 0;
  int transferCount = 0;
}

class _MutableBucket {
  int expense = 0;
  int income = 0;
  int transfer = 0;
  int expenseCount = 0;
  int incomeCount = 0;
  int transferCount = 0;
}
