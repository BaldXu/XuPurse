import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/enums.dart';
import '../../core/utils/app_colors.dart';
import '../../data/database/app_database.dart';
import '../../state/providers.dart';
import '../layout/xp_page_scaffold_mixin.dart';
import '../tokens/design_tokens.dart';
import '../widgets/category_color_picker.dart';
import '../widgets/category_icon_badge.dart';
import '../widgets/xp_card.dart';
import '../widgets/xp_empty_state.dart';
import '../widgets/xp_fab.dart';
import '../widgets/xp_list.dart';
import '../widgets/xp_search_field.dart';
import '../widgets/xp_skeleton.dart';
import '../widgets/xp_sliding_segmented.dart';
import 'category_merge_target_page.dart';

/// 分类合并页（分类管理页 - 标题栏「分类合并」进入）。
///
/// 第一步：勾选 2 个及以上同类型分类（分类只做两级，含子分类的一级分类
/// 不可勾选，只能勾选叶子分类）；「下一步」用标准页转场进入
/// [CategoryMergeTargetPage] 确认合并结果。
class CategoryMergePage extends ConsumerStatefulWidget {
  const CategoryMergePage({super.key});

  @override
  ConsumerState<CategoryMergePage> createState() => _CategoryMergePageState();
}

class _CategoryMergePageState extends ConsumerState<CategoryMergePage>
    with XpPageScaffold<CategoryMergePage> {
  /// 当前合并的类型（同类型才能合并）。
  BillType _type = BillType.expense;

  /// 已勾选的分类 id（按勾选先后保存，用于预填合并后的名称/图标/颜色）。
  final Set<String> _selected = {};

  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return buildXpScaffold(
      appBar: AppBar(
        title: const Text('分类合并'),
        actions: [
          if (_selected.isNotEmpty)
            TextButton(
              onPressed: () => setState(_selected.clear),
              child: const Text('清空'),
            ),
        ],
      ),
      body: _buildSelectStep(),
      floatingActionButton: XpFab(
        onPressed: _selected.length >= 2 ? _goTarget : null,
        icon: const Icon(Icons.arrow_forward),
        label: Text('下一步 · 已选 ${_selected.length} 个'),
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
      ),
    );
  }

  // ---------- 第一步：多选分类 ----------

  Widget _buildSelectStep() {
    return ref
        .watch(categoriesProvider)
        .when(
          loading: () => const Padding(
            padding: EdgeInsets.only(top: XpSpacing.m),
            child: XpSkeletonList(itemCount: 6),
          ),
          error: (e, _) => XpErrorState(
            title: '分类加载失败',
            message: '$e',
            actionLabel: '重试',
            onAction: () => ref.invalidate(categoriesProvider),
          ),
          data: _buildSelectBody,
        );
  }

  Widget _buildSelectBody(List<Category> all) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final typed = all.where((c) => c.type == _type.name).toList()
      ..sort((a, b) {
        final bySort = a.sort.compareTo(b.sort);
        return bySort != 0 ? bySort : a.name.compareTo(b.name);
      });
    final parents = typed.where((c) => c.parentId == null).toList();
    final childrenByParent = <String, List<Category>>{};
    for (final c in typed) {
      if (c.parentId != null) (childrenByParent[c.parentId!] ??= []).add(c);
    }
    final query = _query.trim().toLowerCase();
    final groups = <_MergeGroup>[];
    for (final parent in parents) {
      final kids = childrenByParent[parent.id] ?? const <Category>[];
      if (query.isEmpty) {
        groups.add(_MergeGroup(parent: parent, children: kids));
        continue;
      }
      final parentHit = parent.name.toLowerCase().contains(query);
      final matchedKids = parentHit
          ? kids
          : [
              for (final kid in kids)
                if (kid.name.toLowerCase().contains(query)) kid,
            ];
      if (parentHit || matchedKids.isNotEmpty) {
        groups.add(_MergeGroup(parent: parent, children: matchedKids));
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            XpSpacing.l,
            XpSpacing.s,
            XpSpacing.l,
            0,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              XpSlidingSegmented<BillType>(
                items: const [
                  XpSegmentedItem(value: BillType.expense, label: '支出'),
                  XpSegmentedItem(value: BillType.income, label: '收入'),
                  XpSegmentedItem(value: BillType.transfer, label: '转账'),
                ],
                selected: _type,
                onChanged: (v) => setState(() {
                  _type = v;
                  _selected.clear();
                  _searchCtrl.clear();
                  _query = '';
                }),
              ),
              const SizedBox(height: XpSpacing.s),
              XpSearchField(
                controller: _searchCtrl,
                hintText: '搜索分类名称',
                onChanged: (v) => setState(() => _query = v),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            XpSpacing.l,
            XpSpacing.s,
            XpSpacing.l,
            XpSpacing.xs,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.info_outline,
                size: 16,
                color: scheme.onSurfaceVariant,
              ),
              const SizedBox(width: XpSpacing.xs),
              Expanded(
                child: Text(
                  '勾选 2 个及以上同类型分类合并；含子分类的一级分类不可勾选，请勾选它的子分类。',
                  style: textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: typed.isEmpty
              ? const XpEmptyState(
                  icon: Icons.category_outlined,
                  title: '暂无分类',
                  message: '该类型下还没有分类',
                )
              : groups.isEmpty
              ? const XpEmptyState(
                  icon: Icons.search_off,
                  title: '没有匹配的分类',
                  message: '换个关键词试试',
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(
                    XpSpacing.l,
                    XpSpacing.xs,
                    XpSpacing.l,
                    96,
                  ),
                  children: [
                    for (var i = 0; i < groups.length; i++) ...[
                      if (i > 0) const SizedBox(height: XpSpacing.s),
                      _buildGroupCard(
                        groups[i],
                        childrenByParent[groups[i].parent.id]?.length ?? 0,
                      ),
                    ],
                  ],
                ),
        ),
      ],
    );
  }

  Widget _buildGroupCard(_MergeGroup group, int childCount) {
    final parent = group.parent;
    // 分类只做两级：有子分类的一级分类不可勾选（不显示勾选框），
    // 只能勾选它的子分类（或没有子分类的一级分类）。
    final parentSelectable = childCount == 0;
    return XpCard(
      padding: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _MergeCategoryTile(
            category: parent,
            selectable: parentSelectable,
            checked: parentSelectable && _selected.contains(parent.id),
            subtitle: childCount > 0 ? '$childCount 个子分类' : '一级分类',
            onTap: parentSelectable ? () => _toggle(parent.id) : null,
          ),
          for (final child in group.children) ...[
            const XpRowDivider(),
            _MergeCategoryTile(
              category: child,
              indent: true,
              selectable: true,
              checked: _selected.contains(child.id),
              onTap: () => _toggle(child.id),
            ),
          ],
        ],
      ),
    );
  }

  void _toggle(String id) {
    setState(() {
      if (!_selected.remove(id)) _selected.add(id);
    });
  }

  // ---------- 下一步：标准页转场进入「合并结果」 ----------

  Future<void> _goTarget() async {
    if (_selected.length < 2) return;
    final all = ref.read(categoriesProvider).valueOrNull ?? const <Category>[];
    final firstId = _selected.first;
    Category? first;
    for (final c in all) {
      if (c.id == firstId) {
        first = c;
        break;
      }
    }
    final icon = first?.icon;
    final color = first?.color;
    final merged = await Navigator.of(context).push<bool>(
      XpRoute<bool>(
        builder: (_) => CategoryMergeTargetPage(
          type: _type,
          selectedIds: _selected.toList(),
          initialName: first?.name ?? '',
          initialIcon: (icon == null || icon.isEmpty) ? 'bookmark' : icon,
          initialColor: (color == null || color.isEmpty)
              ? kCategoryDefaultColor
              : color,
        ),
      ),
    );
    if (!mounted) return;
    if (merged == true) Navigator.of(context).pop(true);
  }
}

