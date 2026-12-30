import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/enums.dart';
import '../../core/utils/amount.dart';
import '../../data/database/app_database.dart';
import '../../data/repositories/bill_explore_repository.dart';
import '../../state/bill_explore_providers.dart';
import '../../state/providers.dart';
import '../layout/xp_page_scaffold_mixin.dart';
import '../tokens/design_tokens.dart';
import '../widgets/app_icon.dart';
import '../widgets/bill_tile.dart';
import '../widgets/long_press_delete_button.dart';
import '../widgets/tag_avatar.dart';
import '../widgets/xp_button.dart';
import '../widgets/xp_card.dart';
import '../widgets/xp_empty_state.dart';
import '../widgets/xp_filter_button.dart';
import '../widgets/xp_glass_menu.dart';
import '../widgets/xp_search_field.dart';
import '../widgets/xp_sheet.dart';
import '../widgets/xp_skeleton.dart';
import '../widgets/xp_sliding_segmented.dart';
import '../widgets/xp_snack.dart';
import 'bill_batch_edit_page.dart';
import 'bookkeeping_page.dart';
import 'statistics/stats_shared.dart' show buildPeriodWindow;

/// 账单探索：搜索 + 组合筛选 + 列表 + 自适应分析。
///
/// 数据查询全部走 [BillExploreRepository]（SQL 条件、聚合、分页），
/// 页面不再用 watchAll() 做全量内存过滤。
class SearchPage extends ConsumerStatefulWidget {
  const SearchPage({super.key});

  @override
  ConsumerState<SearchPage> createState() => _SearchPageState();
}

enum _ExploreView { list, analysis }

enum _TimePreset {
  all('全部时间'),
  today('今天'),
  yesterday('昨天'),
  thisWeek('本周'),
  thisMonth('本月'),
  lastMonth('上月'),
  last30('近30天'),
  last90('近90天'),
  thisYear('今年'),
  lastYear('去年'),
  custom('自定义');

  const _TimePreset(this.label);

  final String label;
}

/// 页面筛选条件。关键词单独放在输入框状态里（点搜索才生效）。
class _ExploreFilters {
  const _ExploreFilters({
    this.type,
    this.timePreset = _TimePreset.all,
    this.customRange,
    this.categoryIds = const <String>{},
    this.tagIds = const <String>{},
    this.tagMatch = BillTagMatchMode.any,
    this.accountIds = const <String>{},
    this.minAmount,
    this.maxAmount,
    this.sort = BillSort.timeDesc,
  });

  final BillType? type;
  final _TimePreset timePreset;
  final DateTimeRange? customRange;
  final Set<String> categoryIds;
  final Set<String> tagIds;
  final BillTagMatchMode tagMatch;
  final Set<String> accountIds;

  /// 原始记账金额区间，万分之元。
  final int? minAmount;
  final int? maxAmount;
  final BillSort sort;

  bool get hasFilter =>
      type != null ||
      timePreset != _TimePreset.all ||
      categoryIds.isNotEmpty ||
      tagIds.isNotEmpty ||
      accountIds.isNotEmpty ||
      minAmount != null ||
      maxAmount != null;

  _ExploreFilters copyWith({
    BillType? type,
    bool clearType = false,
    _TimePreset? timePreset,
    DateTimeRange? customRange,
    bool clearCustomRange = false,
    Set<String>? categoryIds,
    Set<String>? tagIds,
    BillTagMatchMode? tagMatch,
    Set<String>? accountIds,
    int? minAmount,
    int? maxAmount,
    bool clearMinAmount = false,
    bool clearMaxAmount = false,
    BillSort? sort,
  }) {
    return _ExploreFilters(
      type: clearType ? null : (type ?? this.type),
      timePreset: timePreset ?? this.timePreset,
      customRange: clearCustomRange ? null : (customRange ?? this.customRange),
      categoryIds: categoryIds ?? this.categoryIds,
      tagIds: tagIds ?? this.tagIds,
      tagMatch: tagMatch ?? this.tagMatch,
      accountIds: accountIds ?? this.accountIds,
      minAmount: clearMinAmount ? null : (minAmount ?? this.minAmount),
      maxAmount: clearMaxAmount ? null : (maxAmount ?? this.maxAmount),
      sort: sort ?? this.sort,
    );
  }
}

BillQuery _buildQuery(
  _ExploreFilters f,
  String keyword,
  List<Category> categories,
) {
  final bounds = _timeBounds(f, DateTime.now());
  return BillQuery(
    keyword: keyword,
    type: f.type,
    start: bounds.start,
    end: bounds.end,
    categoryIds: _expandCategories(f.categoryIds, categories),
    tagIds: f.tagIds,
    tagMatch: f.tagMatch,
    accountIds: f.accountIds,
    minAmount: f.minAmount,
    maxAmount: f.maxAmount,
  );
}

Set<String> _expandCategories(Set<String> selected, List<Category> all) {
  if (selected.isEmpty) return const <String>{};
  final ids = <String>{...selected};
  for (var round = 0; round < 4; round++) {
    final before = ids.length;
    for (final c in all) {
      final parent = c.parentId;
      if (parent != null && ids.contains(parent)) ids.add(c.id);
    }
    if (ids.length == before) break;
  }
  return ids;
}

({int? start, int? end}) _timeBounds(_ExploreFilters f, DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  final tomorrow = DateTime(now.year, now.month, now.day + 1);
  switch (f.timePreset) {
    case _TimePreset.all:
      return (start: null, end: null);
    case _TimePreset.today:
      return (
        start: today.millisecondsSinceEpoch,
        end: tomorrow.millisecondsSinceEpoch,
      );
    case _TimePreset.yesterday:
      final y = DateTime(now.year, now.month, now.day - 1);
      return (
        start: y.millisecondsSinceEpoch,
        end: today.millisecondsSinceEpoch,
      );
    case _TimePreset.thisWeek:
      final monday = DateTime(
        today.year,
        today.month,
        today.day - (today.weekday - 1),
      );
      return (
        start: monday.millisecondsSinceEpoch,
        end: DateTime(
          monday.year,
          monday.month,
          monday.day + 7,
        ).millisecondsSinceEpoch,
      );
    case _TimePreset.thisMonth:
      return (
        start: DateTime(now.year, now.month).millisecondsSinceEpoch,
        end: DateTime(now.year, now.month + 1).millisecondsSinceEpoch,
      );
    case _TimePreset.lastMonth:
      return (
        start: DateTime(now.year, now.month - 1).millisecondsSinceEpoch,
        end: DateTime(now.year, now.month).millisecondsSinceEpoch,
      );
    case _TimePreset.last30:
      return (
        start: DateTime(
          now.year,
          now.month,
          now.day - 29,
        ).millisecondsSinceEpoch,
        end: tomorrow.millisecondsSinceEpoch,
      );
    case _TimePreset.last90:
      return (
        start: DateTime(
          now.year,
          now.month,
          now.day - 89,
        ).millisecondsSinceEpoch,
        end: tomorrow.millisecondsSinceEpoch,
      );
    case _TimePreset.thisYear:
      return (
        start: DateTime(now.year).millisecondsSinceEpoch,
        end: DateTime(now.year + 1).millisecondsSinceEpoch,
      );
    case _TimePreset.lastYear:
      return (
        start: DateTime(now.year - 1).millisecondsSinceEpoch,
        end: DateTime(now.year).millisecondsSinceEpoch,
      );
    case _TimePreset.custom:
      final r = f.customRange;
      if (r == null) return (start: null, end: null);
      return (
        start: r.start.millisecondsSinceEpoch,
        end: r.end.add(const Duration(days: 1)).millisecondsSinceEpoch,
      );
  }
}

String _granularityFor(BillQuery q) {
  if (q.start == null || q.end == null) return 'month';
  final days = (q.end! - q.start!) / Duration.millisecondsPerDay;
  if (days <= 14) return 'day';
  if (days <= 62) return 'week';
  return 'month';
}

String _rangeLabel(_ExploreFilters f) {
  if (f.timePreset != _TimePreset.custom) return f.timePreset.label;
  final r = f.customRange;
  if (r == null) return '自定义';
  String d(DateTime v) => '${v.month}/${v.day}';
  return '${d(r.start)}~${d(r.end)}';
}

String _typeLabel(BillType? t) => switch (t) {
  null => '全部类型',
  BillType.expense => '支出',
  BillType.income => '收入',
  BillType.transfer => '转账',
};

String _amountRangeLabel(_ExploreFilters f) {
  final min = f.minAmount;
  final max = f.maxAmount;
  if (min == null && max == null) return '不限';
  if (min != null && max != null) {
    return '¥${formatYuan(min)}~${formatYuan(max)}';
  }
  if (min != null) return '≥¥${formatYuan(min)}';
  return '≤¥${formatYuan(max!)}';
}

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

