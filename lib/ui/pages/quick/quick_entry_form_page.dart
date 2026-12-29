import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/enums.dart';
import '../../../core/utils/amount.dart';
import '../../../core/utils/app_colors.dart';
import '../../../data/database/app_database.dart';
import '../../../domain/quick/quick_types.dart';
import '../../../domain/services/quick_entry_service.dart';
import '../../../state/providers.dart';
import '../../../state/quick_provider.dart';
import '../../layout/xp_page_scaffold_mixin.dart';
import '../../tokens/design_tokens.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/xp_card.dart';
import '../../widgets/xp_list.dart';
import '../../widgets/xp_picker_sheet.dart';
import '../../widgets/xp_sliding_segmented.dart';
import '../../widgets/xp_snack.dart';
import '../../widgets/xp_sheet.dart';
import '../../widgets/xp_param_row.dart';
import '../category_icon_picker_page.dart';

/// 新建 / 编辑快捷记账项目（整页表单）。
class QuickEntryFormPage extends ConsumerStatefulWidget {
  const QuickEntryFormPage({super.key, this.entry});

  /// 非空 = 编辑模式。
  final QuickEntry? entry;

  /// 返回 `'saved'` / `'deleted'`，取消返回 null。
  static Future<String?> push(BuildContext context, {QuickEntry? entry}) {
    return Navigator.of(context).push<String>(
      XpRoute<String>(
        builder: (_) => QuickEntryFormPage(entry: entry),
      ),
    );
  }

  @override
  ConsumerState<QuickEntryFormPage> createState() => _QuickEntryFormPageState();
}

