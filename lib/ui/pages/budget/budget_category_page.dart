import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/app_colors.dart';
import '../../../data/database/app_database.dart';
import '../../../domain/budget/budget_category_tree.dart';
import '../../../domain/budget/budget_models.dart';
import '../../../domain/budget/budget_period.dart';
import '../../../state/budget_providers.dart';
import '../../../state/providers.dart';
import '../../layout/xp_page_scaffold_mixin.dart';
import '../../tokens/design_tokens.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/xp_card.dart';
import '../../widgets/xp_empty_state.dart';
import '../../widgets/xp_list.dart';
import '../../widgets/xp_skeleton.dart';
import '../../widgets/xp_sliding_segmented.dart';
import '../bookkeeping_page.dart';
import 'budget_shared.dart';

/// 分类预算详情：某分类（或未分配支出）在指定周期内的预算与账单明细。
class BudgetCategoryPage extends ConsumerStatefulWidget {
  const BudgetCategoryPage({
    super.key,
    required this.scope,
    required this.categoryId,
    this.anchor,
  });

  final BudgetScope scope;

  /// null = 未分配支出（没有设置分类预算的分类支出）。
  final String? categoryId;

  /// 可选锚点日期；默认今天。
  final DateTime? anchor;

  @override
  ConsumerState<BudgetCategoryPage> createState() => _BudgetCategoryPageState();
}

