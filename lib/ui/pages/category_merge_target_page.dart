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
import '../widgets/category_icon_field.dart';
import '../widgets/xp_card.dart';
import '../widgets/xp_sheet.dart';
import '../widgets/xp_snack.dart';

/// 分类合并第二步：确认合并后的名称 / 图标 / 颜色。
///
/// 由分类合并页点「下一步」通过 XpRoute 打开（走全站标准页转场），
/// 携带类型与已选分类上下文；确认合并后 `pop(true)`，上层再 pop(true)。
class CategoryMergeTargetPage extends ConsumerStatefulWidget {
  const CategoryMergeTargetPage({
    super.key,
    required this.type,
    required this.selectedIds,
    required this.initialName,
    required this.initialIcon,
    required this.initialColor,
  });

  /// 合并类型（同类型才能合并）。
  final BillType type;

  /// 第一步勾选的分类 id。
  final List<String> selectedIds;

  /// 合并后名称 / 图标 / 颜色的初始值（取第一个勾选的分类）。
  final String initialName;
  final String initialIcon;
  final String initialColor;

  @override
  ConsumerState<CategoryMergeTargetPage> createState() =>
      _CategoryMergeTargetPageState();
}

class _CategoryMergeTargetPageState
    extends ConsumerState<CategoryMergeTargetPage>
    with XpPageScaffold<CategoryMergeTargetPage> {
  late final TextEditingController _nameCtrl;
  late final Set<String> _selected;
  late String _icon;
  late String _color;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.initialName);
    _selected = widget.selectedIds.toSet();
    _icon = widget.initialIcon;
    _color = widget.initialColor;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final all = ref.watch(categoriesProvider).valueOrNull ?? const <Category>[];
    final byId = {for (final c in all) c.id: c};
    final selected = [
      for (final id in widget.selectedIds)
        if (byId[id] != null) byId[id]!,
    ];
    final accent = hexToColor(_color, fallback: scheme.primary);
    final labelStyle = textTheme.labelMedium?.copyWith(
      color: scheme.onSurfaceVariant,
      fontWeight: FontWeight.w600,
    );
    return buildXpScaffold(
      appBar: AppBar(title: const Text('合并结果')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          XpSpacing.l,
          XpSpacing.m,
          XpSpacing.l,
          XpSpacing.xl,
        ),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        children: [
          XpCard(
            padding: const EdgeInsets.all(XpSpacing.xl),
            child: Column(
              children: [
                CategoryIconBadge(
                  icon: _icon,
                  color: accent,
                  size: 64,
                  iconSize: 34,
                ),
                const SizedBox(height: XpSpacing.m),
                ListenableBuilder(
                  listenable: _nameCtrl,
                  builder: (context, _) {
                    final name = _nameCtrl.text.trim();
                    return Text(
                      name.isEmpty ? '合并后分类名称' : name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    );
                  },
                ),
                const SizedBox(height: XpSpacing.xs),
                Text(
                  '${selected.length} 个分类合并为此分类',
                  style: textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: XpSpacing.l),
          XpCard(
            padding: const EdgeInsets.all(XpSpacing.l),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('将合并的分类', style: labelStyle),
                const SizedBox(height: XpSpacing.s),
                Wrap(
                  spacing: XpSpacing.s,
                  runSpacing: XpSpacing.s,
                  children: [
                    for (final c in selected) _SourceChip(category: c),
                  ],
                ),
                const SizedBox(height: XpSpacing.m),
                ListenableBuilder(
                  listenable: _nameCtrl,
                  builder: (context, _) {
                    final name = _nameCtrl.text.trim();
                    return Text(
                      name.isEmpty ? '输入名称后显示合并结果' : _outcomeText(all, name),
                      style: textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: XpSpacing.l),
          XpCard(
            padding: const EdgeInsets.all(XpSpacing.l),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('名称', style: labelStyle),
                const SizedBox(height: XpSpacing.s),
                TextField(
                  controller: _nameCtrl,
                  maxLength: 12,
                  textInputAction: TextInputAction.done,
                  decoration: _fieldDecoration(
                    context,
                    hint: '给分类起个名字',
                  ).copyWith(counterText: ''),
                  style: textTheme.bodyLarge,
                ),
                const SizedBox(height: XpSpacing.l),
                CategoryIconField(
                  selected: _icon,
                  color: accent,
                  enabled: !_busy,
                  onChanged: (v) => setState(() => _icon = v),
                ),
                const SizedBox(height: XpSpacing.l),
                Text('颜色', style: labelStyle),
                const SizedBox(height: XpSpacing.s),
                CategoryColorPicker(
                  selected: _color,
                  enabled: !_busy,
                  onChanged: (v) => setState(() => _color = v),
                ),
              ],
            ),
          ),
          const SizedBox(height: XpSpacing.l),
          XpCard(
            padding: const EdgeInsets.all(XpSpacing.l),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.info_outline,
                  size: 18,
                  color: scheme.onSurfaceVariant,
                ),
                const SizedBox(width: XpSpacing.s),
                Expanded(
                  child: Text(
                    '合并后原分类会被删除，分类下的账单、预算、周期记账和导入映射都会归到新分类，此操作不可撤销。',
                    style: textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: XpSpacing.l),
          // 与新建分类页「创建分类」同款主按钮，随列表滚动，不悬浮。
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _busy ? null : _merge,
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                shape: XpShape.smooth(
                  borderRadius: BorderRadius.circular(XpRadius.s),
                ),
              ),
              child: Text(_busy ? '合并中…' : '完成合并'),
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _fieldDecoration(BuildContext context, {String? hint}) {
    final scheme = Theme.of(context).colorScheme;
    final shape = OutlineInputBorder(
      borderRadius: BorderRadius.circular(XpRadius.s),
      borderSide: BorderSide.none,
    );
    return InputDecoration(
      hintText: hint,
      hintStyle: Theme.of(
        context,
      ).textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
      isDense: true,
      filled: true,
      fillColor: scheme.surfaceContainerHighest.withValues(alpha: 0.55),
      border: shape,
      enabledBorder: shape,
      focusedBorder: shape.copyWith(
        borderSide: BorderSide(color: scheme.primary, width: 1.5),
      ),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: XpSpacing.m,
        vertical: XpSpacing.m,
      ),
    );
  }

  /// 目标分类 id：所选分类中与合并后名称完全同名的那个；没有则新建。
  /// 与 CategoryService.mergeCategories 的语义一致。
  String? _resolveTargetId(List<Category> all, String name) {
    for (final c in all) {
      if (_selected.contains(c.id) && c.name == name) return c.id;
    }
    return null;
  }

  /// 合并时会被删除/并入目标的分类 id 集合（含所选分类的子分类），
  /// 口径与 CategoryService.mergeCategories 的 sourceIds 一致，仅用于预览。
  Set<String> _sourceIdsOf(List<Category> all, String? targetId) {
    final out = <String>{};
    void collect(String id) {
      if (!out.add(id)) return;
      for (final c in all) {
        if (c.parentId == id) collect(c.id);
      }
    }

    for (final id in _selected) {
      if (id == targetId) continue;
      collect(id);
    }
    if (targetId != null) out.remove(targetId);
    return out;
  }

  String _outcomeText(List<Category> all, String name) {
    final targetId = _resolveTargetId(all, name);
    final removed = _sourceIdsOf(all, targetId).length;
    if (targetId == null) {
      return '将新建「$name」，并删除 $removed 个原分类；它们的账单、预算、周期记账与导入映射会归入新分类。';
    }
    return '将保留「$name」，并删除其余 $removed 个原分类；它们的账单、预算、周期记账与导入映射会归入「$name」。';
  }

  Future<void> _merge() async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      showXpSnack(context, '请输入合并后分类名称', error: true);
      return;
    }
    final all = ref.read(categoriesProvider).valueOrNull ?? const <Category>[];
    final targetId = _resolveTargetId(all, name);
    final removed = _sourceIdsOf(all, targetId).length;
    final ok = await confirmXpDialog(
      context,
      title: '确认合并',
      content: targetId == null
          ? '将新建「$name」并删除 $removed 个原分类，它们的账单、预算、周期记账与导入映射会归入新分类。此操作不可撤销。'
          : '将保留「$name」并删除其余 $removed 个原分类，它们的账单、预算、周期记账与导入映射会归入「$name」。此操作不可撤销。',
      confirmLabel: '合并',
      danger: true,
    );
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(categoryServiceProvider)
          .mergeCategories(
            type: widget.type,
            selectedIds: _selected.toList(),
            targetId: targetId,
            name: name,
            icon: _icon,
            color: _color,
          );
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      showXpSnack(context, '合并失败：$e', error: true);
    }
  }
}

/// 合并来源小徽章：图标 + 分类名。
class _SourceChip extends StatelessWidget {
  const _SourceChip({required this.category});

  final Category category;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = hexToColor(category.color, fallback: scheme.primary);
    return Container(
      padding: const EdgeInsets.fromLTRB(6, 5, XpSpacing.m, 5),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(XpRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CategoryIconBadge(
            icon: category.icon,
            color: color,
            size: 22,
            iconSize: 13,
          ),
          const SizedBox(width: XpSpacing.xs),
          Text(category.name, style: Theme.of(context).textTheme.labelMedium),
        ],
      ),
    );
  }
}
