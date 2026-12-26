import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/amount.dart';
import '../../data/database/app_database.dart';
import '../../data/repositories/tag_repository.dart';
import '../../state/providers.dart';
import '../layout/xp_page_scaffold_mixin.dart';
import '../tokens/design_tokens.dart';
import '../widgets/tag_avatar.dart';
import '../widgets/xp_card.dart';
import '../widgets/xp_empty_state.dart';
import '../widgets/xp_fab.dart';
import '../widgets/xp_param_row.dart';
import '../widgets/xp_sheet.dart';
import '../widgets/xp_skeleton.dart';
import '../widgets/xp_snack.dart';
import 'tag_category_manage_page.dart';
import 'tag_detail_page.dart';
import 'tag_form_page.dart';

enum _TagSort {
  defaultSort('默认排序'),
  countDesc('使用次数从高到低'),
  countAsc('使用次数从低到高'),
  expenseDesc('累计支出从高到低'),
  expenseAsc('累计支出从低到高');

  const _TagSort(this.label);

  final String label;
}

const String _kFilterAll = '__filter_all__';
const String _kFilterByCategory = '__filter_by_category__';
const String _kUnclassifiedValue = '__unclassified__';

/// 标签管理页：概览统计 + 分类筛选/折叠 + 排序 + 新增/编辑/删除。
class TagManagePage extends ConsumerStatefulWidget {
  const TagManagePage({super.key});

  @override
  ConsumerState<TagManagePage> createState() => _TagManagePageState();
}

