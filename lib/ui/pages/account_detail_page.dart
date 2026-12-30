import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/amount.dart';
import '../../core/utils/app_colors.dart';
import '../../data/database/app_database.dart';
import '../../state/providers.dart';
import '../layout/xp_page_scaffold_mixin.dart';
import '../tokens/design_tokens.dart';
import '../widgets/account_bill_filter.dart';
import '../widgets/adjust_sheet.dart';
import '../widgets/app_icon.dart';
import '../widgets/bill_tile.dart';
import '../widgets/historical_snapshot_sheet.dart';
import '../widgets/snapshot_tile.dart';
import '../widgets/xp_button.dart';
import '../widgets/xp_card.dart';
import '../widgets/xp_empty_state.dart';
import '../widgets/xp_hidden_amount.dart';
import '../widgets/xp_list.dart';
import '../widgets/xp_sheet.dart';
import '../widgets/xp_skeleton.dart';
import '../widgets/xp_snack.dart';
import 'account_bills_page.dart';
import 'account_form_page.dart';
import 'account_snapshots_page.dart';
import 'bookkeeping_page.dart';

/// 账户详情：顶部账户 Hero（余额大金额 tabular）→ 调账/快照入口 →
/// 流水（watchPage 按账户过滤，drift watch 响应式）→ 历史快照。
class AccountDetailPage extends ConsumerStatefulWidget {
  const AccountDetailPage({super.key, required this.account});

  final Account account;

  @override
  ConsumerState<AccountDetailPage> createState() => _AccountDetailPageState();
}

