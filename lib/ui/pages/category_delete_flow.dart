import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/enums.dart';
import '../../core/utils/app_colors.dart';
import '../../data/database/app_database.dart';
import '../../state/providers.dart';
import '../tokens/design_tokens.dart';
import '../widgets/category_icon_badge.dart';
import '../widgets/long_press_delete_button.dart';
import '../widgets/xp_sheet.dart';
import '../widgets/xp_snack.dart';

/// 删除分类时，如果分类下还有明细，需要新建分类并迁移时的回调。
typedef CreateCategoryForDelete =
    Future<String?> Function(BillType type, String? parentId);

enum _BillDisposition { deleteAll, moveToExisting, createNew }

/// 分类删除流程：确认 → 有明细先让用户处置 → 最后才真正删除分类。
///
/// - 一级分类带二级分类：弹窗明确提示子分类会一起删除，并要求长按 3 秒确认；
/// - 二级分类 / 无子分类的一级分类：普通确认弹窗；
/// - 明细处理取消或未完成时不会删除分类。
Future<bool> deleteCategoryFlow({
  required BuildContext context,
  required WidgetRef ref,
  required Category category,
  required CreateCategoryForDelete createCategory,
}) async {
  final all = ref.read(categoriesProvider).valueOrNull ?? const <Category>[];
  final descendants = _descendantsOf(all, category.id);
  final sourceIds = {category.id, for (final c in descendants) c.id};
  final hasChildren = descendants.isNotEmpty;

  if (hasChildren) {
    final names = descendants.map((c) => c.name).toList();
    final preview = names.length <= 5
        ? names.join('、')
        : '${names.take(5).join('、')} 等 ${names.length} 个';
    final confirmed = await showXpDialog<bool>(
      context: context,
      title: '删除一级分类',
      contentWidget: Text(
        '删除「${category.name}」会同时删除其下的二级分类：$preview。\n\n'
        '此操作不可恢复，确认需要长按下方按钮 3 秒（松开即取消）。',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('取消'),
        ),
        LongPressDeleteButton(
          seconds: 3,
          label: '长按 3 秒确认删除',
          onConfirmed: () => Navigator.pop(context, true),
        ),
      ],
    );
    if (confirmed != true || !context.mounted) return false;
  } else {
    final confirmed = await confirmXpDialog(
      context,
      title: '删除分类',
      content: '确定删除「${category.name}」？',
      confirmLabel: '删除',
      danger: true,
    );
    if (!confirmed || !context.mounted) return false;
  }

  final bills = await ref
      .read(billRepoProvider)
      .listByCategoryIds(sourceIds);
  if (!context.mounted) return false;

  if (bills.isEmpty) {
    return _deleteWithoutBills(
      context: context,
      ref: ref,
      category: category,
      sourceIds: sourceIds,
    );
  }

  final type = EnumDbName.fromDbName(
    BillType.values,
    category.type,
    BillType.expense,
  );
  final action = await showXpSheet<_BillDisposition>(
    context: context,
    wrapContent: true,
    builder: (sheetCtx) => _BillDispositionSheet(
      categoryName: category.name,
      billCount: bills.length,
      childCount: descendants.length,
    ),
  );
  if (action == null || !context.mounted) return false;

  switch (action) {
    case _BillDisposition.deleteAll:
      final ok = await confirmXpDialog(
        context,
        title: '删除全部明细',
        content:
            '将永久删除这 ${bills.length} 笔明细，相关账户余额与历史快照会同步回滚。'
            '删除后分类才会被删除。确定继续？',
        confirmLabel: '全部删除',
        danger: true,
      );
      if (!ok || !context.mounted) return false;
      try {
        final billService = ref.read(billServiceProvider);
        for (final bill in bills) {
          await billService.deleteBill(bill.id);
        }
        await ref.read(categoryRepoProvider).deleteMany(sourceIds);
        if (context.mounted) {
          showXpSnack(context, '已删除「${category.name}」和 ${bills.length} 笔明细');
        }
        return true;
      } catch (e) {
        if (context.mounted) {
          showXpSnack(context, '删除失败：$e', error: true);
        }
        return false;
      }
    case _BillDisposition.moveToExisting:
      final targetId = await _pickExistingTarget(
        context: context,
        ref: ref,
        type: type,
        sourceIds: sourceIds,
        billCount: bills.length,
      );
      if (targetId == null || !context.mounted) return false;
      return _migrateAndDelete(
        context: context,
        ref: ref,
        category: category,
        sourceIds: sourceIds,
        targetId: targetId,
      );
    case _BillDisposition.createNew:
      final newId = await createCategory(type, category.parentId);
      if (newId == null || !context.mounted) return false;
      return _migrateAndDelete(
        context: context,
        ref: ref,
        category: category,
        sourceIds: sourceIds,
        targetId: newId,
      );
  }
}

