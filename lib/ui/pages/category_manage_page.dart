import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/enums.dart';
import '../../data/database/app_database.dart';
import '../../domain/services/category_service.dart';
import '../layout/xp_page_scaffold_mixin.dart';
import '../widgets/category_icon_badge.dart';
import '../widgets/xp_empty_state.dart';
import '../widgets/xp_fab.dart';
import '../widgets/xp_list.dart';
import '../widgets/xp_snack.dart';
import '../../state/providers.dart';
import '../tokens/design_tokens.dart';
import 'category_delete_flow.dart';
import 'category_form_page.dart';
import 'category_merge_page.dart';

/// 分类管理页（两级树；支出/收入/转账 三 tab）。
class CategoryManagePage extends ConsumerStatefulWidget {
  const CategoryManagePage({super.key});

  @override
  ConsumerState<CategoryManagePage> createState() => _CategoryManagePageState();
}

class _CategoryManagePageState extends ConsumerState<CategoryManagePage>
    with XpPageScaffold<CategoryManagePage> {
  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: buildXpScaffold(
        appBar: AppBar(
          title: const Text('分类管理'),
          actions: [
            TextButton(
              onPressed: () async {
                final merged = await Navigator.of(context).push<bool>(
                  XpRoute(builder: (_) => const CategoryMergePage()),
                );
                if (merged == true && context.mounted) {
                  showXpSnack(context, '分类合并完成');
                }
              },
              child: const Text('分类合并'),
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: '支出'),
              Tab(text: '收入'),
              Tab(text: '转账'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            for (final type in BillType.values) _CategoryList(type: type),
          ],
        ),
        floatingActionButton: Builder(
          builder: (fabContext) => XpFab(
            onPressed: () async {
              final tabController = DefaultTabController.of(fabContext);
              final initialType = BillType.values[tabController.index];
              final createdId = await Navigator.of(context).push<String>(
                XpRoute<String>(
                  builder: (_) =>
                      CategoryFormPage(initialType: initialType),
                ),
              );
              if (!mounted || createdId == null) return;
              final all =
                  ref.read(categoriesProvider).valueOrNull ??
                  const <Category>[];
              String? createdType;
              for (final c in all) {
                if (c.id == createdId) {
                  createdType = c.type;
                  break;
                }
              }
              if (createdType != null) {
                final index = BillType.values.indexWhere(
                  (t) => t.name == createdType,
                );
                if (index >= 0) tabController.animateTo(index);
              }
              if (context.mounted) showXpSnack(context, '分类已创建');
            },
            icon: const Icon(Icons.add),
            label: const Text('新增分类'),
          ),
        ),
      ),
    );
  }
}

/// 拖拽列表里的一行：一级分类，或某个一级分类下展开出来的子分类。
class _CategoryRow {
  const _CategoryRow(this.category, {this.parentId});

  final Category category;

  /// 所属层级：null = 一级分类层；非 null = 该父分类的子分类层（＝拖动范围）。
  final String? parentId;
}

class _CategoryList extends ConsumerStatefulWidget {
  const _CategoryList({required this.type});

  final BillType type;

  @override
  ConsumerState<_CategoryList> createState() => _CategoryListState();
}

class _CategoryListState extends ConsumerState<_CategoryList> {
  /// 已展开的一级分类 id；默认全部折叠（否则分类一多整屏铺开看不清）。
  final Set<String> _expanded = {};

  /// 拖拽落位后的本地排序值覆盖（id → sort，取值与写库值相同）；
  /// 写库成功/失败后立即清除，回到数据库真实顺序。
  final Map<String, int> _localSort = {};

  int _sortOf(Category c) => _localSort[c.id] ?? c.sort;

