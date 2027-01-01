import 'package:drift/drift.dart';

import '../database/app_database.dart';
import 'bill_sql.dart';

/// AI 工具的账单筛选条件。
///
/// 所有查询都自动排除「不计入收支」账单，口径与全应用统计一致。
class AiBillFilter {
  const AiBillFilter({
    required this.start,
    required this.end,
    this.type,
    this.categoryIds,
    this.accountIds,
    this.tagIds,
    this.listIds,
    this.minAmount,
    this.maxAmount,
    this.keyword,
    this.includeTransfers = false,
  });

  final int start;
  final int end;

  /// expense / income / transfer；null 表示未指定。
  final String? type;

  final Set<String>? categoryIds;
  final Set<String>? accountIds;
  final Set<String>? tagIds;
  final Set<String>? listIds;

  /// 金额区间（万分之元，按账单原始 amount 过滤）。
  final int? minAmount;
  final int? maxAmount;

  /// 备注关键词（需要在工具层先校验备注授权）。
  final String? keyword;

  /// type 为 null 时是否把转账也纳入结果；统计口径应为 false。
  final bool includeTransfers;

  AiBillFilter copyWith({int? start, int? end, String? type}) => AiBillFilter(
    start: start ?? this.start,
    end: end ?? this.end,
    type: type ?? this.type,
    categoryIds: categoryIds,
    accountIds: accountIds,
    tagIds: tagIds,
    listIds: listIds,
    minAmount: minAmount,
    maxAmount: maxAmount,
    keyword: keyword,
    includeTransfers: includeTransfers,
  );
}

/// 一条账单行（金额单位：万分之元）。
class AiBillRow {
  const AiBillRow({
    required this.id,
    required this.type,
    required this.amount,
    required this.netAmount,
    required this.refundAmount,
    required this.time,
    required this.categoryId,
    this.accountId,
    this.incomeAccountId,
    this.comment,
    this.tagIds = const [],
  });

  final String id;
  final String type;
  final int amount;
  final int netAmount;
  final int refundAmount;
  final int time;
  final String categoryId;
  final String? accountId;
  final String? incomeAccountId;
  final String? comment;
  final List<String> tagIds;
}

class AiBillTotals {
  const AiBillTotals({
    this.expense = 0,
    this.income = 0,
    this.expenseCount = 0,
    this.incomeCount = 0,
  });

  final int expense;
  final int income;
  final int expenseCount;
  final int incomeCount;
}

class AiBucket {
  const AiBucket({
    required this.key,
    required this.amount,
    required this.count,
  });

  final String key;
  final int amount;
  final int count;
}

class AiTimePoint {
  const AiTimePoint({
    required this.time,
    required this.amount,
    required this.type,
  });

  final int time;
  final int amount;
  final String type;
}

/// 账本 AI 查询仓储：只做参数化只读查询，供工具层调用。
class AiLedgerQueryRepository {
  AiLedgerQueryRepository(this._db);

  final AppDatabase _db;

  Future<int> countBills(AiBillFilter f) async {
    final vars = <Variable>[];
    final where = _where(f, vars);
    final row = await _db
        .customSelect(
          'SELECT COUNT(*) AS c FROM bills b WHERE $where',
          variables: vars,
        )
        .getSingle();
    return (row.data['c'] as int?) ?? 0;
  }

