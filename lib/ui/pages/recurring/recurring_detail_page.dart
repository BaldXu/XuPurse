import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/enums.dart';
import '../../../core/utils/app_colors.dart';
import '../../../core/utils/money_display.dart';
import '../../../data/database/app_database.dart';
import '../../../domain/recurring/recurrence.dart';
import '../../../domain/recurring/recurring_rule_x.dart';
import '../../../domain/recurring/recurring_types.dart';
import '../../../state/providers.dart';
import '../../../state/recurring_provider.dart';
import '../../layout/xp_page_scaffold_mixin.dart';
import '../../tokens/design_tokens.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/xp_card.dart';
import '../../widgets/xp_empty_state.dart';
import '../../widgets/xp_sheet.dart';
import '../../widgets/xp_skeleton.dart';
import '../../widgets/xp_snack.dart';
import '../../widgets/xp_status_pill.dart';
import '../bookkeeping_page.dart';
import 'recurring_form_page.dart';
import 'recurring_shared.dart';

/// 单条周期规则的详情：摘要、未来计划、执行历史与启停/删除。
class RecurringDetailPage extends ConsumerStatefulWidget {
  const RecurringDetailPage({super.key, required this.ruleId});

  final String ruleId;

  @override
  ConsumerState<RecurringDetailPage> createState() =>
      _RecurringDetailPageState();
}

class _RecurringDetailPageState extends ConsumerState<RecurringDetailPage>
    with XpPageScaffold<RecurringDetailPage> {
  @override
  Widget build(BuildContext context) {
    final ruleAsync = ref.watch(recurringRuleProvider(widget.ruleId));
    final accounts = ref.watch(accountsProvider).value ?? const <Account>[];
    final categories =
        ref.watch(categoriesProvider).value ?? const <Category>[];

    return buildXpScaffold(
      appBar: AppBar(
        title: const Text('周期记账'),
        actions: [
          if (ruleAsync.value != null)
            IconButton(
              tooltip: '编辑规则',
              onPressed: () => _edit(ruleAsync.value!),
              icon: const Icon(Icons.edit_outlined),
            ),
        ],
      ),
      body: ruleAsync.when(
        loading: () => const XpSkeletonList(itemCount: 3),
        error: (e, _) => XpErrorState(
          title: '规则加载失败',
          message: '$e',
          actionLabel: '重试',
          onAction: () => ref.invalidate(recurringRuleProvider(widget.ruleId)),
        ),
        data: (rule) {
          if (rule == null) {
            return const Center(
              child: XpEmptyState(
                icon: Icons.event_busy,
                title: '规则已删除',
                message: '历史账单与执行记录仍然保留',
              ),
            );
          }
          final executions =
              ref.watch(recurringRuleExecutionsProvider(rule.id)).value ??
              const <RecurringExecution>[];
          return _Body(
            rule: rule,
            accountById: {for (final a in accounts) a.id: a},
            categoryById: {for (final c in categories) c.id: c},
            executions: executions,
          );
        },
      ),
    );
  }

  Future<void> _edit(RecurringRule rule) async {
    await Navigator.of(
      context,
    ).push<bool>(XpRoute(builder: (_) => RecurringFormPage(rule: rule)));
  }
}

class _Body extends ConsumerStatefulWidget {
  const _Body({
    required this.rule,
    required this.accountById,
    required this.categoryById,
    required this.executions,
  });

  final RecurringRule rule;
  final Map<String, Account> accountById;
  final Map<String, Category> categoryById;
  final List<RecurringExecution> executions;

  @override
  ConsumerState<_Body> createState() => _BodyState();
}