Future<bool> _deleteWithoutBills({
  required BuildContext context,
  required WidgetRef ref,
  required Category category,
  required Set<String> sourceIds,
}) async {
  try {
    await ref.read(categoryRepoProvider).deleteMany(sourceIds);
    if (context.mounted) showXpSnack(context, '已删除「${category.name}」');
    return true;
  } catch (e) {
    if (context.mounted) showXpSnack(context, '删除失败：$e', error: true);
    return false;
  }
}

Future<bool> _migrateAndDelete({
  required BuildContext context,
  required WidgetRef ref,
  required Category category,
  required Set<String> sourceIds,
  required String targetId,
}) async {
  try {
    await ref
        .read(categoryServiceProvider)
        .deleteCategoriesWithReassign(
          sourceIds: sourceIds,
          targetCategoryId: targetId,
        );
    if (context.mounted) {
      showXpSnack(context, '已删除「${category.name}」，明细已迁移');
    }
    return true;
  } catch (e) {
    if (context.mounted) {
      showXpSnack(context, '迁移失败：$e', error: true);
    }
    return false;
  }
}

Future<String?> _pickExistingTarget({
  required BuildContext context,
  required WidgetRef ref,
  required BillType type,
  required Set<String> sourceIds,
  required int billCount,
}) async {
  final all = ref.read(categoriesProvider).valueOrNull ?? const <Category>[];
  final options = _reassignOptions(all, type, sourceIds);
  if (options.isEmpty) {
    if (context.mounted) {
      showXpSnack(context, '同类型暂无其他分类，请选择新建分类并迁移', error: true);
    }
    return null;
  }
  return showXpSheet<String>(
    context: context,
    heightFactor: 0.6,
    builder: (_) => _ReassignTargetSheet(
      billCount: billCount,
      options: options,
    ),
  );
}

List<Category> _descendantsOf(List<Category> all, String rootId) {
  final result = <Category>[];
  final queue = <String>[rootId];
  final seen = <String>{rootId};
  while (queue.isNotEmpty) {
    final parentId = queue.removeAt(0);
    for (final c in all) {
      if (c.parentId == parentId && seen.add(c.id)) {
        result.add(c);
        queue.add(c.id);
      }
    }
  }
  return result;
}

/// 迁移目标候选（父分类在前、其子分类紧随，标签带父级前缀）。
List<_ReassignOption> _reassignOptions(
  List<Category> all,
  BillType type,
  Set<String> excludeIds,
) {
  final typed = all
      .where((c) => c.type == type.name && !excludeIds.contains(c.id))
      .toList();
  final byId = {for (final c in typed) c.id: c};
  final parents = typed.where((c) => c.parentId == null).toList();
  final childrenByParent = <String, List<Category>>{};
  for (final c in typed) {
    if (c.parentId != null) {
      (childrenByParent[c.parentId!] ??= []).add(c);
    }
  }
  String label(Category c) {
    final parentId = c.parentId;
    if (parentId == null) return c.name;
    final parent = byId[parentId];
    return parent == null ? c.name : '${parent.name} / ${c.name}';
  }

  final out = <_ReassignOption>[];
  for (final p in parents) {
    out.add(
      _ReassignOption(id: p.id, label: label(p), icon: p.icon, color: p.color),
    );
    for (final child in childrenByParent[p.id] ?? const []) {
      out.add(
        _ReassignOption(
          id: child.id,
          label: label(child),
          icon: child.icon,
          color: child.color,
        ),
      );
    }
  }
  return out;
}