class _BudgetCategoryPageState extends ConsumerState<BudgetCategoryPage>
    with XpPageScaffold<BudgetCategoryPage> {
  late BudgetScope _scope;
  late DateTime _anchor;

  @override
  void initState() {
    super.initState();
    _scope = widget.scope;
    final a = widget.anchor ?? DateTime.now();
    _anchor = DateTime(a.year, a.month, a.day);
  }

  @override
  Widget build(BuildContext context) {
    final anchor = _anchor;
    final detailAsync = ref.watch(budgetDetailProvider((_scope, anchor)));
    final categories =
        ref.watch(categoriesProvider).valueOrNull ?? const <Category>[];
    final categoryById = {for (final c in categories) c.id: c};
    final category = widget.categoryId == null
        ? null
        : categoryById[widget.categoryId];

    return buildXpScaffold(
      appBar: AppBar(
        title: Text(
          widget.categoryId == null ? '未分配支出' : (category?.name ?? '分类预算'),
        ),
      ),
      body: detailAsync.when(
        loading: () => const XpSkeletonList(itemCount: 4),
        error: (e, _) => XpErrorState(
          title: '加载失败',
          message: '$e',
          actionLabel: '重试',
          onAction: () =>
              ref.invalidate(budgetDetailProvider((_scope, anchor))),
        ),
        data: (data) {
          if (data == null) {
            return const Center(
              child: XpEmptyState(
                icon: Icons.savings_outlined,
                title: '还没有设置月度预算',
              ),
            );
          }
          final view = data.view;
          BudgetCategoryProgress? progress;
          if (widget.categoryId != null) {
            for (final c in view.categories) {
              if (c.categoryId == widget.categoryId) {
                progress = c;
                break;
              }
            }
          }
          final int budget;
          final int spent;
          if (widget.categoryId == null) {
            budget = view.unallocatedBudget;
            spent = view.unallocatedSpent;
          } else {
            budget = progress?.budget ?? 0;
            spent = progress?.spent ?? 0;
          }
          final tree = BudgetCategoryTree(categories);
          final subtree = widget.categoryId == null
              ? null
              : tree.subtreeOf(widget.categoryId!);
          final bills = [
            for (final b in data.bills)
              if (widget.categoryId == null
                  ? !view.coveredCategoryIds.contains(b.bill.categoryId)
                  : subtree!.contains(b.bill.categoryId))
                b,
          ];
          return ListView(
            padding: EdgeInsets.fromLTRB(
              XpSpacing.l,
              XpSpacing.m,
              XpSpacing.l,
              32 + MediaQuery.paddingOf(context).bottom,
            ),
            children: [
              XpSlidingSegmented<BudgetScope>(
                items: const [
                  XpSegmentedItem(value: BudgetScope.week, label: '本周'),
                  XpSegmentedItem(value: BudgetScope.month, label: '本月'),
                  XpSegmentedItem(value: BudgetScope.year, label: '本年'),
                ],
                selected: _scope,
                onChanged: (s) => setState(() => _scope = s),
              ),
              const SizedBox(height: XpSpacing.m),
              _CategoryOverviewCard(
                category: category,
                unbudgeted: widget.categoryId == null,
                hasChildren:
                    widget.categoryId != null &&
                    tree.hasChildren(widget.categoryId!),
                budget: budget,
                spent: spent,
                period: view.period,
              ),
              const SizedBox(height: XpSpacing.l),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '支出明细',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    '共 ${bills.length} 笔',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: XpSpacing.s),
              if (bills.isEmpty)
                XpCard(
                  child: Text(
                    '这个周期没有相关支出。',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                )
              else
                XpCard(
                  padding: EdgeInsets.zero,
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      for (var i = 0; i < bills.length; i++) ...[
                        if (i > 0) const XpRowDivider(),
                        BudgetBillRow(
                          item: bills[i],
                          category: categoryById[bills[i].bill.categoryId],
                          onTap: () => BookkeepingPage.push(
                            context,
                            bill: bills[i].bill,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _CategoryOverviewCard extends StatelessWidget {
  const _CategoryOverviewCard({
    required this.category,
    required this.unbudgeted,
    required this.hasChildren,
    required this.budget,
    required this.spent,
    required this.period,
  });

  final Category? category;
  final bool unbudgeted;
  final bool hasChildren;
  final int budget;
  final int spent;
  final BudgetPeriod period;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final accent = category != null
        ? hexToColor(category!.color, fallback: scheme.primary)
        : scheme.onSurfaceVariant;
    final health = BudgetHealthX.of(budget, spent);
    final hasBudget = budget > 0;
    final remaining = budget - spent;
    final usage = hasBudget ? spent / budget : 0.0;

    return XpCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: ShapeDecoration(
                  color: accent.withValues(alpha: 0.12),
                  shape: XpShape.smooth(
                    borderRadius: BorderRadius.circular(XpRadius.s),
                  ),
                ),
                child: AppIcon(
                  name: category?.icon,
                  icon: category == null
                      ? (unbudgeted
                            ? Icons.inbox_outlined
                            : Icons.category_outlined)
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
                    Text(
                      category?.name ?? '未分配支出',
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      '${period.label} · '
                      '${unbudgeted ? '未设置分类预算' : (hasBudget ? '分类预算' : '未设置预算')}'
                      '${hasChildren ? ' · 含子分类' : ''}',
                      style: textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (hasBudget) BudgetStatusPill(health: health),
            ],
          ),
          const SizedBox(height: XpSpacing.l),
          Row(
            children: [
              Expanded(
                child: _Metric(
                  label: hasBudget ? '已支出' : '未分配支出',
                  amount: spent,
                  bold: true,
                ),
              ),
              const SizedBox(width: XpSpacing.m),
              if (hasBudget)
                Expanded(
                  child: _Metric(
                    label: remaining < 0 ? '已超支' : '剩余预算',
                    amount: remaining.abs(),
                    bold: true,
                    alignEnd: true,
                    color: remaining < 0
                        ? budgetHealthColor(context, health)
                        : scheme.onSurface,
                  ),
                )
              else
                Expanded(
                  child: _Metric(
                    label: '预算额度',
                    amount: 0,
                    bold: true,
                    alignEnd: true,
                  ),
                ),
            ],
          ),
          if (hasBudget) ...[
            const SizedBox(height: XpSpacing.m),
            BudgetProgressBar(usage: usage, health: health, height: 8),
            const SizedBox(height: XpSpacing.s),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '预算 ${budgetMoneyText(budget)}',
                    style: textTheme.bodySmall
                        ?.copyWith(color: scheme.onSurfaceVariant)
                        .tabular,
                  ),
                ),
                Text(
                  '使用率 ${budgetPercentText(usage)}',
                  style: textTheme.bodySmall
                      ?.copyWith(
                        color: health == BudgetHealth.normal
                            ? scheme.onSurfaceVariant
                            : budgetHealthColor(context, health),
                      )
                      .tabular,
                ),
              ],
            ),
          ] else if (unbudgeted) ...[
            const SizedBox(height: XpSpacing.m),
            Text(
              '这些支出来自没有单独设置分类预算的分类，仍然计入总预算；'
              '可以在预算设置里给它们分配额度。',
              style: textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({
    required this.label,
    required this.amount,
    this.bold = false,
    this.color,
    this.alignEnd = false,
  });

  final String label;
  final int amount;
  final bool bold;
  final Color? color;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: alignEnd
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        Text(
          label,
          textAlign: alignEnd ? TextAlign.end : TextAlign.start,
          style: textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 2),
        Text(
          budgetMoneyText(amount),
          textAlign: alignEnd ? TextAlign.end : TextAlign.start,
          style: textTheme.titleMedium
              ?.copyWith(
                fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
                color: color ?? scheme.onSurface,
              )
              .tabular,
        ),
      ],
    );
  }
}