class _BodyState extends ConsumerState<_Body> {
  @override
  Widget build(BuildContext context) {
    final rule = widget.rule;
    final category = widget.categoryById[rule.categoryId];
    final status = rule.statusEnum;
    final preview = rule.specOf.upcoming(
      DateTime.now(),
      start: rule.startAtDate,
      end: rule.endAtDate,
      count: kRecurringPreviewCount,
    );

    return ListView(
      padding: EdgeInsets.fromLTRB(
        XpSpacing.l,
        XpSpacing.s,
        XpSpacing.l,
        32 + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        _HeaderCard(
          rule: rule,
          category: category,
          accountLabel: recurringAccountLabel(rule, widget.accountById),
        ),
        const RecurringSectionLabel('规则设置'),
        XpCard(
          padding: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              _InfoRow(label: '周期', value: rule.specOf.describe()),
              _divider(context),
              _InfoRow(label: '执行时间', value: rule.timeLabel),
              _divider(context),
              _InfoRow(
                label: '账户',
                value: recurringAccountLabel(rule, widget.accountById),
              ),
              _divider(context),
              _InfoRow(label: '开始日期', value: _fullDate(rule.startAtDate)),
              _divider(context),
              _InfoRow(
                label: '结束日期',
                value: rule.endAtDate == null
                    ? '不结束'
                    : _fullDate(rule.endAtDate!),
              ),
              if (rule.comment?.isNotEmpty == true) ...[
                _divider(context),
                _InfoRow(label: '备注', value: rule.comment!),
              ],
            ],
          ),
        ),
        if (status != RecurringStatus.ended) ...[
          const RecurringSectionLabel('接下来'),
          XpCard(
            padding: const EdgeInsets.all(XpSpacing.l),
            child: preview.isEmpty
                ? Text(
                    '没有更多可执行日期',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  )
                : Column(
                    children: [
                      for (final d in preview)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 3),
                          child: Row(
                            children: [
                              Text(
                                _fullDate(d),
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                              const SizedBox(width: XpSpacing.s),
                              Text(
                                weekdayLabel(d.weekday),
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onSurfaceVariant,
                                    ),
                              ),
                              const Spacer(),
                              Text(
                                rule.timeLabel,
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
                    ],
                  ),
          ),
        ],
        const RecurringSectionLabel('执行历史'),
        if (widget.executions.isEmpty)
          XpCard(
            padding: const EdgeInsets.all(XpSpacing.l),
            child: Text(
              '还没有执行记录。到期或补记后会出现在这里。',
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
                for (var i = 0; i < widget.executions.length; i++) ...[
                  if (i > 0) _divider(context),
                  _ExecutionRow(execution: widget.executions[i]),
                ],
              ],
            ),
          ),
        const SizedBox(height: XpSpacing.xl),
        if (status != RecurringStatus.ended)
          FilledButton.tonal(
            onPressed: () => _togglePause(status),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
            ),
            child: Text(status == RecurringStatus.paused ? '恢复自动记账' : '暂停自动记账'),
          ),
        const SizedBox(height: XpSpacing.s),
        TextButton(
          onPressed: _delete,
          style: TextButton.styleFrom(
            foregroundColor: Theme.of(context).colorScheme.error,
            minimumSize: const Size.fromHeight(44),
          ),
          child: const Text('删除规则'),
        ),
        const SizedBox(height: XpSpacing.s),
        Text(
          '删除规则不会删除已生成的账单；暂停期间的日期不会补记。',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Future<void> _togglePause(RecurringStatus status) async {
    final paused = status != RecurringStatus.paused;
    await ref
        .read(recurringControllerProvider)
        .setPaused(widget.rule.id, paused);
    if (!mounted) return;
    showXpSnack(context, paused ? '已暂停，之后不会自动生成' : '已恢复自动记账');
  }

  Future<void> _delete() async {
    final ok = await confirmXpDialog(
      context,
      title: '删除这条周期记账？',
      content: '已生成的账单与执行记录会保留，之后的日期不再自动生成。',
      confirmLabel: '删除',
      danger: true,
    );
    if (!ok || !mounted) return;
    await ref.read(recurringControllerProvider).deleteRule(widget.rule.id);
    if (!mounted) return;
    showXpSnack(context, '规则已删除');
    Navigator.of(context).pop();
  }

  Widget _divider(BuildContext context) => Divider(
    height: 1,
    indent: XpSpacing.l,
    color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.5),
  );

  static String _fullDate(DateTime d) => '${d.year}年${d.month}月${d.day}日';
}

class _HeaderCard extends StatelessWidget {
  const _HeaderCard({
    required this.rule,
    required this.category,
    required this.accountLabel,
  });

