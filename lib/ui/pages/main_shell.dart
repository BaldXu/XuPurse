import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:showcaseview/showcaseview.dart';

import '../../state/activity_provider.dart';
import '../../state/instant_open_provider.dart';
import '../../state/liquid_glass_provider.dart';
import '../../state/theme_provider.dart';
import '../../state/voice_ui_provider.dart';
import '../layout/breakpoints.dart';
import '../layout/lazy_indexed_stack.dart';
import '../liquid_glass/glass_config.dart';
import '../liquid_glass/glass_quality_map.dart';
import '../liquid_glass/nav_glass_theme.dart';
import '../tokens/design_tokens.dart';
import '../widgets/ai_chat_sheet.dart';
import '../widgets/app_icon.dart';
import '../widgets/voice_record_sheet.dart';
import '../widgets/xp_fab.dart';
import '../widgets/xp_frosted_bar.dart';
import '../widgets/xp_route_snapshot.dart';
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
/// **形态与液态玻璃开关相互正交**：
/// - 悬浮胶囊：液态玻璃开 = [GlassTabBar.bottom] 的 premium 折射玻璃；
///   关 = 同一个 bar 的 minimal 磨砂档（不再退回横条栏）。
/// - 横条导航栏：永远不叠加液态玻璃，只跟随「磨砂玻璃」总开关。
///
/// 悬浮胶囊的玻璃渲染、背景采样、选中镜片形变全部交给
/// `liquid_glass_widgets` 的 [GlassTabBar.bottom]，本文件不再自己维护
/// 捕获层与折射着色器。
class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key});

  /// 性能采集入口（`lib/main_profile.dart`）用：直接拿到壳 State 切 tab，
  /// 避免在 profile 下模拟点击坐标（脆弱且依赖布局）。
  /// 生产代码不使用；见 [MainShellState.debugSelectTab]。
  static final GlobalKey<MainShellState> debugKey = GlobalKey<MainShellState>();

  @override
  ConsumerState<MainShell> createState() => MainShellState();
}

