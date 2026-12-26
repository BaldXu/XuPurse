import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/enums.dart';
import '../../../core/utils/amount.dart';
import '../../../core/utils/app_colors.dart';
import '../../../data/database/app_database.dart';
import '../../../domain/budget/budget_category_tree.dart';
import '../../../domain/budget/budget_models.dart';
import '../../../state/budget_providers.dart';
import '../../../state/providers.dart';
import '../../layout/breakpoints.dart';
import '../../layout/xp_page_scaffold_mixin.dart';
import '../../tokens/design_tokens.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/xp_card.dart';
import '../../widgets/xp_sheet.dart';
import '../../widgets/xp_sliding_segmented.dart';
import '../../widgets/xp_snack.dart';
import 'budget_shared.dart';

/// 编哪个预算：默认月度预算 / 某个特殊月份。
class BudgetEditRequest {
  const BudgetEditRequest.plan() : special = null, year = null, month = null;

  const BudgetEditRequest.special({
    required this.year,
    required this.month,
    this.special,
  });

  final BudgetMonth? special;
  final int? year;
  final int? month;

  bool get isSpecial => year != null;
}

/// 打开预算编辑页（整页，不再用底部小弹窗）。
Future<bool?> openBudgetEditPage(
  BuildContext context, {
  required BudgetPlanData? data,
  BudgetEditRequest request = const BudgetEditRequest.plan(),
}) {
  return Navigator.of(context).push<bool>(
    XpRoute<bool>(
      builder: (_) => BudgetEditPage(data: data, request: request),
    ),
  );
}

/// 分类草案：比例（0-1）与金额（万分之元）双写。
class _AllocDraft {
  _AllocDraft({required this.categoryId, this.share = 0, this.amount = 0});

  final String categoryId;
  double share;
  int amount;
}

class BudgetEditPage extends ConsumerStatefulWidget {
  const BudgetEditPage({super.key, required this.data, required this.request});

  final BudgetPlanData? data;
  final BudgetEditRequest request;

  @override
  ConsumerState<BudgetEditPage> createState() => _BudgetEditPageState();
}

