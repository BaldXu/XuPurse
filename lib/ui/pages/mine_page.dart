import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/book_stats_repository.dart';
import '../../state/activity_provider.dart';
import '../../state/providers.dart';
import '../../state/theme_provider.dart';
import '../../state/update_provider.dart';
import '../../state/user_profile_provider.dart';
import '../layout/xp_page_scaffold_mixin.dart';
import '../tokens/design_tokens.dart';
import '../widgets/app_icon.dart';
import '../widgets/xp_card.dart';
import '../widgets/xp_feature_grid.dart';
import '../widgets/xp_skeleton.dart';
import '../widgets/xp_snack.dart';
import '../widgets/xp_status_pill.dart';
import '../widgets/xp_user_avatar.dart';
import 'about_page.dart';
import 'activity_center_page.dart';
import 'ai_settings_page.dart';
import 'all_features_page.dart';
import 'auto_capture_page.dart';
import 'bill_lists_page.dart';
import 'book_manage_page.dart';
import 'budget_manage_page.dart';
import 'category_manage_page.dart';
import 'currency_settings_page.dart';
import 'data_manage_page.dart';
import 'help/help_index_page.dart';
import 'ledger_manage_page.dart';
import 'preference_page.dart';
import 'recurring/recurring_page.dart';
import 'report/report_list_page.dart';
import 'report/report_providers.dart';
import 'tag_manage_page.dart';
import 'theme_settings_page.dart';
import 'user_profile_page.dart';

/// 我的页，四个区域：
///
/// 1. 用户卡（专属样式，仅展示）：用户名 / 头像 / 坚持记账天数 / 账单条数；
/// 2. 功能宫格：账本、分类、标签、汇率、预算、业务记录、消费清单、报告汇总；
/// 3. 设置卡：主题外观 / 数据管理 / AI 设置 / 偏好设置；
/// 4. 应用信息卡（专属样式）：应用信息 / 说明。
///
/// 分类原则：**处理或查看业务对象的进功能区**（含分类、标签、汇率这类
/// 直接决定数据口径的配置），**只影响外观/操作习惯的进设置区**。
class MinePage extends ConsumerStatefulWidget {
  const MinePage({super.key});

  @override
  ConsumerState<MinePage> createState() => _MinePageState();
}

