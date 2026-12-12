import 'package:flutter/material.dart';

import '../layout/xp_page_scaffold_mixin.dart';
import '../tokens/design_tokens.dart';
import '../widgets/xp_accent_icon.dart';
import '../widgets/xp_feature_grid.dart';
import '../widgets/xp_list.dart';

/// 全部功能页：功能项超过宫格容量（8 格）后，从「更多」进入的全量列表。
///
/// 与我的页宫格共用同一份 [XpFeatureItem] 数据，不另写一份功能清单。
class AllFeaturesPage extends StatefulWidget {
  const AllFeaturesPage({super.key, required this.items});

  final List<XpFeatureItem> items;

  @override
  State<AllFeaturesPage> createState() => _AllFeaturesPageState();
}

class _AllFeaturesPageState extends State<AllFeaturesPage>
    with XpPageScaffold<AllFeaturesPage> {
  @override
  Widget build(BuildContext context) {
    return buildXpScaffold(
      appBar: AppBar(title: const Text('全部功能')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          XpSpacing.l,
          XpSpacing.s,
          XpSpacing.l,
          32,
        ),
        children: [
          XpListCard(
            children: [
              for (final item in widget.items) _FeatureRow(item: item),
            ],
          ),
        ],
      ),
    );
  }
}

class _FeatureRow extends StatelessWidget {
  const _FeatureRow({required this.item});

  final XpFeatureItem item;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return InkWell(
      onTap: item.onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: XpSpacing.l,
          vertical: XpSpacing.m + 2,
        ),
        child: Row(
          children: [
            XpAccentIcon(
              accent: item.accent,
              icon: item.icon,
              tileSize: 36,
              iconSize: 20,
              enabled: item.enabled,
            ),
            const SizedBox(width: XpSpacing.m),
            Expanded(
              child: Text(
                item.title,
                style: textTheme.bodyLarge?.copyWith(
                  color: item.enabled ? null : colorScheme.onSurfaceVariant,
                ),
              ),
            ),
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