class MainShellState extends ConsumerState<MainShell>
    with WidgetsBindingObserver {
  int _index = 0;

  AppLifecycleState? _lastLifecycle;

  /// 秒开模式的入口正在处理中：防冷启动与回前台两个触发点重复 push。
  bool _quickEntryOpening = false;

  /// 语音记账 Coach Mark 的引导目标（「记一笔」FAB）。
  final GlobalKey _fabCoachKey = GlobalKey();
  bool _voiceCoachScheduled = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // 冷启动：首帧后再判断，避免抢启动帧。
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeOpenQuickEntry());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final previous = _lastLifecycle;
    _lastLifecycle = state;
    // 从后台回到前台（paused / hidden → resumed）同样算「打开 App」。
    if (state == AppLifecycleState.resumed &&
        (previous == AppLifecycleState.paused ||
            previous == AppLifecycleState.hidden)) {
      _maybeOpenQuickEntry();
    }
  }

  /// 秒开模式：打开 App 直接落在「明细」tab，进入新增明细并弹出键盘。
  ///
  /// 只在主导航壳仍是当前路由时触发——用户正在其他页面/弹层（例如正在
  /// 编辑明细、键盘已弹出、或从通知点进动态中心）时不打断。
  void _maybeOpenQuickEntry() {
    if (!mounted || _quickEntryOpening) return;
    if (!ref.read(instantOpenProvider)) return;
    final route = ModalRoute.of(context);
    if (route != null && !route.isCurrent) return;
    _quickEntryOpening = true;
    // 先进「明细」tab：保存/返回后停留的也是明细页。
    if (_index != 0) _selectTab(0);
    // 延后一帧再 push（冷启动首帧 / 生命周期回调里不直接压导航栈）。
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        _quickEntryOpening = false;
        return;
      }
      BookkeepingPage.push(context, autoOpenKeyboard: true).whenComplete(() {
        _quickEntryOpening = false;
      });
    });
  }

  /// 统计页需要一个稳定的 State 入口以切换内部分区（见 [debugSelectTab]）。
  static final _pages = [
    const HomePage(),
    const AccountsPage(),
    StatisticsPage(key: StatisticsPage.debugKey),
    const MinePage(),
  ];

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

  /// 悬浮胶囊的图标项。[showDot] 只影响「我的」项；[XpDotOverlay] 不改变
  /// 图标测量尺寸，不影响胶囊几何。
  List<GlassTab> _glassTabs(bool showDot) => [
    for (var i = 0; i < _labels.length; i++)
      GlassTab(
        icon: XpDotOverlay(
          show: showDot && i == _mineTabIndex,
          child: Icon(_icons[i]),
        ),
        activeIcon: XpDotOverlay(
          show: showDot && i == _mineTabIndex,
          child: Icon(_selectedIcons[i]),
        ),
        label: _labels[i],
      ),
  ];

  /// 切换主导航 tab；进入统计页(index 2)时重置 AI 悬浮按钮高度位置。
  void _selectTab(int i) {
    if (i == 2) {
      ref.read(aiFabTopProvider.notifier).state = null;
    }
    setState(() => _index = i);
  }

  /// 明细页「记一笔」FAB。放在外层壳（而非内层页面 Scaffold）：
  /// 外层 Scaffold 会把 FAB 自动置于底部导航之上，避免被悬浮玻璃遮挡。
  ///
  /// 长按语音记账：语音设置里打开「在明细页显示语音记账」后，长按 FAB 从底部
  /// 展开录音卡片；点击仍是原来的手动记账入口。开关刚打开时用 ShowcaseView
  /// 做一次「长按，试试语音记账」Coach Mark 引导。
  Widget _buildFab() {
    final voiceUi = ref.watch(voiceUiPrefsProvider);
    final voiceOn = voiceUi.fabLongPressEnabled;
    final fab = XpFab(
      tooltip: voiceOn ? '记一笔（长按语音记账）' : '记一笔',
      onPressed: () => BookkeepingPage.push(context),
      onLongPress: voiceOn
          ? () {
              ref.read(voiceUiPrefsProvider.notifier).dismissFabHint();
              unawaited(showVoiceRecordSheet(context));
            }
          : null,
      icon: const Icon(Icons.add),
      // 语音记账开关打开时：按下 FAB 临时变成麦克风，松开恢复「+」。
      pressedIcon: voiceOn ? const Icon(Icons.mic_none_rounded) : null,
    );
    if (!voiceOn) return fab;
    final scheme = Theme.of(context).colorScheme;
    return Showcase(
      key: _fabCoachKey,
      description: '长按，试试语音记账',
      tooltipPosition: TooltipPosition.top,
      targetShapeBorder: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      targetPadding: const EdgeInsets.all(6),
      tooltipBackgroundColor: scheme.inverseSurface,
      textColor: scheme.onInverseSurface,
      descTextStyle: TextStyle(
        color: scheme.onInverseSurface,
        fontSize: 14,
        fontWeight: FontWeight.w600,
      ),
      tooltipBorderRadius: BorderRadius.circular(XpRadius.m),
      child: fab,
    );
  }

  /// 开关刚打开（提示待显示）且当前就在明细页时，自动弹出一次 Coach Mark。
  void _maybeStartVoiceCoachMark() {
    final voiceUi = ref.watch(voiceUiPrefsProvider);
    if (!voiceUi.fabLongPressEnabled || !voiceUi.fabHintPending) return;
    if (_index != 0) return;
    if (!(ModalRoute.of(context)?.isCurrent ?? false)) return;
    if (_voiceCoachScheduled) return;
    _voiceCoachScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_fabCoachKey.currentContext == null) {
        _voiceCoachScheduled = false;
        return;
      }
      ref.read(voiceUiPrefsProvider.notifier).dismissFabHint();
      try {
        ShowcaseView.get().startShowCase([_fabCoachKey]);
      } catch (_) {
        // 未注册（例如组件测试环境）时静默跳过，不影响 FAB 长按本身。
      }
    });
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
    required bool classicFrosted,
    required bool showDot,
  }) {
    final body = LazyIndexedStack(index: _index, pages: _pages);
    final floating = navStyle == GlassNavStyle.floating;
    return Scaffold(
      // 悬浮胶囊与磨砂横条都覆盖在内容之上；Scaffold 会把底部栏高度注入
      // body 的 MediaQuery.padding.bottom，页面现有的底部安全距会自动生效。
      extendBody: floating || classicFrosted,
      body: body,
      bottomNavigationBar: floating
          ? _buildPackageNav(showDot)
          : _buildClassicNav(frosted: classicFrosted, showDot: showDot),
      floatingActionButton: _index == 0 ? _buildFab() : null,
    );
  }

  /// 悬浮胶囊：直接使用 liquid_glass_widgets 的 [GlassTabBar.bottom]。
  /// 液态玻璃开 = premium 折射玻璃，并叠加用户在「导航栏样式」里调的五项
  /// 材质参数；关 = 同一个 bar 的 minimal 基础档，五项参数不生效。
  Widget _buildPackageNav(bool showDot) {
    return Consumer(
      builder: (context, ref, _) {
        final config = ref.watch(liquidGlassProvider);
        final quality = glassQualityFor(config.enabled);
        final bar = GlassTabBar.bottom(
          tabs: _glassTabs(showDot),
          selectedIndex: _index,
          onTabSelected: _selectTab,
          quality: quality,
          backgroundQuality: quality,
          settings: config.enabled ? navGlassSettings(context, config) : null,
        );
        return SafeArea(top: false, child: bar);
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
    // 只订阅导航栏相关项：其他组件开关变化不会重建四个页面。
    final navStyle = ref.watch(
      liquidGlassProvider.select((config) => config.navStyle),
    );
    final classicFrosted = ref.watch(
      frostedGlassProvider.select((state) => state.barsOn),
    );
    // 只订阅布尔：未读数变化不该重建整壳（消息一多会白跑四次页面 build）。
    final hasUnread = ref.watch(
      activityUnreadCountProvider.select((count) => count > 0),
    );
    // 语音记账开关刚打开时，等回到明细页后自动显示一次 Coach Mark。
    _maybeStartVoiceCoachMark();
    // LayoutBuilder 而非 MediaQuery.sizeOf：跟随实际可用宽窄切换布局。
    // 被二级页盖住 / 返回的转场期间整页冻结成快照（含标题栏、悬浮玻璃
    // 导航栏），避免转场里玻璃层采不到背景变成透明；返回动画结束恢复 live。
    return XpRouteSnapshot(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= kWideBreakpoint;
          return wide
              ? _buildWide(showDot: hasUnread)
              : _buildNarrow(
                  navStyle: navStyle,
                  classicFrosted: classicFrosted,
                  showDot: hasUnread,
                );
        },
      ),
    );
  }
}
