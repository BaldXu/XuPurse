import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/ids.dart';
import '../../data/database/app_database.dart';
import '../../domain/services/currency_service.dart';
import '../../state/providers.dart';
import '../layout/xp_page_scaffold_mixin.dart';
import '../widgets/app_icon.dart';
import '../widgets/xp_card.dart';
import '../widgets/xp_empty_state.dart';
import '../widgets/xp_param_row.dart';
import '../widgets/xp_sheet.dart';
import '../widgets/xp_skeleton.dart';
import '../widgets/xp_fab.dart';
import '../widgets/xp_snack.dart';
import '../tokens/design_tokens.dart';

/// 标签管理页（列表 + 新增/编辑/删除）。
class TagManagePage extends ConsumerStatefulWidget {
  const TagManagePage({super.key});

  @override
  ConsumerState<TagManagePage> createState() => _TagManagePageState();
}

class _TagManagePageState extends ConsumerState<TagManagePage>
    with XpPageScaffold<TagManagePage> {
  @override
  Widget build(BuildContext context) {
    final tagsAsync = ref.watch(tagsProvider);
    return buildXpScaffold(
      appBar: AppBar(title: const Text('标签管理')),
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
          // 与全站管理页一致：分组卡 + 图标色块行 + 发丝分隔线。
          final sorted = [...tags]..sort(
            (a, b) => a.sort != b.sort
                ? a.sort.compareTo(b.sort)
                : a.name.compareTo(b.name),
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
                      if (i > 0)
                        const XpParamDivider(
                          indent: kXpParamDividerIndentWithLeading,
                        ),
                      _TagRow(
                        tag: sorted[i],
                        onEdit: () => _showForm(context, ref, sorted[i]),
                        onDelete: () => _delete(context, ref, sorted[i]),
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
        onPressed: () => _showForm(context, ref, null),
        icon: const Icon(Icons.add),
        label: const Text('新增标签'),
      ),
    );
  }

  Future<void> _showForm(BuildContext context, WidgetRef ref, Tag? tag) {
    return showXpSheet<void>(
      context: context,
      builder: (_) => _TagFormSheet(tag: tag),
    );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, Tag tag) async {
    final confirmed = await confirmXpDialog(
      context,
      title: '删除标签',
      content: '确定删除「${tag.name}」？关联账单上的标签将同步移除。',
      confirmLabel: '删除',
      danger: true,
    );
    if (confirmed && context.mounted) {
      await ref.read(tagRepoProvider).delete(tag.id);
    }
  }
}

Color _parseColor(String color) {
  final hex = color.replaceFirst('#', '');
  final value = int.tryParse(hex, radix: 16) ?? 0x4D3C77;
  return Color(0xFF000000 | value);
}

/// 标签行：标签色图标色块 + 名称/记账币种 + 删除。
///
/// 与全站管理列表行同规格（36 图标块 / 12 间距 / 14 行文字）。
class _TagRow extends StatelessWidget {
  const _TagRow({
    required this.tag,
    required this.onEdit,
    required this.onDelete,
  });

  final Tag tag;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final color = _parseColor(tag.color ?? '#4D3C77');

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
                color: color.withValues(alpha: 0.12),
                shape: XpShape.smooth(
                  borderRadius: BorderRadius.circular(XpRadius.s),
                ),
              ),
              child: AppIcon(icon: Icons.label, size: 20, color: color),
            ),
            const SizedBox(width: XpSpacing.m),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(tag.name, style: textTheme.bodyLarge),
                  const SizedBox(height: 1),
                  Text(
                    tag.preferCurrency == null
                        ? '记账币种跟随账户'
                        : '记账币种 ${tag.preferCurrency}',
                    style: textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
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

class _TagFormSheet extends ConsumerStatefulWidget {
  const _TagFormSheet({this.tag});

  final Tag? tag;

  @override
  ConsumerState<_TagFormSheet> createState() => _TagFormSheetState();
}

class _TagFormSheetState extends ConsumerState<_TagFormSheet> {
  late final TextEditingController _nameCtrl;
  String _color = '#4D3C77';
  int _sort = 0;
  String? _preferCurrency;
  bool _saving = false;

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

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.tag?.name ?? '');
    _color = widget.tag?.color ?? '#4D3C77';
    _sort = widget.tag?.sort ?? 0;
    _preferCurrency = widget.tag?.preferCurrency;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: XpSpacing.l,
        right: XpSpacing.l,
        top: XpSpacing.l,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.tag == null ? '新增标签' : '编辑标签',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: XpSpacing.l),
            TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(
                labelText: '标签名称',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: XpSpacing.m),
            TextField(
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: '排序（数字越小越靠前）',
                border: OutlineInputBorder(),
              ),
              onChanged: (v) => _sort = int.tryParse(v) ?? 0,
            ),
            const SizedBox(height: XpSpacing.m),
            Wrap(
              spacing: 8,
              children: [
                for (final hex in _palette)
                  GestureDetector(
                    onTap: () => setState(() => _color = hex),
                    child: CircleAvatar(
                      radius: 14,
                      backgroundColor: _parseColor(hex),
                      child: _color == hex
                          ? const Icon(
                              Icons.check,
                              size: 16,
                              color: Colors.white,
                            )
                          : null,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: XpSpacing.m),
            DropdownButtonFormField<String?>(
              key: ValueKey(_preferCurrency),
              initialValue: _preferCurrency,
              decoration: const InputDecoration(
                labelText: '记账币种（可选；选中该标签记账时自动切换）',
                border: OutlineInputBorder(),
              ),
              items: [
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text('（不指定）'),
                ),
                for (final code in CurrencyService.supportedCodes)
                  DropdownMenuItem<String?>(value: code, child: Text(code)),
              ],
              onChanged: (v) => setState(() => _preferCurrency = v),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _saving ? null : _save,
                child: Text(_saving ? '保存中…' : '保存'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      showXpSnack(context, '标签名称不能为空', error: true);
      return;
    }
    setState(() => _saving = true);
    final repo = ref.read(tagRepoProvider);
    final now = DateTime.now().millisecondsSinceEpoch;
    try {
      if (widget.tag == null) {
        await repo.insert(
          TagsCompanion.insert(
            id: genId(),
            name: name,
            color: Value(_color),
            groupId: const Value(null),
            preferCurrency: Value(_preferCurrency),
            sort: Value(_sort),
            createdAt: now,
            updatedAt: now,
          ),
        );
      } else {
        await repo.update(
          widget.tag!.id,
          TagsCompanion(
            name: Value(name),
            color: Value(_color),
            preferCurrency: Value(_preferCurrency),
            sort: Value(_sort),
            updatedAt: Value(now),
          ),
        );
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showXpSnack(context, '保存失败：$e', error: true);
    }
  }
}
