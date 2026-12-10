import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/activity_provider.dart';
import '../../state/liquid_glass_provider.dart';
import '../../state/theme_provider.dart';
import '../layout/breakpoints.dart';
import '../layout/lazy_indexed_stack.dart';
import '../liquid_glass/glass_capture_host.dart';
import '../liquid_glass/glass_config.dart';
import '../liquid_glass/liquid_glass_nav_bar.dart';
import '../tokens/design_tokens.dart';
import '../widgets/ai_chat_sheet.dart';
import '../widgets/app_icon.dart';
import '../widgets/xp_fab.dart';
import '../widgets/xp_frosted_bar.dart';
import '../widgets/xp_status_pill.dart';
import 'accounts_page.dart';
import 'bookkeeping_page.dart';
import 'home_page.dart';
import 'mine_page.dart';
import 'statistics_page.dart';

/// 主导航壳：明细 / 资产 / 统计 / 我的。
///
/// IndexedStack 保持各页状态。自适应：
/// - 窄屏（手机竖屏）：悬浮胶囊，或原来的横条 NavigationBar
///   （设置 → 液态玻璃 → 导航栏样式）；
/// - 宽屏（桌面横屏）：左侧带文字标签的宽侧栏。
///
/// **形态与液态玻璃开关相互正交**（2026-12 修正）：
/// - 悬浮胶囊：液态玻璃开 = 折射玻璃；关 = 同一胶囊形态的磨砂玻璃。
///   关掉液态玻璃不再回退成横条栏（以前是 `enabled ? navStyle : null`，
///   于是「悬浮 + 关闭」被错误地渲染成横条栏）。
/// - 横条导航栏：永远不叠加液态玻璃，只跟随「磨砂玻璃」总开关。
///
/// 悬浮 + 液态玻璃开时页面 body 包一层 [GlassCaptureHost]：每帧在合成阶段
/// 把底栏背后的一条重画成模糊图，底栏着色器直接采样。滚动时背景是实时的，
/// 不会出现上一页残留或明显滞后。磨砂胶囊只用 `BackdropFilter`，不需要捕获。
class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key});

  /// 性能采集入口（`lib/main_profile.dart`）用：直接拿到壳 State 切 tab，
  /// 避免在 profile 下模拟点击坐标（脆弱且依赖布局）。
  /// 生产代码不使用；见 [MainShellState.debugSelectTab]。
  static final GlobalKey<MainShellState> debugKey = GlobalKey<MainShellState>();

  @override
  ConsumerState<MainShell> createState() => MainShellState();
}

class MainShellState extends ConsumerState<MainShell> {
  static const double _barHeight = 68;
  static const double _stripTopPad = 8;
  static const double _barBottomMargin = 16;

  int _index = 0;

  final GlassCaptureController _capture = GlassCaptureController();

  /// 统计页需要一个稳定的 State 入口以切换内部分区（见 [debugSelectTab]）。
  static final _pages = [
    const HomePage(),
    const AccountsPage(),
    StatisticsPage(key: StatisticsPage.debugKey),
    const MinePage(),
  ];

  @override
  void dispose() {
    _capture.dispose();
    super.dispose();
  }

  /// 仅性能采集使用（`lib/main_profile.dart`，profile 入口）：切到第 [i] 个
  /// 主导航 tab。生产代码不调用，故不加 `@visibleForTesting`（会触发
  /// invalid_use_of_visible_for_testing_member 警告）。
  void debugSelectTab(int i) {
    if (i < 0 || i >= _pages.length || i == _index) return;
    _selectTab(i);
  }

  static const _icons = [
    Icons.receipt_long_outlined,
    Icons.account_balance_wallet_outlined,
    Icons.pie_chart_outline,
    Icons.person_outline,
  ];

  static const _selectedIcons = [
    Icons.receipt_long,
    Icons.account_balance_wallet,
    Icons.pie_chart,
    Icons.person,
  ];

  static const _labels = ['明细', '资产', '统计', '我的'];

  /// 「我的」tab 的下标：未读红点只挂它。
  static const int _mineTabIndex = 3;

  /// 悬浮胶囊的图标项。[showDot] 只影响「我的」项（红点画在图标右上角，
  /// 不参与布局，因此胶囊几何与镜像放大副本都不受影响）。
  List<LiquidGlassNavItem> _glassItems(bool showDot) => [
    const LiquidGlassNavItem(
      icon: Icons.receipt_long_outlined,
      selectedIcon: Icons.receipt_long,
      label: '明细',
    ),
    const LiquidGlassNavItem(
      icon: Icons.account_balance_wallet_outlined,
      selectedIcon: Icons.account_balance_wallet,
      label: '资产',
    ),
    const LiquidGlassNavItem(
      icon: Icons.pie_chart_outline,
      selectedIcon: Icons.pie_chart,
      label: '统计',
    ),
    LiquidGlassNavItem(
      icon: Icons.person_outline,
      selectedIcon: Icons.person,
      label: '我的',
      showDot: showDot,
    ),
  ];

  double get _stripHeight =>
      _stripTopPad +
      _barHeight +
      _barBottomMargin +
      MediaQuery.paddingOf(context).bottom;

  /// 切换主导航 tab；进入统计页(index 2)时重置 AI 悬浮按钮高度位置。
  void _selectTab(int i) {
    if (i == 2) {
      ref.read(aiFabTopProvider.notifier).state = null;
    }
    setState(() => _index = i);
  }

  /// 明细页「记一笔」FAB。放在外层壳（而非内层页面 Scaffold）：
  /// 外层 Scaffold 会把 FAB 自动置于底部导航之上，避免被悬浮玻璃遮挡。
  Widget _buildFab() {
    return XpFab(
      tooltip: '记一笔',
      onPressed: () => BookkeepingPage.push(context),
      icon: const Icon(Icons.add),
    );
  }

