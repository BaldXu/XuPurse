import 'package:drift/drift.dart' show TableUpdateQuery, Value, Variable;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/enums.dart';
import '../../core/utils/amount.dart';
import '../../core/utils/app_colors.dart';
import '../../core/utils/ids.dart';
import '../../data/database/app_database.dart';
import '../../data/repositories/bill_sql.dart';
import '../../data/repositories/budget_repository.dart';
import '../../state/providers.dart';
import '../layout/xp_page_scaffold_mixin.dart';
import '../tokens/design_tokens.dart';
import '../widgets/app_icon.dart';
import '../widgets/xp_card.dart';
import '../widgets/xp_empty_state.dart';
import '../widgets/xp_fab.dart';
import '../widgets/xp_param_row.dart';
import '../widgets/xp_picker_sheet.dart';
import '../widgets/xp_sheet.dart';
import '../widgets/xp_skeleton.dart';
import '../widgets/xp_sliding_segmented.dart';
import '../widgets/xp_snack.dart';

/// 预算管理页（卡片 + 进度 + 表单 + 删除）。
class BudgetManagePage extends ConsumerStatefulWidget {
  const BudgetManagePage({super.key});

  @override
  ConsumerState<BudgetManagePage> createState() => _BudgetManagePageState();
}

class _BudgetManagePageState extends ConsumerState<BudgetManagePage>
    with XpPageScaffold<BudgetManagePage> {
  Future<void> _openForm([Budget? budget]) {
    return showXpSheet<void>(
      context: context,
      wrapContent: true,
      builder: (_) => BudgetFormSheet(budget: budget),
    );
  }

  @override
  Widget build(BuildContext context) {
    final budgetsAsync = ref.watch(_budgetsWithUsageProvider);
    return buildXpScaffold(
      appBar: AppBar(title: const Text('预算管理')),
      body: budgetsAsync.when(
        loading: () => const XpSkeletonList(itemCount: 4),
        error: (e, _) => XpErrorState(
          title: '预算加载失败',
          message: '$e',
          actionLabel: '重试',
          onAction: () => ref.invalidate(_budgetsWithUsageProvider),
        ),
        data: (items) {
          if (items.isEmpty) {
            return Center(
              child: XpEmptyState(
                icon: Icons.savings_outlined,
                title: '还没有预算',
                message: '为支出或收入设一个上限，随时查看执行进度',
                actionLabel: '新增预算',
                onAction: () => _openForm(),
              ),
            );
          }
          return ListView.separated(
            padding: EdgeInsets.fromLTRB(
              XpSpacing.l,
              XpSpacing.m,
              XpSpacing.l,
              96 + MediaQuery.paddingOf(context).bottom,
            ),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(height: XpSpacing.m),
            itemBuilder: (context, i) => _BudgetCard(
              item: items[i],
              onTap: () => _openForm(items[i].budget),
            ),
          );
        },
      ),
      floatingActionButton: XpFab(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add),
        label: const Text('新增预算'),
      ),
    );
  }
}

/// 预算 + 当前周期内实际入账/支出（用于进度条）。
class _BudgetWithUsage {
  const _BudgetWithUsage({required this.budget, required this.spent});

  final Budget budget;
  final int spent;
}

/// 预算周期结束时间；旧数据缺 endTime 时按周期补算。
int _budgetEndOf(Budget b, int start) {
  final d = DateTime.fromMillisecondsSinceEpoch(start);
  return switch (b.periodType) {
    'year' => DateTime(d.year + 1).millisecondsSinceEpoch,
    _ => DateTime(d.year, d.month + 1).millisecondsSinceEpoch,
  };
}

