import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/database/app_database.dart';
import '../../../state/providers.dart';
import '../../../state/quick_provider.dart';
import '../../layout/xp_page_scaffold_mixin.dart';
import '../../tokens/design_tokens.dart';
import '../../tokens/xp_accents.dart';
import '../../widgets/quick_entry_visuals.dart';
import '../../widgets/xp_card.dart';
import '../../widgets/xp_empty_state.dart';
import '../../widgets/xp_glass_menu.dart';
import '../../widgets/xp_param_row.dart';
import '../../widgets/xp_sheet.dart';
import '../../widgets/xp_skeleton.dart';
import '../../widgets/xp_snack.dart';
import '../../widgets/xp_switch.dart';
import 'quick_entry_form_page.dart';
import 'quick_recommendations_page.dart';

/// 快捷记账管理页：我的快捷记账 + 快捷记账推荐入口。
class QuickManagePage extends ConsumerStatefulWidget {
  const QuickManagePage({super.key});

  @override
  ConsumerState<QuickManagePage> createState() => _QuickManagePageState();
}

class _QuickManagePageState extends ConsumerState<QuickManagePage>
    with XpPageScaffold<QuickManagePage> {
  @override
  Widget build(BuildContext context) {
    final entriesAsync = ref.watch(quickEntriesProvider);
    return buildXpScaffold(
      appBar: AppBar(
        title: const Text('快捷记账'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: XpSpacing.xs),
            child: XpGlassPopover(
              semanticLabel: '快捷记账设置',
              width: 280,
              trigger: const SizedBox(
                width: 44,
                height: 44,
                child: Icon(Icons.settings_outlined, size: 22),
              ),
              contentBuilder: (_, __) => const _QuickSettingsPopover(),
            ),
          ),
        ],
      ),
      body: entriesAsync.when(
        loading: () => const XpSkeletonList(itemCount: 3),
        error: (e, _) => XpErrorState(
          title: '快捷记账加载失败',
          message: '$e',
          actionLabel: '重试',
          onAction: () => ref.invalidate(quickEntriesProvider),
        ),
        data: (entries) => _buildBody(entries),
      ),
    );
  }

  Widget _buildBody(List<QuickEntry> entries) {
    final categories =
        ref.watch(categoriesProvider).value ?? const <Category>[];
    final catById = {for (final c in categories) c.id: c};

    return ListView(
      padding: EdgeInsets.fromLTRB(
        XpSpacing.l,
        XpSpacing.s,
        XpSpacing.l,
        32 + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        _SectionHeader(
          title: '我的快捷记账',
          trailing: entries.length > 1
              ? TextButton(
                  onPressed: () => _reorder(entries),
                  child: const Text('排序'),
                )
              : null,
        ),
        _buildGrid(entries, catById),
        const SizedBox(height: XpSpacing.l),
        // 智能推荐 + 周期记账推荐统一收进独立页面（手动刷新分析）。
        XpCard(
          padding: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          child: XpParamRow(
            leadingIcon: Icons.auto_awesome_outlined,
            accent: XpAccent.quickEntry,
            label: '快捷记账推荐',
            subtitle: '根据历史账单，发现高频消费与周期消费',
            onTap: _openRecommendations,
          ),
        ),
      ],
    );
  }

  Widget _buildGrid(List<QuickEntry> entries, Map<String, Category> catById) {
    final tiles = <Widget>[
      for (final entry in entries)
        _QuickGridTile(
          entry: entry,
          category: catById[entry.categoryId],
          onTap: () => _editEntry(entry),
        ),
      _AddQuickTile(onTap: () => _createEntry()),
    ];
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: XpSpacing.s,
        crossAxisSpacing: XpSpacing.s,
        mainAxisExtent: 108,
      ),
      itemCount: tiles.length,
      itemBuilder: (_, i) => tiles[i],
    );
  }

  Future<void> _createEntry() async {
    final result = await QuickEntryFormPage.push(context);
    if (result == 'saved' && mounted) {
      showXpSnack(context, '已添加快捷记账');
    }
  }

  Future<void> _editEntry(QuickEntry entry) async {
    final result = await QuickEntryFormPage.push(context, entry: entry);
    if (!mounted) return;
    if (result == 'saved') {
      showXpSnack(context, '已保存');
    } else if (result == 'deleted') {
      showXpSnack(context, '已删除快捷项目');
    }
  }

  Future<void> _reorder(List<QuickEntry> entries) async {
    final ids = await showXpSheet<List<String>>(
      context: context,
      heightFactor: 0.6,
      builder: (_) => _ReorderSheet(entries: entries),
    );
    if (ids == null || !mounted) return;
    try {
      await ref.read(quickEntryServiceProvider).reorder(ids);
    } catch (e) {
      if (mounted) showXpSnack(context, '排序保存失败：$e', error: true);
    }
  }

  Future<void> _openRecommendations() async {
    await Navigator.of(context).push(
      XpRoute<void>(builder: (_) => const QuickRecommendationsPage()),
    );
  }
}

