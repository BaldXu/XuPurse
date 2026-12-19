import 'package:flutter/material.dart';

import '../../core/constants/enums.dart';
import '../../core/utils/amount.dart';
import '../../data/database/app_database.dart';
import '../tokens/design_tokens.dart';
import 'app_icon.dart';

/// 快照行：类型图标 + 备注/类型 + 时间 + 余额。
class SnapshotTile extends StatelessWidget {
  const SnapshotTile({super.key, required this.snap});

  final BalanceSnapshot snap;

  static String labelOf(int type) => switch (type) {
    SnapshotType.expense => '支出',
    SnapshotType.income => '收入',
    SnapshotType.transferOut => '转出',
    SnapshotType.transferIn => '转入',
    SnapshotType.manual => '手动调账',
    SnapshotType.historical => '历史快照',
    SnapshotType.refund => '退款回补',
    _ => '快照',
  };

  static IconData iconOf(int type) => switch (type) {
    SnapshotType.expense => Icons.south_west,
    SnapshotType.income => Icons.north_east,
    SnapshotType.transferOut => Icons.call_made,
    SnapshotType.transferIn => Icons.call_received,
    SnapshotType.manual => Icons.tune,
    SnapshotType.historical => Icons.history,
    SnapshotType.refund => Icons.replay,
    _ => Icons.bookmark_outline,
  };

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final dt = DateTime.fromMillisecondsSinceEpoch(snap.timestamp);
    final note = snap.note;
    return ListTile(
      dense: true,
      leading: AppIcon(
        icon: iconOf(snap.type),
        size: 20,
        color: colorScheme.onSurfaceVariant,
      ),
      title: Text(
        '${note != null && note.isNotEmpty ? '$note · ' : ''}'
        '${labelOf(snap.type)}',
        style: textTheme.bodyMedium,
      ),
      subtitle: Text(
        '${dt.year}-${dt.month.toString().padLeft(2, '0')}-'
        '${dt.day.toString().padLeft(2, '0')} '
        '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}',
        style: textTheme.labelSmall,
      ),
      trailing: Text(
        formatYuan(snap.balance),
        style: textTheme.bodyMedium
            ?.copyWith(fontWeight: FontWeight.w600)
            .tabular,
      ),
    );
  }
}
