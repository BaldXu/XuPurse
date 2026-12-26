import 'dart:async';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/utils/app_colors.dart';
import '../../core/utils/ids.dart';
import '../../core/utils/icons.dart';
import '../../data/database/app_database.dart';
import '../../data/repositories/custom_icon_repository.dart';
import '../../domain/services/currency_service.dart';
import '../../state/custom_icon_providers.dart';
import '../../state/providers.dart';
import '../layout/breakpoints.dart';
import '../layout/xp_page_scaffold_mixin.dart';
import '../tokens/design_tokens.dart';
import '../widgets/tag_avatar.dart';
import '../widgets/tag_group_dialog.dart';
import '../widgets/xp_card.dart';
import '../widgets/xp_sheet.dart';
import '../widgets/xp_snack.dart';
import 'category_icon_crop_page.dart';

/// 标签新增 / 编辑整页表单：同一个页面，标题不同。
///
/// [tag] 为 null 时是新增，否则为编辑。
class TagFormPage extends ConsumerStatefulWidget {
  const TagFormPage({super.key, this.tag});

  final Tag? tag;

  @override
  ConsumerState<TagFormPage> createState() => _TagFormPageState();
}

class _TagFormPageState extends ConsumerState<TagFormPage>
    with XpPageScaffold<TagFormPage> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _sortCtrl;
  String _color = _defaultColor;
  String? _icon;
  int _sort = 0;
  String? _groupId;
  String? _preferCurrency;
  bool _saving = false;
  bool _picking = false;

  /// 本次表单内新创建、尚未随标签保存的自定义图片 id（取消/更换时清掉）。
  String? _pendingIconId;
  CustomIconRepository? _iconRepo;

  static const _defaultColor = '#4D3C77';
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

  bool get _isEdit => widget.tag != null;

  @override
  void initState() {
    super.initState();
    _iconRepo = ref.read(customIconRepositoryProvider);
    final tag = widget.tag;
    _nameCtrl = TextEditingController(text: tag?.name ?? '');
    _sortCtrl = TextEditingController(text: '${tag?.sort ?? 0}');
    _color = tag?.color ?? _defaultColor;
    _icon = tag?.icon;
    _sort = tag?.sort ?? 0;
    _groupId = tag?.groupId;
    _preferCurrency = tag?.preferCurrency;
  }

  @override
  void dispose() {
    _discardPendingIcon();
    _nameCtrl.dispose();
    _sortCtrl.dispose();
    super.dispose();
  }

  /// 丢弃尚未保存的图片（删除失败不影响主流程，孤图只占本地存储）。
  void _discardPendingIcon() {
    final pending = _pendingIconId;
    _pendingIconId = null;
    if (pending != null) unawaited(_deleteIconQuietly(pending));
  }

  Future<void> _deleteIconQuietly(String id) async {
    try {
      await _iconRepo?.delete(id);
    } catch (_) {
      // 忽略清理失败。
    }
  }

  InputDecoration _fieldDecoration(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final shape = OutlineInputBorder(
      borderRadius: BorderRadius.circular(XpRadius.s),
      borderSide: BorderSide.none,
    );
    return InputDecoration(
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

  Widget _sectionLabel(BuildContext context, String label) {
    return Text(
      label,
      style: Theme.of(context).textTheme.labelMedium?.copyWith(
        color: Theme.of(context).colorScheme.onSurfaceVariant,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final groups =
        ref.watch(tagGroupsProvider).valueOrNull ?? const <TagGroup>[];
    String? groupName;
    for (final g in groups) {
      if (g.id == _groupId) {
        groupName = g.name;
        break;
      }
    }
    final hasImage = _icon != null && _icon!.isNotEmpty;

    return buildXpScaffold(
      appBar: AppBar(title: Text(_isEdit ? '编辑标签' : '新增标签')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          XpSpacing.l,
          XpSpacing.m,
          XpSpacing.l,
          XpSpacing.xl,
        ),
        children: [
          // 顶部形象预览：图片 / 颜色 / 名称实时可见。
          XpCard(
            padding: const EdgeInsets.all(XpSpacing.xl),
            child: Column(
              children: [
                TagAvatar(icon: _icon, color: _color, size: 80),
                const SizedBox(height: XpSpacing.m),
                ListenableBuilder(
                  listenable: _nameCtrl,
                  builder: (context, _) {
                    final name = _nameCtrl.text.trim();
                    return Text(
                      name.isEmpty ? '标签预览' : name,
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
                  '有图片时优先展示图片，未设置时使用标签颜色',
                  textAlign: TextAlign.center,
                  style: textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: XpSpacing.s),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    TextButton.icon(
                      onPressed: _picking ? null : _pickImage,
                      icon: const Icon(Icons.photo_library_outlined, size: 18),
                      label: Text(hasImage ? '更换图片' : '选择图片'),
                    ),
                    if (hasImage)
                      TextButton.icon(
                        onPressed: _picking
                            ? null
                            : () {
                                _discardPendingIcon();
                                setState(() => _icon = null);
                              },
                        icon: const Icon(Icons.delete_outline, size: 18),
                        label: const Text('移除图片'),
                      ),
                  ],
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
                _sectionLabel(context, '名称'),
                const SizedBox(height: XpSpacing.s),
                TextField(
                  controller: _nameCtrl,
                  maxLength: 20,
                  textInputAction: TextInputAction.done,
                  decoration: _fieldDecoration(
                    context,
                  ).copyWith(hintText: '给标签起个名字', counterText: ''),
                  style: textTheme.bodyLarge,
                ),
                const SizedBox(height: XpSpacing.l),
                _sectionLabel(context, '标签分类'),
                const SizedBox(height: XpSpacing.s),
                _SelectorTile(
                  value: groupName ?? '未分类',
                  icon: Icons.folder_outlined,
                  onTap: _saving ? null : _pickCategory,
                ),
                const SizedBox(height: XpSpacing.l),
                _sectionLabel(context, '记账币种'),
                const SizedBox(height: XpSpacing.s),
                DropdownButtonFormField<String?>(
                  key: ValueKey(_preferCurrency),
                  initialValue: _preferCurrency,
                  decoration: _fieldDecoration(context),
                  style: textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurface,
                  ),
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('跟随账户（不指定）'),
                    ),
                    for (final code in CurrencyService.supportedCodes)
                      DropdownMenuItem<String?>(value: code, child: Text(code)),
                  ],
                  onChanged: (v) => setState(() => _preferCurrency = v),
                ),
                const SizedBox(height: XpSpacing.xs),
                Text(
                  '选中该标签记账时自动切换币种',
                  style: textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: XpSpacing.l),
                _sectionLabel(context, '排序'),
                const SizedBox(height: XpSpacing.s),
                TextField(
                  controller: _sortCtrl,
                  keyboardType: TextInputType.number,
                  decoration: _fieldDecoration(context),
                  onChanged: (v) => _sort = int.tryParse(v) ?? 0,
                ),
                const SizedBox(height: XpSpacing.xs),
                Text(
                  '数字越小越靠前',
                  style: textTheme.labelSmall?.copyWith(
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
                _sectionLabel(context, '颜色'),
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
                child: Text(_saving ? '保存中…' : (_isEdit ? '保存' : '创建标签')),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _pickImage() async {
    if (_picking) return;
    setState(() => _picking = true);
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 2048,
        maxHeight: 2048,
        imageQuality: 90,
      );
      if (file == null || !mounted) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      if (bytes.isEmpty) {
        showXpSnack(context, '图片读取失败，请重试', error: true);
        return;
      }
      if (bytes.length > 20 * 1024 * 1024) {
        showXpSnack(context, '图片太大了，请换一张小一点的图片', error: true);
        return;
      }
      final cropped = await Navigator.of(context).push<Uint8List>(
        XpRoute<Uint8List>(
          builder: (_) => CategoryIconCropPage(imageBytes: bytes),
        ),
      );
      if (cropped == null || !mounted) return;
      final id = await ref.read(customIconRepositoryProvider).create(cropped);
      if (!mounted) {
        unawaited(_deleteIconQuietly(id));
        return;
      }
      _discardPendingIcon();
      setState(() {
        _pendingIconId = id;
        _icon = customIconRef(id);
      });
    } catch (e) {
      if (!mounted) return;
      showXpSnack(context, '设置图片失败：$e', error: true);
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _pickCategory() async {
    final picked = await showXpSheet<String>(
      context: context,
      heightFactor: 0.65,
      builder: (_) => _TagCategoryPickerSheet(selectedId: _groupId),
    );
    if (picked == null || !mounted) return;
    setState(() => _groupId = picked.isEmpty ? null : picked);
  }

  Future<void> _save() async {
    if (_saving) return;
    FocusScope.of(context).unfocus();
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
        final id = genId();
        await repo.insert(
          TagsCompanion.insert(
            id: id,
            name: name,
            color: Value(_color),
            groupId: Value(_groupId),
            icon: Value(_icon),
            preferCurrency: Value(_preferCurrency),
            sort: Value(_sort),
            createdAt: now,
            updatedAt: now,
          ),
        );
        _pendingIconId = null;
        if (mounted) Navigator.of(context).pop(id);
      } else {
        await repo.update(
          widget.tag!.id,
          TagsCompanion(
            name: Value(name),
            color: Value(_color),
            groupId: Value(_groupId),
            icon: Value(_icon),
            preferCurrency: Value(_preferCurrency),
            sort: Value(_sort),
            updatedAt: Value(now),
          ),
        );
        _pendingIconId = null;
        if (mounted) Navigator.of(context).pop(widget.tag!.id);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showXpSnack(context, '保存失败：$e', error: true);
    }
  }
}

class _SelectorTile extends StatelessWidget {
  const _SelectorTile({
    required this.value,
    required this.icon,
    required this.onTap,
  });

  final String value;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(XpRadius.s),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: XpSpacing.m,
          vertical: XpSpacing.m,
        ),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHighest.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(XpRadius.s),
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: scheme.onSurfaceVariant),
            const SizedBox(width: XpSpacing.s),
            Expanded(
              child: Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodyMedium,
              ),
            ),
            Icon(Icons.chevron_right, size: 20, color: scheme.onSurfaceVariant),
          ],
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

/// 标签分类选择面板：未分类 + 已建分类 + 新建分类入口。
class _TagCategoryPickerSheet extends ConsumerWidget {
  const _TagCategoryPickerSheet({this.selectedId});

  final String? selectedId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final groups =
        ref.watch(tagGroupsProvider).valueOrNull ?? const <TagGroup>[];
    final scheme = Theme.of(context).colorScheme;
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
              '选择标签分类',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.only(bottom: XpSpacing.l),
            children: [
              _option(
                context,
                icon: Icons.label_off_outlined,
                label: '未分类',
                selected: selectedId == null,
                onTap: () => Navigator.pop(context, ''),
              ),
              for (final g in groups)
                _option(
                  context,
                  icon: Icons.folder_outlined,
                  label: g.name,
                  selected: selectedId == g.id,
                  onTap: () => Navigator.pop(context, g.id),
                ),
              const Divider(height: 1),
              _option(
                context,
                icon: Icons.add,
                label: '新建分类',
                selected: false,
                color: scheme.primary,
                onTap: () => _createGroup(context, ref),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _option(
    BuildContext context, {
    required IconData icon,
    required String label,
    required bool selected,
    required VoidCallback onTap,
    Color? color,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: XpSpacing.l,
          vertical: XpSpacing.m,
        ),
        child: Row(
          children: [
            Icon(icon, size: 20, color: color ?? scheme.onSurfaceVariant),
            const SizedBox(width: XpSpacing.m),
            Expanded(
              child: Text(
                label,
                style: Theme.of(
                  context,
                ).textTheme.bodyLarge?.copyWith(color: color),
              ),
            ),
            if (selected) Icon(Icons.check, size: 20, color: scheme.primary),
          ],
        ),
      ),
    );
  }

  Future<void> _createGroup(BuildContext context, WidgetRef ref) async {
    final name = await showTagGroupNameDialog(context, title: '新建分类');
    if (name == null || !context.mounted) return;
    try {
      final id = genId();
      await ref
          .read(tagRepoProvider)
          .insertGroup(
            TagGroupsCompanion.insert(id: id, name: name, createdAt: nowMs()),
          );
      if (context.mounted) Navigator.pop(context, id);
    } catch (e) {
      if (context.mounted) showXpSnack(context, '新建分类失败：$e', error: true);
    }
  }
}