  final RecurringRule rule;
  final Category? category;
  final String accountLabel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final title = rule.billType == BillType.transfer
        ? '转账'
        : (category?.name ?? '未分类');
    final accent = rule.billType == BillType.transfer
        ? scheme.primary
        : hexToColor(category?.color, fallback: scheme.primary);
    final status = rule.statusEnum;

    return XpCard(
      padding: const EdgeInsets.all(XpSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: ShapeDecoration(
                  color: accent.withValues(alpha: 0.14),
                  shape: XpShape.smooth(
                    borderRadius: BorderRadius.circular(XpRadius.m),
                  ),
                ),
                child: AppIcon(
                  name: category?.icon,
                  icon: Icons.swap_horiz,
                  size: 22,
                  color: accent,
                ),
              ),
              const SizedBox(width: XpSpacing.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: textTheme.titleMedium),
                    const SizedBox(height: 2),
                    Text(
                      rule.specOf.describe(),
                      style: textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              XpStatusPill(
                text: status.label,
                color: switch (status) {
                  RecurringStatus.active => XpSemanticColors.income,
                  RecurringStatus.paused => XpSemanticColors.warning,
                  RecurringStatus.ended => scheme.onSurfaceVariant,
                },
              ),
            ],
          ),
          const SizedBox(height: XpSpacing.l),
          Text(
            recurringAmountLabel(rule),
            style: textTheme.headlineSmall
                ?.copyWith(
                  color: recurringAmountColor(rule),
                  fontWeight: FontWeight.w700,
                )
                .tabular,
          ),
          const SizedBox(height: 4),
          Text(
            accountLabel,
            style: textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          if (rule.lastError?.isNotEmpty == true) ...[
            const SizedBox(height: XpSpacing.s),
            Text(
              '上次失败：${rule.lastError}',
              style: textTheme.bodySmall?.copyWith(color: scheme.error),
            ),
          ],
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: XpSpacing.l,
        vertical: XpSpacing.m + 2,
      ),
      child: Row(
        children: [
          Text(label, style: textTheme.bodyLarge),
          const Spacer(),
          Flexible(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ExecutionRow extends ConsumerWidget {
  const _ExecutionRow({required this.execution});

  final RecurringExecution execution;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final status = execution.statusEnum;
    final settled = execution.settledCurrencyCode == null
        ? formatMoney(execution.amount, execution.currencyCode)
        : formatMoney(execution.settledAmount, execution.settledCurrencyCode!);
    final date = execution.scheduledDate;
    final subtitle = [
      '${date.year}年${date.month}月${date.day}日',
      if (execution.isBackfill) '补记',
      if (status == RecurringExecutionStatus.reverted) '已撤销',
      if (status == RecurringExecutionStatus.failed) '执行失败',
    ].join(' · ');

    return InkWell(
      onTap: execution.billId == null
          ? null
          : () => _openBill(context, ref, execution.billId!),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: XpSpacing.l,
          vertical: XpSpacing.m,
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    execution.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodyLarge?.copyWith(
                      color: status == RecurringExecutionStatus.reverted
                          ? scheme.onSurfaceVariant
                          : null,
                      decoration: status == RecurringExecutionStatus.reverted
                          ? TextDecoration.lineThrough
                          : null,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: XpSpacing.s),
            Text(
              settled,
              style: textTheme.titleSmall
                  ?.copyWith(
                    color: status == RecurringExecutionStatus.ok
                        ? _typeColor(execution.type)
                        : scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  )
                  .tabular,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openBill(
    BuildContext context,
    WidgetRef ref,
    String billId,
  ) async {
    final bill = await ref.read(billRepoProvider).getById(billId);
    if (!context.mounted) return;
    if (bill == null) {
      showXpSnack(context, '关联明细已删除');
      return;
    }
    await BookkeepingPage.push(context, bill: bill);
  }
}

Color _typeColor(String type) => switch (type) {
  'expense' => XpSemanticColors.expense,
  'income' => XpSemanticColors.income,
  _ => XpSemanticColors.transfer,
};
