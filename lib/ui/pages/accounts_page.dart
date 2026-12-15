import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/enums.dart';
import '../../core/utils/amount.dart';
import '../../core/utils/app_colors.dart';
import '../../data/database/app_database.dart';
import '../../domain/services/trend_service.dart';
import '../../state/amount_privacy_provider.dart';
import '../../state/providers.dart';
import '../../state/theme_provider.dart';
import '../layout/xp_page_scaffold_mixin.dart';
import '../tokens/currency_meta.dart';
import '../tokens/design_tokens.dart';
import '../widgets/app_icon.dart';
import '../widgets/xp_card.dart';
import '../widgets/xp_list.dart';
import '../widgets/xp_stagger_in.dart';
import '../widgets/xp_empty_state.dart';
import '../widgets/xp_hidden_amount.dart';
import '../widgets/xp_skeleton.dart';
import 'account_detail_page.dart';
import 'account_form_page.dart';
import 'account_manage_page.dart';
import 'trend_page.dart';

/// 资产页：总资产 Hero（大金额 + 迷你趋势）→ 资产趋势入口 → 三类账户分组卡。
///
/// 口径与 totalAssetsProvider 一致（fund 恒计入；debt/record 仅
/// includeInAssets 时计入）；迷你趋势与趋势页共用算法五。
class AccountsPage extends ConsumerStatefulWidget {
  const AccountsPage({super.key});

  @override
  ConsumerState<AccountsPage> createState() => _AccountsPageState();
}

