import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/book_stats_repository.dart';
import '../../state/activity_provider.dart';
import '../../state/mine_feature_order_provider.dart';
import '../../state/providers.dart';
import '../../state/theme_provider.dart';
import '../../state/update_provider.dart';
import '../../state/user_profile_provider.dart';
import '../layout/xp_page_scaffold_mixin.dart';
import '../tokens/design_tokens.dart';
import '../tokens/xp_accents.dart';
import '../widgets/xp_accent_icon.dart';
import '../widgets/xp_card.dart';
import '../widgets/xp_feature_grid.dart';
import '../widgets/xp_list.dart';
import '../widgets/xp_skeleton.dart';
import '../widgets/xp_snack.dart';
import '../widgets/xp_status_pill.dart';
import '../widgets/xp_user_avatar.dart';
import 'about_page.dart';
import 'activity_center_page.dart';
import 'ai_settings_page.dart';
import 'all_features_page.dart';
import 'data_manage_page.dart';
import 'help/help_index_page.dart';
import 'page_registry.dart';
import 'preference_page.dart';
import 'theme_settings_page.dart';
import 'user_profile_page.dart';

/// 我的页，四个区域：
///
/// 1. 用户卡（专属样式，仅展示）：用户名 / 头像 / 坚持记账天数 / 账单条数；
/// 2. 功能宫格：账本、分类、标签、汇率、预算、业务记录、消费清单、年度报告；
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
    final appBar = AppBar(title: const Text('我的'));
    // 磨砂穿透：滚动内容从磨砂栏后穿过，栏内模糊可见。
    final bleedTop = ref.watch(frostedGlassProvider).barsOn
        ? xpFrostedBleedTop(context, appBar)
        : 0.0;
    final features = _features(ref.watch(mineFeatureEntriesProvider));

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
              onMore: () => _push(const AllFeaturesPage()),
            ),
          ),
          const SizedBox(height: XpSpacing.l),

          // ── 区 3：设置 ──
          const _SectionLabel('设置'),
          XpListCard(
            children: [
              _Entry(
                icon: Icons.palette_outlined,
                accent: XpAccent.theme,
                title: '主题外观',
                subtitle: '主题、图标风格、磨砂与转场',
                onTap: () => _push(const ThemeSettingsPage()),
              ),
              _Entry(
                icon: Icons.folder_open_outlined,
                accent: XpAccent.dataManage,
                title: '数据管理',
                subtitle: '第三方导入、备份与恢复',
                onTap: () => _push(const DataManagePage()),
              ),
              _Entry(
                icon: Icons.smart_toy_outlined,
                accent: XpAccent.ai,
                title: 'AI 设置',
                subtitle: '接入 AI 助手分析财务数据',
                onTap: () => _push(const AiSettingsPage()),
              ),
              _Entry(
                icon: Icons.tune,
                accent: XpAccent.preference,
                title: '偏好设置',
                subtitle: '默认账户、键盘震动、旋转与位置',
                onTap: () => _push(const PreferencePage()),
              ),
            ],
          ),
          const SizedBox(height: XpSpacing.l),

          // ── 区 4：应用信息 ──
          const _SectionLabel('关于'),
          _AppInfoCard(update: update),
        ],
      ),
    );
  }

  /// 功能区（与「更多功能」页共用同一份数据）。
  ///
  /// 页面元数据来自 `page_registry.dart`（[XpPageEntry.mineOrder]），顺序取自
  /// [mineFeatureEntriesProvider]（用户在「调整功能顺序」页保存的顺序优先，
  /// 没保存过 / 新加的功能按默认顺序补位）。宫格一屏最多 8 格，超过 8 个时
  /// 第 8 格换成「更多」（见 XpFeatureGrid），因此 **前 7 个是高优先级入口**。
  /// 年度报告不满足门槛时也常驻（置灰），避免宫格格数随数据增长跳动。
  List<XpFeatureItem> _features(List<XpPageEntry> entries) {
    return [
      for (final entry in entries)
        _featureItem(entry, unlocked: entry.isUnlocked?.call(ref) ?? true),
    ];
  }

  XpFeatureItem _featureItem(XpPageEntry entry, {required bool unlocked}) {
    return XpFeatureItem(
      title: entry.title,
      icon: entry.icon,
      accent: entry.accent,
      enabled: unlocked,
      onTap: () {
        if (!unlocked) {
          showXpSnack(context, entry.lockedMessage);
          return;
        }
        _push(entry.buildPage());
      },
    );
  }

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
              const XpAccentIcon(
                accent: XpAccent.activity,
                icon: Icons.inbox_outlined,
                tileSize: 36,
                iconSize: 20,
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

/// 区 1 用户卡：身份 + 累计记账天数/条数（纯展示）。
///
/// 头像是这张卡的视觉起点：两圈极淡同心圆（记账年轮）+ 柔光托起头像，
/// 数字用主色等宽字重字。所有颜色走 colorScheme，亮/暗/自定义主题
/// 自动适配。
class _ProfileCard extends ConsumerWidget {
  const _ProfileCard({required this.stats});

  final UserStats stats;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final profile = ref.watch(userProfileProvider);
    final dark = colorScheme.brightness == Brightness.dark;
    final primary = colorScheme.primary;

    return XpCard(
      padding: const EdgeInsets.all(XpSpacing.xl),
      child: Column(
        children: [
          // 头像 + 年轮 + 柔光：头像是这张卡的视觉起点。
          SizedBox(
            width: 76,
            height: 76,
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                _HaloRing(
                  diameter: 102,
                  color: primary.withValues(alpha: dark ? 0.12 : 0.06),
                ),
                _HaloRing(
                  diameter: 120,
                  color: primary.withValues(alpha: dark ? 0.20 : 0.10),
                ),
                Container(
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: dark
                          ? Colors.white.withValues(alpha: 0.16)
                          : Colors.white,
                      width: 3,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: primary.withValues(alpha: dark ? 0.32 : 0.20),
                        blurRadius: 30,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: XpUserAvatar(
                    size: 76,
                    onTap: () => Navigator.of(
                      context,
                    ).push(XpRoute(builder: (_) => const UserProfilePage())),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: XpSpacing.l),
          // 名字在头像下方，升到 titleLarge 成为身份区标题。
          Text(
            profile.displayName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: XpSpacing.l),
          // 数字变主角：两列「数字 + 单位 + 小标签」，中间细竖线。
          Row(
            children: [
              Expanded(
                child: _ProfileStat(
                  value: stats.keepDays,
                  unit: '天',
                  label: '坚持记账',
                ),
              ),
              Container(
                width: 1,
                height: 32,
                color: xpDividerColor(colorScheme),
              ),
              Expanded(
                child: _ProfileStat(
                  value: stats.billCount,
                  unit: '条',
                  label: '已记录账单',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 头像背后的极淡同心圆（记账年轮）：只做视觉，不参与布局。
class _HaloRing extends StatelessWidget {
  const _HaloRing({required this.diameter, required this.color});

  final double diameter;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: diameter,
      height: diameter,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: color, width: 1),
      ),
    );
  }
}

/// 用户卡里的单个统计：大数字 + 单位 + 小标签。
class _ProfileStat extends StatelessWidget {
  const _ProfileStat({
    required this.value,
    required this.unit,
    required this.label,
  });

  final int value;
  final String unit;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final numberStyle = (theme.textTheme.headlineMedium ?? const TextStyle())
        .copyWith(
          fontWeight: FontWeight.w700,
          height: 1.2,
          color: colorScheme.primary,
        )
        .tabular;

    return Semantics(
      label: '$label $value $unit',
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text('$value', style: numberStyle),
              const SizedBox(width: 3),
              Text(
                unit,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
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

    return XpListCard(
      children: [
        _Entry(
          icon: Icons.info_outline,
          accent: XpAccent.about,
          title: '应用信息',
          subtitle: update.hasUpdate && newVersion != null
              ? '发现新版本 $newVersion'
              : '版本与更新说明',
          trailing: update.hasUpdate ? const _NewBadge() : null,
          onTap: () => Navigator.of(
            context,
          ).push(XpRoute(builder: (_) => const AboutPage())),
        ),
        _Entry(
          icon: Icons.menu_book_outlined,
          accent: XpAccent.help,
          title: '说明',
          subtitle: '定位、AI 等使用说明',
          onTap: () => Navigator.of(
            context,
          ).push(XpRoute(builder: (_) => const HelpIndexPage())),
        ),
      ],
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

/// 设置入口行:图标色块 + 标题/副标题 + chevron。
class _Entry extends StatelessWidget {
  const _Entry({
    required this.icon,
    required this.accent,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.trailing,
  });

  final IconData icon;
  final XpAccent accent;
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
            // 图标色块:按入口身份取低饱和色（简约图标包），twemoji 跟随主题色
            XpAccentIcon(
              accent: accent,
              icon: icon,
              tileSize: 36,
              iconSize: 20,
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