class _QuickEntryFormPageState extends ConsumerState<QuickEntryFormPage>
    with XpPageScaffold<QuickEntryFormPage> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _amountCtrl;
  late final TextEditingController _commentCtrl;

  String? _icon;
  BillType _type = BillType.expense;
  QuickAmountMode _mode = QuickAmountMode.fixed;
  String? _categoryId;
  String? _accountId;
  Set<String> _tagIds = {};

  bool _saving = false;

  bool get _isEdit => widget.entry != null;

  @override
  void initState() {
    super.initState();
    final entry = widget.entry;
    _nameCtrl = TextEditingController(text: entry?.name ?? '');
    _amountCtrl = TextEditingController(
      text: entry != null && entry.amount > 0 ? formatYuan(entry.amount) : '',
    );
    _commentCtrl = TextEditingController(text: entry?.comment ?? '');
    if (entry != null) {
      _icon = entry.icon;
      _type = entry.type == BillType.income.name
          ? BillType.income
          : BillType.expense;
      _mode = QuickAmountMode.parse(entry.amountMode);
      _categoryId = entry.categoryId;
      _accountId = entry.accountId;
      _tagIds = decodeQuickTagIds(entry.tagIds).toSet();
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _amountCtrl.dispose();
    _commentCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final categories = ref.watch(categoriesProvider).value ?? const <Category>[];
    final accounts = ref.watch(accountsProvider).value ?? const <Account>[];
    final tags = ref.watch(tagsProvider).value ?? const <Tag>[];
    final catById = {for (final c in categories) c.id: c};
    final accById = {for (final a in accounts) a.id: a};
    final tagById = {for (final t in tags) t.id: t};
    final category = _categoryId == null ? null : catById[_categoryId];
    final account = _accountId == null ? null : accById[_accountId];

    return buildXpScaffold(
      appBar: AppBar(
        title: Text(_isEdit ? '编辑快捷记账' : '新建快捷记账'),
        actions: [
          if (_isEdit)
            IconButton(
              tooltip: '删除',
              icon: const Icon(Icons.delete_outline),
              onPressed: _confirmDelete,
            ),
          TextButton(
            onPressed: _saving ? null : _save,
            child: const Text('保存'),
          ),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          XpSpacing.l,
          XpSpacing.s,
          XpSpacing.l,
          32 + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          // ── 图标 + 名称 ──
          XpCard(
            padding: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: XpSpacing.l,
                vertical: XpSpacing.m,
              ),
              child: Row(
                children: [
                  InkWell(
                    borderRadius: BorderRadius.circular(XpRadius.m),
                    onTap: _pickIcon,
                    child: Container(
                      width: 52,
                      height: 52,
                      decoration: ShapeDecoration(
                        color: hexToColor(
                          category?.color,
                          fallback: Theme.of(context).colorScheme.primary,
                        ).withValues(alpha: 0.14),
                        shape: XpShape.smooth(
                          borderRadius: BorderRadius.circular(XpRadius.m),
                        ),
                      ),
                      alignment: Alignment.center,
                      child: AppIcon(
                        name: _icon ?? category?.icon ?? 'bolt',
                        icon: Icons.bolt,
                        size: 26,
                        color: hexToColor(
                          category?.color,
                          fallback: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: XpSpacing.m),
                  Expanded(
                    child: TextField(
                      controller: _nameCtrl,
                      textInputAction: TextInputAction.done,
                      decoration: const InputDecoration(
                        hintText: '项目名称，比如「午餐」',
                        border: InputBorder.none,
                      ),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: XpSpacing.l),
          _SectionLabel('收支类型'),
          XpSlidingSegmented<BillType>(
            items: const [
              XpSegmentedItem(value: BillType.expense, label: '支出'),
              XpSegmentedItem(value: BillType.income, label: '收入'),
            ],
            selected: _type,
            onChanged: (value) => setState(() {
              if (value != _type) _categoryId = null;
              _type = value;
            }),
          ),

          const SizedBox(height: XpSpacing.l),
          _SectionLabel('金额'),
          XpSlidingSegmented<QuickAmountMode>(
            items: const [
              XpSegmentedItem(value: QuickAmountMode.fixed, label: '固定金额'),
              XpSegmentedItem(value: QuickAmountMode.last, label: '最近一次'),
              XpSegmentedItem(value: QuickAmountMode.input, label: '每次输入'),
            ],
            selected: _mode,
            onChanged: (value) => setState(() => _mode = value),
          ),
          const SizedBox(height: XpSpacing.s),
          XpCard(
            padding: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                if (_mode == QuickAmountMode.fixed)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: XpSpacing.l,
                      vertical: XpSpacing.s,
                    ),
                    child: Row(
                      children: [
                        Text('固定金额', style: Theme.of(context).textTheme.bodyLarge),
                        const Spacer(),
                        Text(
                          '¥',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(
                                color: Theme.of(context).colorScheme.onSurfaceVariant,
                              ),
                        ),
                        const SizedBox(width: XpSpacing.xs),
                        SizedBox(
                          width: 140,
                          child: TextField(
                            controller: _amountCtrl,
                            keyboardType:
                                const TextInputType.numberWithOptions(
                                  decimal: true,
                                ),
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                            ],
                            textAlign: TextAlign.right,
                            style: Theme.of(context).textTheme.headlineSmall
                                ?.copyWith(fontWeight: FontWeight.w600)
                                .tabular,
                            decoration: const InputDecoration(
                              hintText: '0.00',
                              border: InputBorder.none,
                              isDense: true,
                              contentPadding: EdgeInsets.zero,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  Padding(
                    padding: const EdgeInsets.all(XpSpacing.l),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        _mode == QuickAmountMode.last
                            ? '默认带入该项目最近一次记账金额，记账时可修改'
                            : '每次点击弹出金额输入框，其他信息自动填充',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),

          const SizedBox(height: XpSpacing.l),
          _SectionLabel('分类、账户与备注'),
          XpCard(
            padding: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                XpParamRow(
                  label: '分类',
                  value: category?.name ?? '请选择',
                  leading: category == null
                      ? null
                      : AppIcon(
                          name: category.icon,
                          size: 18,
                          color: hexToColor(category.color),
                        ),
                  onTap: _pickCategory,
                ),
                const XpRowDivider(),
                XpParamRow(
                  label: '账户',
                  value: account?.name ?? '默认账户',
                  onTap: _pickAccount,
                ),
                const XpRowDivider(),
                XpParamRow(
                  label: '标签',
                  value: _tagIds.isEmpty
                      ? '无'
                      : _tagIds
                            .map((id) => tagById[id]?.name)
                            .whereType<String>()
                            .join('、'),
                  onTap: _pickTags,
                ),
                const XpRowDivider(),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: XpSpacing.l,
                    vertical: XpSpacing.xs,
                  ),
                  child: TextField(
                    controller: _commentCtrl,
                    textInputAction: TextInputAction.done,
                    decoration: const InputDecoration(
                      hintText: '备注（可选，默认使用项目名称）',
                      border: InputBorder.none,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------- 选择器 ----------

  Future<void> _pickIcon() async {
    final categories = ref.read(categoriesProvider).value ?? const <Category>[];
    Category? category;
    for (final c in categories) {
      if (c.id == _categoryId) {
        category = c;
        break;
      }
    }
    final picked = await openCategoryIconPicker(
      context,
      selected: _icon ?? category?.icon ?? 'bolt',
      accent: hexToColor(
        category?.color,
        fallback: Theme.of(context).colorScheme.primary,
      ),
    );
    if (picked == null || !mounted) return;
    setState(() => _icon = picked);
  }

  Future<void> _pickCategory() async {
    final categories = ref.read(categoriesProvider).value ?? const <Category>[];
    final all = categories.where((c) => c.type == _type.name).toList();
    // 只记到二级分类（有子分类的一级分类不可选，与记账页一致）。
    final options = [
      for (final c in all)
        if (!all.any((x) => x.parentId == c.id)) c,
    ];
    if (options.isEmpty) {
      showXpSnack(context, '还没有${_type == BillType.income ? '收入' : '支出'}分类', error: true);
      return;
    }
    final picked = await showCategoryPickerSheet(
      context: context,
      categories: options,
      selectedId: _categoryId,
    );
    if (picked == null || !mounted) return;
    setState(() => _categoryId = picked.value);
  }

  Future<void> _pickAccount() async {
    final accounts = ref.read(accountsProvider).value ?? const <Account>[];
    if (accounts.isEmpty) {
      showXpSnack(context, '还没有账户，请先添加账户', error: true);
      return;
    }
    final picked = await showAccountPickerSheet(
      context: context,
      accounts: accounts,
      selectedId: _accountId,
      autoLabel: '默认账户（跟随默认设置）',
    );
    if (picked == null || !mounted) return;
    setState(() => _accountId = picked.value);
  }

  Future<void> _pickTags() async {
    final tags = ref.read(tagsProvider).value ?? const <Tag>[];
    if (tags.isEmpty) {
      showXpSnack(context, '还没有标签，请先在标签管理里创建', error: true);
      return;
    }
    final picked = await showTagPickerSheet(
      context: context,
      tags: tags,
      selectedIds: _tagIds,
    );
    if (picked == null || !mounted) return;
    setState(() => _tagIds = picked);
  }

  // ---------- 保存 / 删除 ----------

  Future<void> _save() async {
    if (_saving) return;
    final amount = _mode == QuickAmountMode.fixed
        ? parseYuanInput(_amountCtrl.text)
        : 0;
    if (_mode == QuickAmountMode.fixed && (amount == null || amount <= 0)) {
      showXpSnack(context, '请输入固定金额', error: true);
      return;
    }
    final entry = widget.entry;
    final input = QuickEntryInput(
      name: _nameCtrl.text,
      icon: _icon,
      type: _type,
      amountMode: _mode,
      amount: _mode == QuickAmountMode.fixed
          ? (amount ?? 0)
          : (entry?.amount ?? 0),
      categoryId: _categoryId,
      accountId: _accountId,
      tagIds: _tagIds.toList(),
      comment: _commentCtrl.text,
    );
    setState(() => _saving = true);
    try {
      final service = ref.read(quickEntryServiceProvider);
      if (_isEdit) {
        await service.update(entry!.id, input);
      } else {
        await service.create(input);
      }
      if (!mounted) return;
      Navigator.of(context).pop('saved');
    } on QuickEntryException catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showXpSnack(context, e.message, error: true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showXpSnack(context, '保存失败：$e', error: true);
    }
  }

  Future<void> _confirmDelete() async {
    final entry = widget.entry;
    if (entry == null) return;
    final ok = await confirmXpDialog(
      context,
      title: '删除快捷记账？',
      content: '只删除「${entry.name}」这个快捷项目，已经生成的历史账单不受影响。',
      confirmLabel: '删除',
      danger: true,
    );
    if (ok != true || !mounted) return;
    try {
      await ref.read(quickEntryServiceProvider).delete(entry.id);
      if (!mounted) return;
      Navigator.of(context).pop('deleted');
    } catch (e) {
      if (!mounted) return;
      showXpSnack(context, '删除失败：$e', error: true);
    }
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        XpSpacing.xs,
        0,
        XpSpacing.xs,
        XpSpacing.s,
      ),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          label,
          style: Theme.of(
            context,
          ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}