class _MinePageState extends ConsumerState<MinePage>
    with XpPageScaffold<MinePage> {
  @override
  Widget build(BuildContext context) {
    // 首次挂载（切 tab 进来）只渲染骨架（xpFirstSettled 首帧门，仅首个
    // 未挂载帧生效）：用户卡/设置分组卡含磨砂，首帧全量构建会抢转场帧且
    // 磨砂在未就绪图层上 readback 闪灰黑，首帧后自动重建真实内容。
    if (!xpFirstSettled) {
      return buildXpScaffold(
        appBar: AppBar(title: const Text('我的')),
        body: const XpSkeletonPage(),
      );
    }
    final stats = ref.watch(userStatsProvider).value ?? const UserStats.empty();
    final update = ref.watch(updateProvider);
    final reportUnlocked =
        ref.watch(reportGateProvider).value?.unlocked ?? false;
    final appBar = AppBar(title: const Text('我的'));
    // 磨砂穿透：滚动内容从磨砂栏后穿过，栏内模糊可见。
    final bleedTop = ref.watch(frostedGlassProvider).barsOn
        ? xpFrostedBleedTop(context, appBar)
        : 0.0;
    final features = _features(reportUnlocked);

    return buildXpScaffold(
      appBar: appBar,
      frostedBleed: true,
      body: ListView(
        // 顶部穿透留白随内容滚出（可从磨砂栏后穿过）；底部留穿透
        // 导航栏的高度(extendBody 注入的 MediaQuery bottom)。
        padding: EdgeInsets.fromLTRB(
          XpSpacing.l,
          bleedTop + 10,
          XpSpacing.l,
          32 + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          // ── 区 1：用户卡（仅展示，点头像进用户设置；本卡不加分组标题） ──
          _ProfileCard(stats: stats),
          const SizedBox(height: XpSpacing.l),

          // ── 区 1.5：动态中心（消息通知 / 待处理 / 数据动态统一入口） ──
          _ActivityCard(),
          const SizedBox(height: XpSpacing.l),

          // ── 区 2：功能宫格 ──
          const _SectionLabel('功能'),
          XpCard(
            padding: const EdgeInsets.symmetric(
              horizontal: XpSpacing.xs,
              vertical: XpSpacing.xs,
            ),
            clipBehavior: Clip.antiAlias,
            child: XpFeatureGrid(
              items: features,
              onMore: () => _push(AllFeaturesPage(items: features)),
            ),
          ),
          const SizedBox(height: XpSpacing.l),

          // ── 区 3：设置 ──
          const _SectionLabel('设置'),
          XpCard(
            padding: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                _Entry(
                  icon: Icons.palette_outlined,
                  title: '主题外观',
                  subtitle: '主题、图标风格、磨砂与转场',
                  onTap: () => _push(const ThemeSettingsPage()),
                ),
                _EntryDivider(),
                _Entry(
                  icon: Icons.folder_open_outlined,
                  title: '数据管理',
                  subtitle: '第三方导入、备份与恢复',
                  onTap: () => _push(const DataManagePage()),
                ),
                _EntryDivider(),
                _Entry(
                  icon: Icons.smart_toy_outlined,
                  title: 'AI 设置',
                  subtitle: '接入 AI 助手分析财务数据',
                  onTap: () => _push(const AiSettingsPage()),
                ),
                _EntryDivider(),
                _Entry(
                  icon: Icons.tune,
                  title: '偏好设置',
                  subtitle: '默认账户、键盘震动、旋转与位置',
                  onTap: () => _push(const PreferencePage()),
                ),
              ],
            ),
          ),
          const SizedBox(height: XpSpacing.l),

          // ── 区 4：应用信息 ──
          const _SectionLabel('关于'),
          _AppInfoCard(update: update),
        ],
      ),
    );
  }

  /// 功能区（与「全部功能」页共用同一份数据）。
  ///
  /// 宫格一屏最多 8 格，超过 8 个时第 8 格换成「更多」（见 XpFeatureGrid），
  /// 因此**前 7 个是高优先级入口**，其余的自动落到「更多功能」页。
  /// 报告汇总不满足门槛时也常驻（置灰），避免宫格格数随数据增长跳动。
  List<XpFeatureItem> _features(bool reportUnlocked) => [
    XpFeatureItem(
      title: '账本管理',
      icon: Icons.menu_book_outlined,
      onTap: () => _push(const BookManagePage()),
    ),
    XpFeatureItem(
      title: '周期记账',
      icon: Icons.event_repeat,
      onTap: () => _push(const RecurringPage()),
    ),
    XpFeatureItem(
      title: '分类管理',
      icon: Icons.category_outlined,
      onTap: () => _push(const CategoryManagePage()),
    ),
    XpFeatureItem(
      title: '标签管理',
      icon: Icons.label_outline,
      onTap: () => _push(const TagManagePage()),
    ),
    // 自动记账还在打磨期：release 包不暴露入口，只在 debug/profile 里可见。
    if (!kReleaseMode)
      XpFeatureItem(
        title: '自动记账',
        icon: Icons.auto_mode,
        onTap: () => _push(const AutoCapturePage()),
      ),
    XpFeatureItem(
      title: '消费清单',
      icon: Icons.receipt_long_outlined,
      onTap: () => _push(const BillListsPage()),
    ),
    XpFeatureItem(
      title: '报告汇总',
      icon: Icons.insights_outlined,
      enabled: reportUnlocked,
      onTap: () {
        if (!reportUnlocked) {
          showXpSnack(context, '记账满 10 条、跨度超过一周后解锁');
          return;
        }
        _push(const ReportListPage());
      },
    ),
    // 以下收进「更多功能」：功能会继续变多，低优先级入口往后放。
    XpFeatureItem(
      title: '汇率设置',
      icon: Icons.currency_exchange,
      onTap: () => _push(const CurrencySettingsPage()),
    ),
    XpFeatureItem(
      title: '预算管理',
      icon: Icons.savings_outlined,
      onTap: () => _push(const BudgetManagePage()),
    ),
    XpFeatureItem(
      title: '业务记录',
      icon: Icons.handshake_outlined,
      onTap: () => _push(const LedgerManagePage()),
    ),
  ];

  void _push(Widget page) {
    Navigator.of(context).push(XpRoute(builder: (_) => page));
  }
}

/// 动态中心入口卡：消息通知 / 待处理事项 / 数据动态。
///
/// 右侧胶囊表达「有没有」：未读（红）/ 待办（橙），两者都有就都显示，
/// 都没有就不显示（不显示数量，用户定）。底部导航红点负责「有新信息」，
/// 本卡负责「详细状态」。
class _ActivityCard extends ConsumerWidget {
  const _ActivityCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final hasUnread = ref.watch(
      activityUnreadCountProvider.select((count) => count > 0),
    );
    final hasPending = ref.watch(
      activityPendingCountProvider.select((count) => count > 0),
    );

