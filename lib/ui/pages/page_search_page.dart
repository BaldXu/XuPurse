import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/page_search_provider.dart';
import '../layout/xp_page_scaffold_mixin.dart';
import '../tokens/design_tokens.dart';
import '../widgets/app_icon.dart';
import '../widgets/xp_accent_icon.dart';
import '../widgets/xp_empty_state.dart';
import '../widgets/xp_list.dart';
import '../widgets/xp_sheet.dart';
import '../widgets/xp_sliding_segmented.dart';
import '../widgets/xp_snack.dart';
import 'page_registry.dart';

enum _PageSearchTab { search, favorites, history }

/// 页面搜索：搜索 / 收藏 / 历史 三个 tab。
///
/// - 搜索：输入关键词模糊匹配（标题、别名、拼音首字母），点击进入页面并记
///   历史；长按弹窗加入 / 移出收藏。空关键词按分组展示全部可用页面。
/// - 收藏：点击进入（不记历史），长按弹窗移出收藏。
/// - 历史：只展示从搜索结果点击进入过的页面（最近在前、按页面去重），
///   右上角「清除历史」二次确认后清空。
///
/// 页面清单来自 [xpPageEntries]（`page_registry.dart`），本页不写死任何
/// 页面标题 / 跳转目标；新增页面只需在登记表里登记。
class PageSearchPage extends ConsumerStatefulWidget {
  const PageSearchPage({super.key});

  @override
  ConsumerState<PageSearchPage> createState() => _PageSearchPageState();
}