class _TagManagePageState extends ConsumerState<TagManagePage>
    with XpPageScaffold<TagManagePage> {
  String? _filterGroup;
  _TagSort _sort = _TagSort.defaultSort;
  final Set<String> _collapsed = <String>{};

  @override
  Widget build(BuildContext context) {
    final tagsAsync = ref.watch(tagsProvider);
    final stats = ref.watch(tagStatsProvider).valueOrNull ?? const {};
    final groups =
        ref.watch(tagGroupsProvider).valueOrNull ?? const <TagGroup>[];
    return buildXpScaffold(
      appBar: AppBar(
        title: const Text('标签管理'),
        actions: [
          IconButton(
            tooltip: '分类管理',
            icon: const Icon(Icons.folder_outlined),
            onPressed: () {
              Navigator.of(context).push<void>(
                XpRoute<void>(builder: (_) => const TagCategoryManagePage()),
              );
            },
          ),
        ],
      ),
      body: tagsAsync.when(
        loading: () => const XpSkeletonList(itemCount: 3),
        error: (e, _) => XpErrorState(
          title: '标签加载失败',
          message: '$e',
          actionLabel: '重试',
          onAction: () => ref.invalidate(tagsProvider),
        ),
        data: (tags) {
          if (tags.isEmpty) {
            return const Center(
              child: XpEmptyState(
                icon: Icons.label_outline,
                title: '暂无标签',
                message: '点击右下角新增',
              ),
            );
          }
          return _buildList(context, tags, groups, stats);
        },
      ),
      floatingActionButton: XpFab(
        onPressed: _openForm,
        icon: const Icon(Icons.add),
        label: const Text('新增标签'),
      ),
    );
  }

  Widget _buildList(
    BuildContext context,
    List<Tag> tags,
    List<TagGroup> groups,
    Map<String, TagStat> stats,
  ) {
    final groupById = {for (final g in groups) g.id: g};
    final sortedGroups = [...groups]
      ..sort(
        (a, b) => a.sort != b.sort
            ? a.sort.compareTo(b.sort)
            : a.createdAt.compareTo(b.createdAt),
      );

    bool isUnclassified(Tag t) =>
        t.groupId == null || !groupById.containsKey(t.groupId);

    // 没有自定义分类（或选中的分类已被删除）时隐藏筛选，等价于「全部」。
    var filter = _filterGroup;
    if (sortedGroups.isEmpty ||
        (filter != null &&
            filter != _kUnclassifiedValue &&
            !groupById.containsKey(filter))) {
      filter = null;
    }

    final visible = [
      for (final t in tags)
        if (filter == null ||
            (filter == _kUnclassifiedValue
                ? isUnclassified(t)
                : t.groupId == filter))
          t,
    ];

    // 概览统计跟随筛选条件。
    var totalCount = 0;
    var totalExpense = 0;
    var totalIncome = 0;
    for (final t in visible) {
      final s = stats[t.id] ?? TagStat.empty;
      totalCount += s.count;
      totalExpense += s.expense;
      totalIncome += s.income;
    }

    int compare(Tag a, Tag b) {
      final sa = stats[a.id] ?? TagStat.empty;
      final sb = stats[b.id] ?? TagStat.empty;
      int fallback() {
        if (a.sort != b.sort) return a.sort.compareTo(b.sort);
        return a.name.compareTo(b.name);
      }

      switch (_sort) {
        case _TagSort.defaultSort:
          return fallback();
        case _TagSort.countDesc:
          final c = sb.count.compareTo(sa.count);
          return c != 0 ? c : fallback();
        case _TagSort.countAsc:
          final c = sa.count.compareTo(sb.count);
          return c != 0 ? c : fallback();
        case _TagSort.expenseDesc:
          final c = sb.expense.compareTo(sa.expense);
          return c != 0 ? c : fallback();
        case _TagSort.expenseAsc:
          final c = sa.expense.compareTo(sb.expense);
          return c != 0 ? c : fallback();
      }
    }

    final sections = <_Section>[];
    if (filter == null) {
      for (final g in sortedGroups) {
        final list = visible.where((t) => t.groupId == g.id).toList()
          ..sort(compare);
        if (list.isNotEmpty) {
          sections.add(_Section(key: g.id, title: g.name, tags: list));
        }
      }
      final unc = visible.where(isUnclassified).toList()..sort(compare);
      if (unc.isNotEmpty) {
        sections.add(
          _Section(key: _kUnclassifiedValue, title: '未分类', tags: unc),
        );
      }
    } else if (filter == _kUnclassifiedValue) {
      final unc = [...visible]..sort(compare);
      if (unc.isNotEmpty) {
        sections.add(
          _Section(key: _kUnclassifiedValue, title: '未分类', tags: unc),
        );
      }
    } else {
      final g = groupById[filter];
      if (g != null && visible.isNotEmpty) {
        sections.add(
          _Section(key: g.id, title: g.name, tags: [...visible]..sort(compare)),
        );
      }
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            XpSpacing.l,
            XpSpacing.s,
            XpSpacing.l,
            0,
          ),
          child: XpCard(
            padding: const EdgeInsets.all(XpSpacing.l),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _OverviewCell(
                        label: '标签总数',
                        value: '${visible.length}',
                      ),
                    ),
                    Expanded(
                      child: _OverviewCell(
                        label: '累计使用次数',
                        value: '$totalCount',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: XpSpacing.m),
                Row(
                  children: [
                    Expanded(
                      child: _OverviewCell(
                        label: '累计收入',
                        value: '¥${formatYuan(totalIncome)}',
                        color: XpSemanticColors.income,
                      ),
                    ),
                    Expanded(
                      child: _OverviewCell(
                        label: '累计支出',
                        value: '¥${formatYuan(totalExpense)}',
                        color: XpSemanticColors.expense,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: XpSpacing.s),
        _buildToolbar(context, sortedGroups, groupById, filter),
        const SizedBox(height: XpSpacing.s),
        Expanded(
          child: sections.isEmpty
              ? const Center(
                  child: XpEmptyState(
                    icon: Icons.label_outline,
                    title: '没有符合条件的标签',
                    message: '换一个分类看看',
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(
                    XpSpacing.l,
                    0,
                    XpSpacing.l,
                    96,
                  ),
                  children: [
                    for (final s in sections) ...[
                      _SectionHeader(
                        title: s.title,
                        count: s.tags.length,
                        collapsed: _collapsed.contains(s.key),
                        onTap: filter != null
                            ? null
                            : () => setState(() {
                                if (!_collapsed.remove(s.key)) {
                                  _collapsed.add(s.key);
                                }
                              }),
                      ),
                      if (!_collapsed.contains(s.key) || filter != null)
                        XpCard(
                          padding: EdgeInsets.zero,
                          clipBehavior: Clip.antiAlias,
                          child: Column(
                            children: [
                              for (var i = 0; i < s.tags.length; i++) ...[
                                if (i > 0) const XpParamDivider(),
                                _TagRow(
                                  tag: s.tags[i],
                                  groupLabel: s.title,
                                  stat: stats[s.tags[i].id] ?? TagStat.empty,
                                  onDelete: () => _delete(s.tags[i]),
                                  onDetail: () => _openDetail(s.tags[i]),
                                ),
                              ],
                            ],
                          ),
                        ),
                      const SizedBox(height: XpSpacing.m),
                    ],
                  ],
                ),
        ),
      ],
    );
  }

  Widget _buildToolbar(
    BuildContext context,
    List<TagGroup> sortedGroups,
    Map<String, TagGroup> groupById,
    String? filter,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    Widget capsule(Widget child) => Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(XpRadius.pill),
      ),
      child: child,
    );

    Widget capsuleContent({required IconData icon, required String label}) {
      return Padding(
        padding: const EdgeInsets.only(
          left: XpSpacing.m,
          right: XpSpacing.xs,
          top: 6,
          bottom: 6,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: scheme.onSurfaceVariant),
            const SizedBox(width: 4),
            Text(
              label,
              style: textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            Icon(
              Icons.arrow_drop_down,
              size: 18,
              color: scheme.onSurfaceVariant,
            ),
          ],
        ),
      );
    }

    var filterLabel = '筛选';
    if (filter == _kUnclassifiedValue) {
      filterLabel = '未分类';
    } else if (filter != null) {
      filterLabel = groupById[filter]?.name ?? '筛选';
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: XpSpacing.l),
      child: Row(
        children: [
          if (sortedGroups.isNotEmpty)
            capsule(
              PopupMenuButton<String>(
                padding: EdgeInsets.zero,
                initialValue: filter == null ? _kFilterAll : _kFilterByCategory,
                onSelected: (v) {
                  if (v == _kFilterAll) {
                    setState(() => _filterGroup = null);
                  } else {
                    _pickCategoryFilter(sortedGroups);
                  }
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(value: _kFilterAll, child: Text('全部')),
                  PopupMenuItem(
                    value: _kFilterByCategory,
                    child: Text('按分类筛选'),
                  ),
                ],
                child: capsuleContent(
                  icon: Icons.filter_list,
                  label: filterLabel,
                ),
              ),
            ),
          const Spacer(),
          capsule(
            PopupMenuButton<_TagSort>(
              padding: EdgeInsets.zero,
              initialValue: _sort,
              onSelected: (v) => setState(() => _sort = v),
              itemBuilder: (context) => [
                for (final s in _TagSort.values)
                  PopupMenuItem(value: s, child: Text(s.label)),
              ],
              child: capsuleContent(
                icon: Icons.swap_vert,
                label: '排序：${_sort.label}',
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickCategoryFilter(List<TagGroup> groups) async {
    final picked = await showXpSheet<String>(
      context: context,
      heightFactor: 0.65,
      builder: (_) =>
          _TagCategoryFilterSheet(groups: groups, selectedId: _filterGroup),
    );
    if (picked == null || !mounted) return;
    setState(() => _filterGroup = picked.isEmpty ? null : picked);
  }

  Future<void> _delete(Tag tag) async {
    final confirmed = await confirmXpDialog(
      context,
      title: '删除标签',
      content: '确定删除「${tag.name}」？关联账单上的标签将同步移除。',
      confirmLabel: '删除',
      danger: true,
    );
    if (confirmed && mounted) {
      try {
        await ref.read(tagRepoProvider).delete(tag.id);
      } catch (e) {
        if (mounted) showXpSnack(context, '删除失败：$e', error: true);
      }
    }
  }

  void _openDetail(Tag tag) {
    Navigator.of(
      context,
    ).push<void>(XpRoute<void>(builder: (_) => TagDetailPage(tagId: tag.id)));
  }

  void _openForm() {
    Navigator.of(
      context,
    ).push<void>(XpRoute<void>(builder: (_) => const TagFormPage()));
  }
}

class _Section {
  const _Section({required this.key, required this.title, required this.tags});

  final String key;
  final String title;
  final List<Tag> tags;
}

class _OverviewCell extends StatelessWidget {
  const _OverviewCell({required this.label, required this.value, this.color});

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w700, color: color)
                .tabular,
          ),
        ),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.count,
    required this.collapsed,
    required this.onTap,
  });

  final String title;
  final int count;
  final bool collapsed;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(XpRadius.s),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: XpSpacing.xs,
          vertical: XpSpacing.s,
        ),
        child: Row(
          children: [
            Text(
              '$title（$count）',
              style: textTheme.labelLarge?.copyWith(
                color: scheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
            const Spacer(),
            if (onTap != null)
              Icon(
                collapsed ? Icons.expand_more : Icons.expand_less,
                size: 18,
                color: scheme.onSurfaceVariant,
              ),
          ],
        ),
      ),
    );
  }
}

