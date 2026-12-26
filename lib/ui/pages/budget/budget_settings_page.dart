import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/database/app_database.dart';
import '../../../domain/budget/budget_models.dart';
import '../../../state/budget_providers.dart';
import '../../../state/providers.dart';
import '../../layout/xp_page_scaffold_mixin.dart';
import '../../tokens/design_tokens.dart';
import '../../tokens/xp_accents.dart';
import '../../widgets/xp_card.dart';
import '../../widgets/xp_empty_state.dart';
import '../../widgets/xp_fab.dart';
import '../../widgets/xp_list.dart';
import '../../widgets/xp_param_row.dart';
import '../../widgets/xp_sheet.dart';
import '../../widgets/xp_skeleton.dart';
import '../../widgets/xp_snack.dart';
import '../../widgets/xp_switch.dart';
import 'budget_edit_page.dart';
import 'budget_shared.dart';

/// 预算设置：默认月预算 / 分类分配 / 特殊月份 / 提醒开关 / 历史配置。
class BudgetSettingsPage extends ConsumerStatefulWidget {
  const BudgetSettingsPage({super.key});

  @override
  ConsumerState<BudgetSettingsPage> createState() => _BudgetSettingsPageState();
}

class _BudgetSettingsPageState extends ConsumerState<BudgetSettingsPage>
    with XpPageScaffold<BudgetSettingsPage> {
  /// 阈值滑块拖动中的本地预览值（松手才写库）。
  int? _nearDraft;

  @override
  Widget build(BuildContext context) {
    final dataAsync = ref.watch(budgetPlanDataProvider);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return buildXpScaffold(
      appBar: AppBar(title: const Text('预算设置')),
      body: dataAsync.when(
        loading: () => const XpSkeletonList(itemCount: 4),
        error: (e, _) => XpErrorState(
          title: '加载失败',
          message: '$e',
          actionLabel: '重试',
          onAction: () => ref.invalidate(budgetPlanDataProvider),
        ),
        data: (data) {
          if (data == null) {
            return Center(
              child: XpEmptyState(
                icon: Icons.savings_outlined,
                title: '还没有预算方案',
                message: '先创建一个月度预算，再回来调整配置。',
                actionLabel: '创建月度预算',
                onAction: () => openBudgetEditPage(context, data: null),
              ),
            );
          }
          final plan = data.plan;
          final nearThreshold = (_nearDraft ?? plan.nearThreshold).clamp(
            50,
            95,
          );
          final latest = budgetMoneyText(data.latestDefaultAmount);
          return ListView(
            padding: EdgeInsets.fromLTRB(
              XpSpacing.l,
              XpSpacing.m,
              XpSpacing.l,
              32 + MediaQuery.paddingOf(context).bottom,
            ),
            children: [
              Text(
                '预算配置',
                style: textTheme.titleSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: XpSpacing.s),
              XpListCard(
                children: [
                  XpParamRow(
                    label: '默认月预算与分类分配',
                    subtitle: '当前 $latest · 修改从本月生效，不影响过去月份',
                    leadingIcon: Icons.tune,
                    accent: XpAccent.budget,
                    onTap: () => openBudgetEditPage(context, data: data),
                  ),
                  XpParamRow(
                    label: '特殊月份',
                    subtitle: data.specials.isEmpty
                        ? '为春节、旅行等特殊月份单独设预算'
                        : '已设置 ${data.specials.length} 个特殊月份',
                    leadingIcon: Icons.event_outlined,
                    accent: XpAccent.recurring,
                    onTap: () => Navigator.of(context).push(
                      XpRoute<void>(builder: (_) => const SpecialMonthsPage()),
                    ),
                  ),
                  XpParamRow(
                    label: '历史预算配置',
                    subtitle: '保留了 ${data.configs.length} 个默认预算版本',
                    leadingIcon: Icons.history,
                    accent: XpAccent.annualReport,
                    onTap: () => Navigator.of(context).push(
                      XpRoute<void>(builder: (_) => const BudgetHistoryPage()),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: XpSpacing.xl),
              Text(
                '预算提醒',
                style: textTheme.titleSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: XpSpacing.s),
              XpListCard(
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      XpParamRow(
                        label: '即将耗尽提醒',
                        subtitle: plan.remindNear
                            ? '预算使用率首次达到 $nearThreshold% 时提醒'
                            : '已关闭',
                        showChevron: false,
                        valueWidget: XpSwitch(
                          value: plan.remindNear,
                          semanticLabel: '即将耗尽提醒',
                          onChanged: (v) => _setPrefs(near: v),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          XpSpacing.l,
                          0,
                          XpSpacing.l,
                          XpSpacing.m,
                        ),
                        child: Column(
                          children: [
                            SliderTheme(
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
                                value: nearThreshold.toDouble(),
                                min: 50,
                                max: 95,
                                divisions: 45,
                                label: '$nearThreshold%',
                                onChanged: (v) =>
                                    setState(() => _nearDraft = v.round()),
                                onChangeEnd: (v) =>
                                    _setPrefs(nearThreshold: v.round()),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: XpSpacing.xs,
                              ),
                              child: Row(
                                children: [
                                  Text(
                                    '50%',
                                    style: textTheme.labelSmall?.copyWith(
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                  const Spacer(),
                                  Text(
                                    '$nearThreshold%',
                                    style: textTheme.labelMedium
                                        ?.copyWith(
                                          fontWeight: FontWeight.w600,
                                          color: scheme.primary,
                                        )
                                        .tabular,
                                  ),
                                  const Spacer(),
                                  Text(
                                    '95%',
                                    style: textTheme.labelSmall?.copyWith(
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  XpParamRow(
                    label: '超支提醒',
                    subtitle: '使用率首次达到 100% 时提醒',
                    showChevron: false,
                    valueWidget: XpSwitch(
                      value: plan.remindOver,
                      semanticLabel: '超支提醒',
                      onChanged: (v) => _setPrefs(over: v),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: XpSpacing.s),
              Text(
                '提醒只进入动态中心，不影响预算统计。同一预算对象、同一周期、'
                '同一级别只提醒一次；关闭提醒后不再触发，重新开启后恢复。',
                style: textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _setPrefs({bool? near, int? nearThreshold, bool? over}) async {
    final data = ref.read(budgetPlanDataProvider).valueOrNull;
    if (data == null) return;
    await ref
        .read(budgetServiceProvider)
        .setReminderPrefs(
          planId: data.plan.id,
          near: near,
          nearThreshold: nearThreshold,
          over: over,
        );
  }
}

/// 特殊月份列表：添加、编辑、删除；未设置的月份自动跟随默认月预算。
class SpecialMonthsPage extends ConsumerStatefulWidget {
  const SpecialMonthsPage({super.key});

  @override
  ConsumerState<SpecialMonthsPage> createState() => _SpecialMonthsPageState();
}

class _SpecialMonthsPageState extends ConsumerState<SpecialMonthsPage>
    with XpPageScaffold<SpecialMonthsPage> {
  @override
  Widget build(BuildContext context) {
    final dataAsync = ref.watch(budgetPlanDataProvider);
    return buildXpScaffold(
      appBar: AppBar(title: const Text('特殊月份')),
      floatingActionButton: XpFab(
        onPressed: _add,
        icon: const Icon(Icons.add),
        label: const Text('添加月份'),
      ),
      body: dataAsync.when(
        loading: () => const XpSkeletonList(itemCount: 4),
        error: (e, _) => XpErrorState(
          title: '加载失败',
          message: '$e',
          actionLabel: '重试',
          onAction: () => ref.invalidate(budgetPlanDataProvider),
        ),
        data: (data) {
          if (data == null) {
            return const Center(
              child: XpEmptyState(icon: Icons.event_outlined, title: '还没有预算方案'),
            );
          }
          final specials = [...data.specials]
            ..sort((a, b) {
              final y = a.year.compareTo(b.year);
              return y != 0 ? y : a.month.compareTo(b.month);
            });
          if (specials.isEmpty) {
            return Center(
              child: XpEmptyState(
                icon: Icons.event_outlined,
                title: '还没有特殊月份',
                message: '比如春节、国庆旅行、生日月份，可以单独调整预算。',
                actionLabel: '添加特殊月份',
                onAction: _add,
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
            itemCount: specials.length,
            separatorBuilder: (_, __) => const SizedBox(height: XpSpacing.m),
            itemBuilder: (context, i) {
              final s = specials[i];
              final monthRules = data.allocationsOf(s.id);
              return XpCard(
                padding: EdgeInsets.zero,
                clipBehavior: Clip.antiAlias,
                onTap: () => _edit(this.context, data, s),
                child: Padding(
                  padding: const EdgeInsets.all(XpSpacing.l),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: ShapeDecoration(
                          color: XpSemanticColors.warning.withValues(
                            alpha: 0.12,
                          ),
                          shape: XpShape.smooth(
                            borderRadius: BorderRadius.circular(XpRadius.s),
                          ),
                        ),
                        child: const Icon(
                          Icons.event_outlined,
                          size: 20,
                          color: XpSemanticColors.warning,
                        ),
                      ),
                      const SizedBox(width: XpSpacing.m),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  '${s.year}年${s.month}月',
                                  style: Theme.of(context).textTheme.titleMedium
                                      ?.copyWith(fontWeight: FontWeight.w600),
                                ),
                                const SizedBox(width: XpSpacing.s),
                                const BudgetSpecialPill(),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '预算 ${budgetMoneyText(s.amount)}'
                              '${monthRules.isEmpty ? '' : ' · ${monthRules.length} 个分类'}',
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onSurfaceVariant,
                                  )
                                  .tabular,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: '删除特殊月份',
                        icon: Icon(
                          Icons.delete_outline,
                          color: Theme.of(context).colorScheme.error,
                        ),
                        onPressed: () => _delete(data, s),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _add() async {
    final data = ref.read(budgetPlanDataProvider).valueOrNull;
    if (data == null) return;
    final now = DateTime.now();
    final picked = await showXpMonthPicker(
      context: context,
      initialMonth: DateTime(now.year, now.month + 1),
      firstMonth: DateTime(now.year, now.month),
      lastMonth: DateTime(now.year + 3, 12),
      helpText: '选择特殊预算月份',
      saveText: '确定',
    );
    if (picked == null || !mounted) return;
    await openBudgetEditPage(
      context,
      data: data,
      request: BudgetEditRequest.special(
        year: picked.year,
        month: picked.month,
      ),
    );
  }

  Future<void> _edit(
    BuildContext context,
    BudgetPlanData data,
    BudgetMonth month,
  ) async {
    await openBudgetEditPage(
      context,
      data: data,
      request: BudgetEditRequest.special(
        year: month.year,
        month: month.month,
        special: month,
      ),
    );
  }

  Future<void> _delete(BudgetPlanData data, BudgetMonth month) async {
    final ok = await confirmXpDialog(
      context,
      title: '删除特殊月份？',
      content: '${month.year}年${month.month}月 将恢复使用默认月预算，已发生的账单不受影响。',
      confirmLabel: '删除',
      danger: true,
    );
    if (!ok || !mounted) return;
    await ref
        .read(budgetServiceProvider)
        .deleteSpecialMonth(
          planId: data.plan.id,
          year: month.year,
          month: month.month,
        );
    if (mounted) showXpSnack(context, '已恢复默认月预算');
  }
}

/// 历史预算配置：默认预算的生效版本（含各版本的分类分配）。
class BudgetHistoryPage extends ConsumerStatefulWidget {
  const BudgetHistoryPage({super.key});

  @override
  ConsumerState<BudgetHistoryPage> createState() => _BudgetHistoryPageState();
}

class _BudgetHistoryPageState extends ConsumerState<BudgetHistoryPage>
    with XpPageScaffold<BudgetHistoryPage> {
  @override
  Widget build(BuildContext context) {
    final dataAsync = ref.watch(budgetPlanDataProvider);
    final categories =
        ref.watch(categoriesProvider).valueOrNull ?? const <Category>[];
    final categoryById = {for (final c in categories) c.id: c};
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return buildXpScaffold(
      appBar: AppBar(title: const Text('历史预算配置')),
      body: dataAsync.when(
        loading: () => const XpSkeletonList(itemCount: 4),
        error: (e, _) => XpErrorState(
          title: '加载失败',
          message: '$e',
          actionLabel: '重试',
          onAction: () => ref.invalidate(budgetPlanDataProvider),
        ),
        data: (data) {
          if (data == null) {
            return const Center(
              child: XpEmptyState(icon: Icons.history, title: '还没有预算方案'),
            );
          }
          final configs = [...data.configs]
            ..sort((a, b) {
              final y = b.effectiveYear.compareTo(a.effectiveYear);
              return y != 0 ? y : b.effectiveMonth.compareTo(a.effectiveMonth);
            });
          if (configs.isEmpty) {
            return const Center(
              child: XpEmptyState(
                icon: Icons.history,
                title: '还没有历史版本',
                message: '修改默认月预算后会留下版本记录，过去月份的配置不会被改写。',
              ),
            );
          }
          final latestId = configs.first.id;
          return ListView(
            padding: EdgeInsets.fromLTRB(
              XpSpacing.l,
              XpSpacing.m,
              XpSpacing.l,
              32 + MediaQuery.paddingOf(context).bottom,
            ),
            children: [
              Text(
                '修改默认月预算只从生效月份开始生效，过往月份仍保留当时的额度和分类分配。',
                style: textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: XpSpacing.m),
              for (final c in configs) ...[
                _HistoryCard(
                  config: c,
                  current: c.id == latestId,
                  allocations: data.allocationsOf(c.id),
                  categoryById: categoryById,
                ),
                const SizedBox(height: XpSpacing.m),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({
    required this.config,
    required this.current,
    required this.allocations,
    required this.categoryById,
  });

  final BudgetConfig config;
  final bool current;
  final List<BudgetAllocation> allocations;
  final Map<String, Category> categoryById;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final allocated = allocations.fold<int>(0, (s, a) => s + a.amount);
    final unallocated = config.amount - allocated;
    return XpCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${config.effectiveYear}年${config.effectiveMonth}月起生效',
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (current)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: XpSpacing.s,
                    vertical: 2,
                  ),
                  decoration: ShapeDecoration(
                    color: scheme.primary.withValues(alpha: 0.12),
                    shape: XpShape.smooth(
                      borderRadius: BorderRadius.circular(XpRadius.pill),
                    ),
                  ),
                  child: Text(
                    '当前生效',
                    style: textTheme.labelSmall?.copyWith(
                      color: scheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: XpSpacing.s),
          Text(
            '月预算 ${budgetMoneyText(config.amount)}'
            '${unallocated > 0 ? ' · 未分配 ${budgetMoneyText(unallocated)}' : ''}',
            style: textTheme.bodyMedium
                ?.copyWith(fontWeight: FontWeight.w600)
                .tabular,
          ),
          if (allocations.isNotEmpty) ...[
            const SizedBox(height: XpSpacing.s),
            for (final a in allocations)
              Padding(
                padding: const EdgeInsets.only(top: XpSpacing.xs),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        categoryById[a.categoryId]?.name ?? '已删除分类',
                        style: textTheme.bodySmall,
                      ),
                    ),
                    Text(
                      budgetMoneyText(a.amount),
                      style: textTheme.bodySmall
                          ?.copyWith(color: scheme.onSurfaceVariant)
                          .tabular,
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}