  /// 宽屏：左侧带文字标签的宽侧栏 + 内容区。
  Widget _buildWide({required bool showDot}) {
    return Stack(
      children: [
        Row(
          children: [
            NavigationRail(
              selectedIndex: _index,
              onDestinationSelected: _selectTab,
              // extended：图标 + 文字标签的宽侧栏
              labelType: NavigationRailLabelType.none,
              extended: true,
              minExtendedWidth: 168,
              leading: const Padding(
                padding: EdgeInsets.fromLTRB(
                  XpSpacing.l,
                  XpSpacing.s,
                  XpSpacing.l,
                  XpSpacing.s,
                ),
                child: Text(
                  'XuPurse',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ),
              destinations: [
                for (var i = 0; i < _labels.length; i++)
                  NavigationRailDestination(
                    icon: XpDotOverlay(
                      show: showDot && i == _mineTabIndex,
                      child: AppIcon(icon: _icons[i]),
                    ),
                    selectedIcon: XpDotOverlay(
                      show: showDot && i == _mineTabIndex,
                      child: AppIcon(icon: _selectedIcons[i]),
                    ),
                    label: Text(_labels[i]),
                  ),
              ],
            ),
            const VerticalDivider(width: 1, thickness: 1),
            Expanded(
              child: LazyIndexedStack(index: _index, pages: _pages),
            ),
          ],
        ),
        if (_index == 0) Positioned(right: 24, bottom: 24, child: _buildFab()),
      ],
    );
  }

  /// 窄屏：悬浮胶囊（玻璃或磨砂）或原来的横条导航栏。
  Widget _buildNarrow({
    required GlassNavStyle navStyle,
    required bool glassEnabled,
    required bool classicFrosted,
    required bool showDot,
  }) {
    final body = LazyIndexedStack(index: _index, pages: _pages);
    final floating = navStyle == GlassNavStyle.floating;
    return Scaffold(
      // 悬浮胶囊与磨砂横条都覆盖在内容之上；Scaffold 会把底部栏高度注入
      // body 的 MediaQuery.padding.bottom，页面现有的底部安全距会自动生效。
      extendBody: floating || classicFrosted,
      body: floating && glassEnabled
          // 捕获层只给折射着色器用；磨砂胶囊直接 BackdropFilter 即可。
          ? GlassCaptureHost(
              controller: _capture,
              stripHeight: _stripHeight,
              child: body,
            )
          : body,
      bottomNavigationBar: floating
          ? _buildGlassNav(showDot)
          : _buildClassicNav(frosted: classicFrosted, showDot: showDot),
      floatingActionButton: _index == 0 ? _buildFab() : null,
    );
  }

  /// 悬浮胶囊：液态玻璃开时是折射玻璃，关时由 [LiquidGlassNavBar] 退化为
  /// 同形态的磨砂胶囊（不再换成横条栏，见类注释）。
  /// 只订阅玻璃配置，拖滑块时只重建这颗子树。
  Widget _buildGlassNav(bool showDot) {
    return Consumer(
      builder: (context, ref, _) {
        final config = ref.watch(liquidGlassProvider);
        return LiquidGlassNavBar(
          config: config,
          index: _index,
          onIndexChanged: _selectTab,
          items: _glassItems(showDot),
          capture: _capture,
        );
      },
    );
  }

  /// 原来的横条底部导航栏：**不叠加液态玻璃**，只跟随磨砂玻璃总开关。
  Widget _buildClassicNav({required bool frosted, required bool showDot}) {
    final nav = NavigationBar(
      selectedIndex: _index,
      onDestinationSelected: _selectTab,
      backgroundColor: frosted ? Colors.transparent : null,
      surfaceTintColor: frosted ? Colors.transparent : null,
      elevation: frosted ? 0 : null,
      destinations: [
        for (var i = 0; i < _labels.length; i++)
          NavigationDestination(
            icon: XpDotOverlay(
              show: showDot && i == _mineTabIndex,
              child: AppIcon(icon: _icons[i]),
            ),
            selectedIcon: XpDotOverlay(
              show: showDot && i == _mineTabIndex,
              child: AppIcon(icon: _selectedIcons[i]),
            ),
            label: _labels[i],
          ),
      ],
    );
    if (!frosted) {
      return nav;
    }
    return RepaintBoundary(child: XpFrostedContainer(child: nav));
  }

  @override
  Widget build(BuildContext context) {
    // 捕获图里没有页面背景（背景画在 body 之外），用当前主题的页面背景填底，
    // 这样玻璃在空背景上也和页面同色，不会变成一块白。
    _capture.backgroundColor =
        ref.watch(themeProvider).current.background ?? const Color(0xFFF7F8F6);
    // 只订阅导航栏相关项：滑块/参数变化不会重建四个页面。
    final navStyle = ref.watch(
      liquidGlassProvider.select((config) => config.navStyle),
    );
    final glassEnabled = ref.watch(
      liquidGlassProvider.select((config) => config.enabled),
    );
    final classicFrosted = ref.watch(
      frostedGlassProvider.select((state) => state.barsOn),
    );
    // 只订阅布尔：未读数变化不该重建整壳（消息一多会白跑四次页面 build）。
    final hasUnread = ref.watch(
      activityUnreadCountProvider.select((count) => count > 0),
    );
    // LayoutBuilder 而非 MediaQuery.sizeOf：跟随实际可用宽窄切换布局。
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= kWideBreakpoint;
        return wide
            ? _buildWide(showDot: hasUnread)
            : _buildNarrow(
                navStyle: navStyle,
                glassEnabled: glassEnabled,
                classicFrosted: classicFrosted,
                showDot: hasUnread,
              );
      },
    );
  }
}