Future<List<_BudgetWithUsage>> _loadBudgetsWithUsage(
  AppDatabase db,
  BudgetRepository repo,
) async {
  final budgets = await repo.getAll();
  final items = <_BudgetWithUsage>[];
  for (final b in budgets) {
    var spent = 0;
    final start = b.startTime;
    final countable =
        b.type == BillType.expense.name || b.type == BillType.income.name;
    if (start != null && countable) {
      final end = b.endTime ?? _budgetEndOf(b, start);
      final rows = await db
          .customSelect(
            // 支出净额（扣退款）+ 排除「不计入收支」，见 bill_sql.dart。
            // 收入预算同口径统计区间内的收入净额。
            'SELECT COALESCE(SUM($kBillNetSql), 0) AS s FROM bills '
            'WHERE type = ? AND time >= ? AND time < ?'
            '$kNotExcludedSql'
            '${b.categoryId != null ? ' AND category_id = ?' : ''}',
            variables: [
              Variable(b.type),
              Variable(start),
              Variable(end),
              if (b.categoryId != null) Variable(b.categoryId),
            ],
          )
          .get();
      spent = rows.first.data['s'] as int? ?? 0;
    }
    items.add(_BudgetWithUsage(budget: b, spent: spent));
  }
  return items;
}

final _budgetsWithUsageProvider =
    StreamProvider.autoDispose<List<_BudgetWithUsage>>((ref) async* {
      final db = ref.watch(dbProvider);
      final repo = ref.watch(budgetRepoProvider);
      yield await _loadBudgetsWithUsage(db, repo);
      // 预算或账单任一表变化都重算进度（记账/删除/导入/编辑预算）。
      await for (final _ in db.tableUpdates(
        TableUpdateQuery.onAllTables([db.bills, db.budgets]),
      )) {
        yield await _loadBudgetsWithUsage(db, repo);
      }
    });

class _BudgetCard extends ConsumerWidget {
  const _BudgetCard({required this.item, required this.onTap});

  final _BudgetWithUsage item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final b = item.budget;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isIncome = b.type == BillType.income.name;

    Category? category;
    if (b.categoryId != null) {
      for (final c
          in ref.watch(categoriesProvider).valueOrNull ?? const <Category>[]) {
        if (c.id == b.categoryId) {
          category = c;
          break;
        }
      }
    }

    final hasAmount = b.amount > 0;
    final rawProgress = hasAmount ? item.spent / b.amount : 0.0;
    final progress = rawProgress.clamp(0.0, 1.0);
    final over = hasAmount && item.spent > b.amount;
    final accent = category != null
        ? hexToColor(category.color)
        : (isIncome ? XpSemanticColors.income : scheme.primary);
    final stateColor = over ? scheme.error : accent;

    final periodLabel = switch (b.periodType) {
      'month' => '月度',
      'year' => '年度',
      _ => '自定义',
    };
    String? startLabel;
    if (b.startTime != null) {
      final d = DateTime.fromMillisecondsSinceEpoch(b.startTime!);
      startLabel = switch (b.periodType) {
        'month' => '${d.year}年${d.month}月',
        'year' => '${d.year}年',
        _ => '${d.month}月${d.day}日起',
      };
    }
    final subtitle = [
      periodLabel,
      if (startLabel != null) startLabel,
      if (category != null) category.name,
    ].join(' · ');

    final String statusText;
    if (!hasAmount) {
      statusText = isIncome ? '未设置目标金额' : '未设置预算金额';
    } else if (isIncome) {
      statusText = item.spent >= b.amount
          ? '已达成目标'
          : '距目标 ¥${formatYuan(b.amount - item.spent)}';
    } else if (over) {
      statusText = '已超支 ¥${formatYuan(item.spent - b.amount)}';
    } else if (item.spent == b.amount) {
      statusText = '本期预算已用完';
    } else {
      statusText = '剩余 ¥${formatYuan(b.amount - item.spent)}';
    }