    return XpCard(
      padding: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(
          context,
        ).push(XpRoute(builder: (_) => const ActivityCenterPage())),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: XpSpacing.l,
            vertical: XpSpacing.m + 2,
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: ShapeDecoration(
                  color: scheme.primary.withValues(alpha: 0.12),
                  shape: XpShape.smooth(
                    borderRadius: BorderRadius.circular(XpRadius.s),
                  ),
                ),
                child: AppIcon(
                  icon: Icons.inbox_outlined,
                  size: 20,
                  color: scheme.primary,
                ),
              ),
              const SizedBox(width: XpSpacing.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('动态中心', style: textTheme.bodyLarge),
                    const SizedBox(height: 1),
                    Text(
                      '消息通知、待处理事项与数据动态',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (hasUnread) ...[
                XpStatusPill.unread(),
                const SizedBox(width: XpSpacing.xs),
              ],
              if (hasPending) ...[
                XpStatusPill.pending(),
                const SizedBox(width: XpSpacing.xs),
              ],
              Icon(
                Icons.chevron_right,
                size: 20,
                color: scheme.onSurfaceVariant.withValues(alpha: 0.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 区 1 用户卡：横向居中的身份 + 累计记账天数/条数（纯展示）。
class _ProfileCard extends ConsumerWidget {
  const _ProfileCard({required this.stats});

  final UserStats stats;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final profile = ref.watch(userProfileProvider);

    return XpCard(
      padding: const EdgeInsets.symmetric(
        horizontal: XpSpacing.xl,
        vertical: XpSpacing.xl,
      ),
      child: Column(
        children: [
          Text(
            profile.displayName,
            style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: XpSpacing.m),
          XpUserAvatar(
            onTap: () => Navigator.of(
              context,
            ).push(XpRoute(builder: (_) => const UserProfilePage())),
          ),
          const SizedBox(height: XpSpacing.m),
          Text(
            '坚持记账的第 ${stats.keepDays} 天',
            style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: XpSpacing.xs),
          Text(
            '已记录 ${stats.billCount} 条账单',
            style: textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

/// 区 4 应用信息卡：应用信息 / 说明两行。
class _AppInfoCard extends StatelessWidget {
  const _AppInfoCard({required this.update});

  final UpdateState update;

  @override
  Widget build(BuildContext context) {
    final newVersion = update.release?.displayVersion;

    return XpCard(
      padding: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          _Entry(
            icon: Icons.info_outline,
            title: '应用信息',
            subtitle: update.hasUpdate && newVersion != null
                ? '发现新版本 $newVersion'
                : '版本与更新说明',
            trailing: update.hasUpdate ? const _NewBadge() : null,
            onTap: () => Navigator.of(
              context,
            ).push(XpRoute(builder: (_) => const AboutPage())),
          ),
          _EntryDivider(),
          _Entry(
            icon: Icons.menu_book_outlined,
            title: '说明',
            subtitle: '定位、AI 等使用说明',
            onTap: () => Navigator.of(
              context,
            ).push(XpRoute(builder: (_) => const HelpIndexPage())),
          ),
        ],
      ),
    );
  }
}

/// 分组小标题（卡片左上角外侧，用户卡不参与）。
class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        XpSpacing.xs,
        0,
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

/// 行间分隔线（从图标文字处缩进）。
class _EntryDivider extends StatelessWidget {
  const _EntryDivider();

  @override
  Widget build(BuildContext context) {
    return Divider(
      height: 1,
      indent: 60,
      color: Theme.of(
        context,
      ).colorScheme.outlineVariant.withValues(alpha: 0.5),
    );
  }
}

/// 设置入口行:图标色块 + 标题/副标题 + chevron。
class _Entry extends StatelessWidget {
  const _Entry({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  /// 右侧额外元素（如「有新版本」的 NEW 角标），显示在 chevron 之前。
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: XpSpacing.l,
          vertical: XpSpacing.m + 2,
        ),
        child: Row(
          children: [
            // 图标色块:primary 低透明度圆角方块
            Container(
              width: 36,
              height: 36,
              decoration: ShapeDecoration(
                color: colorScheme.primary.withValues(alpha: 0.12),
                shape: XpShape.smooth(
                  borderRadius: BorderRadius.circular(XpRadius.s),
                ),
              ),
              child: AppIcon(icon: icon, size: 20, color: colorScheme.primary),
            ),
            const SizedBox(width: XpSpacing.m),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: textTheme.bodyLarge),
                  const SizedBox(height: 1),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            if (trailing != null) ...[
              trailing!,
              const SizedBox(width: XpSpacing.xs),
            ],
            Icon(
              Icons.chevron_right,
              size: 20,
              color: colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
            ),
          ],
        ),
      ),
    );
  }
}

/// 「有新版本」角标：红底白字 NEW，出现在「应用信息」行右侧。
class _NewBadge extends StatelessWidget {
  const _NewBadge();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: XpSemanticColors.danger,
        borderRadius: BorderRadius.circular(XpRadius.pill),
      ),
      child: Text(
        'NEW',
        style: textTheme.labelSmall?.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.w700,
          fontSize: 10,
          height: 1.2,
        ),
      ),
    );
  }
}