class _TagRow extends StatelessWidget {
  const _TagRow({
    required this.tag,
    required this.groupLabel,
    required this.stat,
    required this.onDelete,
    required this.onDetail,
  });

  final Tag tag;
  final String groupLabel;
  final TagStat stat;
  final VoidCallback onDelete;
  final VoidCallback onDetail;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return InkWell(
      onTap: onDetail,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          XpSpacing.l,
          XpSpacing.s,
          XpSpacing.s,
          XpSpacing.s,
        ),
        child: Row(
          children: [
            TagAvatar(icon: tag.icon, color: tag.color, size: 36),
            const SizedBox(width: XpSpacing.m),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(tag.name, style: textTheme.bodyLarge),
                  const SizedBox(height: 1),
                  Text(
                    '$groupLabel · 使用 ${stat.count} 次',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: XpSpacing.s),
            Text(
              '¥${formatYuan(stat.expense)}',
              style: textTheme.bodyMedium
                  ?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: XpSemanticColors.expense,
                  )
                  .tabular,
            ),
            IconButton(
              onPressed: onDelete,
              tooltip: '删除标签',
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

/// 按分类筛选弹窗：竖向列出用户新建的分类（末尾带「未分类」）。
class _TagCategoryFilterSheet extends StatelessWidget {
  const _TagCategoryFilterSheet({required this.groups, this.selectedId});

  final List<TagGroup> groups;
  final String? selectedId;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            XpSpacing.l,
            XpSpacing.s,
            XpSpacing.l,
            XpSpacing.s,
          ),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              '按分类筛选',
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.only(bottom: XpSpacing.l),
            children: [
              for (final g in groups)
                ListTile(
                  leading: Icon(
                    Icons.folder_outlined,
                    color: scheme.onSurfaceVariant,
                  ),
                  title: Text(g.name),
                  trailing: selectedId == g.id
                      ? Icon(Icons.check, color: scheme.primary)
                      : null,
                  onTap: () => Navigator.pop(context, g.id),
                ),
              ListTile(
                leading: Icon(
                  Icons.label_off_outlined,
                  color: scheme.onSurfaceVariant,
                ),
                title: const Text('未分类'),
                trailing: selectedId == _kUnclassifiedValue
                    ? Icon(Icons.check, color: scheme.primary)
                    : null,
                onTap: () => Navigator.pop(context, _kUnclassifiedValue),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
