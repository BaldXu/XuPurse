import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/database/app_database.dart';
import '../../../domain/budget/budget_models.dart';
import '../../../domain/budget/budget_period.dart';
import '../../../state/budget_providers.dart';
import '../../layout/xp_page_scaffold_mixin.dart';
import '../../tokens/design_tokens.dart';
import '../../tokens/xp_accents.dart';
import '../../widgets/xp_card.dart';
import '../../widgets/xp_empty_state.dart';
import '../../widgets/xp_list.dart';
import '../../widgets/xp_param_row.dart';
import '../../widgets/xp_skeleton.dart';
import '../help/budget_help_page.dart';
import 'budget_detail_page.dart';
import 'budget_edit_page.dart';
import 'budget_settings_page.dart';
import 'budget_shared.dart';

/// 预算管理首页：预算方案入口 + 配置入口。
class BudgetHomePage extends ConsumerStatefulWidget {
  const BudgetHomePage({super.key});

  @override
  ConsumerState<BudgetHomePage> createState() => _BudgetHomePageState();
}

class _BudgetHomePageState extends ConsumerState<BudgetHomePage>
    with XpPageScaffold<BudgetHomePage> {
  @override
  Widget build(BuildContext context) {
    final dataAsync = ref.watch(budgetPlanDataProvider);
    final now = DateTime.now();
    final anchor = DateTime(now.year, now.month, now.day);
    final monthAsync = ref.watch(
      budgetPeriodProvider((BudgetScope.month, anchor)),
    );

    return buildXpScaffold(
      appBar: AppBar(
        title: const Text('预算管理'),
        actions: [
          IconButton(
            tooltip: '预算管理说明',
            icon: const Icon(Icons.info_outline),
            onPressed: () => Navigator.of(
              context,
            ).push(XpRoute<void>(builder: (_) => const BudgetHelpPage())),
          ),
        ],
      ),
      body: dataAsync.when(
        loading: () => const XpSkeletonList(itemCount: 4),
        error: (e, _) => XpErrorState(
          title: '预算加载失败',
          message: '$e',
          actionLabel: '重试',
          onAction: () => ref.invalidate(budgetPlanDataProvider),
        ),
        data: (data) {
          if (data == null) return _emptyState();
          final view = monthAsync.valueOrNull;
          if (view == null) {
            if (monthAsync.hasError) {
              return XpErrorState(
                title: '预算加载失败',
                message: '${monthAsync.error}',
                actionLabel: '重试',
                onAction: () => ref.invalidate(
                  budgetPeriodProvider((BudgetScope.month, anchor)),
                ),
              );
            }
            return const XpSkeletonList(itemCount: 4);
          }
          final weekBudget = data.weekBudget(
            BudgetPeriod.of(BudgetScope.week, anchor).start,
          );
          final yearBudget = data.yearBudget(now.year);
          return _content(data, view, weekBudget, yearBudget);
        },
      ),
    );
  }

  Widget _emptyState() {
    return Center(
      child: XpEmptyState(
        icon: Icons.savings_outlined,
        title: '还没有月度预算',
        message: '设定一个月度生活预算，随时看到花了多少、还剩多少。',
        actionLabel: '创建月度预算',
        onAction: () => openBudgetEditPage(context, data: null),
      ),
    );
  }

  Widget _content(
    BudgetPlanData data,
    BudgetPeriodView view,
    int weekBudget,
    int yearBudget,
  ) {
    final now = DateTime.now();
    final scheme = Theme.of(context).colorScheme;
    final specialsCount = data.specials.length;
    final allocationCount = view.categories.length;
    final monthLabel = '${now.year}年${now.month}月';

    return ListView(
      padding: EdgeInsets.fromLTRB(
        XpSpacing.l,
        XpSpacing.m,
        XpSpacing.l,
        32 + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        _BudgetEntryCard(
          plan: data.plan,
          view: view,
          monthLabel: monthLabel,
          weekBudget: weekBudget,
          yearBudget: yearBudget,
          onTap: () => _openDetail(BudgetScope.month),
        ),
        const SizedBox(height: XpSpacing.xl),
        Text(
          '预算配置',
          style: Theme.of(
            context,
          ).textTheme.titleSmall?.copyWith(color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: XpSpacing.s),
        XpListCard(
          children: [
            XpParamRow(
              label: '预算与分类分配',
              subtitle:
                  '默认月预算 ${budgetMoneyText(data.latestDefaultAmount)} · '
                  '$allocationCount 个分类',
              leadingIcon: Icons.tune,
              accent: XpAccent.budget,
              onTap: () => _openEdit(data),
            ),
            XpParamRow(
              label: '特殊月份',
              subtitle: specialsCount == 0
                  ? '春节、旅行等特殊月份可单独调整'
                  : '已设置 $specialsCount 个特殊月份',
              leadingIcon: Icons.event_outlined,
              accent: XpAccent.recurring,
              onTap: () => _push(const SpecialMonthsPage()),
            ),
            XpParamRow(
              label: '预算提醒',
              subtitle: '即将耗尽 ${data.plan.nearThreshold}% · 已超支 100%',
              leadingIcon: Icons.notifications_none,
              accent: XpAccent.reminder,
              onTap: () => _push(const BudgetSettingsPage()),
            ),
            XpParamRow(
              label: '历史预算配置',
              subtitle: '已保留 ${data.configs.length} 个默认预算版本',
              leadingIcon: Icons.history,
              accent: XpAccent.annualReport,
              onTap: () => _push(const BudgetHistoryPage()),
            ),
          ],
        ),
        const SizedBox(height: XpSpacing.l),
        Text(
          '周预算与年度预算均由月度预算自动推算，不支持单独设置。',
          style: Theme.of(
            context,
          ).textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
        ),
      ],
    );
  }

  Future<void> _openEdit(BudgetPlanData data) async {
    await openBudgetEditPage(context, data: data);
  }

  void _openDetail(BudgetScope scope) {
    Navigator.of(context).push(
      XpRoute<void>(builder: (_) => BudgetDetailPage(initialScope: scope)),
    );
  }

  Future<void> _push(Widget page) {
    return Navigator.of(context).push(XpRoute<void>(builder: (_) => page));
  }
}

class _BudgetEntryCard extends StatelessWidget {
  const _BudgetEntryCard({
    required this.plan,
    required this.view,
    required this.monthLabel,
    required this.weekBudget,
    required this.yearBudget,
    required this.onTap,
  });

  final BudgetPlan plan;
  final BudgetPeriodView view;
  final String monthLabel;
  final int weekBudget;
  final int yearBudget;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final healthColor = budgetHealthColor(context, view.health);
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
                  child: Text(
                    plan.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: XpSpacing.s),
                BudgetStatusPill(health: view.health),
              ],
            ),
            const SizedBox(height: 2),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '$monthLabel · 月度预算',
                    style: textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
                if (view.includesSpecial) const BudgetSpecialPill(),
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
                        '本月预算',
                        style: textTheme.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 2),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          budgetMoneyText(view.budget),
                          style: textTheme.headlineSmall
                              ?.copyWith(fontWeight: FontWeight.w700)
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
                      '已支出',
                      style: textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      budgetMoneyText(view.spent),
                      style: textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w600)
                          .tabular,
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: XpSpacing.m),
            _RemainingRow(remaining: remaining, healthColor: healthColor),
            const SizedBox(height: XpSpacing.s),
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
                  '本月剩余 ${view.daysLeft} 天',
                  style: textTheme.bodySmall
                      ?.copyWith(color: scheme.onSurfaceVariant)
                      .tabular,
                ),
              ],
            ),
            const SizedBox(height: XpSpacing.m),
            XpRowDivider(inset: 0, color: xpDividerColor(scheme)),
            const SizedBox(height: XpSpacing.m),
            Row(
              children: [
                Expanded(
                  child: _MiniBudget(
                    label: '本周预算',
                    amount: weekBudget,
                    hint: '自动推算',
                  ),
                ),
                const SizedBox(width: XpSpacing.l),
                Expanded(
                  child: _MiniBudget(
                    label: '本年度预算',
                    amount: yearBudget,
                    hint: '只算已设月份',
                    alignEnd: true,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _RemainingRow extends StatelessWidget {
  const _RemainingRow({required this.remaining, required this.healthColor});

  final int remaining;
  final Color healthColor;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final over = remaining < 0;
    return Row(
      children: [
        Text(
          over ? '已超支' : '剩余预算',
          style: textTheme.labelMedium?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
        const Spacer(),
        Text(
          budgetMoneyText(remaining.abs()),
          style: textTheme.titleMedium
              ?.copyWith(
                fontWeight: FontWeight.w700,
                color: over ? healthColor : scheme.onSurface,
              )
              .tabular,
        ),
      ],
    );
  }
}

class _MiniBudget extends StatelessWidget {
  const _MiniBudget({
    required this.label,
    required this.amount,
    required this.hint,
    this.alignEnd = false,
  });

  final String label;
  final int amount;
  final String hint;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final cross = alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start;
    final align = alignEnd ? TextAlign.end : TextAlign.start;
    return Column(
      crossAxisAlignment: cross,
      children: [
        Text(
          label,
          textAlign: align,
          style: textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 2),
        Text(
          budgetMoneyText(amount),
          textAlign: align,
          style: textTheme.bodyLarge
              ?.copyWith(fontWeight: FontWeight.w600)
              .tabular,
        ),
        Text(
          hint,
          textAlign: align,
          style: textTheme.labelSmall?.copyWith(
            color: scheme.onSurfaceVariant.withValues(alpha: 0.8),
          ),
        ),
      ],
    );
  }
}