    return XpCard(
      padding: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(XpSpacing.l),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: ShapeDecoration(
                    color: accent.withValues(alpha: 0.12),
                    shape: XpShape.smooth(
                      borderRadius: BorderRadius.circular(XpRadius.s),
                    ),
                  ),
                  child: AppIcon(
                    name: category?.icon,
                    icon: category == null
                        ? (isIncome
                              ? Icons.trending_up
                              : Icons.savings_outlined)
                        : null,
                    size: 20,
                    color: accent,
                  ),
                ),
                const SizedBox(width: XpSpacing.m),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              b.name.isEmpty ? '未命名预算' : b.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: XpSpacing.s),
                          _BudgetTypeBadge(
                            label: isIncome ? '收入' : '支出',
                            color: accent,
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: XpSpacing.s),
                Icon(
                  Icons.chevron_right,
                  size: 20,
                  color: scheme.onSurfaceVariant.withValues(alpha: 0.5),
                ),
              ],
            ),
            const SizedBox(height: XpSpacing.l),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isIncome ? '已入账' : '已用',
                        style: textTheme.labelMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 2),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          '¥${formatYuan(item.spent)}',
                          style: textTheme.headlineSmall
                              ?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: over ? scheme.error : scheme.onSurface,
                              )
                              .tabular,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: XpSpacing.m),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      isIncome ? '目标' : '预算',
                      style: textTheme.labelMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '¥${formatYuan(b.amount)}',
                      style: textTheme.bodyLarge
                          ?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: scheme.onSurfaceVariant,
                          )
                          .tabular,
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: XpSpacing.m),
            ClipRRect(
              borderRadius: BorderRadius.circular(XpRadius.pill),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 8,
                color: stateColor,
                backgroundColor: stateColor.withValues(alpha: 0.12),
              ),
            ),
            const SizedBox(height: XpSpacing.s),
            Row(
              children: [
                Expanded(
                  child: Text(
                    statusText,
                    style: textTheme.bodySmall
                        ?.copyWith(
                          color: over ? scheme.error : scheme.onSurfaceVariant,
                        )
                        .tabular,
                  ),
                ),
                if (hasAmount) ...[
                  const SizedBox(width: XpSpacing.s),
                  Text(
                    '${(rawProgress * 100).toStringAsFixed(0)}%',
                    style: textTheme.labelMedium
                        ?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: over ? scheme.error : scheme.onSurfaceVariant,
                        )
                        .tabular,
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// 卡片标题行的小类型胶囊（支出 / 收入）。
class _BudgetTypeBadge extends StatelessWidget {
  const _BudgetTypeBadge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: XpSpacing.s, vertical: 2),
      decoration: ShapeDecoration(
        color: color.withValues(alpha: 0.12),
        shape: XpShape.smooth(
          borderRadius: BorderRadius.circular(XpRadius.pill),
        ),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: color,
          fontWeight: FontWeight.w600,
          height: 1.2,
        ),
      ),
    );
  }
}

/// 预算表单（新增/编辑）。
class BudgetFormSheet extends ConsumerStatefulWidget {
  const BudgetFormSheet({super.key, this.budget});

  final Budget? budget;

  @override
  ConsumerState<BudgetFormSheet> createState() => _BudgetFormSheetState();
}