class _ReassignOption {
  const _ReassignOption({
    required this.id,
    required this.label,
    this.icon,
    this.color,
  });

  final String id;
  final String label;
  final String? icon;
  final String? color;
}

class _BillDispositionSheet extends StatelessWidget {
  const _BillDispositionSheet({
    required this.categoryName,
    required this.billCount,
    required this.childCount,
  });

  final String categoryName;
  final int billCount;
  final int childCount;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final treeText = childCount > 0 ? '及其 $childCount 个子分类' : '';
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        XpSpacing.l,
        0,
        XpSpacing.l,
        XpSpacing.l,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '处理 $billCount 笔明细',
            style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: XpSpacing.xs),
          Text(
            '「$categoryName」$treeText下还有 $billCount 笔明细。'
            '请选择处理方式；直接关闭不会删除分类。',
            style: textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
              height: 1.5,
            ),
          ),
          const SizedBox(height: XpSpacing.m),
          _DispositionTile(
            icon: Icons.delete_outline,
            title: '全部删除明细',
            subtitle: '删除这 $billCount 笔明细，账户余额与快照同步回滚',
            danger: true,
            onTap: () => Navigator.pop(
              context,
              _BillDisposition.deleteAll,
            ),
          ),
          _DispositionTile(
            icon: Icons.drive_file_move_outline,
            title: '迁移到其他分类',
            subtitle: '把这 $billCount 笔明细转到同类型的另一个分类',
            onTap: () => Navigator.pop(
              context,
              _BillDisposition.moveToExisting,
            ),
          ),
          _DispositionTile(
            icon: Icons.add,
            title: '新建分类并迁移',
            subtitle: '创建新分类，再把这 $billCount 笔明细迁过去',
            onTap: () => Navigator.pop(
              context,
              _BillDisposition.createNew,
            ),
          ),
          const SizedBox(height: XpSpacing.s),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
        ],
      ),
    );
  }
}

class _DispositionTile extends StatelessWidget {
  const _DispositionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.danger = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        icon,
        color: danger ? scheme.error : scheme.primary,
      ),
      title: Text(
        title,
        style: TextStyle(
          color: danger ? scheme.error : null,
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: Text(subtitle),
      onTap: onTap,
    );
  }
}

class _ReassignTargetSheet extends StatelessWidget {
  const _ReassignTargetSheet({
    required this.billCount,
    required this.options,
  });

  final int billCount;
  final List<_ReassignOption> options;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            XpSpacing.l,
            0,
            XpSpacing.l,
            XpSpacing.xs,
          ),
          child: Text(
            '把 $billCount 笔明细迁移到：',
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: XpSpacing.l),
          child: Text(
            '分类删除前需要给这些明细指定新分类，不能让其失去归属。',
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ),
        const SizedBox(height: XpSpacing.s),
        const Divider(height: 1),
        Expanded(
          child: ListView.builder(
            itemCount: options.length,
            itemBuilder: (_, i) {
              final o = options[i];
              final color = hexToColor(o.color, fallback: scheme.primary);
              return ListTile(
                leading: CategoryIconBadge(
                  icon: o.icon,
                  color: color,
                  size: 32,
                  iconSize: 18,
                ),
                title: Text(o.label, maxLines: 1, overflow: TextOverflow.ellipsis),
                trailing: const Icon(Icons.chevron_right, size: 20),
                onTap: () => Navigator.pop(context, o.id),
              );
            },
          ),
        ),
      ],
    );
  }
}