class _SearchPageState extends ConsumerState<SearchPage>
    with XpPageScaffold<SearchPage> {
  final TextEditingController _keywordCtrl = TextEditingController();
  final FocusNode _searchFocus = FocusNode();

  static const int _pageSize = 30;

  _ExploreFilters _filters = const _ExploreFilters();
  String _lastKeyword = '';
  bool _searched = false;
  _ExploreView _view = _ExploreView.list;

  /// 批量编辑模式：列表行前出现勾选框，筛选行替换为全选，底部出现操作栏。
  bool _editMode = false;
  final Set<String> _selectedIds = <String>{};
  bool _batchBusy = false;

  bool _loading = false;
  bool _loadingMore = false;
  bool _hasMore = false;
  String? _error;
  List<Bill> _bills = const [];
  BillInsights? _insights;
  BillSummary? _prevSummary;
  int? _compareDays;
  int _totalListCount = 0;
  int _loadGen = 0;

  ProviderSubscription<AsyncValue<int>>? _versionSub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _versionSub = ref.listenManual<AsyncValue<int>>(
        billExploreVersionProvider,
        (prev, next) {
          if (!mounted || !_searched || _loading || _batchBusy) return;
          if (next.hasValue && prev?.value != next.value) _reload();
        },
      );
    });
  }

  @override
  void dispose() {
    _versionSub?.close();
    _keywordCtrl.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  // ── 数据加载 ────────────────────────────────────────────────

  Future<void> _reload({bool exitEdit = true}) async {
    final token = ++_loadGen;
    setState(() {
      _loading = true;
      _error = null;
      _loadingMore = false;
      _hasMore = false;
      _bills = const [];
      _insights = null;
      _prevSummary = null;
      _compareDays = null;
      _totalListCount = 0;
      if (exitEdit) {
        _editMode = false;
        _selectedIds.clear();
      }
    });
    try {
      final categories =
          ref.read(categoriesProvider).valueOrNull ??
          await ref.read(categoriesProvider.future) ??
          const <Category>[];
      final query = _buildCurrentQuery(categories);
      final granularity = _granularityFor(query);
      final repo = ref.read(billExploreRepoProvider);
      final page = await repo.searchPage(
        query,
        sort: _filters.sort,
        limit: _pageSize,
      );
      final insights = await repo.loadInsights(query, granularity: granularity);
      BillSummary? prev;
      int? compareDays;
      if (query.start != null && query.end != null) {
        final w = buildPeriodWindow(query.start!, query.end!, DateTime.now());
        if (w.prevStart < w.prevEnd) {
          prev = await repo.summary(
            query.copyWith(start: w.prevStart, end: w.prevEnd),
          );
          compareDays = w.days;
        }
      }
      if (!mounted || token != _loadGen) return;
      setState(() {
        _loading = false;
        _bills = page;
        _insights = insights;
        _prevSummary = prev;
        _compareDays = compareDays;
        _totalListCount = insights.listCount;
        _hasMore = page.length < insights.listCount;
        _error = null;
        // 结果为空时无处可编辑，自动退出批量编辑模式。
        if (_totalListCount == 0) {
          _editMode = false;
          _selectedIds.clear();
        }
      });
    } catch (e) {
      if (!mounted || token != _loadGen) return;
      setState(() {
        _loading = false;
        _error = '$e';
      });
    }
  }

  BillQuery _buildCurrentQuery(List<Category> categories) =>
      _buildQuery(_filters, _lastKeyword, categories);

  Future<void> _loadMore() async {
    if (_loadingMore || !_hasMore) return;
    final token = _loadGen;
    setState(() => _loadingMore = true);
    try {
      final categories =
          ref.read(categoriesProvider).valueOrNull ?? const <Category>[];
      final query = _buildCurrentQuery(categories);
      final page = await ref
          .read(billExploreRepoProvider)
          .searchPage(
            query,
            sort: _filters.sort,
            limit: _pageSize,
            offset: _bills.length,
          );
      if (!mounted || token != _loadGen) return;
      setState(() {
        _bills = [..._bills, ...page];
        _loadingMore = false;
        _hasMore = _bills.length < _totalListCount;
      });
    } catch (e) {
      if (!mounted || token != _loadGen) return;
      setState(() => _loadingMore = false);
      showXpSnack(context, '加载更多失败：$e', error: true);
    }
  }

  // ── 操作 ────────────────────────────────────────────────────

  void _runSearch({bool force = false}) {
    final keyword = _keywordCtrl.text.trim();
    if (!force && keyword.isEmpty && !_filters.hasFilter) {
      _clearAll();
      return;
    }
    _searchFocus.unfocus();
    setState(() {
      _lastKeyword = keyword;
      _searched = true;
    });
    _reload();
  }

  void _clearAll() {
    _keywordCtrl.clear();
    _searchFocus.unfocus();
    setState(() {
      _filters = const _ExploreFilters();
      _lastKeyword = '';
      _searched = false;
      _loading = false;
      _error = null;
      _bills = const [];
      _insights = null;
      _prevSummary = null;
      _compareDays = null;
      _hasMore = false;
      _totalListCount = 0;
      _editMode = false;
      _selectedIds.clear();
    });
  }

  void _applyFilters(_ExploreFilters next) {
    setState(() {
      _filters = next;
      if (next.hasFilter || _lastKeyword.isNotEmpty) {
        _searched = true;
      } else if (_keywordCtrl.text.trim().isEmpty) {
        _searched = false;
      }
    });
    if (_searched) {
      _reload();
    } else {
      setState(() {
        _bills = const [];
        _insights = null;
        _prevSummary = null;
      });
    }
  }

  void _onSortChanged(BillSort sort) {
    setState(() => _filters = _filters.copyWith(sort: sort));
    if (_searched) _reload();
  }

  Future<void> _openFilterSheet({
    required List<Category> categories,
    required List<Tag> tags,
    required List<TagGroup> tagGroups,
    required List<Account> accounts,
  }) async {
    final result = await Navigator.of(context).push<_ExploreFilters>(
      XpRoute<_ExploreFilters>(
        builder: (_) => _ExploreFilterPage(
          initial: _filters,
          categories: categories,
          tags: tags,
          tagGroups: tagGroups,
          accounts: accounts,
        ),
      ),
    );
    if (result != null && mounted) _applyFilters(result);
  }

  Future<void> _confirmDelete(Bill bill) async {
    final ok = await confirmXpDialog(
      context,
      title: '删除账单',
      content: '删除后余额与快照将同步回滚，确定删除？',
      confirmLabel: '删除',
      danger: true,
    );
    if (!ok || !mounted) return;
    try {
      await ref.read(billServiceProvider).deleteBill(bill.id);
      if (mounted) _reload();
    } catch (e) {
      if (mounted) showXpSnack(context, '删除失败：$e', error: true);
    }
  }

  // ── 批量编辑模式 ────────────────────────────────────────────

  /// 有搜索结果且处于列表视图时才显示标题栏「编辑」按钮。
  bool get _canEnterEditMode =>
      _searched &&
      !_loading &&
      _view == _ExploreView.list &&
      _totalListCount > 0;

  void _enterEditMode() {
    setState(() {
      _editMode = true;
      _selectedIds.clear();
    });
  }

  void _exitEditMode() {
    setState(() {
      _editMode = false;
      _selectedIds.clear();
    });
  }

  void _toggleBillSelection(Bill bill) {
    setState(() {
      if (!_selectedIds.remove(bill.id)) _selectedIds.add(bill.id);
    });
  }

  /// 全选 / 取消全选当前已加载的明细。
  void _toggleSelectAll() {
    final loaded = _bills;
    final allSelected =
        loaded.isNotEmpty && loaded.every((b) => _selectedIds.contains(b.id));
    setState(() {
      if (allSelected) {
        _selectedIds.removeAll(loaded.map((b) => b.id));
      } else {
        _selectedIds.addAll(loaded.map((b) => b.id));
      }
    });
  }

  Future<void> _openBatchEdit() async {
    if (_batchBusy) return;
    final selected = _bills.where((b) => _selectedIds.contains(b.id)).toList();
    if (selected.isEmpty) return;
    await Navigator.of(
      context,
    ).push(XpRoute<void>(builder: (_) => BillBatchEditPage(bills: selected)));
    if (!mounted) return;
    _reload();
  }

  Future<void> _deleteSelected() async {
    if (_batchBusy) return;
    final selected = _bills.where((b) => _selectedIds.contains(b.id)).toList();
    if (selected.isEmpty) return;
    final ok = await showXpDialog<bool>(
      context: context,
      title: '删除 ${selected.length} 笔明细',
      content:
          '将删除选中的 ${selected.length} 笔明细，相关账户余额与快照将同步回滚。\n\n'
          '此操作不可恢复，如需保留请先「备份」。\n\n'
          '确认需长按按钮 3 秒（松开即取消）。',
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('取消'),
        ),
        LongPressDeleteButton(
          seconds: 3,
          onConfirmed: () => Navigator.pop(context, true),
        ),
      ],
    );
    if (ok != true || !mounted) return;
    setState(() => _batchBusy = true);
    final service = ref.read(billServiceProvider);
    var failed = 0;
    for (final bill in selected) {
      try {
        await service.deleteBill(bill.id);
        _selectedIds.remove(bill.id);
      } catch (_) {
        failed++;
      }
    }
    if (!mounted) return;
    setState(() => _batchBusy = false);
    final deleted = selected.length - failed;
    showXpSnack(
      context,
      failed == 0 ? '已删除 $deleted 笔明细' : '已删除 $deleted 笔，$failed 笔删除失败',
      error: failed > 0,
    );
    _reload(exitEdit: false);
  }

  Future<void> _applyQuick(_QuickAction action) async {
    _keywordCtrl.clear();
    _lastKeyword = '';
    var next = const _ExploreFilters();
    switch (action) {
      case _QuickAction.last30Expense:
        next = const _ExploreFilters(
          type: BillType.expense,
          timePreset: _TimePreset.last30,
        );
      case _QuickAction.bigMonth:
        next = const _ExploreFilters(
          type: BillType.expense,
          timePreset: _TimePreset.thisMonth,
          minAmount: 5000000, // 500 元
        );
      case _QuickAction.entertainmentYear:
        final categories =
            ref.read(categoriesProvider).valueOrNull ??
            await ref.read(categoriesProvider.future) ??
            const <Category>[];
        String? rootId;
        for (final c in categories) {
          if (c.seedKey == 'entertainment' ||
              (rootId == null && c.parentId == null && c.name == '休闲娱乐')) {
            rootId = c.id;
            if (c.seedKey == 'entertainment') break;
          }
        }
        if (rootId == null) {
          if (mounted) showXpSnack(context, '未找到「休闲娱乐」分类', error: true);
          return;
        }
        next = _ExploreFilters(
          type: BillType.expense,
          timePreset: _TimePreset.thisYear,
          categoryIds: {rootId},
        );
      case _QuickAction.recent:
        next = const _ExploreFilters(sort: BillSort.createdDesc);
    }
    setState(() {
      _filters = next;
      _searched = true;
    });
    _reload();
  }

  void _drillCategory(String id) {
    _applyFilters(_filters.copyWith(categoryIds: {id}));
  }

  void _drillTag(String id) {
    _applyFilters(_filters.copyWith(tagIds: {id}));
  }

  void _drillTime(DateTime start, DateTime endExclusive) {
    final endDay = DateTime(
      endExclusive.year,
      endExclusive.month,
      endExclusive.day - 1,
    );
    _applyFilters(
      _filters.copyWith(
        timePreset: _TimePreset.custom,
        customRange: DateTimeRange(start: start, end: endDay),
      ),
    );
  }

  void _toggleTagMode() {
    _applyFilters(
      _filters.copyWith(
        tagMatch: _filters.tagMatch == BillTagMatchMode.any
            ? BillTagMatchMode.all
            : BillTagMatchMode.any,
      ),
    );
  }

  // ── 构建 ────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final categories =
        ref.watch(categoriesProvider).valueOrNull ?? const <Category>[];
    final tags = ref.watch(tagsProvider).valueOrNull ?? const <Tag>[];
    final tagGroups =
        ref.watch(tagGroupsProvider).valueOrNull ?? const <TagGroup>[];
    final accounts =
        ref.watch(accountsProvider).valueOrNull ?? const <Account>[];

    final content = _searched
        ? _buildResultBody(categories, tags, tagGroups, accounts)
        : _buildInitial(categories, tags, tagGroups, accounts);
    return buildXpScaffold(
      appBar: AppBar(
        title: const Text('搜索'),
        actions: [
          if (_editMode)
            TextButton(onPressed: _exitEditMode, child: const Text('取消'))
          else if (_canEnterEditMode)
            TextButton(onPressed: _enterEditMode, child: const Text('编辑')),
          const SizedBox(width: XpSpacing.xs),
        ],
      ),
      // 编辑模式下按钮直接浮在结果列表之上（不再占用独立的底栏区域）。
      body: !_editMode
          ? content
          : Stack(
              children: [
                Positioned.fill(child: content),
                // 没有勾选任何明细时不显示底部按钮，避免出现半透明禁用态。
                if (_selectedIds.isNotEmpty)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: _buildEditBottomBar(),
                  ),
              ],
            ),
    );
  }

  /// 批量编辑模式的底部操作栏：两个按钮各自悬浮，不再套外层容器。
  Widget _buildEditBottomBar() {
    final disabled = _selectedIds.isEmpty || _batchBusy;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(XpSpacing.l, 0, XpSpacing.l, 10),
        child: Row(
          children: [
            Expanded(
              child: FilledButton(
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 48),
                  elevation: 4,
                  shape: XpShape.smooth(
                    borderRadius: BorderRadius.circular(XpRadius.pill),
                  ),
                ),
                onPressed: disabled ? null : _openBatchEdit,
                child: const Text('编辑'),
              ),
            ),
            const SizedBox(width: XpSpacing.s),
            Expanded(
              child: XpButton(
                variant: XpButtonVariant.danger,
                borderRadius: XpRadius.pill,
                height: 48,
                elevation: 4,
                onPressed: disabled ? null : _deleteSelected,
                child: const Text('删除'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInitial(
    List<Category> categories,
    List<Tag> tags,
    List<TagGroup> tagGroups,
    List<Account> accounts,
  ) {
    final theme = Theme.of(context);
    return ListView(
      padding: EdgeInsets.fromLTRB(
        XpSpacing.l,
        XpSpacing.l,
        XpSpacing.l,
        32 + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        _buildSearchRow(),
        const SizedBox(height: XpSpacing.s),
        Align(
          alignment: Alignment.centerLeft,
          child: XpFilterButton(
            icon: Icons.tune,
            label: '筛选全部账单',
            backgroundColor: theme.colorScheme.primary,
            foregroundColor: theme.colorScheme.onPrimary,
            onPressed: () => _openFilterSheet(
              categories: categories,
              tags: tags,
              tagGroups: tagGroups,
              accounts: accounts,
            ),
          ),
        ),
        const SizedBox(height: XpSpacing.xl),
        Text(
          '快速搜索',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: XpSpacing.s),
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final cardWidth = width >= 360 ? (width - XpSpacing.s) / 2 : width;
            return Wrap(
              spacing: XpSpacing.s,
              runSpacing: XpSpacing.s,
              children: [
                for (final item in _quickItems)
                  SizedBox(
                    width: cardWidth,
                    child: _QuickExploreCard(
                      title: item.title,
                      subtitle: item.subtitle,
                      icon: item.icon,
                      onTap: () => _applyQuick(item.action),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildSearchRow() {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Row(
      children: [
        Expanded(
          child: XpSearchField(
            controller: _keywordCtrl,
            hintText: '搜索备注 / 分类 / 标签',
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) => _runSearch(),
            fillColor: theme.cardTheme.color ?? scheme.surface,
            borderColor: scheme.primary,
          ),
        ),
        const SizedBox(width: XpSpacing.s),
        SizedBox(
          height: 48,
          child: FilledButton(
            onPressed: () => _runSearch(),
            child: const Text('搜索'),
          ),
        ),
      ],
    );
  }

  Widget _buildResultBody(
    List<Category> categories,
    List<Tag> tags,
    List<TagGroup> tagGroups,
    List<Account> accounts,
  ) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            XpSpacing.l,
            XpSpacing.s,
            XpSpacing.l,
            0,
          ),
          child: _buildSearchRow(),
        ),
        if (_isDirtyKeyword) _buildKeywordDirtyHint(),
        _buildViewBar(),
        _buildFilterChips(categories, tags, accounts),
        Expanded(child: _buildResultArea(categories, tags, accounts)),
      ],
    );
  }

  bool get _isDirtyKeyword =>
      _searched && _keywordCtrl.text.trim() != _lastKeyword;

  Widget _buildKeywordDirtyHint() {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        XpSpacing.l,
        XpSpacing.xs,
        XpSpacing.l,
        0,
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline, size: 14, color: scheme.tertiary),
          const SizedBox(width: XpSpacing.xs),
          Expanded(
            child: Text(
              '关键词已修改，点击「搜索」后生效',
              style: Theme.of(
                context,
              ).textTheme.labelSmall?.copyWith(color: scheme.tertiary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChips(
    List<Category> categories,
    List<Tag> tags,
    List<Account> accounts,
  ) {
    // 编辑模式下「排序 / 筛选」这一行整体替换为全选控制。
    if (_editMode) return _buildSelectAllRow();
    final chips = _activeChips(categories, tags, accounts);
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
          horizontal: XpSpacing.l,
          vertical: 4,
        ),
        children: [
          // 排序与筛选项在同一个横向列表里整体滑动；数据分析视图隐藏排序
          if (_view == _ExploreView.list) ...[
            XpGlassMenu<BillSort>(
              trigger: XpMenuTriggerCapsule(
                label: _filters.sort.label,
                icon: Icons.swap_vert,
                maxWidth: 140,
              ),
              options: [
                for (final s in BillSort.values)
                  XpMenuOption<BillSort>(value: s, title: s.label),
              ],
              selected: _filters.sort,
              onSelected: _onSortChanged,
              menuWidth: 220,
            ),
            const SizedBox(width: XpSpacing.s),
          ],
          XpFilterButton(
            icon: Icons.filter_alt_outlined,
            label: chips.isEmpty ? '筛选' : '筛选 · ${chips.length}',
            backgroundColor: scheme.primary,
            foregroundColor: scheme.onPrimary,
            onPressed: () => _openFilterSheet(
              categories: categories,
              tags: tags,
              tagGroups: ref.watch(tagGroupsProvider).valueOrNull ?? const [],
              accounts: accounts,
            ),
          ),
          for (final chip in chips)
            Padding(
              padding: const EdgeInsets.only(left: XpSpacing.s),
              child: _ActiveChip(
                label: chip.label,
                onTap: chip.onTap,
                onDelete: chip.onDelete,
              ),
            ),
          Padding(
            padding: const EdgeInsets.only(left: XpSpacing.s),
            child: TextButton(
              style: TextButton.styleFrom(
                minimumSize: const Size(0, 36),
                padding: const EdgeInsets.symmetric(horizontal: XpSpacing.s),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              onPressed: _clearAll,
              child: const Text('清空'),
            ),
          ),
        ],
      ),
    );
  }

  /// 批量编辑模式的「全选 / 取消全选」行（替换排序筛选行）。
  Widget _buildSelectAllRow() {
    final scheme = Theme.of(context).colorScheme;
    final loaded = _bills;
    final allSelected =
        loaded.isNotEmpty && loaded.every((b) => _selectedIds.contains(b.id));
    return SizedBox(
      height: 44,
      child: Row(
        children: [
          const SizedBox(width: XpSpacing.s),
          Checkbox(
            value: allSelected,
            onChanged: (_) => _toggleSelectAll(),
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _toggleSelectAll,
            child: Text(
              allSelected ? '取消全选' : '全选',
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          const Spacer(),
          Padding(
            padding: const EdgeInsets.only(right: XpSpacing.l),
            child: Text(
              '已选 ${_selectedIds.length} 笔',
              style: Theme.of(
                context,
              ).textTheme.labelMedium?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }

  List<({String label, VoidCallback onDelete, VoidCallback? onTap})>
  _activeChips(
    List<Category> categories,
    List<Tag> tags,
    List<Account> accounts,
  ) {
    final f = _filters;
    final chips =
        <({String label, VoidCallback onDelete, VoidCallback? onTap})>[];
    if (f.type != null) {
      chips.add((
        label: _typeLabel(f.type),
        onDelete: () => _applyFilters(f.copyWith(clearType: true)),
        onTap: null,
      ));
    }
    if (f.timePreset != _TimePreset.all) {
      chips.add((
        label: _rangeLabel(f),
        onDelete: () => _applyFilters(
          f.copyWith(timePreset: _TimePreset.all, clearCustomRange: true),
        ),
        onTap: null,
      ));
    }
    final catById = {for (final c in categories) c.id: c.name};
    for (final id in f.categoryIds) {
      chips.add((
        label: catById[id] ?? '分类',
        onDelete: () => _applyFilters(
          f.copyWith(categoryIds: {...f.categoryIds}..remove(id)),
        ),
        onTap: null,
      ));
    }
    final tagById = {for (final t in tags) t.id: t.name};
    for (final id in f.tagIds) {
      chips.add((
        label: tagById[id] ?? '标签',
        onDelete: () =>
            _applyFilters(f.copyWith(tagIds: {...f.tagIds}..remove(id))),
        onTap: null,
      ));
    }
    if (f.tagIds.length > 1) {
      chips.add((
        label: f.tagMatch == BillTagMatchMode.any ? '标签任意匹配' : '标签全部匹配',
        onDelete: () => _applyFilters(
          f.copyWith(
            tagMatch: f.tagMatch == BillTagMatchMode.any
                ? BillTagMatchMode.all
                : BillTagMatchMode.any,
          ),
        ),
        onTap: _toggleTagMode,
      ));
    }
    final accById = {for (final a in accounts) a.id: a.name};
    for (final id in f.accountIds) {
      chips.add((
        label: accById[id] ?? '账户',
        onDelete: () => _applyFilters(
          f.copyWith(accountIds: {...f.accountIds}..remove(id)),
        ),
        onTap: null,
      ));
    }
    if (f.minAmount != null || f.maxAmount != null) {
      chips.add((
        label: _amountRangeLabel(f),
        onDelete: () => _applyFilters(
          f.copyWith(clearMinAmount: true, clearMaxAmount: true),
        ),
        onTap: null,
      ));
    }
    return chips;
  }

  Widget _buildViewBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        XpSpacing.l,
        XpSpacing.xs,
        XpSpacing.l,
        XpSpacing.xs,
      ),
      child: SizedBox(
        width: double.infinity,
        child: XpSlidingSegmented<_ExploreView>(
          items: const [
            XpSegmentedItem(value: _ExploreView.list, label: '账单明细'),
            XpSegmentedItem(value: _ExploreView.analysis, label: '数据分析'),
          ],
          selected: _view,
          onChanged: (v) => setState(() {
            _view = v;
            // 批量编辑只在明细列表里可用，切到数据分析自动退出。
            if (v != _ExploreView.list) {
              _editMode = false;
              _selectedIds.clear();
            }
          }),
        ),
      ),
    );
  }

  Widget _buildResultArea(
    List<Category> categories,
    List<Tag> tags,
    List<Account> accounts,
  ) {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.all(XpSpacing.l),
        child: XpSkeletonList(itemCount: 8),
      );
    }
    if (_error != null) {
      return XpErrorState(
        title: '数据加载失败',
        message: _error!,
        actionLabel: '重试',
        onAction: _reload,
      );
    }
    final insights = _insights;
    if (insights == null) return const SizedBox.shrink();
    if (_totalListCount == 0) {
      return XpEmptyState(
        icon: Icons.search_off,
        title: '没有找到符合条件的账单',
        message: '试试删除一些条件，或换一个关键词',
        actionLabel: '清空条件',
        onAction: _clearAll,
      );
    }
    return _view == _ExploreView.list
        ? _buildBillList(insights, categories)
        : _buildAnalysis(insights, categories, tags, accounts);
  }

  // ── 账单列表 ────────────────────────────────────────────────

  /// 列表底部留白：编辑模式下给悬浮的「编辑 / 删除」按钮让出位置。
  double _listBottomInset(BuildContext context) =>
      MediaQuery.paddingOf(context).bottom +
      (_editMode && _selectedIds.isNotEmpty ? 48 + 10 + XpSpacing.m : 24);

  Widget _buildBillList(BillInsights insights, List<Category> categories) {
    final sort = _filters.sort;
    final isTimeSort = sort == BillSort.timeDesc || sort == BillSort.timeAsc;
    if (!isTimeSort) {
      return _buildFlatBillList(insights);
    }
    final groups = _groupByDay(_bills);
    final extra = _hasMore ? 1 : 0;
    return ListView.builder(
      padding: EdgeInsets.only(
        top: XpSpacing.s,
        bottom: _listBottomInset(context),
      ),
      itemCount: 1 + groups.length + extra,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(
              XpSpacing.l,
              XpSpacing.xs,
              XpSpacing.l,
              XpSpacing.s,
            ),
            child: _SummaryStrip(insights: insights, type: _filters.type),
          );
        }
        final gi = index - 1;
        if (gi < groups.length) {
          final g = groups[gi];
          final totals = insights.dayTotals[g.dayStart];
          return Padding(
            padding: const EdgeInsets.fromLTRB(
              XpSpacing.l,
              XpSpacing.xs,
              XpSpacing.l,
              XpSpacing.s,
            ),
            child: _ExploreDayCard(
              day: g.day,
              expense: totals?.expense ?? 0,
              income: totals?.income ?? 0,
              transfer: totals?.transfer ?? 0,
              bills: g.bills,
              selectable: _editMode,
              selectedIds: _selectedIds,
              onToggleSelect: _toggleBillSelection,
              onTapBill: (b) => BookkeepingPage.push(context, bill: b),
              onLongPressBill: _confirmDelete,
            ),
          );
        }
        return _buildLoadMore();
      },
    );
  }

  Widget _buildFlatBillList(BillInsights insights) {
    final extra = _hasMore ? 1 : 0;
    return ListView.builder(
      padding: EdgeInsets.only(
        top: XpSpacing.s,
        bottom: _listBottomInset(context),
      ),
      itemCount: 1 + _bills.length + extra,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(
              XpSpacing.l,
              XpSpacing.xs,
              XpSpacing.l,
              XpSpacing.s,
            ),
            child: _SummaryStrip(insights: insights, type: _filters.type),
          );
        }
        final bi = index - 1;
        if (bi < _bills.length) {
          final bill = _bills[bi];
          return Padding(
            padding: const EdgeInsets.fromLTRB(
              XpSpacing.l,
              XpSpacing.xs,
              XpSpacing.l,
              XpSpacing.xs,
            ),
            child: _FlatBillRow(
              bill: bill,
              selectable: _editMode,
              selected: _editMode && _selectedIds.contains(bill.id),
              onSelectedChanged: _editMode
                  ? (_) => _toggleBillSelection(bill)
                  : null,
              onTap: _editMode
                  ? () => _toggleBillSelection(bill)
                  : () => BookkeepingPage.push(context, bill: bill),
              onLongPress: _editMode ? null : () => _confirmDelete(bill),
            ),
          );
        }
        return _buildLoadMore();
      },
    );
  }

  Widget _buildLoadMore() {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: XpSpacing.m),
      child: Center(
        child: _loadingMore
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : TextButton(
                onPressed: _loadMore,
                child: Text(
                  '加载更多（已显示 ${_bills.length} / $_totalListCount）',
                  style: TextStyle(color: scheme.primary),
                ),
              ),
      ),
    );
  }

  List<({int dayStart, DateTime day, List<Bill> bills})> _groupByDay(
    List<Bill> bills,
  ) {
    final result = <({int dayStart, DateTime day, List<Bill> bills})>[];
    for (final bill in bills) {
      final dt = DateTime.fromMillisecondsSinceEpoch(bill.time);
      final day = DateTime(dt.year, dt.month, dt.day);
      final dayStart = day.millisecondsSinceEpoch;
      if (result.isEmpty || result.last.dayStart != dayStart) {
        result.add((dayStart: dayStart, day: day, bills: [bill]));
      } else {
        result.last.bills.add(bill);
      }
    }
    return result;
  }

  // ── 自适应分析 ──────────────────────────────────────────────

  Widget _buildAnalysis(
    BillInsights insights,
    List<Category> categories,
    List<Tag> tags,
    List<Account> accounts,
  ) {
    final children = <Widget>[];
    final type = _filters.type;
    final focus = _focusType(insights);
    final summary = insights.summary;

    children.add(
      Padding(
        padding: const EdgeInsets.fromLTRB(
          XpSpacing.l,
          XpSpacing.s,
          XpSpacing.l,
          0,
        ),
        child: _OverviewCard(insights: insights, type: type, focus: focus),
      ),
    );

    // 同期对比
    final prev = _prevSummary;
    if (prev != null && _hasCompareData(prev, type)) {
      children.add(
        Padding(
          padding: const EdgeInsets.fromLTRB(
            XpSpacing.l,
            XpSpacing.m,
            XpSpacing.l,
            0,
          ),
          child: _CompareCard(
            current: summary,
            previous: prev,
            type: type,
            compareDays: _compareDays,
          ),
        ),
      );
    }

    // 趋势：按当前类型/结果焦点出图，点柱继续筛时间
    final trendTypes = _trendTypes(type, summary);
    if (insights.listCount >= 3 && insights.trend.length >= 2) {
      for (final t in trendTypes) {
        if (!_hasTrendData(insights.trend, t)) continue;
        children.add(
          Padding(
            padding: const EdgeInsets.fromLTRB(
              XpSpacing.l,
              XpSpacing.m,
              XpSpacing.l,
              0,
            ),
            child: _TrendCard(
              type: t,
              points: insights.trend,
              granularity: insights.trendGranularity,
              onTapBucket: (p) => _drillTrendBucket(p, t, insights),
            ),
          ),
        );
      }
    }

    // 分类构成：用户已经锁定分类时不再重复展示分类占比
    if (_filters.categoryIds.isEmpty && type != BillType.transfer) {
      if (summary.expenseCount > 0 && type != BillType.income) {
        final rows = _rollupCategories(insights.expenseCategories, categories);
        if (rows.length >= 2) {
          children.add(
            Padding(
              padding: const EdgeInsets.fromLTRB(
                XpSpacing.l,
                XpSpacing.m,
                XpSpacing.l,
                0,
              ),
              child: _CategoryRankCard(
                title: '支出分类排行',
                rows: rows,
                color: XpSemanticColors.expense,
                onTap: _drillCategory,
              ),
            ),
          );
        }
      }
      if (summary.incomeCount > 0 && type != BillType.expense) {
        final rows = _rollupCategories(insights.incomeCategories, categories);
        if (rows.length >= 2) {
          children.add(
            Padding(
              padding: const EdgeInsets.fromLTRB(
                XpSpacing.l,
                XpSpacing.m,
                XpSpacing.l,
                0,
              ),
              child: _CategoryRankCard(
                title: '收入分类排行',
                rows: rows,
                color: XpSemanticColors.income,
                onTap: _drillCategory,
              ),
            ),
          );
        }
      }
    }

    // 标签排行：单标签筛选时不重复展示
    if (type != BillType.transfer &&
        _filters.tagIds.length != 1 &&
        insights.tags.isNotEmpty) {
      final tagRows = [...insights.tags]
        ..sort((a, b) {
          final cmp = b.expense.compareTo(a.expense);
          return cmp != 0 ? cmp : b.count.compareTo(a.count);
        });
      if (tagRows.length >= 2) {
        children.add(
          Padding(
            padding: const EdgeInsets.fromLTRB(
              XpSpacing.l,
              XpSpacing.m,
              XpSpacing.l,
              0,
            ),
            child: _TagRankCard(rows: tagRows, tags: tags, onTap: _drillTag),
          ),
        );
      }
    }

    // 金额分布
    if (insights.listCount >= 3 &&
        insights.amountBins.where((b) => b.count > 0).length >= 2) {
      children.add(
        Padding(
          padding: const EdgeInsets.fromLTRB(
            XpSpacing.l,
            XpSpacing.m,
            XpSpacing.l,
            0,
          ),
          child: _AmountBinsCard(bins: insights.amountBins),
        ),
      );
    }

    // 备注排行（不是商户）
    if (focus != BillType.transfer && insights.topComments.length >= 2) {
      children.add(
        Padding(
          padding: const EdgeInsets.fromLTRB(
            XpSpacing.l,
            XpSpacing.m,
            XpSpacing.l,
            0,
          ),
          child: _CommentRankCard(comments: insights.topComments, type: focus),
        ),
      );
    }

    // 消费频率
    final freq = _frequency(insights, focus);
    if (freq != null) {
      children.add(
        Padding(
          padding: const EdgeInsets.fromLTRB(
            XpSpacing.l,
            XpSpacing.m,
            XpSpacing.l,
            0,
          ),
          child: _FrequencyCard(data: freq, type: focus),
        ),
      );
    }

    children.add(const SizedBox(height: 24));
    return ListView(
      padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
      children: children,
    );
  }

  BillType _focusType(BillInsights insights) {
    final type = _filters.type;
    if (type != null) return type;
    final s = insights.summary;
    if (s.expenseCount == 0 && s.incomeCount > 0) return BillType.income;
    if (s.expenseCount == 0 && s.incomeCount == 0) return BillType.transfer;
    return BillType.expense;
  }

  List<BillType> _trendTypes(BillType? type, BillSummary s) {
    if (type != null) return [type];
    final list = <BillType>[];
    if (s.expenseCount > 0) list.add(BillType.expense);
    if (s.incomeCount > 0) list.add(BillType.income);
    if (list.isEmpty && s.transferCount > 0) list.add(BillType.transfer);
    return list;
  }

  bool _hasTrendData(List<BillTrendPoint> points, BillType type) {
    for (final p in points) {
      final v = switch (type) {
        BillType.expense => p.expense,
        BillType.income => p.income,
        BillType.transfer => p.transfer,
      };
      if (v != 0) return true;
    }
    return false;
  }

  bool _hasCompareData(BillSummary prev, BillType? type) {
    return switch (type) {
      BillType.transfer => prev.transferCount > 0,
      BillType.expense => prev.expenseCount > 0,
      BillType.income => prev.incomeCount > 0,
      null => prev.expenseCount + prev.incomeCount > 0,
    };
  }

  void _drillTrendBucket(
    BillTrendPoint point,
    BillType type,
    BillInsights insights,
  ) {
    final start = DateTime.fromMillisecondsSinceEpoch(point.bucketStart);
    final DateTime endExclusive;
    switch (insights.trendGranularity) {
      case 'day':
        endExclusive = DateTime(start.year, start.month, start.day + 1);
      case 'week':
        endExclusive = DateTime(start.year, start.month, start.day + 7);
      default:
        endExclusive = DateTime(start.year, start.month + 1);
    }
    _drillTime(start, endExclusive);
  }

  List<({String id, String name, int amount, int count})> _rollupCategories(
    List<BillCategoryAgg> rows,
    List<Category> categories,
  ) {
    final byId = {for (final c in categories) c.id: c};
    final sums = <String, ({int amount, int count})>{};
    for (final r in rows) {
      var cur = r.categoryId;
      final seen = <String>{};
      while (true) {
        final c = byId[cur];
        if (c == null || c.parentId == null || !seen.add(cur)) break;
        cur = c.parentId!;
      }
      final old = sums[cur];
      sums[cur] = (
        amount: (old?.amount ?? 0) + r.amount,
        count: (old?.count ?? 0) + r.count,
      );
    }
    final list = [
      for (final e in sums.entries)
        (
          id: e.key,
          name: byId[e.key]?.name ?? '未知分类',
          amount: e.value.amount,
          count: e.value.count,
        ),
    ]..sort((a, b) => b.amount.compareTo(a.amount));
    return list;
  }

  ({int count, int activeDays, double perDay, int total})? _frequency(
    BillInsights insights,
    BillType focus,
  ) {
    var count = 0;
    var activeDays = 0;
    for (final d in insights.dayTotals.values) {
      final dayCount = switch (focus) {
        BillType.expense => d.expenseCount,
        BillType.income => d.incomeCount,
        BillType.transfer => d.transferCount,
      };
      if (dayCount > 0) {
        count += dayCount;
        activeDays++;
      }
    }
    if (activeDays < 2 || count < 3) return null;
    return (
      count: count,
      activeDays: activeDays,
      perDay: count / activeDays,
      total: switch (focus) {
        BillType.expense => insights.summary.expense,
        BillType.income => insights.summary.income,
        BillType.transfer => insights.summary.transferAmount,
      },
    );
  }
}