class _AccountsPageState extends ConsumerState<AccountsPage>
    with XpPageScaffold<AccountsPage> {
  @override
  Widget build(BuildContext context) {
    // 首次挂载（切 tab 进来）只渲染骨架（xpFirstSettled 首帧门，仅首个
    // 未挂载帧生效）：总资产卡/趋势卡/账户分组卡首帧全量构建会抢转场帧，
    // 且卡片磨砂在未就绪图层上 readback 会闪灰黑，首帧后自动重建真实内容。
    if (!xpFirstSettled) {
      return buildXpScaffold(
        appBar: AppBar(title: const Text('资产')),
        body: const XpSkeletonPage(),
      );
    }
    final accountsAsync = ref.watch(accountsProvider);
    final total = ref.watch(totalAssetsProvider).value ?? 0;
    final snapsAsync = ref.watch(snapshotsProvider);
    final textTheme = Theme.of(context).textTheme;
    final appBar = AppBar(
      title: const Text('资产'),
      actions: [
        IconButton(
          tooltip: '账户管理',
          icon: const AppIcon(icon: Icons.manage_accounts_outlined),
          onPressed: () => Navigator.push(
            context,
            XpRoute(builder: (_) => const AccountManagePage()),
          ),
        ),
        IconButton(
          tooltip: '新建账户',
          icon: const Icon(Icons.add),
          onPressed: () => AccountFormPage.push(context),
        ),
      ],
    );
    // 磨砂穿透：滚动内容从磨砂栏后穿过，栏内模糊可见。
    final bleedTop = ref.watch(frostedGlassProvider).barsOn
        ? xpFrostedBleedTop(context, appBar)
        : 0.0;

    return buildXpScaffold(
      appBar: appBar,
      frostedBleed: true,
      // 整页骨架：仅「无旧数据的首载」呈现；刷新期保留旧值不算 loading
      loading: accountsAsync.isLoading && accountsAsync.value == null,
      body: accountsAsync.when(
        loading: () => const SizedBox.shrink(),
        error: (e, _) => XpErrorState(
          title: '资产加载失败',
          message: '$e',
          actionLabel: '重试',
          onAction: () => ref.invalidate(accountsProvider),
        ),
        data: (accounts) {
          final assetIds = accounts
              .where(
                (a) =>
                    a.enabled &&
                    (a.category == 'fund' ||
                        ((a.category == 'debt' || a.category == 'record') &&
                            a.includeInAssets)),
              )
              .map((a) => a.id)
              .toSet();

          final groups = <AccountCategory, List<Account>>{};
          for (final a in accounts) {
            groups
                .putIfAbsent(
                  AccountCategory.values.byName(a.category),
                  () => [],
                )
                .add(a);
          }
          final hasAny = groups.isNotEmpty;
          // stagger 组序计数器(Builder 回调闭包递增)
          var groupIndex = 0;

          return ListView(
            // 顶部穿透留白随内容滚出（可从磨砂栏后穿过）；底部留穿透
            // 导航栏的高度(extendBody 注入的 MediaQuery bottom)。
            // 顶部另加 10dp 空白：内容整体下移，与 AppBar 拉开一点距离。
            padding: EdgeInsets.fromLTRB(
              XpSpacing.l,
              bleedTop + 10,
              XpSpacing.l,
              32 + MediaQuery.paddingOf(context).bottom,
            ),
            children: [
              // ── 总资产 Hero ──
              _TotalAssetsHero(
                total: total,
                snaps: snapsAsync.value ?? const <BalanceSnapshot>[],
                assetIds: assetIds,
                accounts: accounts,
              ),
              const SizedBox(height: XpSpacing.m),
              // ── 资产趋势入口 ──
              XpCard(
                onTap: () => Navigator.push(
                  context,
                  XpRoute(builder: (_) => const TrendPage()),
                ),
                child: Row(
                  children: [
                    AppIcon(
                      icon: Icons.show_chart,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(width: XpSpacing.m),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('资产趋势', style: textTheme.titleSmall),
                          const SizedBox(height: 2),
                          Text(
                            '总资产曲线与期间统计',
                            style: textTheme.bodySmall?.copyWith(
                              color: textTheme.bodySmall?.color?.withValues(
                                alpha: 0.6,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.chevron_right,
                      color: textTheme.bodySmall?.color?.withValues(alpha: 0.5),
                    ),
                  ],
                ),
              ),
              if (!hasAny) ...[
                const SizedBox(height: XpSpacing.xl),
                const XpEmptyState(
                  icon: Icons.account_balance_wallet_outlined,
                  title: '还没有账户',
                  message: '点击右上角 + 创建第一个账户',
                ),
              ] else ...[
                for (final cat in AccountCategory.values)
                  if (groups.containsKey(cat)) ...[
                    _GroupHeader(label: _categoryTitle(cat)),
                    // 每组一张卡,组内账户行共享 ripple 裁剪;stagger 按组序淡入
                    Builder(
                      builder: (context) {
                        final idx = groupIndex++;
                        final card = XpListCard(
                          children: [
                            for (final account in groups[cat]!)
                              _AccountRow(account: account),
                          ],
                        );
                        return idx < 6
                            ? XpStaggerIn(index: idx, child: card)
                            : card;
                      },
                    ),
                  ],
              ],
            ],
          );
        },
      ),
    );
  }

  static String _categoryTitle(AccountCategory cat) => switch (cat) {
    AccountCategory.fund => '资金账户',
    AccountCategory.record => '记录账户',
    AccountCategory.debt => '债务账户',
  };
}

/// 总资产 Hero:标签 + Display 大金额(tabular) + 近 90 天迷你趋势线。
/// 口径与趋势页一致(算法五 + assetIds 过滤),无快照/单点时隐藏迷你图。
class _TotalAssetsHero extends StatelessWidget {
  const _TotalAssetsHero({
    required this.total,
    required this.snaps,
    required this.assetIds,
    required this.accounts,
  });

  final int total;
  final List<BalanceSnapshot> snaps;
  final Set<String> assetIds;
  final List<Account> accounts;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    // 总资产：任一账户开启金额隐藏时跟随打码（只在离开 App 后生效）。
    final totalHidden = accounts.any((a) => a.hideAmount);
    final totalStyle = textTheme.displayLarge
        ?.copyWith(fontWeight: FontWeight.w700)
        .tabular;
    final now = DateTime.now();
    final start = DateTime(
      now.year,
      now.month,
      now.day - 90,
    ).millisecondsSinceEpoch;
    final end =
        DateTime(now.year, now.month, now.day).millisecondsSinceEpoch +
        86400000;

    final points = aggregateTrendPoints(
      buildTrendPoints(
        snaps: snaps,
        assetIds: assetIds,
        accounts: accounts,
        start: start,
        end: end,
      ),
      TrendGranularity.week,
    );

    return XpCard(
      padding: const EdgeInsets.all(XpSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '总资产',
            style: textTheme.labelMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: XpSpacing.xs),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '¥',
                style: textTheme.headlineSmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: XpSpacing.xs),
              XpHiddenAmount(
                amountKey: kTotalAmountKey,
                masked: totalHidden,
                style: totalStyle,
                child: Text(formatYuan(total), style: totalStyle),
              ),
            ],
          ),
          if (points.length >= 2) ...[
            const SizedBox(height: XpSpacing.s),
            SizedBox(height: 56, child: _MiniTrend(points: points)),
          ],
        ],
      ),
    );
  }
}

