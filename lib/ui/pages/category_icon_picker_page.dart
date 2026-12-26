import 'dart:typed_data';

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/utils/icon_catalog.dart';
import '../../core/utils/icons.dart';
import '../../data/database/app_database.dart';
import '../../data/database/global_database.dart';
import '../../state/custom_icon_providers.dart';
import '../../state/providers.dart';
import '../layout/xp_page_scaffold_mixin.dart';
import '../tokens/design_tokens.dart';
import '../widgets/category_icon_badge.dart';
import '../widgets/xp_sheet.dart';
import '../widgets/xp_snack.dart';
import 'category_icon_crop_page.dart';

/// 打开图标选择页；返回选中图标语义名（内置图标、品牌图标或 `custom:<id>`）。
Future<String?> openCategoryIconPicker(
  BuildContext context, {
  required String selected,
  required Color accent,
}) {
  return Navigator.of(context).push<String>(
    XpRoute<String>(
      builder: (_) => CategoryIconPickerPage(
        selected: selected,
        accent: accent,
      ),
    ),
  );
}

enum _PickerTab {
  used,
  mine,
  food,
  transport,
  shopping,
  home,
  fun,
  health,
  study,
  social,
  money,
  other,
}

extension on _PickerTab {
  String get label => switch (this) {
    _PickerTab.used => '常用',
    _PickerTab.mine => '我的',
    _PickerTab.food => IconGroup.food.label,
    _PickerTab.transport => IconGroup.transport.label,
    _PickerTab.shopping => IconGroup.shopping.label,
    _PickerTab.home => IconGroup.home.label,
    _PickerTab.fun => IconGroup.fun.label,
    _PickerTab.health => IconGroup.health.label,
    _PickerTab.study => IconGroup.study.label,
    _PickerTab.social => IconGroup.social.label,
    _PickerTab.money => IconGroup.money.label,
    _PickerTab.other => IconGroup.other.label,
  };

  IconGroup? get group => switch (this) {
    _PickerTab.food => IconGroup.food,
    _PickerTab.transport => IconGroup.transport,
    _PickerTab.shopping => IconGroup.shopping,
    _PickerTab.home => IconGroup.home,
    _PickerTab.fun => IconGroup.fun,
    _PickerTab.health => IconGroup.health,
    _PickerTab.study => IconGroup.study,
    _PickerTab.social => IconGroup.social,
    _PickerTab.money => IconGroup.money,
    _PickerTab.other => IconGroup.other,
    _ => null,
  };
}

class CategoryIconPickerPage extends ConsumerStatefulWidget {
  const CategoryIconPickerPage({
    super.key,
    required this.selected,
    required this.accent,
  });

  final String selected;
  final Color accent;

  @override
  ConsumerState<CategoryIconPickerPage> createState() =>
      _CategoryIconPickerPageState();
}

