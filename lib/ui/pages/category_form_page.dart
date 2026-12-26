import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/enums.dart';
import '../../core/utils/app_colors.dart';
import '../../core/utils/icons.dart';
import '../../data/database/app_database.dart';
import '../../state/providers.dart';
import '../layout/breakpoints.dart';
import '../layout/xp_page_scaffold_mixin.dart';
import '../tokens/design_tokens.dart';
import '../widgets/category_icon_badge.dart';
import '../widgets/category_icon_field.dart';
import '../widgets/xp_card.dart';
import '../widgets/xp_sheet.dart';
import '../widgets/xp_sliding_segmented.dart';
import '../widgets/xp_snack.dart';
import 'category_delete_flow.dart';

const String _kNoParent = '__none__';

/// 分类新建 / 编辑整页表单：同一个页面，标题不同。
class CategoryFormPage extends ConsumerStatefulWidget {
  const CategoryFormPage({
    super.key,
    this.category,
    this.initialType = BillType.expense,
    this.parentId,
  });

  /// null = 新建；非空 = 编辑。
  final Category? category;

  /// 新建时的默认类型（跟随分类管理页当前 tab）。
  final BillType initialType;

  /// 新建时的默认父分类。
  final String? parentId;

  @override
  ConsumerState<CategoryFormPage> createState() => _CategoryFormPageState();
}