class _BudgetEditPageState extends ConsumerState<BudgetEditPage>
    with XpPageScaffold<BudgetEditPage> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _totalCtrl;
  late final TextEditingController _unallocatedCtrl;
  final Map<String, TextEditingController> _shareCtrls = {};
  final Map<String, TextEditingController> _amountCtrls = {};

  late List<_AllocDraft> _rows;
  int _mode = 1; // 1 = 先总额再分配；2 = 先分类金额再合计
  bool _saving = false;

  /// 正在直接编辑金额的分类 id（按总额分配模式下点击金额进入输入）。
  String? _amountEditId;

  bool get _isSpecial => widget.request.isSpecial;
  bool get _editingPlan => widget.data != null && !_isSpecial;

  @override
  void initState() {
    super.initState();
    final data = widget.data;
    final int totalAmount;
    final List<BudgetAllocation> allocations;
    final String name;

    if (_isSpecial) {
      final special =
          widget.request.special ??
          data?.specialFor(widget.request.year!, widget.request.month!);
      if (special != null) {
        totalAmount = special.amount;
        allocations = data?.allocationsOf(special.id) ?? const [];
      } else {
        final eff = data?.effectiveMonth(
          widget.request.year!,
          widget.request.month!,
        );
        totalAmount = eff?.amount ?? 0;
        allocations = eff?.allocations ?? const [];
      }
      name = '月度生活预算';
    } else if (data != null) {
      // 编辑默认预算始终基于最新一版配置，不受当前查看月份影响。
      final config = data.latestConfig;
      totalAmount = config?.amount ?? data.plan.defaultAmount;
      allocations = config == null ? const [] : data.allocationsOf(config.id);
      name = data.plan.name;
    } else {
      totalAmount = 0;
      allocations = const [];
      name = '月度生活预算';
    }

    _nameCtrl = TextEditingController(text: name);
    _totalCtrl = TextEditingController(
      text: totalAmount > 0 ? budgetYuanText(totalAmount) : '',
    );
    final allocated = allocations.fold<int>(0, (s, a) => s + a.amount);
    final unallocated = math.max(0, totalAmount - allocated);
    _unallocatedCtrl = TextEditingController(
      text: unallocated > 0 ? budgetYuanText(unallocated) : '',
    );

    _rows = [
      for (final a in allocations)
        _AllocDraft(
          categoryId: a.categoryId,
          share: totalAmount > 0 ? a.amount / totalAmount : 0,
          amount: a.amount,
        ),
    ];
    for (final row in _rows) {
      _shareCtrls[row.categoryId] = TextEditingController(
        text: _percentText(row.share),
      );
      _amountCtrls[row.categoryId] = TextEditingController(
        text: budgetYuanText(row.amount),
      );
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _totalCtrl.dispose();
    _unallocatedCtrl.dispose();
    for (final c in _shareCtrls.values) {
      c.dispose();
    }
    for (final c in _amountCtrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  String _percentText(double share) {
    final pct = share * 100;
    var text = pct.toStringAsFixed(1);
    if (text.endsWith('.0')) text = text.substring(0, text.length - 2);
    return text;
  }

  int get _totalBudget {
    if (_mode == 1) {
      return parseYuanInput(_totalCtrl.text) ?? 0;
    }
    final unallocated = parseYuanInput(_unallocatedCtrl.text) ?? 0;
    var sum = 0;
    for (final r in _rows) {
      sum += r.amount;
    }
    return sum + math.max(0, unallocated);
  }

  /// 按比例推导各分类金额（总额固定）。
  void _recomputeAmountsFromShares() {
    final total = parseYuanInput(_totalCtrl.text) ?? 0;
    if (_rows.isEmpty) return;
    final sumShares = _rows.fold<double>(0, (s, r) => s + r.share);
    if (sumShares >= 0.9999) {
      var used = 0;
      for (var i = 0; i < _rows.length; i++) {
        if (i == _rows.length - 1) {
          _rows[i].amount = math.max(0, total - used);
        } else {
          final amount = (total * _rows[i].share).round();
          _rows[i].amount = amount;
          used += amount;
        }
      }
    } else {
      for (final r in _rows) {
        r.amount = math.max(0, (total * r.share).round());
      }
    }
    for (final r in _rows) {
      _amountCtrls[r.categoryId]?.text = budgetYuanText(r.amount);
    }
  }

  /// 修改某分类比例时同步调整其他分类，保证合计不超过 100%。
  void _adjustShare(int index, double nextShare) {
    final share = nextShare.clamp(0.0, 1.0);
    final others = _rows.where((r) => r != _rows[index]).toList();
    final otherSum = others.fold<double>(0, (s, r) => s + r.share);
    if (share + otherSum > 1 && otherSum > 0) {
      final scale = math.max(0.0, (1 - share) / otherSum);
      for (final r in others) {
        r.share = r.share * scale;
      }
    }
    _rows[index].share = share;
    _amountEditId = null;
    _recomputeAmountsFromShares();
    for (final r in _rows) {
      _shareCtrls[r.categoryId]?.text = _percentText(r.share);
    }
    setState(() {});
  }

  void _applyShareText(String categoryId) {
    final index = _rows.indexWhere((r) => r.categoryId == categoryId);
    if (index < 0) return;
    final row = _rows[index];
    final ctrl = _shareCtrls[categoryId];
    if (ctrl == null) return;
    final pct = double.tryParse(ctrl.text.trim());
    if (pct == null) {
      ctrl.text = _percentText(row.share);
      return;
    }
    _adjustShare(index, (pct / 100).clamp(0.0, 1.0));
  }

  void _syncMode2() {
    for (final r in _rows) {
      final ctrl = _amountCtrls[r.categoryId];
      final v = parseYuanInput(ctrl?.text ?? '') ?? 0;
      r.amount = math.max(0, v);
    }
    final unallocated = math.max(0, parseYuanInput(_unallocatedCtrl.text) ?? 0);
    final total = _rows.fold<int>(0, (s, r) => s + r.amount) + unallocated;
    for (final r in _rows) {
      r.share = total > 0 ? r.amount / total : 0;
    }
  }

  void _switchMode(int mode) {
    if (mode == _mode) return;
    _amountEditId = null;
    if (mode == 2) {
      _recomputeAmountsFromShares();
      for (final r in _rows) {
        _amountCtrls[r.categoryId]?.text = budgetYuanText(r.amount);
      }
      final total = parseYuanInput(_totalCtrl.text) ?? 0;
      final sum = _rows.fold<int>(0, (s, r) => s + r.amount);
      final unallocated = math.max(0, total - sum);
      _unallocatedCtrl.text = unallocated > 0
          ? budgetYuanText(unallocated)
          : '';
      _mode = 2;
      _syncMode2();
    } else {
      final total = _totalBudget;
      _totalCtrl.text = total > 0 ? budgetYuanText(total) : '';
      _mode = 1;
      for (var i = 0; i < _rows.length; i++) {
        _rows[i].share = total > 0 ? _rows[i].amount / total : 0;
        _shareCtrls[_rows[i].categoryId]?.text = _percentText(_rows[i].share);
      }
    }
    setState(() {});
  }

  /// 直接输入分类金额：超出「总额 − 其他分类金额」时自动抬高月度总预算。
  void _commitAmountEdit(String categoryId) {
    final index = _rows.indexWhere((r) => r.categoryId == categoryId);
    if (index < 0) return;
    final row = _rows[index];
    final ctrl = _amountCtrls[categoryId];
    final amount = parseYuanInput(ctrl?.text ?? '');
    if (amount == null || amount < 0) {
      ctrl?.text = budgetYuanText(row.amount);
      setState(() => _amountEditId = null);
      return;
    }
    final total = parseYuanInput(_totalCtrl.text) ?? 0;
    final otherSum = _rows
        .where((r) => r.categoryId != categoryId)
        .fold<int>(0, (s, r) => s + r.amount);
    var newTotal = total;
    var increased = false;
    final available = math.max(0, total - otherSum);
    if (amount > available) {
      newTotal = amount + otherSum;
      increased = newTotal > total;
    }
    row.amount = amount;
    ctrl?.text = budgetYuanText(amount);
    if (newTotal > 0) {
      _totalCtrl.text = budgetYuanText(newTotal);
      for (final r in _rows) {
        r.share = r.amount / newTotal;
        _shareCtrls[r.categoryId]?.text = _percentText(r.share);
      }
    } else {
      for (final r in _rows) {
        r.share = 0;
        _shareCtrls[r.categoryId]?.text = '0';
      }
    }
    _amountEditId = null;
    setState(() {});
    if (increased) {
      showXpSnack(context, '已自动把月度总预算调整为 ${budgetMoneyText(newTotal)}');
    }
  }

  void _startAmountEdit(_AllocDraft row) {
    if (_saving) return;
    _amountCtrls[row.categoryId]?.text = budgetYuanText(row.amount);
    setState(() => _amountEditId = row.categoryId);
  }

  Future<void> _addCategories() async {
    final all = (ref.read(categoriesProvider).valueOrNull ?? const <Category>[])
        .where((c) => c.type == BillType.expense.name)
        .toList();
    final tree = BudgetCategoryTree(all);
    final existing = _rows.map((r) => r.categoryId).toSet();
    final selected = ValueNotifier<Set<String>>(<String>{});
    try {
      final picked = await showXpDialog<List<String>>(
        context: context,
        title: '添加分类',
        maxWidth: 460,
        contentWidget: _BudgetCategoryPicker(
          tree: tree,
          existing: existing,
          selected: selected,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('取消'),
          ),
          ValueListenableBuilder<Set<String>>(
            valueListenable: selected,
            builder: (_, picked, __) => FilledButton(
              onPressed: picked.isEmpty
                  ? null
                  : () => Navigator.of(context).pop(picked.toList()),
              child: Text(picked.isEmpty ? '添加' : '添加 ${picked.length} 个'),
            ),
          ),
        ],
      );
      if (picked == null || picked.isEmpty || !mounted) return;
      for (final id in picked) {
        final row = _AllocDraft(categoryId: id);
        _rows.add(row);
        _shareCtrls[id] = TextEditingController(text: '0');
        _amountCtrls[id] = TextEditingController(text: '0');
      }
      if (_mode == 1) {
        // 新分类初始占比 0，未分配预算保持不变；点金额可直接录入。
      } else {
        _syncMode2();
      }
      setState(() {});
    } finally {
      selected.dispose();
    }
  }

  void _removeRow(int index) {
    final row = _rows.removeAt(index);
    _shareCtrls.remove(row.categoryId)?.dispose();
    _amountCtrls.remove(row.categoryId)?.dispose();
    if (_amountEditId == row.categoryId) _amountEditId = null;
    if (_mode == 1) {
      _recomputeAmountsFromShares();
    } else {
      _syncMode2();
    }
    setState(() {});
  }

  void _moveRow(int index, int delta) {
    final target = index + delta;
    if (target < 0 || target >= _rows.length) return;
    final row = _rows.removeAt(index);
    _rows.insert(target, row);
    setState(() {});
  }

  Future<void> _save() async {
    if (_saving) return;
    FocusScope.of(context).unfocus();
    final int total;
    if (_mode == 1) {
      _recomputeAmountsFromShares();
      total = parseYuanInput(_totalCtrl.text) ?? 0;
    } else {
      _syncMode2();
      total = _totalBudget;
    }
    if (total <= 0) {
      showXpSnack(context, '请输入有效的月度预算金额', error: true);
      return;
    }
    final sum = _rows.fold<int>(0, (s, r) => s + r.amount);
    if (sum > total) {
      showXpSnack(context, '分类预算合计不能超过总预算', error: true);
      return;
    }

    final allocations = <BudgetAllocationInput>[
      for (var i = 0; i < _rows.length; i++)
        if (_rows[i].amount > 0)
          BudgetAllocationInput(
            categoryId: _rows[i].categoryId,
            amount: _rows[i].amount,
            sort: i,
          ),
    ];

    final service = ref.read(budgetServiceProvider);
    setState(() => _saving = true);
    try {
      if (_isSpecial) {
        final planId = widget.data?.plan.id;
        if (planId == null) {
          throw StateError('缺少预算方案');
        }
        await service.saveSpecialMonth(
          planId: planId,
          year: widget.request.year!,
          month: widget.request.month!,
          amount: total,
          allocations: allocations,
        );
      } else {
        await service.saveDefaultBudget(
          name: _nameCtrl.text,
          amount: total,
          allocations: allocations,
        );
      }
      if (!mounted) return;
      showXpSnack(
        context,
        _isSpecial
            ? '已保存 ${widget.request.year}年${widget.request.month}月 特殊预算'
            : '预算已保存',
      );
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showXpSnack(context, '保存失败：$e', error: true);
    }
  }

  InputDecoration _fieldDecoration(
    ColorScheme scheme, {
    String? label,
    String? hint,
    String? prefixText,
    bool cardFill = false,
  }) {
    final shape = OutlineInputBorder(
      borderRadius: BorderRadius.circular(XpRadius.s),
      borderSide: BorderSide.none,
    );
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixText: prefixText,
      isDense: true,
      filled: true,
      fillColor: cardFill
          ? xpCardSurfaceColor(Theme.of(context))
          : scheme.surfaceContainerHighest.withValues(alpha: 0.55),
      border: shape,
      enabledBorder: shape,
      focusedBorder: shape.copyWith(
        borderSide: BorderSide(color: scheme.primary, width: 1.5),
      ),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: XpSpacing.m,
        vertical: XpSpacing.m,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final categories =
        ref.watch(categoriesProvider).valueOrNull ?? const <Category>[];
    final byId = {for (final c in categories) c.id: c};
    final expenseCategories = categories
        .where((c) => c.type == BillType.expense.name)
        .toList();
    final tree = BudgetCategoryTree(expenseCategories);

    final total = _mode == 1
        ? (parseYuanInput(_totalCtrl.text) ?? 0)
        : (() {
            var sum = 0;
            for (final r in _rows) {
              sum += r.amount;
            }
            sum += math.max(0, parseYuanInput(_unallocatedCtrl.text) ?? 0);
            return sum;
          })();
    final allocated = _rows.fold<int>(0, (s, r) => s + r.amount);
    final unallocated = math.max(0, total - allocated);
    final title = _isSpecial
        ? '${widget.request.year}年${widget.request.month}月 特殊预算'
        : (_editingPlan ? '默认月预算' : '创建月度预算');
    final intro = _isSpecial
        ? '只影响这个月；未单独设置的月份继续使用默认月预算，已设置的特殊月份也可以单独调整分类分配。'
        : (_editingPlan
              ? '修改从本月生效，过往月份保留当时的配置；已设置的特殊月份不受影响。'
              : '设置月度总预算后，可以继续给分类分配额度；不设分类也可以，所有支出都会计入总预算。');

    return buildXpScaffold(
      appBar: AppBar(title: Text(title)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          XpSpacing.l,
          XpSpacing.m,
          XpSpacing.l,
          XpSpacing.xl,
        ),
        children: [
          Text(
            intro,
            style: textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          if (!_isSpecial) ...[
            const SizedBox(height: XpSpacing.m),
            TextField(
              controller: _nameCtrl,
              textInputAction: TextInputAction.next,
              decoration: _fieldDecoration(
                scheme,
                label: '预算名称',
                hint: '例如：月度生活预算',
                cardFill: true,
              ),
            ),
          ],
          const SizedBox(height: XpSpacing.l),
          XpSlidingSegmented<int>(
            items: const [
              XpSegmentedItem(value: 1, label: '按总额分配'),
              XpSegmentedItem(value: 2, label: '按分类金额'),
            ],
            selected: _mode,
            enabled: !_saving,
            onChanged: _switchMode,
          ),
          const SizedBox(height: XpSpacing.l),
          if (_mode == 1)
            TextField(
              controller: _totalCtrl,
              autofocus: !_editingPlan && !_isSpecial,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
              ],
              style: textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w700)
                  .tabular,
              onChanged: (_) {
                _amountEditId = null;
                _recomputeAmountsFromShares();
                setState(() {});
              },
              decoration: _fieldDecoration(
                scheme,
                label: '月度总预算（元）',
                hint: '0.00',
                prefixText: '¥ ',
                cardFill: true,
              ),
            )
          else
            XpCard(
              padding: const EdgeInsets.all(XpSpacing.l),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '月度总预算',
                      style: textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  Text(
                    budgetMoneyText(total),
                    style: textTheme.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w700)
                        .tabular,
                  ),
                ],
              ),
            ),
          const SizedBox(height: XpSpacing.xl),
          Row(
            children: [
              Expanded(
                child: Text(
                  '分类预算',
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: _saving ? null : _addCategories,
                icon: const Icon(Icons.add, size: 18),
                label: const Text('添加分类'),
              ),
            ],
          ),
          if (_mode == 1)
            Text(
              '可拖动占比，也可以点击金额直接输入；金额超过剩余月度预算时会自动抬高总预算。',
              style: textTheme.labelSmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          const SizedBox(height: XpSpacing.s),
          if (_rows.isEmpty)
            XpCard(
              child: Text(
                '还没有分类预算。不设置也可以，所有支出都会计入总预算。',
                style: textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            )
          else
            for (var i = 0; i < _rows.length; i++)
              _buildRow(
                index: i,
                row: _rows[i],
                category: byId[_rows[i].categoryId],
                byId: byId,
                tree: tree,
                total: total,
                scheme: scheme,
                textTheme: textTheme,
              ),
          const SizedBox(height: XpSpacing.s),
          _buildUnallocated(
            total: total,
            unallocated: unallocated,
            scheme: scheme,
            textTheme: textTheme,
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: ContentWidthBox(
          maxWidth: xpMaxWidth,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              XpSpacing.l,
              XpSpacing.s,
              XpSpacing.l,
              XpSpacing.l,
            ),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _saving ? null : _save,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  shape: XpShape.smooth(
                    borderRadius: BorderRadius.circular(XpRadius.s),
                  ),
                ),
                child: Text(_saving ? '保存中…' : '保存预算'),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRow({
    required int index,
    required _AllocDraft row,
    required Category? category,
    required Map<String, Category> byId,
    required BudgetCategoryTree tree,
    required int total,
    required ColorScheme scheme,
    required TextTheme textTheme,
  }) {
    final accent = category != null
        ? hexToColor(category.color, fallback: scheme.primary)
        : scheme.primary;
    final hasChildren = category != null && tree.hasChildren(category.id);
    final parent = category?.parentId == null ? null : byId[category!.parentId];
    final levelText = parent == null ? '一级分类' : '二级分类 · ${parent.name}';
    final subtitle = hasChildren ? '$levelText · 含子分类支出' : levelText;
    final sharePercent = _mode == 1
        ? row.share * 100
        : (total > 0 ? row.amount / total * 100 : 0.0);

    final topRow = Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: ShapeDecoration(
            color: accent.withValues(alpha: 0.12),
            shape: XpShape.smooth(
              borderRadius: BorderRadius.circular(XpRadius.s),
            ),
          ),
          child: AppIcon(
            name: category?.icon,
            icon: category == null ? Icons.category_outlined : null,
            size: 17,
            color: accent,
          ),
        ),
        const SizedBox(width: XpSpacing.s),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                category?.name ?? '已删除分类',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _OrderButton(
              icon: Icons.keyboard_arrow_up,
              tooltip: '上移',
              onTap: !_saving && index > 0 ? () => _moveRow(index, -1) : null,
            ),
            _OrderButton(
              icon: Icons.keyboard_arrow_down,
              tooltip: '下移',
              onTap: !_saving && index < _rows.length - 1
                  ? () => _moveRow(index, 1)
                  : null,
            ),
          ],
        ),
        IconButton(
          visualDensity: VisualDensity.compact,
          iconSize: 18,
          color: scheme.onSurfaceVariant,
          onPressed: _saving ? null : () => _removeRow(index),
          icon: const Icon(Icons.close),
          tooltip: '移除分类',
        ),
      ],
    );

    final children = <Widget>[
      topRow,
      if (_mode == 1) ...[
        const SizedBox(height: XpSpacing.s),
        Row(
          children: [
            SizedBox(
              width: 76,
              child: TextField(
                controller: _shareCtrls[row.categoryId],
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,1}')),
                ],
                textAlign: TextAlign.right,
                style: textTheme.bodyMedium?.tabular,
                onSubmitted: (_) => _applyShareText(row.categoryId),
                onTapOutside: (_) {
                  FocusManager.instance.primaryFocus?.unfocus();
                  _applyShareText(row.categoryId);
                },
                decoration: InputDecoration(
                  isDense: true,
                  suffixText: '%',
                  suffixStyle: textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 8,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(XpRadius.s),
                    borderSide: BorderSide(color: scheme.outlineVariant),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(XpRadius.s),
                    borderSide: BorderSide(
                      color: scheme.outlineVariant.withValues(alpha: 0.7),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: XpSpacing.s),
            Expanded(
              child: SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  trackHeight: 4,
                  thumbShape: const RoundSliderThumbShape(
                    enabledThumbRadius: 7,
                  ),
                  overlayShape: const RoundSliderOverlayShape(
                    overlayRadius: 14,
                  ),
                ),
                child: Slider(
                  value: row.share.clamp(0.0, 1.0),
                  min: 0,
                  max: 1,
                  divisions: 200,
                  onChanged: _saving ? null : (v) => _adjustShare(index, v),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: XpSpacing.xs),
        Row(
          children: [
            Text(
              '预算金额',
              style: textTheme.labelSmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const Spacer(),
            if (_amountEditId == row.categoryId)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 104,
                    child: TextField(
                      controller: _amountCtrls[row.categoryId],
                      autofocus: true,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(
                          RegExp(r'^\d*\.?\d{0,2}'),
                        ),
                      ],
                      textAlign: TextAlign.right,
                      style: textTheme.bodyMedium?.tabular,
                      onSubmitted: (_) => _commitAmountEdit(row.categoryId),
                      onTapOutside: (_) {
                        FocusManager.instance.primaryFocus?.unfocus();
                        _commitAmountEdit(row.categoryId);
                      },
                      decoration: _fieldDecoration(
                        scheme,
                        label: '金额（元）',
                        prefixText: '¥ ',
                      ),
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    iconSize: 18,
                    color: scheme.primary,
                    onPressed: () => _commitAmountEdit(row.categoryId),
                    icon: const Icon(Icons.check),
                    tooltip: '确定',
                  ),
                ],
              )
            else
              InkWell(
                borderRadius: BorderRadius.circular(XpRadius.s),
                onTap: () => _startAmountEdit(row),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: XpSpacing.s,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: scheme.primary.withValues(alpha: 0.07),
                    borderRadius: BorderRadius.circular(XpRadius.s),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        budgetMoneyText(row.amount),
                        style: textTheme.bodyMedium
                            ?.copyWith(fontWeight: FontWeight.w600)
                            .tabular,
                      ),
                      const SizedBox(width: XpSpacing.xs),
                      Icon(
                        Icons.edit_outlined,
                        size: 13,
                        color: scheme.onSurfaceVariant.withValues(alpha: 0.7),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ] else ...[
        const SizedBox(height: XpSpacing.xs),
        Row(
          children: [
            const SizedBox(width: 40),
            Expanded(
              child: TextField(
                controller: _amountCtrls[row.categoryId],
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
                ],
                style: textTheme.bodyMedium?.tabular,
                onChanged: (_) {
                  _syncMode2();
                  setState(() {});
                },
                decoration: _fieldDecoration(
                  scheme,
                  hint: '0.00',
                  prefixText: '¥ ',
                ),
              ),
            ),
            const SizedBox(width: XpSpacing.s),
            SizedBox(
              width: 56,
              child: Text(
                budgetPercentText(sharePercent / 100),
                textAlign: TextAlign.right,
                style: textTheme.labelSmall
                    ?.copyWith(color: scheme.onSurfaceVariant)
                    .tabular,
              ),
            ),
          ],
        ),
      ],
    ];

    return Padding(
      key: ValueKey(row.categoryId),
      padding: const EdgeInsets.only(bottom: XpSpacing.m),
      child: XpCard(
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    );
  }

  Widget _buildUnallocated({
    required int total,
    required int unallocated,
    required ColorScheme scheme,
    required TextTheme textTheme,
  }) {
    final pct = total > 0 ? unallocated / total * 100 : 0.0;
    return XpCard(
      padding: const EdgeInsets.all(XpSpacing.m),
      child: Row(
        children: [
          Icon(Icons.inbox_outlined, size: 18, color: scheme.onSurfaceVariant),
          const SizedBox(width: XpSpacing.s),
          Expanded(
            child: Text(
              _mode == 1 ? '未分配预算（自动计算）' : '未分配预算（可选）',
              style: textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
          if (_mode == 2)
            SizedBox(
              width: 118,
              child: TextField(
                controller: _unallocatedCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
                ],
                textAlign: TextAlign.right,
                style: textTheme.bodyMedium?.tabular,
                onChanged: (_) {
                  _syncMode2();
                  setState(() {});
                },
                decoration: _fieldDecoration(
                  scheme,
                  label: '金额（元）',
                  hint: '0.00',
                  prefixText: '¥ ',
                ),
              ),
            )
          else
            Text(
              '${budgetMoneyText(unallocated)} · ${budgetPercentText(pct / 100)}',
              style: textTheme.bodyMedium
                  ?.copyWith(fontWeight: FontWeight.w600)
                  .tabular,
            ),
        ],
      ),
    );
  }
}

/// 分类顺序上移/下移小按钮。
class _OrderButton extends StatelessWidget {
  const _OrderButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final enabled = onTap != null;
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(XpRadius.c),
        child: SizedBox(
          width: 26,
          height: 22,
          child: Icon(
            icon,
            size: 18,
            color: enabled
                ? scheme.onSurfaceVariant
                : scheme.onSurfaceVariant.withValues(alpha: 0.25),
          ),
        ),
      ),
    );
  }
}