// ── 快速探索 ──────────────────────────────────────────────────

enum _QuickAction { last30Expense, bigMonth, entertainmentYear, recent }

const _quickItems = [
  (
    action: _QuickAction.last30Expense,
    title: '近 30 天支出',
    subtitle: '最近 30 天的全部支出',
    icon: Icons.calendar_month_outlined,
  ),
  (
    action: _QuickAction.bigMonth,
    title: '本月大额消费',
    subtitle: '本月单笔 ≥ ¥500',
    icon: Icons.local_fire_department_outlined,
  ),
  (
    action: _QuickAction.entertainmentYear,
    title: '本年度休闲娱乐',
    subtitle: '今年「休闲娱乐」分类',
    icon: Icons.sports_esports_outlined,
  ),
  (
    action: _QuickAction.recent,
    title: '最近新增账单',
    subtitle: '按最近录入顺序查看',
    icon: Icons.history_outlined,
  ),
];

class _ActiveChip extends StatelessWidget {
  const _ActiveChip({required this.label, required this.onDelete, this.onTap});

  final String label;
  final VoidCallback onDelete;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final fg = scheme.onPrimary;
    return Material(
      color: scheme.primary,
      shape: XpShape.smooth(borderRadius: BorderRadius.circular(XpRadius.pill)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap ?? onDelete,
        child: SizedBox(
          height: 36,
          child: Padding(
            padding: const EdgeInsets.only(
              left: XpSpacing.s,
              right: XpSpacing.s,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.check_rounded, size: 15, color: fg),
                const SizedBox(width: 4),
                Text(
                  label,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: fg,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(width: 6),
                Icon(Icons.close_rounded, size: 15, color: fg),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _QuickExploreCard extends StatelessWidget {
  const _QuickExploreCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return XpCard(
      onTap: onTap,
      padding: const EdgeInsets.all(XpSpacing.m),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: scheme.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(XpRadius.s),
            ),
            child: Icon(icon, size: 20, color: scheme.primary),
          ),
          const SizedBox(height: XpSpacing.s),
          Text(
            title,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

// ── 概要 / 列表组件 ────────────────────────────────────────────

class _MetricCell extends StatelessWidget {
  const _MetricCell({required this.label, required this.value, this.color});

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.labelMedium?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleMedium
              ?.copyWith(
                color: color ?? scheme.onSurface,
                fontWeight: FontWeight.w700,
              )
              .tabular,
        ),
      ],
    );
  }
}

class _SummaryStrip extends StatelessWidget {
  const _SummaryStrip({required this.insights, required this.type});

  final BillInsights insights;
  final BillType? type;

  @override
  Widget build(BuildContext context) {
    final s = insights.summary;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final cells = <Widget>[];
    if (type == BillType.transfer) {
      cells.addAll([
        Expanded(
          child: _MetricCell(
            label: '转账总额',
            value: '¥${formatYuan(s.transferAmount)}',
            color: XpSemanticColors.transfer,
          ),
        ),
        Expanded(
          child: _MetricCell(label: '转账笔数', value: '${s.transferCount}'),
        ),
      ]);
    } else if (type == BillType.income) {
      cells.addAll([
        Expanded(
          child: _MetricCell(
            label: '总收入',
            value: '¥${formatYuan(s.income)}',
            color: XpSemanticColors.income,
          ),
        ),
        Expanded(
          child: _MetricCell(label: '收入笔数', value: '${s.incomeCount}'),
        ),
      ]);
    } else if (type == BillType.expense) {
      cells.addAll([
        Expanded(
          child: _MetricCell(
            label: '总支出',
            value: '¥${formatYuan(s.expense)}',
            color: XpSemanticColors.expense,
          ),
        ),
        Expanded(
          child: _MetricCell(label: '支出笔数', value: '${s.expenseCount}'),
        ),
      ]);
    } else {
      cells.addAll([
        Expanded(
          child: _MetricCell(
            label: '总支出',
            value: '¥${formatYuan(s.expense)}',
            color: XpSemanticColors.expense,
          ),
        ),
        Expanded(
          child: _MetricCell(
            label: '总收入',
            value: '¥${formatYuan(s.income)}',
            color: XpSemanticColors.income,
          ),
        ),
        Expanded(
          child: _MetricCell(
            label: '结余',
            value: '¥${formatYuan(s.balance)}',
            color: s.balance >= 0
                ? XpSemanticColors.income
                : XpSemanticColors.expense,
          ),
        ),
      ]);
    }
    return XpCard(
      padding: const EdgeInsets.all(XpSpacing.m),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: cells),
          const SizedBox(height: XpSpacing.s),
          Text(
            '共 ${insights.listCount} 笔 · 金额按当前筛选条件统计',
            style: theme.textTheme.labelSmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _FlatBillRow extends StatelessWidget {
  const _FlatBillRow({
    required this.bill,
    required this.onTap,
    required this.onLongPress,
    this.selectable = false,
    this.selected = false,
    this.onSelectedChanged,
  });

  final Bill bill;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final bool selectable;
  final bool selected;
  final ValueChanged<bool>? onSelectedChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dt = DateTime.fromMillisecondsSinceEpoch(bill.time);
    final label =
        '${dt.month}月${dt.day}日 ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    return XpCard(
      padding: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              XpSpacing.l,
              XpSpacing.s,
              XpSpacing.l,
              0,
            ),
            child: Text(
              label,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          BillTile(
            bill: bill,
            onTap: onTap,
            onLongPress: onLongPress,
            selectable: selectable,
            selected: selected,
            onSelectedChanged: onSelectedChanged,
          ),
        ],
      ),
    );
  }
}

class _ExploreDayCard extends StatelessWidget {
  const _ExploreDayCard({
    required this.day,
    required this.expense,
    required this.income,
    required this.transfer,
    required this.bills,
    required this.onTapBill,
    required this.onLongPressBill,
    this.selectable = false,
    this.selectedIds = const <String>{},
    this.onToggleSelect,
  });

  final DateTime day;
  final int expense;
  final int income;
  final int transfer;
  final List<Bill> bills;
  final ValueChanged<Bill> onTapBill;
  final ValueChanged<Bill> onLongPressBill;
  final bool selectable;
  final Set<String> selectedIds;
  final ValueChanged<Bill>? onToggleSelect;

  static const _weekdays = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final now = DateTime.now();
    final isToday = _sameDay(now, day);
    final label =
        '${day.month}月${day.day}日 ${_weekdays[day.weekday - 1]}${isToday ? ' · 今天' : ''}';
    final parts = <String>[
      if (expense > 0) '支 ${formatYuan(expense)}',
      if (income > 0) '收 ${formatYuan(income)}',
      if (transfer > 0) '转 ${formatYuan(transfer)}',
    ];
    return XpCard(
      padding: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              XpSpacing.l,
              XpSpacing.m,
              XpSpacing.l,
              XpSpacing.xs,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (parts.isNotEmpty)
                  Text(
                    parts.join(' · '),
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: scheme.onSurfaceVariant)
                        .tabular,
                  ),
              ],
            ),
          ),
          for (var i = 0; i < bills.length; i++) ...[
            if (i > 0) const Divider(height: 1, indent: 56),
            BillTile(
              bill: bills[i],
              selectable: selectable,
              selected: selectable && selectedIds.contains(bills[i].id),
              onSelectedChanged: selectable && onToggleSelect != null
                  ? (_) => onToggleSelect!(bills[i])
                  : null,
              onTap: selectable
                  ? () => onToggleSelect?.call(bills[i])
                  : () => onTapBill(bills[i]),
              onLongPress: selectable ? null : () => onLongPressBill(bills[i]),
            ),
          ],
        ],
      ),
    );
  }
}