class _AccountDetailPageState extends ConsumerState<AccountDetailPage>
    with XpPageScaffold<AccountDetailPage> {
  final TextEditingController _billSearchCtrl = TextEditingController();
  String _billQuery = '';
  String? _billCategoryId;

  @override
  void dispose() {
    _billSearchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // 响应式取最新账户状态（调账后自动刷新）
    final accounts = ref.watch(accountsProvider).value ?? const <Account>[];
    final current =
        accounts.where((a) => a.id == widget.account.id).firstOrNull ??
        widget.account;
    final snapshots = ref.watch(snapshotsProvider).value ?? const [];
    // 最近的在前：默认预览只取前 10 条，完整页也按时间倒序展示。
    final accountSnaps = [
      for (final s in snapshots)
        if (s.accountId == current.id) s,
    ]..sort((a, b) => b.timestamp.compareTo(a.timestamp));
    // 该账户流水（时间倒序；含转账双账户侧；watch 响应式）
    final billsAsync = ref.watch(accountBillsProvider(current.id));
    final categories =
        ref.watch(categoriesProvider).valueOrNull ?? const <Category>[];
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final color = hexToColor(current.color);

    return buildXpScaffold(
      appBar: AppBar(
        title: Text(current.name),
        actions: [
          IconButton(
            tooltip: '编辑',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => AccountFormPage.push(context, account: current),
          ),
          IconButton(
            tooltip: '删除',
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _confirmDelete(context, ref),
          ),
        ],
      ),
      // 转场期间只渲染骨架：流水逐行建 widget（可能成百上千行），首帧
      // 全量构建会撞上 push 转场动画抢帧；completed 后首次构建真实内容
      // （基类 buildBody 门，等价于 if (!xpPushSettled) 短路）。
      buildBody: (_) => _buildBody(
        context,
        current: current,
        colorScheme: colorScheme,
        textTheme: textTheme,
        color: color,
        billsAsync: billsAsync,
        accountSnaps: accountSnaps,
        categories: categories,
      ),
    );
  }

  /// 正文：账户 Hero + 操作入口 + 流水（懒列表）+ 历史快照（懒列表）。
  ///
  /// 流水/快照列表用 [ListView.builder] 懒构建：只构建可见行，避免
  /// 全量 Column 在每帧 rebuild（Provider 刷新/主题切换）时 O(n) 重建。
  Widget _buildBody(
    BuildContext context, {
    required Account current,
    required ColorScheme colorScheme,
    required TextTheme textTheme,
    required Color color,
    required AsyncValue<List<Bill>> billsAsync,
    required List<BalanceSnapshot> accountSnaps,
    required List<Category> categories,
  }) {
    final balanceStyle = textTheme.headlineSmall
        ?.copyWith(fontWeight: FontWeight.w700)
        .tabular;
    final previewSnaps = accountSnaps.length > 10
        ? accountSnaps.sublist(0, 10)
        : accountSnaps;
    final snapshotShowMore = accountSnaps.length > 10;
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        XpSpacing.l,
        XpSpacing.xs,
        XpSpacing.l,
        32,
      ),
      children: [
        // ── 账户 Hero 卡 ──
        XpCard(
          padding: const EdgeInsets.all(XpSpacing.xl),
          child: Row(
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: color.withValues(alpha: 0.15),
                foregroundColor: color,
                child: AppIcon(name: current.icon, size: 26),
              ),
              const SizedBox(width: XpSpacing.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(current.name, style: textTheme.titleMedium),
                    const SizedBox(height: 2),
                    Text(
                      '初始 ${formatYuan(current.initialBalance)}'
                      ' · ${_categoryLabel(current.category)}',
                      style: textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              XpHiddenAmount(
                amountKey: current.id,
                masked: current.hideAmount,
                style: balanceStyle,
                alignment: AlignmentDirectional.centerEnd,
                child: Text(
                  '¥${formatYuan(current.currentBalance)}',
                  style: balanceStyle,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: XpSpacing.m),
        // ── 操作入口 ──
        Row(
          children: [
            Expanded(
              child: FilledButton.tonalIcon(
                onPressed: () => AdjustSheet.show(context, current),
                icon: const AppIcon(icon: Icons.tune),
                label: const Text('调账'),
              ),
            ),
            const SizedBox(width: XpSpacing.s),
            Expanded(
              child: XpButton(
                onPressed: () => HistoricalSnapshotSheet.show(context, current),
                leading: const AppIcon(icon: Icons.history, size: 18),
                child: const Text('添加历史快照'),
              ),
            ),
          ],
        ),
        const SizedBox(height: XpSpacing.l),
        // ── 流水 ──
        Text(
          '流水',
          style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: XpSpacing.xs),
        billsAsync.when(
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(vertical: XpSpacing.s),
            child: XpSkeletonList(itemCount: 3),
          ),
          error: (e, _) => Padding(
            padding: const EdgeInsets.symmetric(vertical: XpSpacing.l),
            child: XpErrorState(
              title: '流水加载失败',
              message: '$e',
              actionLabel: '重试',
              onAction: () => ref.invalidate(accountBillsProvider(current.id)),
            ),
          ),
          data: (bills) {
            if (bills.isEmpty) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: XpSpacing.l),
                child: XpEmptyState(
                  icon: Icons.receipt_long_outlined,
                  title: '该账户还没有流水',
                  message: '记一笔并选择此账户后，这里会展示账单明细',
                ),
              );
            }
            final topCategories = accountBillTopCategories(bills, categories);
            final filtered = filterAccountBills(
              bills,
              query: _billQuery,
              categoryId: _billCategoryId,
              categories: categories,
            );
            final preview = filtered.length > 10
                ? filtered.sublist(0, 10)
                : filtered;
            // 只要账户总流水超过 10 条，就保留完整流水页入口；当前筛选后
            // 不足 10 条时用户仍可进完整页调整条件或看全部结果。
            final showMore = bills.length > 10;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AccountBillFilterBar(
                  searchController: _billSearchCtrl,
                  categories: topCategories,
                  selectedCategoryId: _billCategoryId,
                  onQueryChanged: (value) => setState(() => _billQuery = value),
                  onCategoryChanged: (value) =>
                      setState(() => _billCategoryId = value),
                ),
                const SizedBox(height: XpSpacing.s),
                if (filtered.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: XpSpacing.l),
                    child: XpEmptyState(
                      icon: Icons.search_off,
                      title: '没有符合条件的流水',
                      message: '换个关键词，或试试其他分类',
                      actionLabel: '清除筛选',
                      onAction: _clearBillFilters,
                    ),
                  )
                else
                  XpCard(
                    padding: EdgeInsets.zero,
                    clipBehavior: Clip.antiAlias,
                    child: ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: preview.length + (showMore ? 1 : 0),
                      itemBuilder: (context, i) {
                        final isMore = showMore && i == preview.length;
                        return Column(
                          children: [
                            if (i > 0) const XpRowDivider(),
                            if (isMore)
                              _ViewMoreRow(
                                label: '查看更多（共 ${bills.length} 笔）',
                                onTap: () => _openBills(current),
                              )
                            else
                              BillTile(
                                bill: preview[i],
                                onTap: () => _editBill(preview[i]),
                                onLongPress: () => _deleteBill(preview[i]),
                              ),
                          ],
                        );
                      },
                    ),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: XpSpacing.l),
        // ── 历史快照 ──
        Text(
          '历史快照（${accountSnaps.length}）',
          style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: XpSpacing.xs),
        if (accountSnaps.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: XpSpacing.m),
            child: XpEmptyState(
              icon: Icons.bookmark_outline,
              title: '暂无快照',
              message: '记账或调账后，这里会记录余额变动轨迹',
            ),
          )
        else
          XpCard(
            padding: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: previewSnaps.length + (snapshotShowMore ? 1 : 0),
              itemBuilder: (context, i) {
                final isMore = snapshotShowMore && i == previewSnaps.length;
                return Column(
                  children: [
                    if (i > 0) const XpRowDivider(),
                    if (isMore)
                      _ViewMoreRow(
                        label: '查看更多（共 ${accountSnaps.length} 条）',
                        onTap: () => _openSnapshots(current),
                      )
                    else
                      SnapshotTile(snap: previewSnaps[i]),
                  ],
                );
              },
            ),
          ),
      ],
    );
  }

  void _editBill(Bill bill) => BookkeepingPage.push(context, bill: bill);

  void _clearBillFilters() {
    _billSearchCtrl.clear();
    setState(() {
      _billQuery = '';
      _billCategoryId = null;
    });
  }

  Future<void> _openBills(Account account) async {
    await Navigator.of(context).push(
      XpRoute(
        builder: (_) => AccountBillsPage(
          account: account,
          initialQuery: _billQuery,
          initialCategoryId: _billCategoryId,
        ),
      ),
    );
  }

  Future<void> _openSnapshots(Account account) async {
    await Navigator.of(
      context,
    ).push(XpRoute(builder: (_) => AccountSnapshotsPage(account: account)));
  }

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

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final ok = await confirmXpDialog(
      context,
      title: '删除账户',
      content: '确定删除「${widget.account.name}」？有账单关联的账户将被拒绝删除。',
      confirmLabel: '删除',
      danger: true,
    );
    if (!ok) return;
    try {
      await ref.read(accountServiceProvider).deleteAccount(widget.account.id);
      if (context.mounted) Navigator.pop(context);
    } catch (e) {
      if (context.mounted) {
        showXpSnack(
          context,
          '$e'.replaceFirst('ValidationException: ', ''),
          error: true,
        );
      }
    }
  }

  static String _categoryLabel(String category) => switch (category) {
    'fund' => '资金',
    'record' => '记录',
    'debt' => '债务',
    _ => category,
  };
}

/// 列表卡末尾的「查看更多」行：居中主色文字 + 右箭头。
class _ViewMoreRow extends StatelessWidget {
  const _ViewMoreRow({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    return InkWell(
      onTap: onTap,
      child: SizedBox(
        height: 48,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              label,
              style: theme.textTheme.labelLarge?.copyWith(
                color: primary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(width: 2),
            Icon(Icons.chevron_right, size: 18, color: primary),
          ],
        ),
      ),
    );
  }
}
