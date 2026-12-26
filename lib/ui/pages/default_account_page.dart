import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/database/app_database.dart';
import '../../state/default_account_provider.dart';
import '../../state/providers.dart';
import '../layout/xp_page_scaffold_mixin.dart';
import '../widgets/xp_card.dart';
import '../widgets/xp_glass_menu.dart';
import '../widgets/xp_menu_options.dart';
import '../widgets/xp_param_row.dart';
import '../tokens/design_tokens.dart';

/// 默认账户设置页：新增明细时自动带出的支出 / 收入账户。
///
/// 未设置（「自动」）或所选账户已不在当前账本时，记账弹窗自行兜底一个账户。
class DefaultAccountPage extends ConsumerStatefulWidget {
  const DefaultAccountPage({super.key});

  @override
  ConsumerState<DefaultAccountPage> createState() => _DefaultAccountPageState();
}

class _DefaultAccountPageState extends ConsumerState<DefaultAccountPage>
    with XpPageScaffold<DefaultAccountPage> {
  @override
  Widget build(BuildContext context) {
    final accounts = ref.watch(accountsProvider).value ?? const <Account>[];
    final prefs = ref.watch(defaultAccountProvider);
    final expense = _resolve(accounts, prefs.expenseAccountId);
    final income = _resolve(accounts, prefs.incomeAccountId);

    return buildXpScaffold(
      appBar: AppBar(title: const Text('默认账户')),
      body: ListView(
        children: [
          Padding(
            padding: const EdgeInsets.all(XpSpacing.l),
            child: Text(
              '新增明细时自动带出的账户。选择「自动」时由 App 在可用账户中挑一个。',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: XpSpacing.l),
            child: XpCard(
              padding: EdgeInsets.zero,
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  XpGlassMenu<String?>(
                    selected: expense?.id,
                    semanticLabel: '默认支出账户：${expense?.name ?? '自动'}',
                    menuSemanticLabel: '选择默认支出账户',
                    trigger: XpParamRow(
                      leadingIcon: Icons.south_west,
                      label: '默认支出账户',
                      value: expense?.name ?? '自动',
                    ),
                    options: xpAccountMenuOptions(
                      accounts: accounts,
                      autoLabel: '自动',
                      autoSubtitle: '记账时自动选择一个账户',
                      showBalance: false,
                    ),
                    onSelected: (id) => ref
                        .read(defaultAccountProvider.notifier)
                        .setExpense(id),
                  ),
                  const XpParamDivider(),
                  XpGlassMenu<String?>(
                    selected: income?.id,
                    semanticLabel: '默认收入账户：${income?.name ?? '自动'}',
                    menuSemanticLabel: '选择默认收入账户',
                    trigger: XpParamRow(
                      leadingIcon: Icons.north_east,
                      label: '默认收入账户',
                      value: income?.name ?? '自动',
                    ),
                    options: xpAccountMenuOptions(
                      accounts: accounts,
                      autoLabel: '自动',
                      autoSubtitle: '记账时自动选择一个账户',
                      showBalance: false,
                    ),
                    onSelected: (id) =>
                        ref.read(defaultAccountProvider.notifier).setIncome(id),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 在可用账户中解析偏好 id；未设置或已失效返回 null。
  Account? _resolve(List<Account> accounts, String? id) {
    if (id == null) return null;
    for (final account in accounts) {
      if (account.id == id) return account;
    }
    return null;
  }
}