/// 近 90 天迷你趋势线:无轴无 tooltip 的 sparkline,触感提示看趋势页。
class _MiniTrend extends StatelessWidget {
  const _MiniTrend({required this.points});

  final List<TrendPoint> points;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    final values = points.map((p) => p.value / 10000).toList();
    final minV = values.reduce((a, b) => a < b ? a : b);
    final maxV = values.reduce((a, b) => a > b ? a : b);

    return LineChart(
      LineChartData(
        minX: 0,
        maxX: (values.length - 1).toDouble(),
        minY: minV == maxV ? minV - 1 : minV,
        maxY: minV == maxV ? maxV + 1 : maxV,
        gridData: const FlGridData(show: false),
        titlesData: const FlTitlesData(show: false),
        borderData: FlBorderData(show: false),
        lineTouchData: const LineTouchData(enabled: false),
        lineBarsData: [
          LineChartBarData(
            spots: [
              for (var i = 0; i < values.length; i++)
                FlSpot(i.toDouble(), values[i]),
            ],
            isCurved: true,
            preventCurveOverShooting: true,
            color: color,
            barWidth: 2,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              color: color.withValues(alpha: 0.08),
            ),
          ),
        ],
      ),
    );
  }
}

/// 账户行:图标色块 + 名称/备注 + tabular 金额;点按进详情,打码时长按解除。
class _AccountRow extends ConsumerWidget {
  const _AccountRow({required this.account});

  final Account account;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final color = hexToColor(account.color);
    final amountStyle = textTheme.titleSmall
        ?.copyWith(
          fontWeight: FontWeight.w600,
          color: XpCurrencyMetaConfig.colorOf(account.currency),
        )
        .tabular;
    // 当前账户是否处于打码状态（总开关开启 + 该账户开了隐藏 + 还没被点开）。
    final hidden =
        ref.watch(amountsHiddenProvider) &&
        account.hideAmount &&
        !ref.watch(revealedAmountsProvider).contains(account.id);

    return InkWell(
      onTap: () => Navigator.push(
        context,
        XpRoute(builder: (_) => AccountDetailPage(account: account)),
      ),
      // 原来的长按调账入口已去掉：打码时长按整行解除打码，未打码时长按无动作。
      onLongPress: hidden
          ? () {
              final notifier = ref.read(revealedAmountsProvider.notifier);
              notifier.state = {...notifier.state, account.id};
            }
          : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: XpSpacing.l,
          vertical: XpSpacing.m,
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: color.withValues(alpha: 0.15),
              foregroundColor: color,
              child: AppIcon(name: account.icon, size: 20),
            ),
            const SizedBox(width: XpSpacing.m),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(account.name, style: textTheme.bodyLarge),
                  if (account.remark != null && account.remark!.isNotEmpty)
                    Text(
                      account.remark!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(
                        color: textTheme.bodySmall?.color?.withValues(
                          alpha: 0.6,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: XpSpacing.m),
            // 国家/地区旗帜 + 余额（按账户币种着色）
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  XpCurrencyMetaConfig.flagOf(account.currency),
                  style: textTheme.titleSmall,
                ),
                const SizedBox(width: XpSpacing.xs),
                XpHiddenAmount(
                  amountKey: account.id,
                  masked: account.hideAmount,
                  style: amountStyle,
                  alignment: AlignmentDirectional.centerEnd,
                  child: Text(
                    formatYuan(account.currentBalance),
                    style: amountStyle,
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

class _GroupHeader extends StatelessWidget {
  const _GroupHeader({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        XpSpacing.xs,
        XpSpacing.l,
        XpSpacing.xs,
        XpSpacing.s,
      ),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          label,
          style: Theme.of(
            context,
          ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}