class _CategoryIconPickerPageState
    extends ConsumerState<CategoryIconPickerPage>
    with XpPageScaffold<CategoryIconPickerPage> {
  final _searchCtrl = TextEditingController();
  _PickerTab _tab = _PickerTab.used;
  bool _creating = false;
  bool _deleteMode = false;

  static const _recommended = [
    'restaurant',
    'local_cafe',
    'shopping_cart',
    'commute',
    'home',
    'sports_esports',
    'school',
    'local_hospital',
    'card_giftcard',
    'bolt',
    'water_drop',
    'smartphone',
  ];

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<_IconEntry> _usedEntries(List<Category> categories) {
    final sorted = [...categories]
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    final out = <_IconEntry>[];
    final seen = <String>{};
    for (final c in sorted) {
      final icon = c.icon;
      if (icon == null || icon.isEmpty || !seen.add(icon)) continue;
      final known =
          iconMetaOf(icon) != null ||
          icon.startsWith(kCustomIconPrefix) ||
          icon.startsWith('brand:');
      if (!known) continue;
      out.add(_IconEntry(icon: icon, label: categoryIconLabel(icon)));
      if (out.length >= 12) break;
    }
    return out;
  }

  List<_IconEntry> _recommendedEntries() {
    final out = <_IconEntry>[];
    for (final name in _recommended) {
      final meta = iconMetaOf(name);
      if (meta != null) out.add(_IconEntry(icon: meta.name, label: meta.label));
    }
    return out;
  }

  List<_IconEntry> _entriesFor(IconGroup group) => [
    for (final meta in iconCatalog)
      if (meta.group == group) _IconEntry(icon: meta.name, label: meta.label),
  ];

  void _select(String icon) => Navigator.of(context).pop(icon);

  void _toggleDeleteMode() {
    if (_tab != _PickerTab.mine) return;
    setState(() => _deleteMode = !_deleteMode);
  }

  Future<void> _confirmDeleteCustom(
    CustomIcon custom, {
    required bool lastOne,
  }) async {
    final icon = customIconRef(custom.id);
    final categories = ref.read(categoriesProvider).valueOrNull ?? const [];
    final tags = ref.read(tagsProvider).valueOrNull ?? const [];
    final inUse =
        widget.selected == icon ||
        categories.any((c) => c.icon == icon) ||
        tags.any((t) => t.icon == icon);
    if (inUse) {
      showXpSnack(context, '有分类或标签正在使用这个图标，先更换后再删除', error: true);
      return;
    }
    final ok = await confirmXpDialog(
      context,
      title: '删除图标',
      content: '确定删除这个自定义图标吗？',
      confirmLabel: '删除',
      danger: true,
    );
    if (!ok || !mounted) return;
    try {
      await ref.read(customIconRepositoryProvider).delete(custom.id);
      if (!mounted) return;
      if (lastOne) setState(() => _deleteMode = false);
      showXpSnack(context, '图标已删除');
    } catch (e) {
      if (!mounted) return;
      showXpSnack(context, '删除失败：$e', error: true);
    }
  }

  Future<void> _addCustomIcon() async {
    if (_creating) return;
    final source = await _pickSource();
    if (source == null || !mounted) return;
    setState(() => _creating = true);
    try {
      final file = await ImagePicker().pickImage(
        source: source,
        maxWidth: 2048,
        maxHeight: 2048,
        imageQuality: 90,
      );
      if (file == null) return;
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
      final id = await ref
          .read(customIconRepositoryProvider)
          .create(cropped);
      if (!mounted) return;
      Navigator.of(context).pop(customIconRef(id));
    } catch (e) {
      if (!mounted) return;
      showXpSnack(context, '创建图标失败：$e', error: true);
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  Future<ImageSource?> _pickSource() {
    final canUseCamera =
        kIsWeb ||
        defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
    return showXpSheet<ImageSource>(
      context: context,
      wrapContent: true,
      builder: (sheetCtx) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              XpSpacing.l,
              XpSpacing.m,
              XpSpacing.l,
              XpSpacing.s,
            ),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                '新建自定义图标',
                style: Theme.of(
                  sheetCtx,
                ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: const Text('从相册选择'),
            onTap: () => Navigator.pop(sheetCtx, ImageSource.gallery),
          ),
          if (canUseCamera)
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('拍照'),
              onTap: () => Navigator.pop(sheetCtx, ImageSource.camera),
            ),
          const SizedBox(height: XpSpacing.s),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final categories = ref.watch(categoriesProvider).valueOrNull ?? const [];
    final customIcons = ref.watch(customIconsProvider).valueOrNull ?? const [];
    final usedEntries = _usedEntries(categories);
    final query = _searchCtrl.text.trim();
    final searchEntries = query.isEmpty
        ? const <_IconEntry>[]
        : [
            for (final meta in searchIconCatalog(query))
              _IconEntry(icon: meta.name, label: meta.label),
          ];

    return buildXpScaffold(
      appBar: AppBar(
        title: const Text('选择图标'),
        actions: [
          TextButton.icon(
            onPressed: _creating ? null : _addCustomIcon,
            icon: const Icon(Icons.add, size: 18),
            label: const Text('新建'),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              XpSpacing.l,
              XpSpacing.m,
              XpSpacing.l,
              XpSpacing.s,
            ),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: '搜索图标，如 咖啡 / 交通 / 购物',
                prefixIcon: const Icon(Icons.search, size: 20),
                suffixIcon: query.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() {});
                        },
                      ),
                isDense: true,
                filled: true,
                fillColor: scheme.surfaceContainerHighest.withValues(
                  alpha: 0.55,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(XpRadius.s),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(XpRadius.s),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(XpRadius.s),
                  borderSide: BorderSide(color: scheme.primary, width: 1.5),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: XpSpacing.m,
                  vertical: XpSpacing.m,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: XpSpacing.l),
            child: Row(
              children: [
                CategoryIconBadge(
                  icon: widget.selected,
                  color: widget.accent,
                  size: 40,
                  iconSize: 22,
                ),
                const SizedBox(width: XpSpacing.m),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '当前图标',
                        style: textTheme.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        categoryIconLabel(widget.selected),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: XpSpacing.s),
          if (query.isEmpty)
            SizedBox(
              height: 36,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: XpSpacing.l),
                children: [
                  for (final tab in _PickerTab.values)
                    _GroupChip(
                      label: tab.label,
                      selected: _tab == tab,
                      onTap: () => setState(() {
                        _tab = tab;
                        if (tab != _PickerTab.mine) _deleteMode = false;
                      }),
                    ),
                ],
              ),
            ),
          const SizedBox(height: XpSpacing.xs),
          Expanded(
            child: _buildContent(
              scheme: scheme,
              textTheme: textTheme,
              query: query,
              usedEntries: usedEntries,
              customIcons: customIcons,
              searchEntries: searchEntries,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent({
    required ColorScheme scheme,
    required TextTheme textTheme,
    required String query,
    required List<_IconEntry> usedEntries,
    required List<CustomIcon> customIcons,
    required List<_IconEntry> searchEntries,
  }) {
    if (query.isNotEmpty) {
      if (searchEntries.isEmpty) {
        return _EmptySearch(onCreate: _addCustomIcon);
      }
      return _IconGrid(
        entries: searchEntries,
        selected: widget.selected,
        accent: widget.accent,
        onTap: _select,
      );
    }
    if (_tab == _PickerTab.used) {
      final entries = usedEntries.isNotEmpty
          ? usedEntries
          : _recommendedEntries();
      return Column(
        children: [
          if (usedEntries.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                XpSpacing.l,
                0,
                XpSpacing.l,
                XpSpacing.xs,
              ),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  '还没有使用记录，先从这些常用图标里选吧',
                  style: textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          Expanded(
            child: _IconGrid(
              entries: entries,
              selected: widget.selected,
              accent: widget.accent,
              onTap: _select,
            ),
          ),
        ],
      );
    }
    if (_tab == _PickerTab.mine) {
      return Column(
        children: [
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.fromLTRB(
                XpSpacing.l,
                XpSpacing.s,
                XpSpacing.l,
                XpSpacing.s,
              ),
              gridDelegate: _gridDelegate,
              itemCount: customIcons.length + 1,
              itemBuilder: (_, i) {
                if (i == customIcons.length) {
                  return _AddIconCell(
                    onTap: _creating ? null : _addCustomIcon,
                  );
                }
                final custom = customIcons[i];
                final icon = customIconRef(custom.id);
                final lastOne = customIcons.length == 1;
                return _IconCell(
                  icon: icon,
                  label: '自定义',
                  accent: widget.accent,
                  selected: widget.selected == icon,
                  showRemove: _deleteMode,
                  onLongPress: _toggleDeleteMode,
                  onTap: () => _deleteMode
                      ? _confirmDeleteCustom(custom, lastOne: lastOne)
                      : _select(icon),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              XpSpacing.l,
              0,
              XpSpacing.l,
              XpSpacing.l,
            ),
            child: Text(
              _deleteMode
                  ? '点击图标删除；长按任意图标退出删除模式'
                  : '自定义图标只保存在本机，不随备份导出。',
              style: textTheme.labelSmall?.copyWith(
                color: _deleteMode
                    ? scheme.error
                    : scheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      );
    }
    final group = _tab.group;
    if (group == null) return const SizedBox.shrink();
    return _IconGrid(
      entries: _entriesFor(group),
      selected: widget.selected,
      accent: widget.accent,
      onTap: _select,
    );
  }
}

const _gridDelegate = SliverGridDelegateWithMaxCrossAxisExtent(
  maxCrossAxisExtent: 82,
  mainAxisExtent: 84,
  crossAxisSpacing: 4,
  mainAxisSpacing: 8,
);

class _IconEntry {
  const _IconEntry({required this.icon, required this.label});

  final String icon;
  final String label;
}

class _IconGrid extends StatelessWidget {
  const _IconGrid({
    required this.entries,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  final List<_IconEntry> entries;
  final String selected;
  final Color accent;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(
        XpSpacing.l,
        XpSpacing.s,
        XpSpacing.l,
        32,
      ),
      gridDelegate: _gridDelegate,
      itemCount: entries.length,
      itemBuilder: (_, i) {
        final entry = entries[i];
        return _IconCell(
          icon: entry.icon,
          label: entry.label,
          accent: accent,
          selected: selected == entry.icon,
          onTap: () => onTap(entry.icon),
        );
      },
    );
  }
}

class _IconCell extends StatelessWidget {
  const _IconCell({
    required this.icon,
    required this.label,
    required this.accent,
    required this.selected,
    required this.onTap,
    this.onLongPress,
    this.showRemove = false,
  });

  final String icon;
  final String label;
  final Color accent;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final bool showRemove;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      borderRadius: BorderRadius.circular(XpRadius.c),
      onTap: onTap,
      onLongPress: onLongPress,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected
                      ? scheme.primary.withValues(alpha: 0.08)
                      : Colors.transparent,
                  border: Border.all(
                    color: selected ? scheme.primary : Colors.transparent,
                    width: 2,
                  ),
                ),
                child: CategoryIconBadge(
                  icon: icon,
                  color: accent,
                  size: 42,
                  iconSize: 24,
                ),
              ),
              if (showRemove)
                Positioned(
                  top: -2,
                  right: -2,
                  child: Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      color: scheme.error,
                      shape: BoxShape.circle,
                      border: Border.all(color: scheme.surface, width: 2),
                    ),
                    child: Icon(
                      Icons.remove,
                      size: 12,
                      color: scheme.onError,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelSmall,
          ),
        ],
      ),
    );
  }
}

class _AddIconCell extends StatelessWidget {
  const _AddIconCell({required this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      borderRadius: BorderRadius.circular(XpRadius.c),
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: scheme.primary.withValues(alpha: 0.07),
              border: Border.all(
                color: scheme.primary.withValues(alpha: 0.35),
              ),
            ),
            child: Icon(Icons.add, size: 24, color: scheme.primary),
          ),
          const SizedBox(height: 4),
          Text(
            '新建图标',
            maxLines: 1,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: scheme.primary,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptySearch extends StatelessWidget {
  const _EmptySearch({required this.onCreate});

  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.search_off, size: 40, color: scheme.onSurfaceVariant),
          const SizedBox(height: XpSpacing.s),
          Text(
            '没有找到匹配的图标',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: XpSpacing.s),
          TextButton.icon(
            onPressed: onCreate,
            icon: const Icon(Icons.add, size: 18),
            label: const Text('新建自定义图标'),
          ),
        ],
      ),
    );
  }
}

class _GroupChip extends StatelessWidget {
  const _GroupChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(right: XpSpacing.s),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: XpSpacing.m),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected
                ? scheme.primary.withValues(alpha: 0.12)
                : scheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(XpRadius.pill),
            border: Border.all(
              color: selected ? scheme.primary : Colors.transparent,
            ),
          ),
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: selected ? scheme.primary : scheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}
