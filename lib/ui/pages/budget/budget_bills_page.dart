import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/amount.dart';
import '../../../core/utils/date_label.dart';
import '../../../data/database/app_database.dart';
import '../../../domain/budget/budget_period.dart';
import '../../../state/budget_providers.dart';
import '../../../state/providers.dart';
import '../../layout/xp_page_scaffold_mixin.dart';
import '../../tokens/design_tokens.dart';
import '../../widgets/bill_tile.dart';
import '../../widgets/xp_card.dart';
import '../../widgets/xp_empty_state.dart';
import '../../widgets/xp_list.dart';
import '../../widgets/xp_sheet.dart';
import '../../widgets/xp_skeleton.dart';
import '../../widgets/xp_snack.dart';
import '../bookkeeping_page.dart';
import '../home/home_bill_sections.dart';

/// 某个预算周期内的全部支出明细。
///
/// 布局对齐「资产 → 账户详情 → 流水记录」：按日分组卡 + BillTile，
/// 点击编辑、长按删除。
class BudgetBillsPage extends ConsumerStatefulWidget {
  const BudgetBillsPage({super.key, required this.scope, required this.anchor});

  final BudgetScope scope;
  final DateTime anchor;

  @override
  ConsumerState<BudgetBillsPage> createState() => _BudgetBillsPageState();
}

class _BudgetBillsPageState extends ConsumerState<BudgetBillsPage>
    with XpPageScaffold<BudgetBillsPage> {
  Future<void> _editBill(Bill bill) =>
      BookkeepingPage.push(context, bill: bill);

  Future<void> _deleteBill(Bill bill) async {
    final ok = await confirmXpDialog(
      context,
      title: '删除账单',
      content: '删除后余额与快照将同步回滚，确定删除？',
      confirmLabel: '删除',
      danger: true,
    );
    if (ok && mounted) {
      try {
        await ref.read(billServiceProvider).deleteBill(bill.id);
      } catch (e) {
        if (mounted) showXpSnack(context, '删除失败：$e', error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final anchor = widget.anchor;
    final detailAsync = ref.watch(budgetDetailProvider((widget.scope, anchor)));

    return buildXpScaffold(
      appBar: AppBar(title: const Text('周期账单')),
      body: detailAsync.when(
        loading: () => const Padding(
          padding: EdgeInsets.all(XpSpacing.l),
          child: XpSkeletonList(itemCount: 8),
        ),
        error: (e, _) => XpErrorState(
          title: '周期账单加载失败',
          message: '$e',
          actionLabel: '重试',
          onAction: () =>
              ref.invalidate(budgetDetailProvider((widget.scope, anchor))),
        ),
        data: (detail) {
          if (detail == null || detail.bills.isEmpty) {
            return const XpEmptyState(
              icon: Icons.receipt_long_outlined,
              title: '这个周期还没有支出',
              message: '记一笔支出后，这里会按日展示预算周期内的账单',
            );
          }
          final bills = [for (final item in detail.bills) item.bill];
          final refundTotals =
              ref.watch(refundTotalsProvider).valueOrNull ??
              const <String, int>{};
          final sections = buildHomeDaySections(bills, refundTotals);
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  XpSpacing.l,
                  XpSpacing.m,
                  XpSpacing.l,
                  XpSpacing.s,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        detail.view.period.label,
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
              ),
              Expanded(
                child: ListView.separated(
                  padding: EdgeInsets.fromLTRB(
                    XpSpacing.l,
                    0,
                    XpSpacing.l,
                    32 + MediaQuery.paddingOf(context).bottom,
                  ),
                  itemCount: sections.length,
                  separatorBuilder: (_, __) =>
                      const SizedBox(height: XpSpacing.m),
                  itemBuilder: (_, index) => _BudgetDayCard(
                    section: sections[index],
                    onTapBill: _editBill,
                    onLongPressBill: _deleteBill,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// 预算账单按日分组卡：日期 + 当日小计 + 账单行。
class _BudgetDayCard extends StatelessWidget {
  const _BudgetDayCard({
    required this.section,
    required this.onTapBill,
    required this.onLongPressBill,
  });

  final HomeDaySection section;
  final ValueChanged<Bill> onTapBill;
  final ValueChanged<Bill> onLongPressBill;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final parts = <String>[
      if (section.expense > 0) '支 ${_grouped(formatYuan(section.expense))}',
      if (section.income > 0) '收 ${_grouped(formatYuan(section.income))}',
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
                    formatDayLabel(section.day),
                    style: textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (parts.isNotEmpty)
                  Text(
                    parts.join(' · '),
                    style: textTheme.bodySmall
                        ?.copyWith(color: colorScheme.onSurfaceVariant)
                        .tabular,
                  ),
              ],
            ),
          ),
          for (var i = 0; i < section.bills.length; i++) ...[
            if (i > 0) const XpRowDivider(),
            BillTile(
              bill: section.bills[i],
              onTap: () => onTapBill(section.bills[i]),
              onLongPress: () => onLongPressBill(section.bills[i]),
            ),
          ],
        ],
      ),
    );
  }
}

/// "12345.60" → "12,345.60"（整数部分千分位，仅展示用）。
String _grouped(String raw) {
  final parts = raw.split('.');
  final digits = parts[0];
  final buf = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    buf.write(digits[i]);
    final remain = digits.length - 1 - i;
    if (remain > 0 && remain % 3 == 0) buf.write(',');
  }
  return parts.length > 1 ? '${buf.toString()}.${parts[1]}' : buf.toString();
}