class _BudgetFormSheetState extends ConsumerState<BudgetFormSheet> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _amountCtrl;
  BillType _type = BillType.expense;
  BudgetPeriodType _period = BudgetPeriodType.month;
  String? _categoryId;
  bool _saving = false;

  bool get _editing => widget.budget != null;

  @override
  void initState() {
    super.initState();
    final b = widget.budget;
    _nameCtrl = TextEditingController(text: b?.name ?? '');
    _amountCtrl = TextEditingController(
      text: b == null ? '' : formatYuan(b.amount),
    );
    _type = EnumDbName.fromDbName(BillType.values, b?.type, BillType.expense);
    _period = EnumDbName.fromDbName(
      BudgetPeriodType.values,
      b?.periodType,
      BudgetPeriodType.month,
    );
    _categoryId = b?.categoryId;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _amountCtrl.dispose();
    super.dispose();
  }

  /// 与搜索栏 / 记账内联输入同款：浅填充 + 无边框，聚焦时主色描边。
  InputDecoration _fieldDecoration(
    ColorScheme scheme, {
    required String label,
    String? hint,
    String? prefixText,
  }) {
    final shape = OutlineInputBorder(
      borderRadius: BorderRadius.circular(XpRadius.s),
      borderSide: BorderSide.none,
    );
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixText: prefixText,
      filled: true,
      fillColor: scheme.surfaceContainerHighest.withValues(alpha: 0.55),
      border: shape,
      enabledBorder: shape,
      focusedBorder: shape.copyWith(
        borderSide: BorderSide(color: scheme.primary, width: 1.5),
      ),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: XpSpacing.l,
        vertical: XpSpacing.l,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final viewInsets = MediaQuery.viewInsetsOf(context);
    final maxHeight =
        MediaQuery.sizeOf(context).height -
        viewInsets.bottom -
        MediaQuery.paddingOf(context).top -
        56;

    final categories =
        ref.watch(categoriesProvider).valueOrNull ?? const <Category>[];
    final expenseCategories = categories
        .where((c) => c.type == BillType.expense.name)
        .toList();
    Category? selectedCategory;
    if (_categoryId != null) {
      for (final c in expenseCategories) {
        if (c.id == _categoryId) {
          selectedCategory = c;
          break;
        }
      }
    }

    return Padding(
      padding: EdgeInsets.only(bottom: viewInsets.bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: maxHeight > 240 ? maxHeight : 240,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  XpSpacing.l,
                  XpSpacing.xs,
                  XpSpacing.l,
                  XpSpacing.l,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      _editing ? '编辑预算' : '新增预算',
                      style: textTheme.titleLarge,
                    ),
                    const SizedBox(height: XpSpacing.xs),
                    Text(
                      '设定每期金额上限，执行进度会随账单实时更新。',
                      style: textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: XpSpacing.l),
                    TextField(
                      controller: _amountCtrl,
                      autofocus: !_editing,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(
                          RegExp(r'^\d*\.?\d{0,2}'),
                        ),
                      ],
                      textInputAction: TextInputAction.next,
                      style: textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w700)
                          .tabular,
                      decoration: _fieldDecoration(
                        scheme,
                        label: '预算金额（元）',
                        hint: '0.00',
                        prefixText: '¥ ',
                      ),
                    ),
                    const SizedBox(height: XpSpacing.m),
                    TextField(
                      controller: _nameCtrl,
                      textInputAction: TextInputAction.done,
                      decoration: _fieldDecoration(
                        scheme,
                        label: '预算名称（可选）',
                        hint: '例如：餐饮、旅行基金',
                      ),
                    ),
                    const SizedBox(height: XpSpacing.l),
                    XpCard(
                      padding: EdgeInsets.zero,
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        children: [
                          XpParamRow(
                            label: '预算类型',
                            showChevron: false,
                            valueWidget: SizedBox(
                              width: 148,
                              child: XpSlidingSegmented<BillType>(
                                items: const [
                                  XpSegmentedItem(
                                    value: BillType.expense,
                                    label: '支出',
                                  ),
                                  XpSegmentedItem(
                                    value: BillType.income,
                                    label: '收入',
                                  ),
                                ],
                                selected: _type,
                                enabled: !_saving,
                                onChanged: (v) => setState(() {
                                  _type = v;
                                  _categoryId = null;
                                }),
                              ),
                            ),
                          ),
                          const XpParamDivider(),
                          XpParamRow(
                            label: '预算周期',
                            showChevron: false,
                            valueWidget: SizedBox(
                              width: 148,
                              child: XpSlidingSegmented<BudgetPeriodType>(
                                items: const [
                                  XpSegmentedItem(
                                    value: BudgetPeriodType.month,
                                    label: '月度',
                                  ),
                                  XpSegmentedItem(
                                    value: BudgetPeriodType.year,
                                    label: '年度',
                                  ),
                                ],
                                selected: _period,
                                enabled: !_saving,
                                onChanged: (v) => setState(() => _period = v),
                              ),
                            ),
                          ),
                          if (_type == BillType.expense) ...[
                            const XpParamDivider(),
                            XpParamRow(
                              label: '限定分类',
                              value: selectedCategory?.name ?? '全部支出',
                              onTap: _saving ? null : _pickCategory,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                XpSpacing.l,
                XpSpacing.s,
                XpSpacing.l,
                XpSpacing.l,
              ),
              child: Row(
                children: [
                  if (_editing) ...[
                    TextButton.icon(
                      onPressed: _saving ? null : _delete,
                      style: TextButton.styleFrom(
                        foregroundColor: scheme.error,
                        minimumSize: const Size(0, 48),
                        padding: const EdgeInsets.symmetric(
                          horizontal: XpSpacing.m,
                        ),
                        shape: XpShape.smooth(
                          borderRadius: BorderRadius.circular(XpRadius.s),
                        ),
                      ),
                      icon: const Icon(Icons.delete_outline, size: 20),
                      label: const Text('删除'),
                    ),
                    const SizedBox(width: XpSpacing.s),
                  ],
                  Expanded(
                    child: FilledButton(
                      onPressed: _saving ? null : _save,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        shape: XpShape.smooth(
                          borderRadius: BorderRadius.circular(XpRadius.s),
                        ),
                      ),
                      child: Text(_saving ? '保存中…' : '保存'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickCategory() async {
    final categories =
        (ref.read(categoriesProvider).valueOrNull ?? const <Category>[])
            .where((c) => c.type == BillType.expense.name)
            .toList();
    FocusScope.of(context).unfocus();
    final picked = await showCategoryPickerSheet(
      context: context,
      categories: categories,
      selectedId: _categoryId,
      title: '选择限定分类',
      allLabel: '全部支出',
    );
    if (!mounted || picked == null) return;
    setState(() => _categoryId = picked.value);
  }

  Future<void> _delete() async {
    final b = widget.budget;
    if (b == null) return;
    final name = b.name.isEmpty ? '未命名预算' : b.name;
    final ok = await confirmXpDialog(
      context,
      title: '删除预算？',
      content: '「$name」将从预算列表中移除，已有账单和余额不受影响。',
      confirmLabel: '删除',
      danger: true,
    );
    if (!ok || !mounted) return;
    setState(() => _saving = true);
    try {
      await ref.read(budgetRepoProvider).delete(b.id);
      if (!mounted) return;
      showXpSnack(context, '已删除预算「$name」');
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showXpSnack(context, '删除失败：$e', error: true);
    }
  }

  Future<void> _save() async {
    if (_saving) return;
    final amountYuan = double.tryParse(_amountCtrl.text.trim());
    if (amountYuan == null || amountYuan <= 0) {
      showXpSnack(context, '请输入有效的预算金额', error: true);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);

    // 分类只对支出预算生效；编辑时若分类已被删除则归回「全部支出」。
    final categories =
        ref.read(categoriesProvider).valueOrNull ?? const <Category>[];
    final categoryId = _type != BillType.expense || _categoryId == null
        ? null
        : categories.any(
            (c) => c.id == _categoryId && c.type == BillType.expense.name,
          )
        ? _categoryId
        : null;

    final repo = ref.read(budgetRepoProvider);
    final now = DateTime.now().millisecondsSinceEpoch;
    final nowDate = DateTime.now();
    final start = switch (_period) {
      BudgetPeriodType.month => DateTime(
        nowDate.year,
        nowDate.month,
      ).millisecondsSinceEpoch,
      BudgetPeriodType.year => DateTime(nowDate.year).millisecondsSinceEpoch,
      _ => nowDate.millisecondsSinceEpoch,
    };
    final end = switch (_period) {
      BudgetPeriodType.month => DateTime(
        nowDate.year,
        nowDate.month + 1,
      ).millisecondsSinceEpoch,
      BudgetPeriodType.year => DateTime(
        nowDate.year + 1,
      ).millisecondsSinceEpoch,
      _ => null,
    };
    try {
      if (widget.budget == null) {
        await repo.insert(
          BudgetsCompanion.insert(
            id: genId(),
            name: _nameCtrl.text.trim(),
            categoryId: Value(categoryId),
            type: _type.name,
            periodType: _period.name,
            amount: yuanToAmount(amountYuan),
            startTime: Value(start),
            endTime: Value(end),
            enabled: const Value(true),
            createdAt: now,
            updatedAt: now,
          ),
        );
      } else {
        await repo.update(
          widget.budget!.id,
          BudgetsCompanion(
            name: Value(_nameCtrl.text.trim()),
            categoryId: Value(categoryId),
            type: Value(_type.name),
            periodType: Value(_period.name),
            amount: Value(yuanToAmount(amountYuan)),
            startTime: Value(start),
            endTime: Value(end),
            updatedAt: Value(now),
          ),
        );
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showXpSnack(context, '保存失败：$e', error: true);
    }
  }
}