// ── 分析块 ────────────────────────────────────────────────────

class _OverviewCard extends StatelessWidget {
  const _OverviewCard({
    required this.insights,
    required this.type,
    required this.focus,
  });

  final BillInsights insights;
  final BillType? type;
  final BillType focus;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final s = insights.summary;
    final isTransfer =
        type == BillType.transfer ||
        (type == null &&
            s.expenseCount + s.incomeCount == 0 &&
            s.transferCount > 0);
    final cells = <Widget>[];
    if (isTransfer) {
      cells.addAll([
        Expanded(
          child: _MetricCell(
            label: '转账总额',
            value: '¥${formatYuan(s.transferAmount)}',
            color: XpSemanticColors.transfer,
          ),
        ),
        Expanded(
          child: _MetricCell(label: '转账笔数', value: '${s.transferCount}'),
        ),
      ]);
    } else if (type == BillType.income) {
      cells.addAll([
        Expanded(
          child: _MetricCell(
            label: '总收入',
            value: '¥${formatYuan(s.income)}',
            color: XpSemanticColors.income,
          ),
        ),
        Expanded(
          child: _MetricCell(label: '收入笔数', value: '${s.incomeCount}'),
        ),
      ]);
    } else if (type == BillType.expense) {
      cells.addAll([
        Expanded(
          child: _MetricCell(
            label: '总支出',
            value: '¥${formatYuan(s.expense)}',
            color: XpSemanticColors.expense,
          ),
        ),
        Expanded(
          child: _MetricCell(label: '支出笔数', value: '${s.expenseCount}'),
        ),
      ]);
    } else {
      cells.addAll([
        Expanded(
          child: _MetricCell(
            label: '总支出',
            value: '¥${formatYuan(s.expense)}',
            color: XpSemanticColors.expense,
          ),
        ),
        Expanded(
          child: _MetricCell(
            label: '总收入',
            value: '¥${formatYuan(s.income)}',
            color: XpSemanticColors.income,
          ),
        ),
        Expanded(
          child: _MetricCell(
            label: '结余',
            value: '¥${formatYuan(s.balance)}',
            color: s.balance >= 0
                ? XpSemanticColors.income
                : XpSemanticColors.expense,
          ),
        ),
      ]);
    }