/// 分类选择弹窗：一级/二级分层展示，支持搜索；一级分类会汇总其子分类支出。
class _BudgetCategoryPicker extends StatefulWidget {
  const _BudgetCategoryPicker({
    required this.tree,
    required this.existing,
    required this.selected,
  });

  final BudgetCategoryTree tree;
  final Set<String> existing;
  final ValueNotifier<Set<String>> selected;

  @override
  State<_BudgetCategoryPicker> createState() => _BudgetCategoryPickerState();
}

class _BudgetCategoryPickerState extends State<_BudgetCategoryPicker> {
  final TextEditingController _searchCtrl = TextEditingController();
  final Set<String> _expanded = {};
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  /// 已经被现有预算占用的分类（自身 + 祖先 + 后代）不可再选。
  Set<String> _blockedByExisting() {
    final blocked = <String>{};
    for (final id in widget.existing) {
      final subtree = widget.tree.subtreeOf(id)..remove(id);
      blocked.addAll(subtree);
      blocked.addAll(widget.tree.ancestorIdsOf(id));
    }
    blocked.removeAll(widget.existing);
    return blocked;
  }

  void _toggle(String id, Set<String> selected, Set<String> hardBlocked) {
    if (widget.existing.contains(id) || hardBlocked.contains(id)) return;
    final next = {...selected};
    if (!next.add(id)) {
      next.remove(id);
    } else {
      // 父子分类只能选一个：选父分类会清掉已选子分类，反之亦然。
      final conflicts = <String>{
        ...widget.tree.subtreeOf(id),
        ...widget.tree.ancestorIdsOf(id),
      }..remove(id);
      next.removeAll(conflicts);
    }
    widget.selected.value = next;
  }