class _CategoryFormPageState extends ConsumerState<CategoryFormPage>
    with XpPageScaffold<CategoryFormPage> {
  static const _palette = [
    '#5470C6',
    '#91CC75',
    '#FAC858',
    '#EE6666',
    '#73C0DE',
    '#3BA272',
    '#EA7CCC',
    '#9A60B4',
    '#FC8452',
    '#F472B6',
    '#4D3C77',
    '#FF0000',
  ];

  static const _defaultColor = '#4D3C77';

  late final TextEditingController _nameCtrl;
  late BillType _type;
  String? _parentId;
  late String _color;
  late String _icon;
  bool _saving = false;

  bool get _isEdit => widget.category != null;

  @override
  void initState() {
    super.initState();
    final c = widget.category;
    _nameCtrl = TextEditingController(text: c?.name ?? '');
    _type = c != null
        ? EnumDbName.fromDbName(BillType.values, c.type, BillType.expense)
        : widget.initialType;
    _parentId = c?.parentId ?? (c == null ? widget.parentId : null);
    _color = c?.color ?? _defaultColor;
    _icon = c?.icon ?? kDefaultCategoryIcon;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  InputDecoration _fieldDecoration(
    BuildContext context, {
    String? hint,
  }) {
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

  Future<void> _pickParent() async {
    final all = ref.read(categoriesProvider).valueOrNull ?? const <Category>[];
    final parents = all
        .where(
          (c) =>
              c.type == _type.name &&
              c.parentId == null &&
              c.id != widget.category?.id,
        )
        .toList();
    final chosen = await showXpSheet<String>(
      context: context,
      heightFactor: 0.6,
      builder: (_) => _ParentPickerSheet(
        parents: parents,
        selected: _parentId,
      ),
    );
    if (!mounted || chosen == null) return;
    setState(() => _parentId = chosen == _kNoParent ? null : chosen);
  }

  Future<void> _deleteCategory() async {
    final category = widget.category;
    if (category == null || _saving) return;
    final deleted = await deleteCategoryFlow(
      context: context,
      ref: ref,
      category: category,
      createCategory: (type, parentId) => Navigator.of(context).push<String>(
        XpRoute<String>(
          builder: (_) => CategoryFormPage(
            initialType: type,
            parentId: parentId,
          ),
        ),
      ),
    );
    if (deleted && mounted) Navigator.of(context).pop();
  }

  Future<void> _save() async {
    if (_saving) return;
    FocusScope.of(context).unfocus();
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      showXpSnack(context, '分类名称不能为空', error: true);
      return;
    }
    final all = ref.read(categoriesProvider).valueOrNull ?? const <Category>[];
    final duplicate = all.any(
      (c) =>
          c.id != widget.category?.id &&
          c.type == _type.name &&
          c.parentId == _parentId &&
          c.name.trim() == name,
    );
    if (duplicate) {
      showXpSnack(context, '同级下已有同名分类', error: true);
      return;
    }
    setState(() => _saving = true);
    try {
      final now = DateTime.now().millisecondsSinceEpoch;
      if (_isEdit) {
        final old = widget.category!;
        final newSort = old.parentId == _parentId
            ? null
            : await ref
                  .read(categoryServiceProvider)
                  .nextSort(type: _type, parentId: _parentId);
        await ref
            .read(categoryRepoProvider)
            .update(
              old.id,
              CategoriesCompanion(
                type: Value(_type.name),
                name: Value(name),
                icon: Value(_icon),
                color: Value(_color),
                parentId: Value(_parentId),
                customName: const Value(true),
                sort: newSort == null ? const Value.absent() : Value(newSort),
                updatedAt: Value(now),
              ),
            );
        if (!mounted) return;
        Navigator.of(context).pop(old.id);
      } else {
        final id = await ref
            .read(categoryServiceProvider)
            .createCategory(
              type: _type,
              name: name,
              icon: _icon,
              color: _color,
              parentId: _parentId,
            );
        if (!mounted) return;
        Navigator.of(context).pop(id);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showXpSnack(context, '保存失败：$e', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final categories =
        ref.watch(categoriesProvider).valueOrNull ?? const <Category>[];
    final editing = widget.category;
    final hasChildren =
        editing != null && categories.any((c) => c.parentId == editing.id);
    final accent = hexToColor(_color, fallback: scheme.primary);

    var parentName = '无（一级分类）';
    if (_parentId != null) {
      parentName = '未知父分类';
      for (final c in categories) {
        if (c.id == _parentId) {
          parentName = c.name;
          break;
        }
      }
    }

    return buildXpScaffold(
      appBar: AppBar(title: Text(_isEdit ? '编辑分类' : '新建分类')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          XpSpacing.l,
          XpSpacing.m,
          XpSpacing.l,
          XpSpacing.xl,
        ),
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
                      name.isEmpty ? '分类名称' : name,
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
                  '图标和颜色会实时预览',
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
                Text(
                  '类型',
                  style: textTheme.labelMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: XpSpacing.s),
                XpSlidingSegmented<BillType>(
                  items: const [
                    XpSegmentedItem(value: BillType.expense, label: '支出'),
                    XpSegmentedItem(value: BillType.income, label: '收入'),
                    XpSegmentedItem(value: BillType.transfer, label: '转账'),
                  ],
                  selected: _type,
                  enabled: !_isEdit && !_saving,
                  onChanged: (v) => setState(() {
                    _type = v;
                    _parentId = null;
                  }),
                ),
                if (_isEdit)
                  Padding(
                    padding: const EdgeInsets.only(top: XpSpacing.xs),
                    child: Text(
                      '已有分类的类型不可修改',
                      style: textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                const SizedBox(height: XpSpacing.l),
                Text(
                  '名称',
                  style: textTheme.labelMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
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
                Text(
                  '父分类',
                  style: textTheme.labelMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: XpSpacing.s),
                InkWell(
                  borderRadius: BorderRadius.circular(XpRadius.s),
                  onTap: (_saving || hasChildren) ? null : _pickParent,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: XpSpacing.m,
                      vertical: XpSpacing.m,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerHighest.withValues(
                        alpha: 0.55,
                      ),
                      borderRadius: BorderRadius.circular(XpRadius.s),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            parentName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.bodyMedium?.copyWith(
                              color: scheme.onSurface,
                            ),
                          ),
                        ),
                        if (!hasChildren)
                          Icon(
                            Icons.chevron_right,
                            size: 20,
                            color: scheme.onSurfaceVariant,
                          ),
                      ],
                    ),
                  ),
                ),
                if (hasChildren)
                  Padding(
                    padding: const EdgeInsets.only(top: XpSpacing.xs),
                    child: Text(
                      '该分类下已有子分类，不能再挂到其他分类下',
                      style: textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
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
                CategoryIconField(
                  selected: _icon,
                  color: accent,
                  onChanged: (v) => setState(() => _icon = v),
                  enabled: !_saving,
                ),
                const SizedBox(height: XpSpacing.l),
                Text(
                  '颜色',
                  style: textTheme.labelMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: XpSpacing.s),
                Wrap(
                  spacing: XpSpacing.s,
                  runSpacing: XpSpacing.s,
                  children: [
                    for (final hex in _palette)
                      _ColorDot(
                        hex: hex,
                        selected: _color == hex,
                        onTap: _saving
                            ? null
                            : () => setState(() => _color = hex),
                      ),
                  ],
                ),
              ],
            ),
          ),
          if (_isEdit) ...[
            const SizedBox(height: XpSpacing.l),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _saving ? null : _deleteCategory,
                icon: const Icon(Icons.delete_outline, size: 18),
                label: const Text('删除分类'),
                style: FilledButton.styleFrom(
                  backgroundColor: scheme.error,
                  foregroundColor: scheme.onError,
                  textStyle: const TextStyle(fontWeight: FontWeight.w700),
                  minimumSize: const Size.fromHeight(48),
                  shape: XpShape.smooth(
                    borderRadius: BorderRadius.circular(XpRadius.s),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: ContentWidthBox(
          maxWidth: xpMaxWidth,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              XpSpacing.l,
              XpSpacing.s,
              XpSpacing.l,
              XpSpacing.l,
            ),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _saving ? null : _save,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  shape: XpShape.smooth(
                    borderRadius: BorderRadius.circular(XpRadius.s),
                  ),
                ),
                child: Text(
                  _saving ? '保存中…' : (_isEdit ? '保存' : '创建分类'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ColorDot extends StatelessWidget {
  const _ColorDot({
    required this.hex,
    required this.selected,
    required this.onTap,
  });

  final String hex;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = hexToColor(hex, fallback: scheme.primary);
    final checkColor =
        ThemeData.estimateBrightnessForColor(color) == Brightness.dark
            ? Colors.white
            : Colors.black;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: XpMotion.micro,
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(
            color: selected ? scheme.primary : Colors.transparent,
            width: 2,
          ),
        ),
        alignment: Alignment.center,
        child: selected ? Icon(Icons.check, size: 16, color: checkColor) : null,
      ),
    );
  }
}

class _ParentPickerSheet extends StatelessWidget {
  const _ParentPickerSheet({
    required this.parents,
    required this.selected,
  });

  final List<Category> parents;
  final String? selected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            XpSpacing.l,
            XpSpacing.m,
            XpSpacing.l,
            XpSpacing.s,
          ),
          child: Text(
            '选择父分类',
            style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: ListView(
            children: [
              ListTile(
                leading: const Icon(Icons.folder_outlined),
                title: const Text('无（一级分类）'),
                trailing: selected == null
                    ? Icon(Icons.check, color: scheme.primary)
                    : null,
                onTap: () => Navigator.pop(context, _kNoParent),
              ),
              for (final parent in parents)
                ListTile(
                  leading: CategoryIconBadge(
                    icon: parent.icon,
                    color: hexToColor(parent.color, fallback: scheme.primary),
                    size: 32,
                    iconSize: 18,
                  ),
                  title: Text(
                    parent.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: selected == parent.id
                      ? Icon(Icons.check, color: scheme.primary)
                      : null,
                  onTap: () => Navigator.pop(context, parent.id),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