    final count = switch (focus) {
      BillType.expense => s.expenseCount,
      BillType.income => s.incomeCount,
      BillType.transfer => s.transferCount,
    };
    final total = switch (focus) {
      BillType.expense => s.expense,
      BillType.income => s.income,
      BillType.transfer => s.transferAmount,
    };
    final maxOne = switch (focus) {
      BillType.expense => s.maxExpense,
      BillType.income => s.maxIncome,
      BillType.transfer => s.maxTransfer,
    };
    final activeDays = _activeDays(insights, focus);
    return XpCard(
      padding: const EdgeInsets.all(XpSpacing.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '数据概览',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: XpSpacing.m),
          Row(children: cells),
          if (count > 0) ...[
            const SizedBox(height: XpSpacing.m),
            Divider(
              height: 1,
              color: scheme.outlineVariant.withValues(alpha: .4),
            ),
            const SizedBox(height: XpSpacing.m),
            Row(
              children: [
                Expanded(
                  child: _MetricCell(
                    label: '笔均',
                    value: '¥${formatYuan(total ~/ count)}',
                  ),
                ),
                Expanded(
                  child: _MetricCell(
                    label: '最大单笔',
                    value: '¥${formatYuan(maxOne)}',
                  ),
                ),
                Expanded(
                  child: _MetricCell(
                    label: '活跃日',
                    value: activeDays > 0 ? '$activeDays 天' : '—',
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: XpSpacing.s),
          Text(
            '统计口径：${isTransfer ? '转账单列' : '不含转账与「不计入收支」；支出已扣退款'}',
            style: theme.textTheme.labelSmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  int _activeDays(BillInsights insights, BillType focus) {
    var days = 0;
    for (final d in insights.dayTotals.values) {
      final c = switch (focus) {
        BillType.expense => d.expenseCount,
        BillType.income => d.incomeCount,
        BillType.transfer => d.transferCount,
      };
      if (c > 0) days++;
    }
    return days;
  }
}

class _CompareCard extends StatelessWidget {
  const _CompareCard({
    required this.current,
    required this.previous,
    required this.type,
    required this.compareDays,
  });

  final BillSummary current;
  final BillSummary previous;
  final BillType? type;
  final int? compareDays;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final rows = <Widget>[];
    void add(String label, int cur, int prev, bool upIsGood) {
      final delta = cur - prev;
      final pct = prev > 0 ? (delta / prev * 100) : null;
      final color = delta == 0
          ? scheme.onSurfaceVariant
          : (delta > 0
                ? (upIsGood
                      ? XpSemanticColors.income
                      : XpSemanticColors.expense)
                : (upIsGood
                      ? XpSemanticColors.expense
                      : XpSemanticColors.income));
      rows.add(
        Padding(
          padding: const EdgeInsets.only(bottom: XpSpacing.s),
          child: Row(
            children: [
              SizedBox(
                width: 48,
                child: Text(label, style: theme.textTheme.bodyMedium),
              ),
              Expanded(
                child: Text(
                  '¥${formatYuan(cur)}',
                  style: theme.textTheme.bodyMedium
                      ?.copyWith(fontWeight: FontWeight.w600)
                      .tabular,
                ),
              ),
              Text(
                '${delta >= 0 ? '+' : '-'}¥${formatYuan(delta.abs())}'
                '${pct == null ? '' : '  ${pct >= 0 ? '+' : ''}${pct.toStringAsFixed(1)}%'}',
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: color)
                    .tabular,
              ),
            ],
          ),
        ),
      );
    }

    if (type == BillType.transfer) {
      add('转账', current.transferAmount, previous.transferAmount, true);
    } else if (type == BillType.expense) {
      add('支出', current.expense, previous.expense, false);
    } else if (type == BillType.income) {
      add('收入', current.income, previous.income, true);
    } else {
      add('支出', current.expense, previous.expense, false);
      add('收入', current.income, previous.income, true);
    }
    return XpCard(
      padding: const EdgeInsets.all(XpSpacing.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '与上一周期同期对比',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (compareDays != null)
                Text(
                  '同期 $compareDays 天',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
            ],
          ),
          const SizedBox(height: XpSpacing.m),
          ...rows,
          Text(
            '未结束周期只比较已发生的相同自然日',
            style: theme.textTheme.labelSmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _TrendCard extends StatelessWidget {
  const _TrendCard({
    required this.type,
    required this.points,
    required this.granularity,
    required this.onTapBucket,
  });

  final BillType type;
  final List<BillTrendPoint> points;
  final String granularity;
  final ValueChanged<BillTrendPoint> onTapBucket;

  String get _title => switch (type) {
    BillType.expense => '支出趋势',
    BillType.income => '收入趋势',
    BillType.transfer => '转账趋势',
  };

  Color _color(BuildContext context) => switch (type) {
    BillType.expense => XpSemanticColors.expense,
    BillType.income => XpSemanticColors.income,
    BillType.transfer => XpSemanticColors.transfer,
  };

  int _value(BillTrendPoint p) => switch (type) {
    BillType.expense => p.expense,
    BillType.income => p.income,
    BillType.transfer => p.transfer,
  };

  String _label(int ms) {
    final d = DateTime.fromMillisecondsSinceEpoch(ms);
    if (granularity == 'month') return '${d.month}月';
    return '${d.month}/${d.day}';
  }

  String get _granLabel => switch (granularity) {
    'day' => '按日',
    'week' => '按周',
    _ => '按月',
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = _color(context);
    final n = points.length;
    final groups = <BarChartGroupData>[
      for (var i = 0; i < n; i++)
        BarChartGroupData(
          x: i,
          barRods: [
            BarChartRodData(
              toY: _value(points[i]).toDouble(),
              color: color,
              width: 8,
            ),
          ],
        ),
    ];
    return XpCard(
      padding: const EdgeInsets.all(XpSpacing.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                '$_granLabel${n > 7 ? ' · 左右滑动' : ''} · 点击柱体继续筛选',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: XpSpacing.m),
          SizedBox(
            height: 176,
            child: LayoutBuilder(
              builder: (context, constraints) {
                // 月份/日期较多时保持每根柱子最小间距，超出部分横向滚动
                final step = granularity == 'month' ? 38.0 : 42.0;
                final chartWidth = math.max(
                  constraints.maxWidth,
                  n * step + 16,
                );
                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SizedBox(
                    width: chartWidth,
                    height: 176,
                    child: BarChart(
                      BarChartData(
                        barGroups: groups,
                        borderData: FlBorderData(show: false),
                        gridData: const FlGridData(show: false),
                        titlesData: FlTitlesData(
                          leftTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          rightTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          topTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: 24,
                              interval: 1,
                              getTitlesWidget: (v, _) {
                                final i = v.toInt();
                                if (i < 0 || i >= n) return const SizedBox();
                                return Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Text(
                                    _label(points[i].bucketStart),
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      fontSize: 10,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                        alignment: BarChartAlignment.spaceAround,
                        barTouchData: BarTouchData(
                          touchTooltipData: BarTouchTooltipData(
                            getTooltipColor: (_) => Colors.white,
                            tooltipBorder: BorderSide(
                              color: theme.colorScheme.outline,
                            ),
                            tooltipPadding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            getTooltipItem: (group, groupIndex, rod, rodIndex) {
                              final i = group.x.toInt();
                              if (i < 0 || i >= points.length) return null;
                              final p = points[i];
                              return BarTooltipItem(
                                '${_label(p.bucketStart)}\n¥ ${formatYuan(_value(p))}',
                                TextStyle(
                                  color: theme.colorScheme.onSurface,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              );
                            },
                          ),
                          touchCallback: (event, response) {
                            if (event is! FlTapUpEvent) return;
                            final spot = response?.spot;
                            if (spot == null) return;
                            final i = spot.touchedBarGroupIndex;
                            if (i < 0 || i >= points.length) return;
                            onTapBucket(points[i]);
                          },
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryRankCard extends StatelessWidget {
  const _CategoryRankCard({
    required this.title,
    required this.rows,
    required this.color,
    required this.onTap,
  });

  final String title;
  final List<({String id, String name, int amount, int count})> rows;
  final Color color;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final maxAmount = rows.isEmpty
        ? 1
        : rows.fold<int>(0, (m, r) => r.amount > m ? r.amount : m);
    final total = rows.fold<int>(0, (s, r) => s + r.amount);
    return XpCard(
      padding: const EdgeInsets.all(XpSpacing.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: XpSpacing.s),
          for (var i = 0; i < rows.length && i < 6; i++) ...[
            InkWell(
              borderRadius: BorderRadius.circular(XpRadius.s),
              onTap: () => onTap(rows[i].id),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  children: [
                    Row(
                      children: [
                        SizedBox(
                          width: 20,
                          child: Text(
                            '${i + 1}',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            rows[i].name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyMedium,
                          ),
                        ),
                        Text(
                          '¥${formatYuan(rows[i].amount)}',
                          style: theme.textTheme.bodyMedium
                              ?.copyWith(fontWeight: FontWeight.w600)
                              .tabular,
                        ),
                        const SizedBox(width: XpSpacing.s),
                        Text(
                          total > 0
                              ? '${(rows[i].amount / total * 100).toStringAsFixed(0)}%'
                              : '—',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(XpRadius.pill),
                      child: LinearProgressIndicator(
                        value: maxAmount > 0 ? rows[i].amount / maxAmount : 0,
                        minHeight: 4,
                        backgroundColor: color.withValues(alpha: 0.12),
                        valueColor: AlwaysStoppedAnimation<Color>(color),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (rows.length > 6)
            Text(
              '仅展示前 6 项',
              style: theme.textTheme.labelSmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
        ],
      ),
    );
  }
}

class _TagRankCard extends StatelessWidget {
  const _TagRankCard({
    required this.rows,
    required this.tags,
    required this.onTap,
  });

  final List<BillTagAgg> rows;
  final List<Tag> tags;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final byId = {for (final t in tags) t.id: t};
    final maxAmount = rows.fold<int>(
      0,
      (m, r) => math.max(m, math.max(r.expense, r.income)),
    );
    return XpCard(
      padding: const EdgeInsets.all(XpSpacing.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '标签排行',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '使用次数为关联账单数；多标签账单会在多个标签下各计一次',
            style: theme.textTheme.labelSmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: XpSpacing.s),
          for (final r in rows.take(5))
            InkWell(
              borderRadius: BorderRadius.circular(XpRadius.s),
              onTap: () => onTap(r.tagId),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    TagAvatar(
                      icon: byId[r.tagId]?.icon,
                      color: byId[r.tagId]?.color,
                      size: 28,
                    ),
                    const SizedBox(width: XpSpacing.s),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            byId[r.tagId]?.name ?? '未知标签',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyMedium,
                          ),
                          const SizedBox(height: 3),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(XpRadius.pill),
                            child: LinearProgressIndicator(
                              value: maxAmount > 0
                                  ? math.max(r.expense, r.income) / maxAmount
                                  : 0,
                              minHeight: 3,
                              backgroundColor: scheme.primary.withValues(
                                alpha: .12,
                              ),
                              valueColor: AlwaysStoppedAnimation<Color>(
                                scheme.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: XpSpacing.s),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '${r.count} 次',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        Text(
                          '支 ¥${formatYuan(r.expense)}',
                          style: theme.textTheme.labelMedium
                              ?.copyWith(
                                color: XpSemanticColors.expense,
                                fontWeight: FontWeight.w600,
                              )
                              .tabular,
                        ),
                        if (r.income > 0)
                          Text(
                            '收 ¥${formatYuan(r.income)}',
                            style: theme.textTheme.labelSmall
                                ?.copyWith(color: XpSemanticColors.income)
                                .tabular,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _AmountBinsCard extends StatelessWidget {
  const _AmountBinsCard({required this.bins});

  final List<BillAmountBin> bins;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final maxCount = bins.fold<int>(0, (m, b) => math.max(m, b.count));
    final totalCount = bins.fold<int>(0, (s, b) => s + b.count);
    return XpCard(
      padding: const EdgeInsets.all(XpSpacing.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '金额分布',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '按原始金额区间统计笔数；支出展示净额',
            style: theme.textTheme.labelSmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: XpSpacing.s),
          for (final b in bins)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  SizedBox(
                    width: 78,
                    child: Text(
                      b.label,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(XpRadius.pill),
                      child: LinearProgressIndicator(
                        value: maxCount > 0 ? b.count / maxCount : 0,
                        minHeight: 5,
                        backgroundColor: scheme.primary.withValues(alpha: .12),
                        valueColor: AlwaysStoppedAnimation<Color>(
                          scheme.primary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: XpSpacing.s),
                  SizedBox(
                    width: 44,
                    child: Text(
                      '${b.count}笔',
                      textAlign: TextAlign.end,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: XpSpacing.xs),
          Text(
            '共 $totalCount 笔',
            style: theme.textTheme.labelSmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _CommentRankCard extends StatelessWidget {
  const _CommentRankCard({required this.comments, required this.type});

  final List<BillCommentAgg> comments;
  final BillType type;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final label = type == BillType.income ? '收入' : '支出';
    return XpCard(
      padding: const EdgeInsets.all(XpSpacing.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '备注排行（$label）',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '按备注汇总，不是商户排行',
            style: theme.textTheme.labelSmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: XpSpacing.s),
          for (var i = 0; i < comments.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                children: [
                  SizedBox(
                    width: 20,
                    child: Text(
                      '${i + 1}',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      comments[i].comment,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                  Text(
                    '${comments[i].count} 笔 · ¥${formatYuan(comments[i].amount)}',
                    style: theme.textTheme.labelSmall
                        ?.copyWith(color: scheme.onSurfaceVariant)
                        .tabular,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _FrequencyCard extends StatelessWidget {
  const _FrequencyCard({required this.data, required this.type});

  final ({int count, int activeDays, double perDay, int total}) data;
  final BillType type;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final label = switch (type) {
      BillType.expense => '支出',
      BillType.income => '收入',
      BillType.transfer => '转账',
    };
    return XpCard(
      padding: const EdgeInsets.all(XpSpacing.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '消费频率',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: XpSpacing.m),
          Row(
            children: [
              Expanded(
                child: _MetricCell(label: '$label笔数', value: '${data.count}'),
              ),
              Expanded(
                child: _MetricCell(
                  label: '活跃天数',
                  value: '${data.activeDays} 天',
                ),
              ),
              Expanded(
                child: _MetricCell(
                  label: '活跃日均笔数',
                  value: data.perDay.toStringAsFixed(1),
                ),
              ),
            ],
          ),
          const SizedBox(height: XpSpacing.s),
          Text(
            '只统计存在该类型账单的自然日，不计入无交易日',
            style: theme.textTheme.labelSmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

// ── 筛选页面 ──────────────────────────────────────────────────

class _ExploreFilterPage extends StatefulWidget {
  const _ExploreFilterPage({
    required this.initial,
    required this.categories,
    required this.tags,
    required this.tagGroups,
    required this.accounts,
  });

  final _ExploreFilters initial;
  final List<Category> categories;
  final List<Tag> tags;
  final List<TagGroup> tagGroups;
  final List<Account> accounts;

  @override
  State<_ExploreFilterPage> createState() => _ExploreFilterPageState();
}

class _ExploreFilterPageState extends State<_ExploreFilterPage>
    with XpPageScaffold<_ExploreFilterPage> {
  late _ExploreFilters _draft;
  late final TextEditingController _minCtrl;
  late final TextEditingController _maxCtrl;

  @override
  void initState() {
    super.initState();
    _draft = widget.initial;
    _minCtrl = TextEditingController(
      text: _draft.minAmount == null ? '' : formatYuan(_draft.minAmount!),
    );
    _maxCtrl = TextEditingController(
      text: _draft.maxAmount == null ? '' : formatYuan(_draft.maxAmount!),
    );
  }

  @override
  void dispose() {
    _minCtrl.dispose();
    _maxCtrl.dispose();
    super.dispose();
  }

  void _reset() {
    setState(() {
      _draft = _ExploreFilters(sort: widget.initial.sort);
      _minCtrl.clear();
      _maxCtrl.clear();
    });
  }

  Future<void> _pickCustomRange() async {
    final now = DateTime.now();
    final picked = await showXpDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 5),
      lastDate: now,
      initialDateRangeStart: _draft.customRange?.start,
      initialDateRangeEnd: _draft.customRange?.end,
      helpText: '选择时间范围',
      saveText: '确定',
    );
    if (picked == null || !mounted) return;
    setState(() {
      _draft = _draft.copyWith(
        timePreset: _TimePreset.custom,
        customRange: picked,
      );
    });
  }

  void _apply() {
    final minText = _minCtrl.text.trim();
    final maxText = _maxCtrl.text.trim();
    final min = minText.isEmpty ? null : parseYuanInput(minText);
    final max = maxText.isEmpty ? null : parseYuanInput(maxText);
    if ((minText.isNotEmpty && min == null) ||
        (maxText.isNotEmpty && max == null)) {
      showXpSnack(context, '金额格式不正确', error: true);
      return;
    }
    if (min != null && max != null && min > max) {
      showXpSnack(context, '最低金额不能高于最高金额', error: true);
      return;
    }
    Navigator.pop(
      context,
      _draft.copyWith(
        minAmount: min,
        maxAmount: max,
        clearMinAmount: min == null,
        clearMaxAmount: max == null,
      ),
    );
  }

  String get _categorySummary =>
      _draft.categoryIds.isEmpty ? '全部' : '已选 ${_draft.categoryIds.length} 个';

  String get _tagSummary => _draft.tagIds.isEmpty
      ? '全部'
      : '已选 ${_draft.tagIds.length} 个 · ${_draft.tagMatch == BillTagMatchMode.any ? '任意匹配' : '全部匹配'}';

  String get _accountSummary =>
      _draft.accountIds.isEmpty ? '全部' : '已选 ${_draft.accountIds.length} 个';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final divider = Divider(
      height: 1,
      color: scheme.outlineVariant.withValues(alpha: 0.35),
    );
    final labelStyle = theme.textTheme.titleSmall?.copyWith(
      color: scheme.onSurface,
      fontWeight: FontWeight.w600,
      height: 1.2,
    );

    return buildXpScaffold(
      appBar: AppBar(
        title: const Text('筛选条件'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: XpSpacing.s),
            child: _GlassCircleButton(
              label: '清空',
              tooltip: '清空筛选条件',
              onPressed: _reset,
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: XpSpacing.m),
            child: _GlassCircleButton(
              label: '确认',
              tooltip: '应用筛选条件',
              onPressed: _apply,
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          XpSpacing.l,
          XpSpacing.l,
          XpSpacing.l,
          XpSpacing.xl,
        ),
        children: [
          XpCard(
            padding: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: XpSpacing.l,
                vertical: XpSpacing.l,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 时间范围：一个胶囊，点击展开 XpGlassMenu
                  Row(
                    children: [
                      Expanded(child: Text('时间范围', style: labelStyle)),
                      XpGlassMenu<_TimePreset>(
                        trigger: XpMenuTriggerCapsule(
                          label: _rangeLabel(_draft),
                          icon: Icons.date_range_outlined,
                          selected: _draft.timePreset != _TimePreset.all,
                          maxWidth: 220,
                        ),
                        options: [
                          for (final p in _TimePreset.values)
                            XpMenuOption<_TimePreset>(value: p, title: p.label),
                        ],
                        selected: _draft.timePreset,
                        menuWidth: 220,
                        onSelected: (p) {
                          if (p == _TimePreset.custom) {
                            _pickCustomRange();
                          } else {
                            setState(() {
                              _draft = _draft.copyWith(
                                timePreset: p,
                                clearCustomRange: true,
                              );
                            });
                          }
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: XpSpacing.l),
                  divider,
                  const SizedBox(height: XpSpacing.l),

                  // 交易类型：保留分段控制器
                  Text('交易类型', style: labelStyle),
                  const SizedBox(height: XpSpacing.s),
                  XpSlidingSegmented<BillType?>(
                    items: const [
                      XpSegmentedItem<BillType?>(value: null, label: '全部'),
                      XpSegmentedItem<BillType?>(
                        value: BillType.expense,
                        label: '支出',
                      ),
                      XpSegmentedItem<BillType?>(
                        value: BillType.income,
                        label: '收入',
                      ),
                      XpSegmentedItem<BillType?>(
                        value: BillType.transfer,
                        label: '转账',
                      ),
                    ],
                    selected: _draft.type,
                    onChanged: (v) {
                      setState(() {
                        _draft = _draft.copyWith(type: v, clearType: v == null);
                      });
                    },
                  ),
                  const SizedBox(height: XpSpacing.l),
                  divider,
                  const SizedBox(height: XpSpacing.l),

                  // 分类：一个胶囊 + 玻璃弹层多选
                  Row(
                    children: [
                      Expanded(child: Text('分类', style: labelStyle)),
                      XpGlassPopover(
                        trigger: XpMenuTriggerCapsule(
                          label: _categorySummary,
                          icon: Icons.category_outlined,
                          selected: _draft.categoryIds.isNotEmpty,
                          maxWidth: 190,
                        ),
                        width: 300,
                        height: 430,
                        contentBuilder: (ctx, close) => _CategoryPopoverContent(
                          categories: widget.categories,
                          initial: _draft.categoryIds,
                          onDone: (ids) {
                            setState(() {
                              _draft = _draft.copyWith(categoryIds: ids);
                            });
                            close();
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: XpSpacing.l),
                  divider,
                  const SizedBox(height: XpSpacing.l),

                  // 标签：一个胶囊 + 玻璃弹层多选（内含 OR/AND 切换）
                  Row(
                    children: [
                      Expanded(child: Text('标签', style: labelStyle)),
                      XpGlassPopover(
                        trigger: XpMenuTriggerCapsule(
                          label: _tagSummary,
                          icon: Icons.label_outline,
                          selected: _draft.tagIds.isNotEmpty,
                          maxWidth: 200,
                        ),
                        width: 310,
                        height: 460,
                        contentBuilder: (ctx, close) => _TagPopoverContent(
                          tags: widget.tags,
                          groups: widget.tagGroups,
                          initial: _draft.tagIds,
                          initialMode: _draft.tagMatch,
                          onDone: (ids, mode) {
                            setState(() {
                              _draft = _draft.copyWith(
                                tagIds: ids,
                                tagMatch: mode,
                              );
                            });
                            close();
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: XpSpacing.l),
                  divider,
                  const SizedBox(height: XpSpacing.l),

                  // 账户：一个胶囊 + 玻璃弹层多选
                  Row(
                    children: [
                      Expanded(child: Text('账户', style: labelStyle)),
                      XpGlassPopover(
                        trigger: XpMenuTriggerCapsule(
                          label: _accountSummary,
                          icon: Icons.account_balance_wallet_outlined,
                          selected: _draft.accountIds.isNotEmpty,
                          maxWidth: 190,
                        ),
                        width: 290,
                        height: 400,
                        contentBuilder: (ctx, close) => _AccountPopoverContent(
                          accounts: widget.accounts,
                          initial: _draft.accountIds,
                          onDone: (ids) {
                            setState(() {
                              _draft = _draft.copyWith(accountIds: ids);
                            });
                            close();
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: XpSpacing.l),
                  divider,
                  const SizedBox(height: XpSpacing.l),

                  // 金额范围：G2 连续曲率 + 主题色描边 + 仅数字/小数点输入
                  Text('金额范围', style: labelStyle),
                  const SizedBox(height: XpSpacing.s),
                  Row(
                    children: [
                      Expanded(
                        child: _AmountInputField(
                          controller: _minCtrl,
                          hint: '最低金额',
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: XpSpacing.s,
                        ),
                        child: Text(
                          '至',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      Expanded(
                        child: _AmountInputField(
                          controller: _maxCtrl,
                          hint: '最高金额',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: XpSpacing.xs),
                  Text(
                    '按原始记账金额筛选；不按退款后的净额换算',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 标题栏圆形液态玻璃按钮。
class _GlassCircleButton extends StatelessWidget {
  const _GlassCircleButton({
    required this.label,
    required this.tooltip,
    required this.onPressed,
  });

  final String label;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    return Tooltip(
      message: tooltip,
      child: ClipOval(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Material(
            color: scheme.surface.withValues(alpha: isDark ? 0.55 : 0.62),
            child: InkWell(
              onTap: onPressed,
              customBorder: const CircleBorder(),
              child: Container(
                width: 42,
                height: 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isDark
                        ? scheme.onSurface.withValues(alpha: 0.18)
                        : Colors.white.withValues(alpha: 0.75),
                    width: 1,
                  ),
                ),
                child: Text(
                  label,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: scheme.onSurface,
                    fontWeight: FontWeight.w600,
                    fontSize: 11,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AmountInputField extends StatelessWidget {
  const _AmountInputField({required this.controller, required this.hint});

  final TextEditingController controller;
  final String hint;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      decoration: ShapeDecoration(
        color: scheme.surfaceContainerLowest,
        shape: XpShape.smooth(
          borderRadius: const BorderRadius.all(Radius.circular(XpRadius.m)),
          side: BorderSide(
            color: scheme.primary.withValues(alpha: 0.62),
            width: 1.2,
          ),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: XpSpacing.m),
      child: TextField(
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
        ],
        textInputAction: TextInputAction.done,
        style: theme.textTheme.bodyLarge
            ?.copyWith(fontWeight: FontWeight.w600)
            .tabular,
        decoration: InputDecoration(
          border: InputBorder.none,
          isDense: true,
          hintText: hint,
          hintStyle: theme.textTheme.bodyMedium?.copyWith(
            color: scheme.onSurfaceVariant.withValues(alpha: 0.75),
          ),
          prefixText: '¥ ',
          prefixStyle: theme.textTheme.bodyMedium?.copyWith(
            color: scheme.primary,
            fontWeight: FontWeight.w600,
          ),
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
        ),
      ),
    );
  }
}

class _PopoverListScaffold extends StatelessWidget {
  const _PopoverListScaffold({required this.children, required this.onDone});

  final List<Widget> children;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.only(top: XpSpacing.xs),
            children: children,
          ),
        ),
        Divider(
          height: 1,
          color: scheme.outlineVariant.withValues(alpha: 0.35),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            XpSpacing.m,
            XpSpacing.s,
            XpSpacing.m,
            XpSpacing.s,
          ),
          child: SizedBox(
            width: double.infinity,
            height: 40,
            child: FilledButton(onPressed: onDone, child: const Text('完成')),
          ),
        ),
      ],
    );
  }
}

class _CategoryPopoverContent extends StatefulWidget {
  const _CategoryPopoverContent({
    required this.categories,
    required this.initial,
    required this.onDone,
  });

  final List<Category> categories;
  final Set<String> initial;
  final ValueChanged<Set<String>> onDone;

  @override
  State<_CategoryPopoverContent> createState() =>
      _CategoryPopoverContentState();
}

class _CategoryPopoverContentState extends State<_CategoryPopoverContent> {
  late Set<String> _selected;

  @override
  void initState() {
    super.initState();
    _selected = {...widget.initial};
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final children = <Widget>[];
    for (final type in [BillType.expense, BillType.income]) {
      final typed = widget.categories
          .where((c) => c.type == type.name)
          .toList();
      final parents = typed.where((c) => c.parentId == null).toList()
        ..sort(
          (a, b) => a.sort != b.sort
              ? a.sort.compareTo(b.sort)
              : a.name.compareTo(b.name),
        );
      children.add(
        Padding(
          padding: const EdgeInsets.fromLTRB(
            XpSpacing.m,
            XpSpacing.s,
            XpSpacing.m,
            XpSpacing.xs,
          ),
          child: Text(
            type == BillType.expense ? '支出分类' : '收入分类',
            style: theme.textTheme.labelMedium?.copyWith(
              color: scheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      );
      final seen = <String>{};
      for (final p in parents) {
        seen.add(p.id);
        children.add(
          _PickerCheckRow(
            title: p.name,
            selected: _selected.contains(p.id),
            leading: AppIcon(name: p.icon, size: 20),
            onTap: () => setState(() {
              if (!_selected.remove(p.id)) _selected.add(p.id);
            }),
          ),
        );
        final kids = typed.where((c) => c.parentId == p.id).toList()
          ..sort(
            (a, b) => a.sort != b.sort
                ? a.sort.compareTo(b.sort)
                : a.name.compareTo(b.name),
          );
        for (final k in kids) {
          seen.add(k.id);
          children.add(
            _PickerCheckRow(
              title: k.name,
              selected: _selected.contains(k.id),
              indent: XpSpacing.l,
              leading: AppIcon(name: k.icon, size: 18),
              onTap: () => setState(() {
                if (!_selected.remove(k.id)) _selected.add(k.id);
              }),
            ),
          );
        }
      }
      for (final c in typed.where((c) => !seen.contains(c.id))) {
        children.add(
          _PickerCheckRow(
            title: c.name,
            selected: _selected.contains(c.id),
            leading: AppIcon(name: c.icon, size: 20),
            onTap: () => setState(() {
              if (!_selected.remove(c.id)) _selected.add(c.id);
            }),
          ),
        );
      }
    }
    return _PopoverListScaffold(
      children: children,
      onDone: () => widget.onDone(_selected),
    );
  }
}

class _TagPopoverContent extends StatefulWidget {
  const _TagPopoverContent({
    required this.tags,
    required this.groups,
    required this.initial,
    required this.initialMode,
    required this.onDone,
  });

  final List<Tag> tags;
  final List<TagGroup> groups;
  final Set<String> initial;
  final BillTagMatchMode initialMode;
  final void Function(Set<String>, BillTagMatchMode) onDone;

  @override
  State<_TagPopoverContent> createState() => _TagPopoverContentState();
}

class _TagPopoverContentState extends State<_TagPopoverContent> {
  late Set<String> _selected;
  late BillTagMatchMode _mode;

  @override
  void initState() {
    super.initState();
    _selected = {...widget.initial};
    _mode = widget.initialMode;
  }

  Widget _row(Tag t) {
    return _PickerCheckRow(
      title: t.name,
      selected: _selected.contains(t.id),
      leading: TagAvatar(icon: t.icon, color: t.color, size: 26),
      onTap: () => setState(() {
        if (!_selected.remove(t.id)) _selected.add(t.id);
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final groups = [...widget.groups]
      ..sort(
        (a, b) => a.sort != b.sort
            ? a.sort.compareTo(b.sort)
            : a.name.compareTo(b.name),
      );
    final children = <Widget>[];
    if (_selected.length > 1) {
      children.add(
        Padding(
          padding: const EdgeInsets.fromLTRB(
            XpSpacing.m,
            XpSpacing.xs,
            XpSpacing.m,
            XpSpacing.s,
          ),
          child: XpSlidingSegmented<BillTagMatchMode>(
            height: 32,
            items: const [
              XpSegmentedItem(value: BillTagMatchMode.any, label: '任意匹配'),
              XpSegmentedItem(value: BillTagMatchMode.all, label: '全部包含'),
            ],
            selected: _mode,
            onChanged: (v) => setState(() => _mode = v),
          ),
        ),
      );
    }
    final grouped = <String>{};
    for (final g in groups) {
      final tags = widget.tags.where((t) => t.groupId == g.id).toList()
        ..sort(
          (a, b) => a.sort != b.sort
              ? a.sort.compareTo(b.sort)
              : a.name.compareTo(b.name),
        );
      if (tags.isEmpty) continue;
      for (final t in tags) {
        grouped.add(t.id);
      }
      children.add(
        Padding(
          padding: const EdgeInsets.fromLTRB(
            XpSpacing.m,
            XpSpacing.s,
            XpSpacing.m,
            XpSpacing.xs,
          ),
          child: Text(
            g.name,
            style: theme.textTheme.labelMedium?.copyWith(
              color: scheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      );
      children.addAll(tags.map(_row));
    }
    final ungrouped =
        widget.tags
            .where(
              (t) =>
                  !grouped.contains(t.id) &&
                  (t.groupId == null || !groups.any((g) => g.id == t.groupId)),
            )
            .toList()
          ..sort(
            (a, b) => a.sort != b.sort
                ? a.sort.compareTo(b.sort)
                : a.name.compareTo(b.name),
          );
    if (ungrouped.isNotEmpty) {
      children.add(
        Padding(
          padding: const EdgeInsets.fromLTRB(
            XpSpacing.m,
            XpSpacing.s,
            XpSpacing.m,
            XpSpacing.xs,
          ),
          child: Text(
            '未分组',
            style: theme.textTheme.labelMedium?.copyWith(
              color: scheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      );
      children.addAll(ungrouped.map(_row));
    }
    if (children.isEmpty) {
      children.add(
        const Padding(
          padding: EdgeInsets.all(24),
          child: Center(child: Text('还没有标签')),
        ),
      );
    }
    return _PopoverListScaffold(
      children: children,
      onDone: () => widget.onDone(_selected, _mode),
    );
  }
}

class _AccountPopoverContent extends StatefulWidget {
  const _AccountPopoverContent({
    required this.accounts,
    required this.initial,
    required this.onDone,
  });

  final List<Account> accounts;
  final Set<String> initial;
  final ValueChanged<Set<String>> onDone;

  @override
  State<_AccountPopoverContent> createState() => _AccountPopoverContentState();
}

class _AccountPopoverContentState extends State<_AccountPopoverContent> {
  late Set<String> _selected;

  @override
  void initState() {
    super.initState();
    _selected = {...widget.initial};
  }

  @override
  Widget build(BuildContext context) {
    final accounts = [...widget.accounts]
      ..sort((a, b) => a.name.compareTo(b.name));
    return _PopoverListScaffold(
      children: [
        for (final a in accounts)
          _PickerCheckRow(
            title: a.name,
            selected: _selected.contains(a.id),
            leading: AppIcon(name: a.icon, size: 20),
            onTap: () => setState(() {
              if (!_selected.remove(a.id)) _selected.add(a.id);
            }),
          ),
      ],
      onDone: () => widget.onDone(_selected),
    );
  }
}

class _PickerCheckRow extends StatelessWidget {
  const _PickerCheckRow({
    required this.title,
    required this.selected,
    required this.onTap,
    this.leading,
    this.indent = 0,
  });

  final String title;
  final bool selected;
  final VoidCallback onTap;
  final Widget? leading;
  final double indent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          XpSpacing.m + indent,
          XpSpacing.s,
          XpSpacing.m,
          XpSpacing.s,
        ),
        child: Row(
          children: [
            if (leading != null) ...[
              leading!,
              const SizedBox(width: XpSpacing.s),
            ],
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium,
              ),
            ),
            Icon(
              selected
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked_rounded,
              size: 22,
              color: selected ? scheme.primary : scheme.outlineVariant,
            ),
          ],
        ),
      ),
    );
  }
}