  Future<List<AiBillRow>> queryBills(
    AiBillFilter f, {
    required int limit,
    required int offset,
  }) async {
    final vars = <Variable>[];
    final where = _where(f, vars);
    final rows = await _db
        .customSelect(
          '''
SELECT b.id AS id, b.type AS type, b.amount AS amount, b.time AS time,
 b.category_id AS category_id, b.account_id AS account_id,
 b.income_account_id AS income_account_id, b.comment AS comment,
 (CASE WHEN b.type = 'expense' THEN b.amount - COALESCE(
   (SELECT SUM(r.amount) FROM refunds r WHERE r.bill_id = b.id), 0)
  ELSE b.amount END) AS net_amount,
 (CASE WHEN b.type = 'expense' THEN COALESCE(
   (SELECT SUM(r.amount) FROM refunds r WHERE r.bill_id = b.id), 0)
  ELSE 0 END) AS refund_amount,
 (SELECT GROUP_CONCAT(bt.tag_id) FROM bill_tags bt WHERE bt.bill_id = b.id)
   AS tag_ids
FROM bills b WHERE $where ORDER BY b.time DESC, b.id DESC LIMIT ? OFFSET ?
''',
          variables: [...vars, Variable(limit), Variable(offset)],
        )
        .get();
    return [
      for (final r in rows)
        AiBillRow(
          id: r.data['id'] as String,
          type: r.data['type'] as String? ?? '',
          amount: (r.data['amount'] as int?) ?? 0,
          netAmount: (r.data['net_amount'] as int?) ?? 0,
          refundAmount: (r.data['refund_amount'] as int?) ?? 0,
          time: (r.data['time'] as int?) ?? 0,
          categoryId: r.data['category_id'] as String? ?? '',
          accountId: r.data['account_id'] as String?,
          incomeAccountId: r.data['income_account_id'] as String?,
          comment: r.data['comment'] as String?,
          tagIds: _splitIds(r.data['tag_ids'] as String?),
        ),
    ];
  }

  /// 收支合计（转账不参与）。
  Future<AiBillTotals> totals(AiBillFilter f) async {
    final vars = <Variable>[];
    final where = _where(f, vars);
    final rows = await _db
        .customSelect(
          'SELECT b.type AS type, SUM($kBillNetSqlB) AS s, COUNT(*) AS c '
          'FROM bills b WHERE $where GROUP BY b.type',
          variables: vars,
        )
        .get();
    var expense = 0;
    var income = 0;
    var ec = 0;
    var ic = 0;
    for (final r in rows) {
      final type = r.data['type'] as String?;
      final s = (r.data['s'] as int?) ?? 0;
      final c = (r.data['c'] as int?) ?? 0;
      if (type == 'expense') {
        expense = s;
        ec = c;
      } else if (type == 'income') {
        income = s;
        ic = c;
      }
    }
    return AiBillTotals(
      expense: expense,
      income: income,
      expenseCount: ec,
      incomeCount: ic,
    );
  }

  Future<List<AiBucket>> bucketByCategory(AiBillFilter f) async {
    final vars = <Variable>[];
    final where = _where(f, vars);
    final rows = await _db
        .customSelect(
          'SELECT b.category_id AS k, SUM($kBillNetSqlB) AS s, COUNT(*) AS c '
          'FROM bills b WHERE $where GROUP BY b.category_id',
          variables: vars,
        )
        .get();
    return [
      for (final r in rows)
        AiBucket(
          key: r.data['k'] as String? ?? '',
          amount: (r.data['s'] as int?) ?? 0,
          count: (r.data['c'] as int?) ?? 0,
        ),
    ];
  }

  Future<List<AiBucket>> bucketByTag(AiBillFilter f) async {
    final vars = <Variable>[];
    final where = _where(f, vars);
    final rows = await _db
        .customSelect(
          'SELECT bt.tag_id AS k, SUM($kBillNetSqlB) AS s, COUNT(*) AS c '
          'FROM bills b JOIN bill_tags bt ON bt.bill_id = b.id '
          'WHERE $where GROUP BY bt.tag_id',
          variables: vars,
        )
        .get();
    return [
      for (final r in rows)
        AiBucket(
          key: r.data['k'] as String? ?? '',
          amount: (r.data['s'] as int?) ?? 0,
          count: (r.data['c'] as int?) ?? 0,
        ),
    ];
  }

