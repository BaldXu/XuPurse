import 'package:flutter/material.dart';

import '../tokens/design_tokens.dart';
import 'app_icon.dart';

/// 一个功能入口（我的页功能宫格 / 全量功能页共用同一份数据）。
class XpFeatureItem {
  const XpFeatureItem({
    required this.title,
    required this.icon,
    required this.onTap,
    this.enabled = true,
  });

  final String title;
  final IconData icon;

  /// 点击回调；[enabled] 为 false 时由调用方自己决定提示（通常是解锁条件）。
  final VoidCallback onTap;

  /// 未解锁项：置灰但仍可点（点了给提示），不用隐藏。
  final bool enabled;
}

/// 我的页功能区宫格：4 列、行数随数量自适应（4 / 8 / 12 格）。
///
/// 满 8 个直接铺满两行；超过 8 个时第 8 格换成「更多」，前 7 个照常展示。
class XpFeatureGrid extends StatelessWidget {
  const XpFeatureGrid({
    super.key,
    required this.items,
    required this.onMore,
  });

  final List<XpFeatureItem> items;
  final VoidCallback onMore;

  /// 一屏最多展示的格子数（2 行 × 4 列）。
  static const int maxTiles = 8;

  @override
  Widget build(BuildContext context) {
    final overflow = items.length > maxTiles;
    final shown = overflow ? items.take(maxTiles - 1).toList() : items;
    final tiles = <Widget>[
      for (final item in shown) _FeatureTile(item: item),
      if (overflow)
        _FeatureTile(
          item: XpFeatureItem(
            title: '更多',
            icon: Icons.grid_view_outlined,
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
    final fg = item.enabled
        ? colorScheme.primary
        : colorScheme.onSurfaceVariant.withValues(alpha: 0.38);

    return InkWell(
      onTap: item.onTap,
      borderRadius: BorderRadius.circular(XpRadius.m),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: ShapeDecoration(
              color: fg.withValues(alpha: item.enabled ? 0.12 : 0.08),
              shape: XpShape.smooth(
                borderRadius: BorderRadius.circular(XpRadius.m),
              ),
            ),
            child: AppIcon(icon: item.icon, size: 22, color: fg),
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
