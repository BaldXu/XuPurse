import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/enums.dart';
import '../../../core/utils/amount.dart';
import '../../../data/database/app_database.dart';
import '../../../domain/quick/quick_types.dart';
import '../../../domain/recurring/recurrence.dart';
import '../../../domain/services/quick_entry_service.dart';
import '../../../state/providers.dart';
import '../../../state/quick_provider.dart';
import '../../layout/xp_page_scaffold_mixin.dart';
import '../../tokens/design_tokens.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/quick_bookkeeping_actions.dart';
import '../../widgets/quick_entry_visuals.dart';
import '../../widgets/xp_card.dart';
import '../../widgets/xp_empty_state.dart';
import '../../widgets/xp_glass_menu.dart';
import '../../widgets/xp_sheet.dart';
import '../../widgets/xp_skeleton.dart';
import '../../widgets/xp_snack.dart';
import '../../widgets/xp_switch.dart';
import '../recurring/recurring_form_page.dart';
import 'quick_entry_form_page.dart';

/// 快捷记账管理页：我的快捷记账 / 智能推荐 / 周期记账推荐。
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
              contentBuilder: (_, close) =>
                  _QuickSettingsPopover(close: close),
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
        const _SectionHeader(title: '智能推荐'),
        _buildQuickSuggestions(),
        const SizedBox(height: XpSpacing.l),
        const _SectionHeader(title: '周期记账推荐'),
        _buildRecurringSuggestions(),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // 我的快捷记账
  // ---------------------------------------------------------------------------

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

  // ---------------------------------------------------------------------------
  // 智能推荐
  // ---------------------------------------------------------------------------

  Widget _buildQuickSuggestions() {
    final recsAsync = ref.watch(quickRecommendationsProvider);
    final categories =
        ref.watch(categoriesProvider).value ?? const <Category>[];
    final catById = {for (final c in categories) c.id: c};
    final recs = recsAsync.value;
    if (recs == null) {
      return recsAsync.hasError
          ? _RecError(
              onRetry: () => ref.invalidate(quickRecommendationsProvider),
            )
          : const Padding(
              padding: EdgeInsets.symmetric(vertical: XpSpacing.l),
              child: Center(child: CircularProgressIndicator()),
            );
    }
    if (recs.quick.isEmpty) {
      return const _EmptyHint('暂无高频消费推荐，记账一段时间后再来看看');
    }
    return Column(
      children: [
        for (var i = 0; i < recs.quick.length; i++) ...[
          if (i > 0) const SizedBox(height: XpSpacing.s),
          _QuickSuggestionCard(
            suggestion: recs.quick[i],
            category: catById[recs.quick[i].categoryId],
            onHistory: () => showQuickMatchesSheet(
              context,
              recs.quick[i].name,
              recs.quick[i].matches,
            ),
            onIgnore: () => _ignoreSuggestion(
              recs.quick[i].fingerprint,
              'quick',
            ),
            onAccept: () => _acceptQuickSuggestion(recs.quick[i]),
          ),
        ],
      ],
    );
  }

  Future<void> _acceptQuickSuggestion(QuickSuggestion s) async {
    try {
      await ref
          .read(quickEntryServiceProvider)
          .create(
            QuickEntryInput(
              name: s.name,
              icon: s.icon,
              type: BillType.expense,
              amountMode: s.amountMode,
              amount: s.amount,
              categoryId: s.categoryId,
              accountId: s.accountId,
              comment: s.comment,
            ),
          );
      if (mounted) showXpSnack(context, '已添加到「我的快捷记账」');
    } catch (e) {
      if (mounted) showXpSnack(context, '添加失败：$e', error: true);
    }
  }

  // ---------------------------------------------------------------------------
  // 周期记账推荐
  // ---------------------------------------------------------------------------

  Widget _buildRecurringSuggestions() {
    final recsAsync = ref.watch(quickRecommendationsProvider);
    final categories =
        ref.watch(categoriesProvider).value ?? const <Category>[];
    final catById = {for (final c in categories) c.id: c};
    final recs = recsAsync.value;
    if (recs == null) {
      return recsAsync.hasError
          ? _RecError(
              onRetry: () => ref.invalidate(quickRecommendationsProvider),
            )
          : const Padding(
              padding: EdgeInsets.symmetric(vertical: XpSpacing.l),
              child: Center(child: CircularProgressIndicator()),
            );
    }
    if (recs.recurring.isEmpty) {
      return const _EmptyHint('暂无周期消费推荐');
    }
    return Column(
      children: [
        for (var i = 0; i < recs.recurring.length; i++) ...[
          if (i > 0) const SizedBox(height: XpSpacing.s),
          _RecurringSuggestionCard(
            suggestion: recs.recurring[i],
            category: catById[recs.recurring[i].categoryId],
            onHistory: () => showQuickMatchesSheet(
              context,
              recs.recurring[i].name,
              recs.recurring[i].matches,
            ),
            onIgnore: () => _ignoreSuggestion(
              recs.recurring[i].fingerprint,
              'recurring',
            ),
            onAccept: () => _acceptRecurringSuggestion(recs.recurring[i]),
          ),
        ],
      ],
    );
  }

  Future<void> _acceptRecurringSuggestion(RecurringSuggestion s) async {
    final saved = await Navigator.of(context).push<bool>(
      XpRoute(
        builder: (_) => RecurringFormPage(
          prefill: RecurringPrefill(
            amount: s.amount,
            freq: s.freq,
            dayOfMonth: s.dayOfMonth,
            categoryId: s.categoryId,
            accountId: s.accountId,
            comment: s.comment,
            weekday: s.weekday,
            monthOfYear: s.monthOfYear,
            startAt: s.nextDate,
          ),
        ),
      ),
    );
    if (saved == true && mounted) {
      showXpSnack(context, '已创建周期记账');
    }
  }

  Future<void> _ignoreSuggestion(String fingerprint, String kind) async {
    try {
      await ref
          .read(quickBookkeepingControllerProvider)
          .ignoreRecommendation(fingerprint, kind);
      if (mounted) showXpSnack(context, '已忽略，90 天内不再推荐');
    } catch (e) {
      if (mounted) showXpSnack(context, '操作失败：$e', error: true);
    }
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

class _EmptyHint extends StatelessWidget {
  const _EmptyHint(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: XpSpacing.xs,
        vertical: XpSpacing.s,
      ),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          text,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

class _RecError extends StatelessWidget {
  const _RecError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: XpSpacing.s),
      child: Row(
        children: [
          Text(
            '推荐计算失败',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.error,
            ),
          ),
          const SizedBox(width: XpSpacing.s),
          TextButton(onPressed: onRetry, child: const Text('重试')),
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

/// 推荐图标（分类色底 + 语义图标）。
class _SuggestionIcon extends StatelessWidget {
  const _SuggestionIcon({this.icon, required this.category});

  final String? icon;
  final Category? category;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = quickCategoryColor(category, scheme);
    return Container(
      width: 40,
      height: 40,
      decoration: ShapeDecoration(
        color: color.withValues(alpha: 0.14),
        shape: XpShape.smooth(borderRadius: BorderRadius.circular(XpRadius.m)),
      ),
      alignment: Alignment.center,
      child: AppIcon(
        name: icon ?? category?.icon,
        icon: Icons.bolt,
        size: 21,
        color: color,
      ),
    );
  }
}

class _QuickSuggestionCard extends StatelessWidget {
  const _QuickSuggestionCard({
    required this.suggestion,
    required this.category,
    required this.onHistory,
    required this.onIgnore,
    required this.onAccept,
  });

  final QuickSuggestion suggestion;
  final Category? category;
  final VoidCallback onHistory;
  final VoidCallback onIgnore;
  final VoidCallback onAccept;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final amountLabel = suggestion.amountMode == QuickAmountMode.fixed
        ? '固定 ¥${formatYuan(suggestion.amount)}'
        : (suggestion.amount > 0
              ? '可变 · 上次 ¥${formatYuan(suggestion.amount)}'
              : '可变金额');
    return XpCard(
      padding: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: onHistory,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                XpSpacing.m,
                XpSpacing.m,
                XpSpacing.m,
                XpSpacing.s,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _SuggestionIcon(icon: suggestion.icon, category: category),
                      const SizedBox(width: XpSpacing.s),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              suggestion.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.bodyLarge?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${category?.name ?? '未分类'} · $amountLabel',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.labelSmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: XpSpacing.s),
                  for (final reason in suggestion.reasons)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 2),
                      child: Text(
                        '· $reason',
                        style: textTheme.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              XpSpacing.s,
              0,
              XpSpacing.s,
              XpSpacing.xs,
            ),
            child: Wrap(
              alignment: WrapAlignment.end,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 4,
              children: [
                TextButton(onPressed: onIgnore, child: const Text('忽略')),
                TextButton(onPressed: onHistory, child: const Text('查看记录')),
                FilledButton.tonal(
                  onPressed: onAccept,
                  child: const Text('添加为快捷记账'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RecurringSuggestionCard extends StatelessWidget {
  const _RecurringSuggestionCard({
    required this.suggestion,
    required this.category,
    required this.onHistory,
    required this.onIgnore,
    required this.onAccept,
  });

  final RecurringSuggestion suggestion;
  final Category? category;
  final VoidCallback onHistory;
  final VoidCallback onIgnore;
  final VoidCallback onAccept;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final next = suggestion.nextDate;
    final nextLabel = '${next.year}-${next.month.toString().padLeft(2, '0')}-'
        '${next.day.toString().padLeft(2, '0')}';
    return XpCard(
      padding: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: onHistory,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                XpSpacing.m,
                XpSpacing.m,
                XpSpacing.m,
                XpSpacing.s,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _SuggestionIcon(icon: suggestion.icon, category: category),
                      const SizedBox(width: XpSpacing.s),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              suggestion.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.bodyLarge?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${_freqLabel(suggestion)} · 约 ¥${formatYuan(suggestion.amount)} · $nextLabel',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.labelSmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: XpSpacing.s),
                      Text(
                        '历史 ${suggestion.count} 次',
                        style: textTheme.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: XpSpacing.s),
                  for (final reason in suggestion.reasons)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 2),
                      child: Text(
                        '· $reason',
                        style: textTheme.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              XpSpacing.s,
              0,
              XpSpacing.s,
              XpSpacing.xs,
            ),
            child: Wrap(
              alignment: WrapAlignment.end,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 4,
              children: [
                TextButton(onPressed: onIgnore, child: const Text('忽略')),
                TextButton(onPressed: onHistory, child: const Text('查看记录')),
                FilledButton.tonal(
                  onPressed: onAccept,
                  child: const Text('创建周期记账'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static String _freqLabel(RecurringSuggestion s) {
    switch (s.freq) {
      case RecurrenceFreq.weekly:
        return '每周${weekdayLabel(s.weekday ?? 1)}';
      case RecurrenceFreq.monthly:
        return '每月 ${s.dayOfMonth} 日';
      case RecurrenceFreq.quarterly:
        return '每季度 ${s.dayOfMonth} 日';
      case RecurrenceFreq.yearly:
        return '每年 ${s.monthOfYear ?? 1} 月 ${s.dayOfMonth} 日';
      case RecurrenceFreq.daily:
        return '每天';
    }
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
  const _QuickSettingsPopover({required this.close});

  final VoidCallback close;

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
        XpSpacing.xs,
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
          const SizedBox(height: XpSpacing.xs),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(onPressed: close, child: const Text('完成')),
          ),
        ],
      ),
    );
  }
}