  @override
  Widget build(BuildContext context) {
    final all = ref.watch(categoriesProvider).valueOrNull ?? [];
    // 正常情况下顺序由库里 (sort, name) 决定；拖拽落位后先按本地覆盖值渲染，
    // 否则等写库回流的那一两帧里列表会先弹回原位再跳到新位置。
    final typed = all.where((c) => c.type == widget.type.name).toList()
      ..sort((a, b) {
        final bySort = _sortOf(a).compareTo(_sortOf(b));
        return bySort != 0 ? bySort : a.name.compareTo(b.name);
      });
    if (typed.isEmpty) {
      return const XpEmptyState(
        icon: Icons.category_outlined,
        title: '暂无分类',
        message: '点击右下角新增',
      );
    }
    final parents = typed.where((c) => c.parentId == null).toList();
    final childrenByParent = <String, List<Category>>{};
    for (final c in typed) {
      if (c.parentId != null) {
        (childrenByParent[c.parentId!] ??= []).add(c);
      }
    }
    // 拉平成一维行（一级分类 + 其展开的子分类），交给 ReorderableListView 拖动。
    final rows = <_CategoryRow>[];
    for (final parent in parents) {
      rows.add(_CategoryRow(parent));
      if (_expanded.contains(parent.id)) {
        for (final child in childrenByParent[parent.id] ?? const <Category>[]) {
          rows.add(_CategoryRow(child, parentId: parent.id));
        }
      }
    }
    return ReorderableListView.builder(
      padding: const EdgeInsets.fromLTRB(
        XpSpacing.l,
        XpSpacing.s,
        XpSpacing.l,
        96,
      ),
      // 关掉桌面端默认的拖拽把手，统一「长按整行」拖动（手机/桌面手势一致）。
      buildDefaultDragHandles: false,
      header: rows.length > 1 ? _buildDragHint(context) : null,
      itemCount: rows.length,
      onReorderItem: (oldIndex, newIndex) => _reorder(rows, oldIndex, newIndex),
      itemBuilder: (context, i) {
        final row = rows[i];
        final category = row.category;
        final isParent = row.parentId == null;
        final childCount = childrenByParent[category.id]?.length ?? 0;
        // 组 = 一个一级分类 + 它展开出来的子分类；组内行拼成一张圆角卡，
        // 组与组之间留 8dp，与全站「分组卡列表」同一套视觉。
        final isGroupStart = isParent;
        final isGroupEnd = i + 1 >= rows.length || rows[i + 1].parentId == null;
        return Column(
          key: ValueKey('${isParent ? 'p' : 'c'}-${category.id}'),
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isGroupStart && i > 0) const SizedBox(height: XpSpacing.s),
            _CategoryGroupSurface(
              isFirst: isGroupStart,
              isLast: isGroupEnd,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ReorderableDelayedDragStartListener(
                    index: i,
                    child: _SwipeRevealTile(
                      onDelete: () => _delete(category),
                      child: _CategoryTile(
                        category: category,
                        indent: !isParent,
                        childCount: childCount,
                        expanded: isParent && _expanded.contains(category.id),
                        onToggleExpand: isParent
                            ? () => _toggleExpand(category.id)
                            : null,
                        // 一级分类：点击整行 = 展开/收起（无子分类时进编辑）；
                        // 子分类：点击整行 = 编辑。
                        onTap: isParent
                            ? (childCount > 0
                                  ? () => _toggleExpand(category.id)
                                  : null)
                            : () => _edit(category),
                        onEdit: () => _edit(category),
                      ),
                    ),
                  ),
                  if (!isGroupEnd) const XpRowDivider(),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  /// 列表顶部提示（ReorderableListView 的 header 不参与拖动）。
  Widget _buildDragHint(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      // 左右沿用列表自身 padding，这里只补上下留白。
      padding: const EdgeInsets.only(top: XpSpacing.xs, bottom: XpSpacing.s),
      child: Row(
        children: [
          Icon(
            Icons.drag_indicator,
            size: 16,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: XpSpacing.xs),
          Expanded(
            child: Text(
              '长按分类可上下拖动排序，一级分类与子分类各自在同层级内移动',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 长按拖动落位：只在同层级内移动（一级分类之间 / 同一父分类的子分类之间），
  /// 按落点顺序重新编号写库。只写 sort，**不改 parentId**，层级不会被拖动改掉。
  Future<void> _reorder(
    List<_CategoryRow> rows,
    int oldIndex,
    int newIndex,
  ) async {
    // onReorderItem 给的 newIndex 已经是「移除被拖项之后」的落位（3.41 起框架
    // 帮忙归一化），这里不要再做 newIndex > oldIndex 的减一修正。
    if (newIndex == oldIndex) return;
    final moved = rows[oldIndex];
    final scope = moved.parentId; // null = 一级分类层
    // 同层兄弟（保持当前显示顺序，且排除被拖动项）。
    final siblings = <String>[
      for (var i = 0; i < rows.length; i++)
        if (i != oldIndex && rows[i].parentId == scope) rows[i].category.id,
    ];
    // 落点：数一数「移除被拖项后、插入位之前的同层兄弟」有几个（必 ∈ [0, len]）。
    var pos = 0;
    var seen = 0;
    for (var i = 0; i < rows.length && seen < newIndex; i++) {
      if (i == oldIndex) continue;
      if (rows[i].parentId == scope) pos += 1;
      seen += 1;
    }
    siblings.insert(pos, moved.category.id);

    // 先本地渲染新顺序（编号规则与写库共用 siblingSortMap），写完再交回数据库顺序。
    final sorts = CategoryService.siblingSortMap(
      siblings,
      topLevel: scope == null,
    );
    setState(() => _localSort.addAll(sorts));
    try {
      await ref
          .read(categoryServiceProvider)
          .reorderSiblings(
            type: widget.type,
            orderedIds: siblings,
            topLevel: scope == null,
          );
    } catch (e) {
      if (mounted) showXpSnack(context, '排序失败：$e', error: true);
    } finally {
      _localSort.removeWhere((id, _) => sorts.containsKey(id));
      if (mounted) setState(() {});
    }
  }

  void _toggleExpand(String id) {
    setState(() {
      if (!_expanded.remove(id)) _expanded.add(id);
    });
  }

  Future<void> _edit(Category c) async {
    final savedId = await Navigator.of(context).push<String>(
      XpRoute<String>(builder: (_) => CategoryFormPage(category: c)),
    );
    if (savedId != null && mounted) showXpSnack(context, '分类已保存');
  }

  Future<void> _delete(Category c) async {
    await deleteCategoryFlow(
      context: context,
      ref: ref,
      category: c,
      createCategory: (type, parentId) => Navigator.of(context).push<String>(
        XpRoute<String>(
          builder: (_) => CategoryFormPage(
            initialType: type,
            parentId: parentId,
          ),
        ),
      ),
    );
  }
}
/// 分类行：分类自身图标 + 名称 + 展开箭头（一级分类且有子分类时）。
class _CategoryTile extends StatelessWidget {
  const _CategoryTile({
    required this.category,
    this.indent = false,
    this.childCount = 0,
    this.expanded = false,
    this.onToggleExpand,
    this.onTap,
    required this.onEdit,
  });

  final Category category;
  final bool indent;
  final int childCount;
  final bool expanded;
  final VoidCallback? onToggleExpand;
  final VoidCallback? onTap;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final color = _parseColor(category.color ?? '#4D3C77');
    final isParent = category.parentId == null;
    return InkWell(
      onTap: onTap,
      child: Padding(
        // 子分类在一级分类的文字列下缩进（一级行左 16，子分类再 +28）。
        padding: EdgeInsets.only(
          left: indent ? XpSpacing.l + 28 : XpSpacing.l,
          right: XpSpacing.s,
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
                  Text(category.name, style: textTheme.bodyLarge),
                  const SizedBox(height: 1),
                  Text(
                    isParent
                        ? (childCount > 0 ? '$childCount 个子分类' : '一级分类')
                        : '子分类',
                    style: textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            if (isParent && childCount > 0)
              IconButton(
                onPressed: onToggleExpand,
                tooltip: expanded ? '收起子分类' : '展开子分类',
                visualDensity: VisualDensity.compact,
                color: scheme.onSurfaceVariant,
                icon: AnimatedRotation(
                  turns: expanded ? 0.25 : 0,
                  duration: XpMotion.micro,
                  child: const Icon(Icons.chevron_right, size: 22),
                ),
              ),
            IconButton(
              onPressed: onEdit,
              tooltip: '编辑',
              visualDensity: VisualDensity.compact,
              color: scheme.onSurfaceVariant,
              icon: const Icon(Icons.edit_outlined, size: 18),
            ),
          ],
        ),
      ),
    );
  }
}

/// 分类分组卡的表面：一组（一级分类 + 其展开的子分类）拼成一张圆角卡。
///
/// 行是 ReorderableListView 的独立 item，所以每行各自一层表面、同色无边，
/// 只有组的首尾行带圆角——视觉上是连续的一张卡。
class _CategoryGroupSurface extends StatelessWidget {
  const _CategoryGroupSurface({
    required this.isFirst,
    required this.isLast,
    required this.child,
  });

  final bool isFirst;
  final bool isLast;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final cardTheme = Theme.of(context).cardTheme;
    return Material(
      color: cardTheme.color,
      clipBehavior: Clip.antiAlias,
      shape: XpShape.smooth(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(isFirst ? XpRadius.m : 0),
          bottom: Radius.circular(isLast ? XpRadius.m : 0),
        ),
      ),
      child: child,
    );
  }
}

/// 左滑露出删除按钮的列表项（自实现，项目无 flutter_slidable 依赖）。
///
/// - 向左拖动：前景左移，右侧露出固定宽度删除按钮；松手按位移/速度吸附。
/// - 展开态点击前景：先收起（不误触进入编辑）。
class _SwipeRevealTile extends StatefulWidget {
  const _SwipeRevealTile({required this.child, required this.onDelete});

  final Widget child;
  final VoidCallback onDelete;

  @override
  State<_SwipeRevealTile> createState() => _SwipeRevealTileState();
}

class _SwipeRevealTileState extends State<_SwipeRevealTile>
    with SingleTickerProviderStateMixin {
  /// 删除按钮宽度（等于前景最大左移距离）。
  static const double _actionWidth = 88;

  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: XpMotion.micro,
  );

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _onUpdate(DragUpdateDetails d) {
    _ctrl.value = (_ctrl.value - d.delta.dx / _actionWidth).clamp(0.0, 1.0);
  }

  void _onEnd(DragEndDetails d) {
    final vx = d.velocity.pixelsPerSecond.dx;
    if (vx < -300) {
      _ctrl.forward();
    } else if (vx > 300) {
      _ctrl.reverse();
    } else {
      _ctrl.value >= 0.5 ? _ctrl.forward() : _ctrl.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    final cardTheme = Theme.of(context).cardTheme;
    // 前景表面必须不透明：左滑时它要盖住背后的红色删除按钮。颜色取卡片色，
    // 否则行会变成页面底色、比所在的分组卡「挖了个洞」。
    final bg = cardTheme.color ?? Theme.of(context).cardColor;
    return GestureDetector(
      onHorizontalDragUpdate: _onUpdate,
      onHorizontalDragEnd: _onEnd,
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, _) {
          final offset = _actionWidth * _ctrl.value;
          return Stack(
            children: [
              // 背景：右侧删除按钮（被前景盖住，前景左移后露出）
              Positioned.fill(
                child: Row(
                  children: [
                    const Spacer(),
                    SizedBox(
                      width: _actionWidth,
                      height: double.infinity,
                      child: Material(
                        color: XpSemanticColors.danger,
                        child: InkWell(
                          onTap: () {
                            _ctrl.reverse();
                            widget.onDelete();
                          },
                          child: const Center(
                            child: Icon(
                              Icons.delete_outline,
                              color: Colors.white,
                              size: 22,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // 前景：不透明表面盖住背景，随拖动左移
              Transform.translate(
                offset: Offset(-offset, 0),
                child: Material(color: bg, child: widget.child),
              ),
              // 展开态：拦截前景点击，先收起
              if (_ctrl.value > 0)
                Positioned(
                  left: 0,
                  right: offset,
                  top: 0,
                  bottom: 0,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _ctrl.reverse(),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

Color _parseColor(String color) {
  final hex = color.replaceFirst('#', '');
  final value = int.tryParse(hex, radix: 16) ?? 0x4D3C77;
  return Color(0xFF000000 | value);
}
