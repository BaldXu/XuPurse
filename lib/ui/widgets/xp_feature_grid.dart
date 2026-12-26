import 'package:flutter/material.dart';

import '../tokens/design_tokens.dart';
import '../tokens/xp_accents.dart';
import 'xp_accent_icon.dart';

/// 一个功能入口（我的页功能宫格 / 全量功能页共用同一份数据）。
class XpFeatureItem {
  const XpFeatureItem({
    required this.title,
    required this.icon,
    required this.accent,
    required this.onTap,
    this.enabled = true,
  });

  final String title;
  final IconData icon;

  /// 图标配色身份：跨页面同色由它保证（宫格与全部功能列表共用本对象）。
  ///
  /// 必填而非可选——新增入口时强制显式配色，避免漏配后回落到主题单色。
  final XpAccent accent;

  /// 点击回调；[enabled] 为 false 时由调用方自己决定提示（通常是解锁条件）。
  final VoidCallback onTap;

  /// 未解锁项：置灰但仍可点（点了给提示），不用隐藏。
  final bool enabled;
}

/// 我的页功能区宫格：4 列、行数随数量自适应（4 / 8 / 12 格）。
///
/// 满 8 个直接铺满两行；超过 8 个时第 8 格换成「更多」，前 7 个照常展示。
class XpFeatureGrid extends StatelessWidget {
  const XpFeatureGrid({super.key, required this.items, required this.onMore});

  final List<XpFeatureItem> items;
  final VoidCallback onMore;

  /// 一屏最多展示的格子数（2 行 × 4 列）。
  static const int maxTiles = 8;

  /// 宫格实际展示的入口数：不满 9 个全展示；超过时留最后一格给「更多」。
  ///
  /// 「我的」宫格、功能排序页的高亮范围、「更多功能」页的溢出起点都用这里，
  /// 避免「前几个会上首页」的口径多处各写一份。
  static int visibleCount(int total) => total > maxTiles ? maxTiles - 1 : total;

  /// 溢出部分的起始下标；没有溢出时为 null。
  static int? overflowStart(int total) =>
      total > maxTiles ? visibleCount(total) : null;

  /// 宫格实际展示的入口：不满 9 个全展示；超过时留最后一格给「更多」。
  static List<XpFeatureItem> visibleItems(List<XpFeatureItem> items) =>
      items.length > maxTiles
      ? items.take(visibleCount(items.length)).toList()
      : items;

  /// 宫格装不下、只在「更多功能」页出现的入口。
  static List<XpFeatureItem> overflowItems(List<XpFeatureItem> items) =>
      items.length > maxTiles
      ? items.skip(visibleCount(items.length)).toList()
      : const [];

  @override
  Widget build(BuildContext context) {
    final overflow = items.length > maxTiles;
    final shown = visibleItems(items);
    final tiles = <Widget>[
      for (final item in shown) _FeatureTile(item: item),
      if (overflow)
        _FeatureTile(
          item: XpFeatureItem(
            title: '更多',
            icon: Icons.grid_view_outlined,
            accent: XpAccent.neutral,
            onTap: onMore,
          ),
        ),
    ];
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      itemCount: tiles.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        mainAxisExtent: 86,
      ),
      itemBuilder: (_, i) => tiles[i],
    );
  }
}

class _FeatureTile extends StatelessWidget {
  const _FeatureTile({required this.item});

  final XpFeatureItem item;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return InkWell(
      onTap: item.onTap,
      borderRadius: BorderRadius.circular(XpRadius.m),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          XpAccentIcon(
            accent: item.accent,
            icon: item.icon,
            tileSize: 44,
            iconSize: 22,
            borderRadius: XpRadius.m,
            enabled: item.enabled,
          ),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Text(
              item.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: textTheme.labelMedium?.copyWith(
                color: item.enabled
                    ? colorScheme.onSurface
                    : colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
