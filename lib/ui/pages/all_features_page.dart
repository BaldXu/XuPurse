import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/mine_feature_order_provider.dart';
import '../layout/xp_page_scaffold_mixin.dart';
import '../tokens/design_tokens.dart';
import '../widgets/xp_accent_icon.dart';
import '../widgets/xp_feature_grid.dart';
import '../widgets/xp_list.dart';
import '../widgets/xp_snack.dart';
import 'feature_order_page.dart';
import 'page_registry.dart';

/// 更多功能页：只展示宫格（前 7 格）装不下、未在我的页展示的入口。
///
/// 数据来自 [mineFeatureEntriesProvider]，与「我的」页宫格共用同一份顺序；
/// 标题栏右侧的设置按钮进入「调整功能顺序」页。
class AllFeaturesPage extends ConsumerStatefulWidget {
  const AllFeaturesPage({super.key});

  @override
  ConsumerState<AllFeaturesPage> createState() => _AllFeaturesPageState();
}

class _AllFeaturesPageState extends ConsumerState<AllFeaturesPage>
    with XpPageScaffold<AllFeaturesPage> {
  @override
  Widget build(BuildContext context) {
    final ordered = ref.watch(mineFeatureEntriesProvider);
    final overflowStart = XpFeatureGrid.overflowStart(ordered.length);
    final overflow = overflowStart == null
        ? const <XpPageEntry>[]
        : ordered.sublist(overflowStart);
    return buildXpScaffold(
      appBar: AppBar(
        title: const Text('更多功能'),
        actions: [
          IconButton(
            onPressed: () => Navigator.of(
              context,
            ).push(XpRoute(builder: (_) => const FeatureOrderPage())),
            tooltip: '调整功能顺序',
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          XpSpacing.l,
          XpSpacing.s,
          XpSpacing.l,
          32,
        ),
        children: [
          XpListCard(
            children: [for (final entry in overflow) _buildRow(entry)],
          ),
        ],
      ),
    );
  }

  Widget _buildRow(XpPageEntry entry) {
    final unlocked = entry.isUnlocked?.call(ref) ?? true;
    return _FeatureRow(
      entry: entry,
      enabled: unlocked,
      onTap: () {
        if (!unlocked) {
          showXpSnack(context, entry.lockedMessage);
          return;
        }
        Navigator.of(context).push(XpRoute(builder: (_) => entry.buildPage()));
      },
    );
  }
}

class _FeatureRow extends StatelessWidget {
  const _FeatureRow({
    required this.entry,
    required this.enabled,
    required this.onTap,
  });

  final XpPageEntry entry;
  final bool enabled;
  final VoidCallback onTap;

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
            XpAccentIcon(
              accent: entry.accent,
              icon: entry.icon,
              tileSize: 36,
              iconSize: 20,
              enabled: enabled,
            ),
            const SizedBox(width: XpSpacing.m),
            Expanded(
              child: Text(
                entry.title,
                style: textTheme.bodyLarge?.copyWith(
                  color: enabled ? null : colorScheme.onSurfaceVariant,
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