class _PageSearchPageState extends ConsumerState<PageSearchPage>
    with XpPageScaffold {
  static const _tabs = _PageSearchTab.values;

  late final PageController _pageController;
  final TextEditingController _queryCtrl = TextEditingController();
  final FocusNode _queryFocus = FocusNode();

  _PageSearchTab _tab = _PageSearchTab.search;

  /// 点击分段控件触发的程序化翻页：期间忽略 onPageChanged 的中间页回调，
  /// 避免跨页时状态跟着中间页闪一下（与预算详情页同一套写法）。
  bool _programmaticScroll = false;

  /// 连续快速点击分段时只有最后一次动画能收尾（防止旧动画提前清标记）。
  int _scrollToken = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _queryCtrl.dispose();
    _queryFocus.dispose();
    super.dispose();
  }

  Future<void> _onTabTapped(_PageSearchTab tab) async {
    if (tab == _tab) return;
    if (tab != _PageSearchTab.search) _queryFocus.unfocus();
    final index = _tabs.indexOf(tab);
    final token = ++_scrollToken;
    setState(() => _tab = tab);
    _programmaticScroll = true;
    await _pageController.animateToPage(
      index,
      duration: XpMotion.component,
      curve: XpMotion.easeOut,
    );
    if (!mounted || token != _scrollToken) return;
    _programmaticScroll = false;
    final settled = (_pageController.page?.round() ?? index).clamp(
      0,
      _tabs.length - 1,
    );
    final settledTab = _tabs[settled];
    if (settledTab != _tab) setState(() => _tab = settledTab);
  }

  void _onPageChanged(int index) {
    if (_programmaticScroll) return;
    final tab = _tabs[index];
    if (tab == _tab) return;
    // 切到收藏/历史时收起搜索键盘，避免键盘挡住列表。
    if (tab != _PageSearchTab.search) _queryFocus.unfocus();
    setState(() => _tab = tab);
  }

  @override
  Widget build(BuildContext context) {
    final stored = ref.watch(pageSearchProvider);
    // 可搜索 / 可收藏 / 可历史展示的页面：当前构建可见 + 运行时门槛已满足；
    // 排除页面搜索自身（避免在搜索里又搜到自己）。
    final available = <XpPageEntry>[
      for (final entry in xpSearchablePages(ref))
        if (entry.id != kPageSearchEntryId) entry,
    ];
    final results = xpSearchPages(_queryCtrl.text, available);
    final favorites = _resolve(stored.favorites, available);
    final history = _resolve(stored.history, available);

    return buildXpScaffold(
      appBar: AppBar(
        title: const Text('页面搜索'),
        actions: [
          if (_tab == _PageSearchTab.history)
            TextButton(
              // 历史为空时置灰；有历史时点击弹确认框。
              onPressed: history.isEmpty ? null : _clearHistory,
              child: const Text('清除历史'),
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              XpSpacing.l,
              XpSpacing.m,
              XpSpacing.l,
              XpSpacing.s,
            ),
            child: XpSlidingSegmented<_PageSearchTab>(
              items: const [
                XpSegmentedItem(value: _PageSearchTab.search, label: '搜索'),
                XpSegmentedItem(value: _PageSearchTab.favorites, label: '收藏'),
                XpSegmentedItem(value: _PageSearchTab.history, label: '历史'),
              ],
              selected: _tab,
              onChanged: _onTabTapped,
            ),
          ),
          Expanded(
            child: PageView(
              controller: _pageController,
              onPageChanged: _onPageChanged,
              children: [
                _buildSearchTab(
                  results,
                  querying: _queryCtrl.text.trim().isNotEmpty,
                ),
                _buildFavoritesTab(favorites),
                _buildHistoryTab(history),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── 搜索 tab ────────────────────────────────────────────────

  Widget _buildSearchTab(List<XpPageEntry> results, {required bool querying}) {
    return Column(
      children: [
        _buildSearchBar(),
        Expanded(
          child: results.isEmpty
              ? const XpEmptyState(
                  icon: Icons.search_off,
                  title: '没有找到匹配的页面',
                  message: '换个关键词试试，支持页面名称、别名和拼音首字母',
                )
              : (querying
                    ? _buildFlatList(results, fromSearch: true)
                    : _buildGroupedList(results)),
        ),
      ],
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        XpSpacing.l,
        XpSpacing.s,
        XpSpacing.l,
        XpSpacing.xs,
      ),
      child: TextField(
        controller: _queryCtrl,
        focusNode: _queryFocus,
        textInputAction: TextInputAction.search,
        onChanged: (_) => setState(() {}),
        onSubmitted: (_) => _queryFocus.unfocus(),
        decoration: InputDecoration(
          hintText: '搜索页面名称 / 拼音首字母',
          prefixIcon: const AppIcon(icon: Icons.search, size: 20),
          suffixIcon: _queryCtrl.text.isEmpty
              ? null
              : IconButton(
                  tooltip: '清空',
                  icon: const AppIcon(icon: Icons.clear, size: 20),
                  onPressed: () {
                    _queryCtrl.clear();
                    setState(() {});
                  },
                ),
          isDense: true,
          filled: true,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(XpRadius.s),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  /// 空关键词：按分组展示全部可用页面（方便浏览发现）。
  Widget _buildGroupedList(List<XpPageEntry> entries) {
    final byGroup = <XpPageGroup, List<XpPageEntry>>{};
    for (final entry in entries) {
      byGroup.putIfAbsent(entry.group, () => <XpPageEntry>[]).add(entry);
    }
    final children = <Widget>[];
    for (final group in XpPageGroup.values) {
      final items = byGroup[group];
      if (items == null || items.isEmpty) continue;
      children.add(_GroupLabel(group.label));
      children.add(
        XpListCard(
          children: [
            for (final entry in items) _buildRow(entry, fromSearch: true),
          ],
        ),
      );
      children.add(const SizedBox(height: XpSpacing.l));
    }
    return ListView(
      padding: EdgeInsets.fromLTRB(
        XpSpacing.l,
        XpSpacing.xs,
        XpSpacing.l,
        32 + MediaQuery.paddingOf(context).bottom,
      ),
      children: children,
    );
  }

  /// 有搜索词：按匹配度排序的一张列表。
  Widget _buildFlatList(List<XpPageEntry> entries, {required bool fromSearch}) {
    return ListView(
      padding: EdgeInsets.fromLTRB(
        XpSpacing.l,
        XpSpacing.xs,
        XpSpacing.l,
        32 + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        XpListCard(
          children: [
            for (final entry in entries)
              _buildRow(entry, fromSearch: fromSearch),
          ],
        ),
      ],
    );
  }

  // ── 收藏 tab ────────────────────────────────────────────────

  Widget _buildFavoritesTab(List<XpPageEntry> favorites) {
    if (favorites.isEmpty) {
      return XpEmptyState(
        icon: Icons.star_border,
        title: '还没有收藏页面',
        message: '在搜索结果里长按页面即可加入收藏',
        actionLabel: '去搜索',
        onAction: () => _onTabTapped(_PageSearchTab.search),
      );
    }
    return ListView(
      padding: EdgeInsets.fromLTRB(
        XpSpacing.l,
        XpSpacing.s,
        XpSpacing.l,
        32 + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        const _Hint('长按可移出收藏'),
        const SizedBox(height: XpSpacing.s),
        XpListCard(
          children: [
            for (final entry in favorites)
              _buildRow(
                entry,
                fromSearch: false,
                onLongPress: () => _removeFavorite(entry),
              ),
          ],
        ),
      ],
    );
  }

  // ── 历史 tab ────────────────────────────────────────────────

  Widget _buildHistoryTab(List<XpPageEntry> history) {
    if (history.isEmpty) {
      return const XpEmptyState(
        icon: Icons.history,
        title: '还没有浏览历史',
        message: '在搜索页点击进入过的页面会出现在这里',
      );
    }
    return ListView(
      padding: EdgeInsets.fromLTRB(
        XpSpacing.l,
        XpSpacing.s,
        XpSpacing.l,
        32 + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        const _Hint('仅记录从搜索结果点击进入的页面'),
        const SizedBox(height: XpSpacing.s),
        XpListCard(
          children: [
            for (final entry in history) _buildRow(entry, fromSearch: false),
          ],
        ),
      ],
    );
  }

  // ── 行与交互 ────────────────────────────────────────────────

  Widget _buildRow(
    XpPageEntry entry, {
    required bool fromSearch,
    VoidCallback? onLongPress,
  }) {
    return _PageRow(
      entry: entry,
      onTap: () => _open(entry, recordHistory: fromSearch),
      // 搜索结果长按 = 加入 / 移出收藏；收藏页长按 = 移出收藏（由调用方传）。
      onLongPress:
          onLongPress ?? (fromSearch ? () => _toggleFavorite(entry) : null),
    );
  }

  List<XpPageEntry> _resolve(List<String> ids, List<XpPageEntry> available) {
    final byId = <String, XpPageEntry>{
      for (final entry in available) entry.id: entry,
    };
    final resolved = <XpPageEntry>[];
    for (final id in ids) {
      final entry = byId[id];
      if (entry != null) resolved.add(entry);
    }
    return resolved;
  }

  /// 打开页面。[recordHistory] 只对搜索结果点击为 true（收藏 / 历史点击不记）。
  void _open(XpPageEntry entry, {required bool recordHistory}) {
    if (recordHistory) {
      ref.read(pageSearchProvider.notifier).addHistory(entry.id);
    }
    Navigator.of(
      context,
    ).push(XpRoute<void>(builder: (_) => entry.buildPage()));
  }

  Future<void> _toggleFavorite(XpPageEntry entry) async {
    final notifier = ref.read(pageSearchProvider.notifier);
    final isFavorite = ref
        .read(pageSearchProvider)
        .favorites
        .contains(entry.id);
    final ok = await confirmXpDialog(
      context,
      title: isFavorite ? '移出收藏？' : '加入收藏？',
      content: isFavorite
          ? '将「${entry.title}」从收藏中移除。'
          : '将「${entry.title}」加入收藏，方便下次快速进入。',
      confirmLabel: isFavorite ? '移除' : '收藏',
      danger: isFavorite,
    );
    if (!ok || !mounted) return;
    if (isFavorite) {
      await notifier.removeFavorite(entry.id);
    } else {
      await notifier.addFavorite(entry.id);
    }
    if (!mounted) return;
    showXpSnack(context, isFavorite ? '已移出收藏' : '已加入收藏');
  }

  Future<void> _removeFavorite(XpPageEntry entry) async {
    final ok = await confirmXpDialog(
      context,
      title: '移出收藏？',
      content: '将「${entry.title}」从收藏中移除。',
      confirmLabel: '移除',
      danger: true,
    );
    if (!ok || !mounted) return;
    await ref.read(pageSearchProvider.notifier).removeFavorite(entry.id);
    if (!mounted) return;
    showXpSnack(context, '已移出收藏');
  }

  Future<void> _clearHistory() async {
    final ok = await confirmXpDialog(
      context,
      title: '清除历史？',
      content: '将清空全部页面访问历史，收藏不受影响。',
      confirmLabel: '清除',
      danger: true,
    );
    if (!ok || !mounted) return;
    await ref.read(pageSearchProvider.notifier).clearHistory();
    if (!mounted) return;
    showXpSnack(context, '历史已清除');
  }
}

/// 搜索结果行：图标色块 + 页面标题 + chevron。
class _PageRow extends StatelessWidget {
  const _PageRow({required this.entry, required this.onTap, this.onLongPress});

  final XpPageEntry entry;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: XpSpacing.l,
          vertical: XpSpacing.m + 2,
        ),
        child: Row(
          children: [
            XpAccentIcon(
              accent: entry.accent,
              icon: entry.icon,
              tileSize: 36,
              iconSize: 20,
            ),
            const SizedBox(width: XpSpacing.m),
            Expanded(
              child: Text(entry.title, style: theme.textTheme.bodyLarge),
            ),
            Icon(
              Icons.chevron_right,
              size: 20,
              color: scheme.onSurfaceVariant.withValues(alpha: 0.5),
            ),
          ],
        ),
      ),
    );
  }
}

/// 分组小标题（与「我的」页功能区分组标题同款）。
class _GroupLabel extends StatelessWidget {
  const _GroupLabel(this.label);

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

/// 列表顶部的小提示文字。
class _Hint extends StatelessWidget {
  const _Hint(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: XpSpacing.xs),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          text,
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
        ),
      ),
    );
  }
}