/// 列表分组：一个一级分类 + 其（可见的）子分类。
class _MergeGroup {
  const _MergeGroup({required this.parent, required this.children});

  final Category parent;
  final List<Category> children;
}

/// 合并分类列表里的一行：图标 + 名称/副标题 + 尾部勾选圈。
///
/// 不可选的行（含子分类的一级分类）不显示勾选圈，只做展示。
class _MergeCategoryTile extends StatelessWidget {
  const _MergeCategoryTile({
    required this.category,
    required this.checked,
    required this.selectable,
    this.subtitle,
    this.indent = false,
    this.onTap,
  });

  final Category category;
  final bool checked;
  final bool selectable;
  final String? subtitle;
  final bool indent;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final color = hexToColor(category.color, fallback: scheme.primary);
    return Ink(
      color: selectable && checked
          ? scheme.primary.withValues(alpha: 0.06)
          : Colors.transparent,
      child: InkWell(
        onTap: selectable ? onTap : null,
        child: Padding(
          padding: EdgeInsets.only(
            left: indent ? XpSpacing.l + 28 : XpSpacing.l,
            right: XpSpacing.l,
            top: XpSpacing.m,
            bottom: XpSpacing.m,
          ),
          child: Row(
            children: [
              CategoryIconBadge(
                icon: category.icon,
                color: color,
                size: 36,
                iconSize: 20,
              ),
              const SizedBox(width: XpSpacing.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      category.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodyLarge,
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 1),
                      Text(
                        subtitle!,
                        style: textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (selectable) ...[
                const SizedBox(width: XpSpacing.s),
                AnimatedContainer(
                  duration: XpMotion.micro,
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: checked ? scheme.primary : Colors.transparent,
                    border: Border.all(
                      color: checked ? scheme.primary : scheme.outlineVariant,
                      width: 1.5,
                    ),
                  ),
                  child: checked
                      ? Icon(Icons.check, size: 14, color: scheme.onPrimary)
                      : null,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