  String _levelLabel(int level) => switch (level) {
    1 => '一级分类',
    2 => '二级分类',
    3 => '三级分类',
    _ => '$level级分类',
  };

  int _depthOf(String id) => widget.tree.ancestorIdsOf(id).length;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final media = MediaQuery.of(context);
    final height = (media.size.height - media.viewInsets.bottom - 250)
        .clamp(220.0, 440.0)
        .toDouble();

    return SizedBox(
      width: double.maxFinite,
      height: height,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _searchCtrl,
            onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
            decoration: InputDecoration(
              isDense: true,
              hintText: '搜索分类',
              prefixIcon: const Icon(Icons.search, size: 18),
              filled: true,
              fillColor: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(XpRadius.s),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(XpRadius.s),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(XpRadius.s),
                borderSide: BorderSide(color: scheme.primary, width: 1.5),
              ),
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
            ),
          ),
          const SizedBox(height: XpSpacing.xs),
          Text(
            '可选一级分类（汇总其子分类支出）或二级分类；父子分类只能选一个，选错会自动替换。',
            style: textTheme.labelSmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: XpSpacing.xs),
          if (_query.isEmpty)
            Row(
              children: [
                Expanded(
                  child: Text(
                    '按一级分类展开查看',
                    style: textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () {
                    final expandable = [
                      for (final c in widget.tree.all)
                        if (widget.tree.hasChildren(c.id)) c.id,
                    ];
                    final allExpanded =
                        expandable.isNotEmpty &&
                        expandable.every(_expanded.contains);
                    setState(() {
                      if (allExpanded) {
                        _expanded.clear();
                      } else {
                        _expanded.addAll(expandable);
                      }
                    });
                  },
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(
                      horizontal: XpSpacing.s,
                    ),
                  ),
                  child: Text(
                    widget.tree.all
                            .where((c) => widget.tree.hasChildren(c.id))
                            .every((c) => _expanded.contains(c.id))
                        ? '收起全部'
                        : '展开全部',
                  ),
                ),
              ],
            ),
          Expanded(
            child: ValueListenableBuilder<Set<String>>(
              valueListenable: widget.selected,
              builder: (context, selected, _) {
                final blocked = _blockedByExisting();
                final widgets = _query.isEmpty
                    ? _treeRows(selected, blocked)
                    : _searchRows(selected, blocked);
                if (widgets.isEmpty) {
                  return Center(
                    child: Text(
                      '没有找到匹配的分类',
                      style: textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  );
                }
                return ListView(
                  padding: const EdgeInsets.only(bottom: XpSpacing.s),
                  children: widgets,
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _treeRows(Set<String> selected, Set<String> blocked) {
    final rows = <Widget>[];
    for (final root in widget.tree.roots()) {
      rows.addAll(_nodeRows(root, 1, selected, blocked));
    }
    return rows;
  }

  List<Widget> _nodeRows(
    Category category,
    int level,
    Set<String> selected,
    Set<String> blocked,
  ) {
    final rows = <Widget>[
      _categoryTile(
        category: category,
        level: level,
        selected: selected,
        blocked: blocked,
        expandable: widget.tree.hasChildren(category.id),
      ),
    ];
    if (_expanded.contains(category.id)) {
      for (final child in widget.tree.childrenOf(category.id)) {
        rows.addAll(_nodeRows(child, level + 1, selected, blocked));
      }
    }
    return rows;
  }

  List<Widget> _searchRows(Set<String> selected, Set<String> blocked) {
    final matches = [
      for (final c in widget.tree.all)
        if (c.name.toLowerCase().contains(_query)) c,
    ]..sort((a, b) => a.name.compareTo(b.name));
    return [
      for (final c in matches)
        _categoryTile(
          category: c,
          level: _depthOf(c.id) + 1,
          selected: selected,
          blocked: blocked,
          expandable: false,
          flat: true,
        ),
    ];
  }

  Widget _categoryTile({
    required Category category,
    required int level,
    required Set<String> selected,
    required Set<String> blocked,
    required bool expandable,
    bool flat = false,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isExisting = widget.existing.contains(category.id);
    final isSelected = selected.contains(category.id);
    final isBlocked = blocked.contains(category.id);
    final enabled = !isExisting && !isBlocked;
    final accent = hexToColor(category.color, fallback: scheme.primary);
    final expanded = _expanded.contains(category.id);
    final parent = category.parentId == null
        ? null
        : widget.tree.byId(category.parentId!);
    final subtitleParts = <String>[
      if (flat && parent != null) parent.name,
      _levelLabel(level),
      if (isExisting)
        '已添加'
      else if (isBlocked)
        '不可选'
      else if (widget.tree.hasChildren(category.id) && !flat)
        '${widget.tree.childrenOf(category.id).length} 个子分类',
    ];
    final subtitle = subtitleParts.join(' · ');

    final statusIcon = switch (isExisting || isSelected) {
      true => Icon(Icons.check_circle, size: 20, color: scheme.primary),
      false when isBlocked => Icon(
        Icons.remove_circle_outline,
        size: 20,
        color: scheme.onSurfaceVariant.withValues(alpha: 0.35),
      ),
      false => Icon(
        Icons.radio_button_unchecked,
        size: 20,
        color: scheme.onSurfaceVariant.withValues(alpha: 0.55),
      ),
    };

    final row = Row(
      children: [
        Expanded(
          child: InkWell(
            borderRadius: BorderRadius.circular(XpRadius.s),
            onTap: enabled
                ? () => _toggle(category.id, selected, blocked)
                : null,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: XpSpacing.xs,
                vertical: XpSpacing.s,
              ),
              child: Row(
                children: [
                  statusIcon,
                  const SizedBox(width: XpSpacing.s),
                  Container(
                    width: 30,
                    height: 30,
                    decoration: ShapeDecoration(
                      color: accent.withValues(alpha: enabled ? 0.12 : 0.06),
                      shape: XpShape.smooth(
                        borderRadius: BorderRadius.circular(XpRadius.s),
                      ),
                    ),
                    child: AppIcon(
                      name: category.icon,
                      size: 16,
                      color: enabled
                          ? accent
                          : scheme.onSurfaceVariant.withValues(alpha: 0.45),
                    ),
                  ),
                  const SizedBox(width: XpSpacing.s),
                  Expanded(
                    child: Opacity(
                      opacity: enabled || isExisting ? 1 : 0.55,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            category.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.bodyMedium?.copyWith(
                              fontWeight: isExisting || isSelected
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                            ),
                          ),
                          if (subtitle.isNotEmpty)
                            Text(
                              subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.labelSmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (expandable)
          IconButton(
            visualDensity: VisualDensity.compact,
            iconSize: 20,
            color: scheme.onSurfaceVariant,
            onPressed: () => setState(() {
              if (!_expanded.add(category.id)) {
                _expanded.remove(category.id);
              }
            }),
            icon: Icon(expanded ? Icons.expand_less : Icons.expand_more),
            tooltip: expanded ? '收起子分类' : '展开子分类',
          ),
      ],
    );

    return Padding(
      padding: EdgeInsets.only(left: 18.0 * (level - 1)),
      child: row,
    );
  }
}
