import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/date_label.dart';
import '../../data/database/app_database.dart';
import '../../state/providers.dart';
import '../layout/xp_page_scaffold_mixin.dart';
import '../tokens/design_tokens.dart';
import '../widgets/account_context_line.dart';
import '../widgets/snapshot_tile.dart';
import '../widgets/xp_card.dart';
import '../widgets/xp_empty_state.dart';
import '../widgets/xp_filter_chip_bar.dart';
import '../widgets/xp_list.dart';
import '../widgets/xp_search_field.dart';
import '../widgets/xp_skeleton.dart';

/// 某个账户的完整历史快照：搜索（备注/类型）+ 快照类型筛选 + 按日分组。
///
/// 从账户详情的「查看更多」进入。
class AccountSnapshotsPage extends ConsumerStatefulWidget {
  const AccountSnapshotsPage({super.key, required this.account});

  final Account account;

  @override
  ConsumerState<AccountSnapshotsPage> createState() =>
      _AccountSnapshotsPageState();
}

class _AccountSnapshotsPageState extends ConsumerState<AccountSnapshotsPage>
    with XpPageScaffold<AccountSnapshotsPage> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';
  int? _type;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _clearFilters() {
    _searchCtrl.clear();
    setState(() {
      _query = '';
      _type = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return buildXpScaffold(
      appBar: AppBar(title: const Text('历史快照')),
      buildBody: (context) {
        final snapshotsAsync = ref.watch(snapshotsProvider);
        return snapshotsAsync.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(XpSpacing.l),
            child: XpSkeletonList(itemCount: 8),
          ),
          error: (e, _) => XpErrorState(
            title: '历史快照加载失败',
            message: '$e',
            actionLabel: '重试',
            onAction: () => ref.invalidate(snapshotsProvider),
          ),
          data: (all) {
            final snaps = [
              for (final snap in all)
                if (snap.accountId == widget.account.id) snap,
            ]..sort((a, b) => b.timestamp.compareTo(a.timestamp));
            if (snaps.isEmpty) {
              return const XpEmptyState(
                icon: Icons.bookmark_outline,
                title: '暂无快照',
                message: '记账或调账后，这里会记录余额变动轨迹',
              );
            }
            final typeCounts = <int, int>{};
            for (final snap in snaps) {
              typeCounts[snap.type] = (typeCounts[snap.type] ?? 0) + 1;
            }
            final types = typeCounts.keys.toList()
              ..sort((a, b) {
                final countCompare = (typeCounts[b] ?? 0).compareTo(
                  typeCounts[a] ?? 0,
                );
                return countCompare != 0 ? countCompare : a.compareTo(b);
              });
            final keyword = _query.trim().toLowerCase();
            final filtered = [
              for (final snap in snaps)
                if (_type == null || snap.type == _type)
                  if (keyword.isEmpty ||
                      '${snap.note ?? ''} ${SnapshotTile.labelOf(snap.type)}'
                          .toLowerCase()
                          .contains(keyword))
                    snap,
            ];
            final groups = _groupByDay(filtered);
            final filtering = keyword.isNotEmpty || _type != null;
            final countLabel = filtering
                ? '${filtered.length} / ${snaps.length} 条'
                : '共 ${snaps.length} 条';
            return Column(
              children: [
                AccountContextLine(
                  account: widget.account,
                  trailingLabel: countLabel,
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: XpSpacing.l),
                  child: XpSearchField(
                    controller: _searchCtrl,
                    hintText: '搜索备注 / 类型',
                    onChanged: (value) => setState(() => _query = value),
                  ),
                ),
                const SizedBox(height: XpSpacing.xs),
                XpFilterChipBar<int>(
                  options: [
                    for (final type in types)
                      XpFilterOption(
                        value: type,
                        label: SnapshotTile.labelOf(type),
                        icon: SnapshotTile.iconOf(type),
                      ),
                  ],
                  selected: _type,
                  onChanged: (value) => setState(() => _type = value),
                  allLabel: '全部类型',
                ),
                const SizedBox(height: XpSpacing.xs),
                Expanded(
                  child: filtered.isEmpty
                      ? XpEmptyState(
                          icon: Icons.search_off,
                          title: '没有符合条件的快照',
                          message: '换个关键词，或试试其他类型',
                          actionLabel: '清除筛选',
                          onAction: _clearFilters,
                        )
                      : ListView.separated(
                          padding: EdgeInsets.fromLTRB(
                            XpSpacing.l,
                            0,
                            XpSpacing.l,
                            32 + MediaQuery.paddingOf(context).bottom,
                          ),
                          itemCount: groups.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: XpSpacing.m),
                          itemBuilder: (_, index) =>
                              _SnapshotDayCard(group: groups[index]),
                        ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _SnapshotDayGroup {
  _SnapshotDayGroup({required this.day, required this.items});

  final DateTime day;
  final List<BalanceSnapshot> items;
}

List<_SnapshotDayGroup> _groupByDay(List<BalanceSnapshot> snaps) {
  final groups = <_SnapshotDayGroup>[];
  for (final snap in snaps) {
    final dt = DateTime.fromMillisecondsSinceEpoch(snap.timestamp);
    final day = DateTime(dt.year, dt.month, dt.day);
    if (groups.isEmpty || groups.last.day != day) {
      groups.add(_SnapshotDayGroup(day: day, items: [snap]));
    } else {
      groups.last.items.add(snap);
    }
  }
  return groups;
}

/// 快照按日分组卡：日期 + 条数 + 快照行。
class _SnapshotDayCard extends StatelessWidget {
  const _SnapshotDayCard({required this.group});

  final _SnapshotDayGroup group;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    return XpCard(
      padding: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              XpSpacing.l,
              XpSpacing.m,
              XpSpacing.l,
              XpSpacing.xs,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    formatDayLabel(group.day),
                    style: textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Text(
                  '${group.items.length} 条',
                  style: textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          for (var i = 0; i < group.items.length; i++) ...[
            if (i > 0) const XpRowDivider(),
            SnapshotTile(snap: group.items[i]),
          ],
        ],
      ),
    );
  }
}
