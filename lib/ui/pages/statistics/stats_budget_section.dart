import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/database/app_database.dart';
import '../../../domain/budget/budget_models.dart';
import '../../../domain/budget/budget_period.dart';
import '../../../state/budget_providers.dart';
import '../../../state/providers.dart';
import '../../layout/xp_page_scaffold_mixin.dart';
import '../../tokens/design_tokens.dart';
import '../../widgets/xp_card.dart';
import '../../widgets/xp_empty_state.dart';
import '../../widgets/xp_list.dart';
import '../../widgets/xp_skeleton.dart';
import '../budget/budget_category_page.dart';
import '../budget/budget_detail_page.dart';
import '../budget/budget_home_page.dart';
import '../budget/budget_shared.dart';

/// 预算分区：按统计范围最后一个月展示月度预算执行情况。
class StatsBudgetSection extends ConsumerStatefulWidget {
  const StatsBudgetSection({
    super.key,
    required this.start,
    required this.end,
    this.onReady,
  });

  final int start;
  final int end;

  /// 数据加载完成（成功或失败）后的回调；统计页用它切换分区可见性。
  final VoidCallback? onReady;

  @override
  ConsumerState<StatsBudgetSection> createState() => _StatsBudgetSectionState();
}

class _StatsBudgetSectionState extends ConsumerState<StatsBudgetSection>
    with AutomaticKeepAliveClientMixin<StatsBudgetSection> {
  bool _readySent = false;

  @override
  bool get wantKeepAlive => true;

  void _markReady() {
    if (_readySent) return;
    _readySent = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onReady?.call();
    });
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    // 范围包含当前时间 → 用本月；历史范围 → 取最后一天所在月份
    // （例如「上月」显示上月预算，历史版本仍可还原）。
    final now = DateTime.now();
    final nowMs = now.millisecondsSinceEpoch;
    final DateTime anchor;
    if (widget.start <= nowMs && widget.end > nowMs) {
      anchor = DateTime(now.year, now.month, now.day);
    } else {
      final lastMs = widget.end > widget.start ? widget.end - 1 : widget.end;
      final last = DateTime.fromMillisecondsSinceEpoch(lastMs);
      anchor = DateTime(last.year, last.month, last.day);
    }
    final async = ref.watch(budgetPeriodProvider((BudgetScope.month, anchor)));
    if (async.hasValue || async.hasError) _markReady();

    final categories =
        ref.watch(categoriesProvider).valueOrNull ?? const <Category>[];
    final categoryById = {for (final c in categories) c.id: c};

    return async.when(
      loading: () => const XpSkeletonList(itemCount: 3),
      error: (e, _) => XpErrorState(
        title: '预算加载失败',
        message: '$e',
        actionLabel: '重试',
        onAction: () =>
            ref.invalidate(budgetPeriodProvider((BudgetScope.month, anchor))),
      ),
      data: (view) {
        if (view == null) {
          return ListView(
            padding: EdgeInsets.fromLTRB(
              XpSpacing.l,
              XpSpacing.l,
              XpSpacing.l,
              16 + MediaQuery.paddingOf(context).bottom,
            ),
            children: [
              XpCard(
                padding: EdgeInsets.zero,
                child: XpEmptyState(
                  icon: Icons.savings_outlined,
                  title: '还没有月度预算',
                  message: '设置一个月度预算后，这里会显示预算执行情况。',
                  actionLabel: '去设置预算',
                  onAction: () => Navigator.of(
                    context,
                  ).push(XpRoute<void>(builder: (_) => const BudgetHomePage())),
                ),
              ),
            ],
          );
        }
        return ListView(
          padding: EdgeInsets.fromLTRB(
            XpSpacing.l,
            XpSpacing.l,
            XpSpacing.l,
            16 + MediaQuery.paddingOf(context).bottom,
          ),
          children: [
            _BudgetMonthCard(
              view: view,
              onTap: () => Navigator.of(context).push(
                XpRoute<void>(
                  builder: (_) => BudgetDetailPage(
                    initialScope: BudgetScope.month,
                    initialAnchor: anchor,
                  ),
                ),
              ),
            ),
            if (view.hasBudget &&
                (view.categories.isNotEmpty ||
                    view.unallocatedBudget > 0 ||
                    view.unallocatedSpent > 0)) ...[
              const SizedBox(height: XpSpacing.l),
              Text(
                '分类预算',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: XpSpacing.s),
              XpCard(
                padding: EdgeInsets.zero,
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    for (var i = 0; i < view.categories.length; i++) ...[
                      if (i > 0) const XpRowDivider(),
                      BudgetCategoryRow(
                        progress: view.categories[i],
                        category: categoryById[view.categories[i].categoryId],
                        onTap: () => Navigator.of(context).push(
                          XpRoute<void>(
                            builder: (_) => BudgetCategoryPage(
                              scope: BudgetScope.month,
                              categoryId: view.categories[i].categoryId,
                              anchor: anchor,
                            ),
                          ),
                        ),
                      ),
                    ],
                    if (view.unallocatedBudget > 0 ||
                        view.unallocatedSpent > 0) ...[
                      if (view.categories.isNotEmpty) const XpRowDivider(),
                      BudgetUnallocatedRow(
                        budget: view.unallocatedBudget,
                        spent: view.unallocatedSpent,
                        onTap: () => Navigator.of(context).push(
                          XpRoute<void>(
                            builder: (_) => BudgetCategoryPage(
                              scope: BudgetScope.month,
                              categoryId: null,
                              anchor: anchor,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
            const SizedBox(height: XpSpacing.s),
            Text(
              '预算按所选范围最后一个月展示；周预算与年度预算在预算详情中查看。',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _BudgetMonthCard extends StatelessWidget {
  const _BudgetMonthCard({required this.view, required this.onTap});

  final BudgetPeriodView view;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final hasBudget = view.hasBudget;
    final remaining = view.remaining;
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
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          '${view.period.label}预算',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (view.includesSpecial) ...[
                        const SizedBox(width: XpSpacing.s),
                        const BudgetSpecialPill(),
                      ],
                    ],
                  ),
                ),
                if (hasBudget)
                  BudgetStatusPill(health: view.health)
                else
                  Text(
                    '未设置预算',
                    style: textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                const SizedBox(width: XpSpacing.xs),
                Icon(
                  Icons.chevron_right,
                  size: 20,
                  color: scheme.onSurfaceVariant.withValues(alpha: 0.5),
                ),
              ],
            ),
            if (hasBudget) ...[
              const SizedBox(height: XpSpacing.m),
              Row(
                children: [
                  Expanded(
                    child: _MonthMetric(
                      label: '已支出',
                      amount: view.spent,
                      bold: true,
                    ),
                  ),
                  const SizedBox(width: XpSpacing.m),
                  Expanded(
                    child: _MonthMetric(
                      label: remaining < 0 ? '已超支' : '剩余预算',
                      amount: remaining.abs(),
                      bold: true,
                      alignEnd: true,
                      color: remaining < 0
                          ? budgetHealthColor(context, view.health)
                          : scheme.onSurface,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: XpSpacing.m),
              BudgetProgressBar(
                usage: view.usage,
                health: view.health,
                height: 8,
              ),
              const SizedBox(height: XpSpacing.s),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '预算使用率 ${budgetPercentText(view.usage)}',
                      style: textTheme.bodySmall
                          ?.copyWith(color: scheme.onSurfaceVariant)
                          .tabular,
                    ),
                  ),
                  Text(
                    '预算 ${budgetMoneyText(view.budget)}',
                    style: textTheme.bodySmall
                        ?.copyWith(color: scheme.onSurfaceVariant)
                        .tabular,
                  ),
                ],
              ),
            ] else ...[
              const SizedBox(height: XpSpacing.s),
              Text(
                '该月未设置预算，历史月份的预算不会被后续修改回溯调整。',
                style: textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: XpSpacing.m),
              _MonthMetric(label: '已支出', amount: view.spent, bold: true),
            ],
          ],
        ),
      ),
    );
  }
}

class _MonthMetric extends StatelessWidget {
  const _MonthMetric({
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
