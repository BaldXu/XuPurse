import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/app_colors.dart';
import '../../../domain/recurring/recurring_rule_x.dart';
import '../../../domain/recurring/recurring_types.dart';
import '../../../data/database/app_database.dart';
import '../../../state/providers.dart';
import '../../../state/recurring_provider.dart';
import '../../layout/xp_page_scaffold_mixin.dart';
import '../../tokens/design_tokens.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/xp_card.dart';
import '../../widgets/xp_empty_state.dart';
import '../../widgets/xp_fab.dart';
import '../../widgets/xp_skeleton.dart';
import '../../widgets/xp_snack.dart';
import '../../widgets/xp_status_pill.dart';
import 'recurring_detail_page.dart';
import 'recurring_form_page.dart';
import 'recurring_shared.dart';

/// 周期记账规则列表：Hero 汇总 + 按状态分组 + 新建入口。
class RecurringPage extends ConsumerStatefulWidget {
  const RecurringPage({super.key});

  @override
  ConsumerState<RecurringPage> createState() => _RecurringPageState();
}

class _RecurringPageState extends ConsumerState<RecurringPage>
    with XpPageScaffold<RecurringPage> {
  @override
  Widget build(BuildContext context) {
    final rulesAsync = ref.watch(recurringRulesProvider);
    final accounts = ref.watch(accountsProvider).value ?? const <Account>[];
    final categories =
        ref.watch(categoriesProvider).value ?? const <Category>[];
    final executions =
        ref.watch(recurringExecutionsProvider).value ??
        const <RecurringExecution>[];

    return buildXpScaffold(
      appBar: AppBar(title: const Text('周期记账')),
      body: rulesAsync.when(
        loading: () => const XpSkeletonList(itemCount: 3),
        error: (e, _) => XpErrorState(
          title: '周期记账加载失败',
          message: '$e',
          actionLabel: '重试',
          onAction: () => ref.invalidate(recurringRulesProvider),
        ),
        data: (rules) => _body(rules, accounts, categories, executions),
      ),
      floatingActionButton: XpFab(
        onPressed: _create,
        icon: const Icon(Icons.add),
        label: const Text('新建周期记账'),
      ),
    );
  }

  Future<void> _create() async {
    final saved = await Navigator.of(
      context,
    ).push<bool>(XpRoute(builder: (_) => const RecurringFormPage()));
    if (saved == true && mounted) {
      showXpSnack(context, '已创建，到期的账单会自动生成');
    }
  }

  Widget _body(
    List<RecurringRule> rules,
    List<Account> accounts,
    List<Category> categories,
    List<RecurringExecution> executions,
  ) {
    if (rules.isEmpty) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(XpSpacing.l, 64, XpSpacing.l, 96),
        children: const [
          XpEmptyState(
            icon: Icons.event_repeat,
            title: '还没有周期记账',
            message: '房租、工资、定投这类固定收支，设置一次就会自动落账',
          ),
        ],
      );
    }

    final accountById = {for (final a in accounts) a.id: a};
    final categoryById = {for (final c in categories) c.id: c};
    final active = rules
        .where((r) => r.statusEnum == RecurringStatus.active)
        .toList();
    final paused = rules
        .where((r) => r.statusEnum == RecurringStatus.paused)
        .toList();
    final ended = rules
        .where((r) => r.statusEnum == RecurringStatus.ended)
        .toList();

    return ListView(
      padding: EdgeInsets.fromLTRB(
        XpSpacing.l,
        XpSpacing.s,
        XpSpacing.l,
        96 + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        _HeroCard(rules: rules, executions: executions),
        if (active.isNotEmpty) ...[
          RecurringSectionLabel('进行中', trailing: '${active.length}'),
          _ruleCard(active, accountById, categoryById),
        ],
        if (paused.isNotEmpty) ...[
          RecurringSectionLabel('已暂停', trailing: '${paused.length}'),
          _ruleCard(paused, accountById, categoryById),
        ],
        if (ended.isNotEmpty) ...[
          RecurringSectionLabel('已结束', trailing: '${ended.length}'),
          _ruleCard(ended, accountById, categoryById),
        ],
      ],
    );
  }

  Widget _ruleCard(
    List<RecurringRule> rules,
    Map<String, Account> accounts,
    Map<String, Category> categories,
  ) {
    final scheme = Theme.of(context).colorScheme;
    return XpCard(
      padding: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < rules.length; i++) ...[
            if (i > 0)
              Divider(
                height: 1,
                indent: 68,
                color: scheme.outlineVariant.withValues(alpha: 0.5),
              ),
            _RuleRow(
              rule: rules[i],
              category: categories[rules[i].categoryId],
              accountLabel: recurringAccountLabel(rules[i], accounts),
              onTap: () => _openDetail(rules[i]),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _openDetail(RecurringRule rule) async {
    await Navigator.of(
      context,
    ).push<void>(XpRoute(builder: (_) => RecurringDetailPage(ruleId: rule.id)));
  }
}

/// 顶部汇总：活跃规则、本月已生成、下次执行。
class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.rules, required this.executions});

  final List<RecurringRule> rules;
  final List<RecurringExecution> executions;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final active = rules.where((r) => r.statusEnum == RecurringStatus.active);
    final now = DateTime.now();
    final monthStart = DateTime(now.year, now.month).millisecondsSinceEpoch;
    final monthEnd = DateTime(now.year, now.month + 1).millisecondsSinceEpoch;
    final monthCount = executions
        .where(
          (e) =>
              e.generatedAt >= monthStart &&
              e.generatedAt < monthEnd &&
              e.isSuccess,
        )
        .length;
    DateTime? next;
    for (final rule in active) {
      final at = rule.nextRunDate;
      if (at == null) continue;
      if (next == null || at.isBefore(next)) next = at;
    }

    return XpCard(
      padding: const EdgeInsets.all(XpSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: ShapeDecoration(
                  color: scheme.primary.withValues(alpha: 0.12),
                  shape: XpShape.smooth(
                    borderRadius: BorderRadius.circular(XpRadius.m),
                  ),
                ),
                child: AppIcon(
                  icon: Icons.event_repeat,
                  size: 22,
                  color: scheme.primary,
                ),
              ),
              const SizedBox(width: XpSpacing.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('自动记账中', style: textTheme.titleMedium),
                    const SizedBox(height: 2),
                    Text(
                      active.isEmpty
                          ? '所有规则都已暂停或结束'
                          : '${active.length} 条规则会按时自动落账',
                      style: textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: XpSpacing.l),
          Row(
            children: [
              Expanded(
                child: _Metric(label: '本月已生成', value: '$monthCount 笔'),
              ),
              Container(
                width: 1,
                height: 32,
                color: scheme.outlineVariant.withValues(alpha: 0.5),
              ),
              Expanded(
                child: _Metric(
                  label: '下次执行',
                  value: next == null
                      ? '—'
                      : recurringDateTimeLabel(next, now: now),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: XpSpacing.m),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: textTheme.labelSmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _RuleRow extends StatelessWidget {
  const _RuleRow({
    required this.rule,
    required this.category,
    required this.accountLabel,
    required this.onTap,
  });

  final RecurringRule rule;
  final Category? category;
  final String accountLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final accent = rule.billType.name == 'transfer'
        ? scheme.primary
        : hexToColor(category?.color, fallback: scheme.primary);
    final title = rule.billType.name == 'transfer'
        ? '转账'
        : (category?.name ?? '未分类');
    final status = rule.statusEnum;
    final paused = status == RecurringStatus.paused;
    final ended = status == RecurringStatus.ended;
    final next = rule.nextRunDate;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          XpSpacing.l,
          XpSpacing.m + 2,
          XpSpacing.m,
          XpSpacing.m + 2,
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: ShapeDecoration(
                color: accent.withValues(alpha: 0.14),
                shape: XpShape.smooth(
                  borderRadius: BorderRadius.circular(XpRadius.m),
                ),
              ),
              child: AppIcon(
                name: category?.icon,
                icon: Icons.swap_horiz,
                size: 21,
                color: accent,
              ),
            ),
            const SizedBox(width: XpSpacing.m),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodyLarge,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    recurringScheduleLabel(rule),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    accountLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant.withValues(alpha: 0.8),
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
                  recurringAmountLabel(rule),
                  style: textTheme.titleSmall
                      ?.copyWith(
                        color: recurringAmountColor(rule),
                        fontWeight: FontWeight.w600,
                      )
                      .tabular,
                ),
                const SizedBox(height: 4),
                if (paused || ended)
                  XpStatusPill(
                    text: status.label,
                    color: ended
                        ? scheme.onSurfaceVariant
                        : XpSemanticColors.warning,
                  )
                else if (next != null)
                  Text(
                    '下次 ${recurringDayLabel(next)}',
                    style: textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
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
