import '../../../data/database/app_database.dart';
import '../../../data/repositories/account_repository.dart';
import '../../../data/repositories/ai_ledger_query_repository.dart';
import '../../../data/repositories/bill_list_repository.dart';
import '../../../data/repositories/category_repository.dart';
import '../../../data/repositories/snapshot_repository.dart';
import '../../../data/repositories/tag_repository.dart';
import '../../budget/budget_service.dart';
import 'ai_tool_policy.dart';

/// 工具层的数据访问门面：只读访问当前账本、账户、分类、标签、清单、预算与快照。
class AiLedger {
  AiLedger({
    required this.query,
    required this.accountRepo,
    required this.categoryRepo,
    required this.tagRepo,
    required this.listRepo,
    required this.snapshotRepo,
    required this.budgetService,
    required this.baseCurrency,
    required this.rates,
  });

  final AiLedgerQueryRepository query;
  final AccountRepository accountRepo;
  final CategoryRepository categoryRepo;
  final TagRepository tagRepo;
  final BillListRepository listRepo;
  final SnapshotRepository snapshotRepo;
  final BudgetService budgetService;

  /// 当前账本本位币与汇率表（资产折算用）。
  final String baseCurrency;
  final Map<String, double> rates;

  Future<int?> earliestBillTime() => query.earliestBillTime();

  Future<List<Account>> accounts() => accountRepo.getAll(enabledOnly: false);

  Future<List<Category>> categories() => categoryRepo.getAll();

  Future<List<Tag>> tags() => tagRepo.getAll();

  Future<List<TagGroup>> tagGroups() => tagRepo.watchGroups().first;

  Future<List<BillListSummary>> billLists() => listRepo.watchSummaries().first;

  Future<List<BalanceSnapshot>> snapshots() => snapshotRepo.listAll();

  /// 已授权的时间窗口（`[start, end)`）。summary 的「全部」下界为最早账单。
  Future<({int? start, int end})> allowedWindow(
    AiToolPolicy policy,
    DateTime now,
  ) async {
    final endToday = DateTime(
      now.year,
      now.month,
      now.day + 1,
    ).millisecondsSinceEpoch;
    if (policy.scope.isDetail) {
      final (s, e) = policy.scope.resolveDetailRange(now);
      return (start: s, end: e);
    }
    if (policy.scope.range.days > 0) {
      // 按自然日对齐，避免「近 N 天」的起始时刻带小时/分钟导致边界日被误判越权。
      final s = now.subtract(Duration(days: policy.scope.range.days));
      return (
        start: DateTime(s.year, s.month, s.day).millisecondsSinceEpoch,
        end: endToday,
      );
    }
    return (start: await earliestBillTime(), end: endToday);
  }

  /// 分类名 → 该分类及全部子孙分类 id（名字支持「父/子」路径与包含匹配）。
  Future<({Set<String>? ids, String? error})> resolveCategoryIds(
    String? name, {
    String? type,
  }) async {
    final raw = name?.trim() ?? '';
    if (raw.isEmpty) return (ids: null, error: null);
    final all = await categories();
    final byId = {for (final c in all) c.id: c};
    String pathOf(Category c) {
      final pid = c.parentId;
      final p = pid == null ? null : byId[pid];
      return p == null ? c.name : '${p.name}/${c.name}';
    }

    final norm = _norm(raw);
    List<Category> matches = [];
    for (final c in all) {
      if (type != null && c.type != type) continue;
      if (_norm(c.name) == norm || _norm(pathOf(c)) == norm) {
        matches.add(c);
      }
    }
    if (matches.isEmpty) {
      for (final c in all) {
        if (type != null && c.type != type) continue;
        final n = _norm(c.name);
        final p = _norm(pathOf(c));
        if ((n.length >= 2 && (n.contains(norm) || norm.contains(n))) ||
            (p.length >= 2 && p.contains(norm))) {
          matches.add(c);
        }
      }
    }
    if (matches.isEmpty) {
      return (ids: null, error: '未找到分类「$raw」');
    }
    final ids = <String>{};
    void collect(String id) {
      if (!ids.add(id)) return;
      for (final c in all) {
        if (c.parentId == id) collect(c.id);
      }
    }

    for (final m in matches) {
      collect(m.id);
    }
    return (ids: ids, error: null);
  }

  Future<({Set<String>? ids, String? error})> resolveAccountIds(
    String? name,
  ) async {
    final raw = name?.trim() ?? '';
    if (raw.isEmpty) return (ids: null, error: null);
    final all = await accounts();
    final norm = _norm(raw);
    var matches = all.where((a) => _norm(a.name) == norm).toList();
    if (matches.isEmpty) {
      matches = all
          .where(
            (a) =>
                _norm(a.name).length >= 2 &&
                (_norm(a.name).contains(norm) ||
                    norm.contains(_norm(a.name))),
          )
          .toList();
    }
    if (matches.isEmpty) {
      return (ids: null, error: '未找到账户「$raw」');
    }
    return (ids: {for (final a in matches) a.id}, error: null);
  }

  Future<({Set<String>? ids, String? error})> resolveTagIds(String? name) async {
    final raw = name?.trim() ?? '';
    if (raw.isEmpty) return (ids: null, error: null);
    final all = await tags();
    final norm = _norm(raw);
    var matches = all.where((t) => _norm(t.name) == norm).toList();
    if (matches.isEmpty) {
      matches = all
          .where(
            (t) =>
                _norm(t.name).length >= 2 &&
                (_norm(t.name).contains(norm) ||
                    norm.contains(_norm(t.name))),
          )
          .toList();
    }
    if (matches.isEmpty) {
      return (ids: null, error: '未找到标签「$raw」');
    }
    return (ids: {for (final t in matches) t.id}, error: null);
  }

  Future<({Set<String>? ids, String? error})> resolveListIds(String? name) async {
    final raw = name?.trim() ?? '';
    if (raw.isEmpty) return (ids: null, error: null);
    final all = await billLists();
    final norm = _norm(raw);
    var matches = all.where((s) => _norm(s.list.name) == norm).toList();
    if (matches.isEmpty) {
      matches = all
          .where(
            (s) =>
                _norm(s.list.name).length >= 2 &&
                (_norm(s.list.name).contains(norm) ||
                    norm.contains(_norm(s.list.name))),
          )
          .toList();
    }
    if (matches.isEmpty) {
      return (ids: null, error: '未找到消费清单「$raw」');
    }
    return (ids: {for (final s in matches) s.list.id}, error: null);
  }

  static String _norm(String s) =>
      s.trim().replaceAll(RegExp(r'\s+'), '').toLowerCase();
}