// -----------------------------------------------------------------------------
// 区块组件
// -----------------------------------------------------------------------------

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        XpSpacing.xs,
        XpSpacing.s,
        XpSpacing.xs,
        XpSpacing.s,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: Theme.of(
                context,
              ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// 网格里的快捷项目：图标 + 名称 + 金额提示。
class _QuickGridTile extends StatelessWidget {
  const _QuickGridTile({
    required this.entry,
    required this.category,
    required this.onTap,
  });

  final QuickEntry entry;
  final Category? category;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return XpCard(
      padding: const EdgeInsets.all(XpSpacing.s),
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          QuickEntryIcon(entry: entry, category: category, size: 40),
          const SizedBox(height: XpSpacing.xs),
          Text(
            entry.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 2),
          Text(
            quickEntryAmountLabel(entry),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.labelSmall
                ?.copyWith(color: scheme.onSurfaceVariant)
                .tabular,
          ),
        ],
      ),
    );
  }
}

class _AddQuickTile extends StatelessWidget {
  const _AddQuickTile({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return XpCard(
      padding: const EdgeInsets.all(XpSpacing.s),
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: ShapeDecoration(
              color: scheme.surfaceContainerHighest,
              shape: XpShape.smooth(
                borderRadius: BorderRadius.circular(XpRadius.m),
              ),
            ),
            alignment: Alignment.center,
            child: Icon(Icons.add, size: 22, color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: XpSpacing.xs),
          Text(
            '新增',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

/// 排序弹窗：长按拖拽，完成后回传新顺序。
class _ReorderSheet extends StatefulWidget {
  const _ReorderSheet({required this.entries});

  final List<QuickEntry> entries;

  @override
  State<_ReorderSheet> createState() => _ReorderSheetState();
}

class _ReorderSheetState extends State<_ReorderSheet> {
  late final List<QuickEntry> _items;

  @override
  void initState() {
    super.initState();
    _items = [...widget.entries];
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            XpSpacing.l,
            XpSpacing.s,
            XpSpacing.l,
            XpSpacing.s,
          ),
          child: Text(
            '调整顺序（长按拖动）',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
        Expanded(
          child: ReorderableListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: XpSpacing.s),
            itemCount: _items.length,
            // onReorderItem 给的 newIndex 已经是「移除被拖项之后」的落位。
            onReorderItem: (oldIndex, newIndex) {
              setState(() {
                final item = _items.removeAt(oldIndex);
                _items.insert(newIndex, item);
              });
            },
            itemBuilder: (context, i) {
              final e = _items[i];
              return ListTile(
                key: ValueKey(e.id),
                title: Text(e.name),
                trailing: ReorderableDragStartListener(
                  index: i,
                  child: const Icon(Icons.drag_handle),
                ),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(XpSpacing.m),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => Navigator.of(
                context,
              ).pop([for (final e in _items) e.id]),
              child: const Text('完成'),
            ),
          ),
        ),
      ],
    );
  }
}

/// 快捷记账设置液态弹窗：目前只有「首页显示快捷记账」开关（与偏好设置共用）。
class _QuickSettingsPopover extends ConsumerWidget {
  const _QuickSettingsPopover();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enabled = ref.watch(quickHomeCardEnabledProvider);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        XpSpacing.l,
        XpSpacing.m,
        XpSpacing.l,
        XpSpacing.m,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '快捷记账设置',
            style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: XpSpacing.s),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('首页显示快捷记账', style: textTheme.bodyMedium),
                    const SizedBox(height: 2),
                    Text(
                      '关闭后首页不展示快捷记账卡片',
                      style: textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: XpSpacing.s),
              XpSwitch(
                value: enabled,
                onChanged: (v) => ref
                    .read(quickHomeCardEnabledProvider.notifier)
                    .set(v),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