  /// 时间序列原始点（供工具层按本地时区分月/分日，避免 SQLite localtime 坑）。
  Future<List<AiTimePoint>> timeSeries(AiBillFilter f) async {
    final vars = <Variable>[];
    final where = _where(f, vars);
    final rows = await _db
        .customSelect(
          'SELECT b.time AS t, $kBillNetSqlB AS s, b.type AS type '
          'FROM bills b WHERE $where ORDER BY b.time',
          variables: vars,
        )
        .get();
    return [
      for (final r in rows)
        AiTimePoint(
          time: (r.data['t'] as int?) ?? 0,
          amount: (r.data['s'] as int?) ?? 0,
          type: r.data['type'] as String? ?? '',
        ),
    ];
  }

  Future<int?> earliestBillTime() async {
    final row = await _db
        .customSelect('SELECT MIN(time) AS t FROM bills')
        .getSingle();
    return row.data['t'] as int?;
  }

  String _where(AiBillFilter f, List<Variable> vars) {
    final conds = <String>['b.time >= ?', 'b.time < ?'];
    vars.add(Variable(f.start));
    vars.add(Variable(f.end));
    if (f.type != null) {
      conds.add('b.type = ?');
      vars.add(Variable(f.type));
    } else if (!f.includeTransfers) {
      conds.add("b.type IN ('expense', 'income')");
    }
    if (f.categoryIds != null) {
      conds.add(_inClause('b.category_id', f.categoryIds!, vars));
    }
    if (f.accountIds != null) {
      final ids = f.accountIds!.toList();
      if (ids.isEmpty) {
        conds.add('1 = 0');
      } else {
        final ph = List.filled(ids.length, '?').join(', ');
        conds.add('(b.account_id IN ($ph) OR b.income_account_id IN ($ph))');
        for (final id in ids) {
          vars.add(Variable(id));
        }
        for (final id in ids) {
          vars.add(Variable(id));
        }
      }
    }
    if (f.tagIds != null) {
      final ids = f.tagIds!.toList();
      if (ids.isEmpty) {
        conds.add('1 = 0');
      } else {
        final ph = List.filled(ids.length, '?').join(', ');
        conds.add(
          'EXISTS (SELECT 1 FROM bill_tags bt '
          'WHERE bt.bill_id = b.id AND bt.tag_id IN ($ph))',
        );
        for (final id in ids) {
          vars.add(Variable(id));
        }
      }
    }
    if (f.listIds != null) {
      final ids = f.listIds!.toList();
      if (ids.isEmpty) {
        conds.add('1 = 0');
      } else {
        final ph = List.filled(ids.length, '?').join(', ');
        conds.add(
          'EXISTS (SELECT 1 FROM bill_list_items li '
          'WHERE li.bill_id = b.id AND li.list_id IN ($ph))',
        );
        for (final id in ids) {
          vars.add(Variable(id));
        }
      }
    }
    if (f.minAmount != null) {
      conds.add('b.amount >= ?');
      vars.add(Variable(f.minAmount));
    }
    if (f.maxAmount != null) {
      conds.add('b.amount <= ?');
      vars.add(Variable(f.maxAmount));
    }
    final kw = f.keyword?.trim();
    if (kw != null && kw.isNotEmpty) {
      final escaped = kw
          .replaceAll('\\', '\\\\')
          .replaceAll('%', r'\%')
          .replaceAll('_', r'\_');
      conds.add("b.comment LIKE ? ESCAPE '\\'");
      vars.add(Variable('%$escaped%'));
    }
    conds.add(kNotExcludedCondB);
    return conds.join(' AND ');
  }

  String _inClause(String col, Set<String> ids, List<Variable> vars) {
    final list = ids.toList();
    if (list.isEmpty) return '1 = 0';
    final ph = List.filled(list.length, '?').join(', ');
    for (final id in list) {
      vars.add(Variable(id));
    }
    return '$col IN ($ph)';
  }

  List<String> _splitIds(String? raw) {
    if (raw == null || raw.isEmpty) return const [];
    return raw.split(',').where((e) => e.isNotEmpty).toList();
  }
}
