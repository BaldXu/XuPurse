import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/amount.dart';
import '../../core/utils/date_label.dart';
import '../../data/database/app_database.dart';
import '../../state/providers.dart';
import '../layout/xp_page_scaffold_mixin.dart';
import '../tokens/design_tokens.dart';
import '../widgets/account_bill_filter.dart';
import '../widgets/account_context_line.dart';
import '../widgets/bill_tile.dart';
import '../widgets/xp_card.dart';
import '../widgets/xp_empty_state.dart';
import '../widgets/xp_list.dart';
import '../widgets/xp_sheet.dart';
import '../widgets/xp_skeleton.dart';
import '../widgets/xp_snack.dart';
import 'bookkeeping_page.dart';
import 'home/home_bill_sections.dart';

/// 某个账户的完整流水记录：搜索（备注/分类）+ 一级分类筛选 + 按日分组。
///
/// 从账户详情的「查看更多」进入；默认过滤条件可由详情页带入，保持上下文。
class AccountBillsPage extends ConsumerStatefulWidget {
  const AccountBillsPage({
    super.key,
    required this.account,
    this.initialQuery = '',
    this.initialCategoryId,
  });

  final Account account;
  final String initialQuery;
  final String? initialCategoryId;

  @override
  ConsumerState<AccountBillsPage> createState() => _AccountBillsPageState();
}

class _AccountBillsPageState extends ConsumerState<AccountBillsPage>
    with XpPageScaffold<AccountBillsPage> {
  late final TextEditingController _searchCtrl;
  late String _query;
  String? _categoryId;

  @override
  void initState() {
    super.initState();
    _query = widget.initialQuery;
    _searchCtrl = TextEditingController(text: _query);
    _categoryId = widget.initialCategoryId;
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _clearFilters() {
    _searchCtrl.clear();
    setState(() {
      _query = '';
      _categoryId = null;
    });
  }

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
    return buildXpScaffold(
      appBar: AppBar(title: const Text('流水记录')),
      buildBody: (context) {
        final billsAsync = ref.watch(accountBillsProvider(widget.account.id));
        final categories =
            ref.watch(categoriesProvider).valueOrNull ?? const <Category>[];
        final refundTotals =
            ref.watch(refundTotalsProvider).valueOrNull ??
            const <String, int>{};

        return billsAsync.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(XpSpacing.l),
            child: XpSkeletonList(itemCount: 8),
          ),
          error: (e, _) => XpErrorState(
            title: '流水加载失败',
            message: '$e',
            actionLabel: '重试',
            onAction: () =>
                ref.invalidate(accountBillsProvider(widget.account.id)),
          ),
          data: (bills) {
            if (bills.isEmpty) {
              return const XpEmptyState(
                icon: Icons.receipt_long_outlined,
                title: '该账户还没有流水',
                message: '记一笔并选择此账户后，这里会展示账单明细',
              );
            }
            final topCategories = accountBillTopCategories(bills, categories);
            final filtered = filterAccountBills(
              bills,
              query: _query,
              categoryId: _categoryId,
              categories: categories,
            );
            final sections = buildHomeDaySections(filtered, refundTotals);
            final filtering = _query.trim().isNotEmpty || _categoryId != null;
            final countLabel = filtering
                ? '${filtered.length} / ${bills.length} 笔'
                : '共 ${bills.length} 笔';
            return Column(
              children: [
                AccountContextLine(
                  account: widget.account,
                  trailingLabel: countLabel,
                ),
                AccountBillFilterBar(
                  searchController: _searchCtrl,
                  categories: topCategories,
                  selectedCategoryId: _categoryId,
                  onQueryChanged: (value) => setState(() => _query = value),
                  onCategoryChanged: (value) =>
                      setState(() => _categoryId = value),
                ),
                const SizedBox(height: XpSpacing.s),
                Expanded(
                  child: filtered.isEmpty
                      ? XpEmptyState(
                          icon: Icons.search_off,
                          title: '没有符合条件的流水',
                          message: '换个关键词，或试试其他分类',
                          actionLabel: '清除筛选',
                          onAction: _clearFilters,
                        )
                      : ListView.separated(
                          padding: EdgeInsets.fromLTRB(
                            XpSpacing.l,
                            0,
                            XpSpacing.l,
                            32 + MediaQuery.paddingOf(context).bottom,
                          ),
                          itemCount: sections.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: XpSpacing.m),
                          itemBuilder: (_, index) => _AccountDayCard(
                            section: sections[index],
                            onTapBill: _editBill,
                            onLongPressBill: _deleteBill,
                          ),
                        ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

/// 账户流水按日分组卡：日期 + 当日收支小计 + 账单行。
class _AccountDayCard extends StatelessWidget {
  const _AccountDayCard({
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
