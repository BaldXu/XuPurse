import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/ids.dart';
import '../../data/database/app_database.dart';
import '../../state/providers.dart';
import '../layout/xp_page_scaffold_mixin.dart';
import '../tokens/design_tokens.dart';
import '../widgets/tag_group_dialog.dart';
import '../widgets/xp_card.dart';
import '../widgets/xp_empty_state.dart';
import '../widgets/xp_fab.dart';
import '../widgets/xp_param_row.dart';
import '../widgets/xp_sheet.dart';
import '../widgets/xp_skeleton.dart';
import '../widgets/xp_snack.dart';

/// 标签分类管理页：查看/新建/重命名/删除标签分类。
class TagCategoryManagePage extends ConsumerStatefulWidget {
  const TagCategoryManagePage({super.key});

  @override
  ConsumerState<TagCategoryManagePage> createState() =>
      _TagCategoryManagePageState();
}

class _TagCategoryManagePageState extends ConsumerState<TagCategoryManagePage>
    with XpPageScaffold<TagCategoryManagePage> {
  bool _saving = false;

  @override
  Widget build(BuildContext context) {
    final groupsAsync = ref.watch(tagGroupsProvider);
    return buildXpScaffold(
      appBar: AppBar(title: const Text('标签分类')),
      body: groupsAsync.when(
        loading: () => const XpSkeletonList(itemCount: 3),
        error: (e, _) => XpErrorState(
          title: '分类加载失败',
          message: '$e',
          actionLabel: '重试',
          onAction: () => ref.invalidate(tagGroupsProvider),
        ),
        data: (groups) {
          if (groups.isEmpty) {
            return const Center(
              child: XpEmptyState(
                icon: Icons.folder_outlined,
                title: '还没有分类',
                message: '点击右下角新建分类',
              ),
            );
          }
          final tags = ref.watch(tagsProvider).valueOrNull ?? const <Tag>[];
          final counts = <String, int>{};
          for (final t in tags) {
            final gid = t.groupId;
            if (gid != null) counts[gid] = (counts[gid] ?? 0) + 1;
          }
          final sorted = [...groups]
            ..sort(
              (a, b) => a.sort != b.sort
                  ? a.sort.compareTo(b.sort)
                  : a.createdAt.compareTo(b.createdAt),
            );
          return ListView(
            padding: const EdgeInsets.fromLTRB(
              XpSpacing.l,
              XpSpacing.s,
              XpSpacing.l,
              96,
            ),
            children: [
              XpCard(
                padding: EdgeInsets.zero,
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    for (var i = 0; i < sorted.length; i++) ...[
                      if (i > 0) const XpParamDivider(),
                      _GroupRow(
                        group: sorted[i],
                        count: counts[sorted[i].id] ?? 0,
                        onEdit: () => _rename(sorted[i]),
                        onDelete: () =>
                            _delete(sorted[i], counts[sorted[i].id] ?? 0),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: XpFab(
        onPressed: _saving ? null : _create,
        icon: const Icon(Icons.add),
        label: const Text('新建分类'),
      ),
    );
  }

  Future<void> _create() async {
    final name = await showTagGroupNameDialog(context, title: '新建分类');
    if (name == null || !mounted) return;
    setState(() => _saving = true);
    try {
      await ref
          .read(tagRepoProvider)
          .insertGroup(
            TagGroupsCompanion.insert(
              id: genId(),
              name: name,
              createdAt: nowMs(),
            ),
          );
    } catch (e) {
      if (mounted) showXpSnack(context, '新建分类失败：$e', error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _rename(TagGroup group) async {
    final name = await showTagGroupNameDialog(
      context,
      title: '编辑分类名称',
      initialName: group.name,
      confirmLabel: '保存',
    );
    if (name == null || name == group.name || !mounted) return;
    try {
      await ref
          .read(tagRepoProvider)
          .updateGroup(group.id, TagGroupsCompanion(name: Value(name)));
      if (mounted) showXpSnack(context, '分类已保存');
    } catch (e) {
      if (mounted) showXpSnack(context, '保存失败：$e', error: true);
    }
  }

  Future<void> _delete(TagGroup group, int count) async {
    final ok = await confirmXpDialog(
      context,
      title: '删除分类',
      content: count > 0
          ? '删除「${group.name}」后，该分类下的 $count 个标签将变为「未分类」，标签图片、名称和历史账单不受影响。'
          : '确定删除「${group.name}」？',
      confirmLabel: '删除',
      danger: true,
    );
    if (!ok || !mounted) return;
    try {
      await ref.read(tagRepoProvider).deleteGroup(group.id);
    } catch (e) {
      if (mounted) showXpSnack(context, '删除分类失败：$e', error: true);
    }
  }
}

class _GroupRow extends StatelessWidget {
  const _GroupRow({
    required this.group,
    required this.count,
    required this.onEdit,
    required this.onDelete,
  });

  final TagGroup group;
  final int count;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return InkWell(
      onTap: onEdit,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: XpSpacing.l,
          vertical: XpSpacing.m,
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: ShapeDecoration(
                color: scheme.primary.withValues(alpha: 0.12),
                shape: XpShape.smooth(
                  borderRadius: BorderRadius.circular(XpRadius.s),
                ),
              ),
              child: Icon(
                Icons.folder_outlined,
                size: 20,
                color: scheme.primary,
              ),
            ),
            const SizedBox(width: XpSpacing.m),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(group.name, style: textTheme.bodyLarge),
                  const SizedBox(height: 1),
                  Text(
                    '$count 个标签',
                    style: textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: onDelete,
              tooltip: '删除分类',
              visualDensity: VisualDensity.compact,
              color: scheme.onSurfaceVariant,
              icon: const Icon(Icons.delete_outline, size: 20),
            ),
          ],
        ),
      ),
    );
  }
}
