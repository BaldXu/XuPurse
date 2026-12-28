import 'package:flutter/material.dart';

import '../../core/brand/brand_icon.dart';
import '../../core/brand/brand_registry.dart';
import '../tokens/currency_meta.dart';
import '../tokens/design_tokens.dart';
import 'brand_icon_view.dart';
import 'currency_flag.dart';
import 'xp_sheet.dart';

/// 打开账户图标选择器，返回存库值（品牌 `brand:alipay` 或货币 `currency:CNY`）；
/// 取消返回 null。
///
/// [initialQuery] 用于「新建账户」带入账户名做初筛（有匹配才带入，
/// 避免用户打开就看到空列表）。
Future<String?> showBrandIconPicker(
  BuildContext context, {
  String? selected,
  String? initialQuery,
}) {
  return showXpSheet<String>(
    context: context,
    heightFactor: 0.82,
    builder: (_) =>
        BrandIconPicker(selected: selected, initialQuery: initialQuery),
  );
}

/// 账户图标选择器：品牌图标 + 货币旗帜，支持搜索（中/英/拼音）+ 分组筛选。
///
/// 本身不写库，只把选中值（`brand:<id>` / `currency:<code>`）交回调用方，
/// 由账户等模块自己决定存哪里。
class BrandIconPicker extends StatefulWidget {
  const BrandIconPicker({super.key, this.selected, this.initialQuery});

  /// 当前已选中的存库值。
  final String? selected;

  /// 打开时预填的检索词（如账户名）；有匹配才会预填。
  final String? initialQuery;

  @override
  State<BrandIconPicker> createState() => _BrandIconPickerState();
}

class _BrandIconPickerState extends State<BrandIconPicker> {
  final _searchCtrl = TextEditingController();
  BrandGroup? _group;

  @override
  void initState() {
    super.initState();
    final seed = widget.initialQuery?.trim() ?? '';
    if (seed.isNotEmpty && searchBrandIcons(seed).isNotEmpty) {
      _searchCtrl.text = seed;
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  /// 当前筛选下的条目：货币旗帜 + 品牌图标。
  List<_PickerEntry> get _entries {
    final q = _searchCtrl.text;
    final out = <_PickerEntry>[];
    if (_group == null || _group == BrandGroup.currency) {
      for (final code in XpCurrencyMetaConfig.searchCurrencyCodes(q)) {
        out.add(
          _PickerEntry(
            ref: currencyIconRef(code),
            label: XpCurrencyMetaConfig.labelOf(code),
            currencyCode: code,
          ),
        );
      }
    }
    if (_group != BrandGroup.currency) {
      for (final b in searchBrandIcons(q)) {
        if (_group != null && b.group != _group) continue;
        out.add(_PickerEntry(ref: b.ref, label: b.label, brand: b));
      }
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final items = _entries;

    return Padding(
      padding: EdgeInsets.only(
        left: XpSpacing.l,
        right: XpSpacing.l,
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('选择图标', style: theme.textTheme.titleMedium),
          const SizedBox(height: XpSpacing.m),
          TextField(
            controller: _searchCtrl,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: '搜索图标，如 支付宝 / zfb / 人民币 / CNY',
              prefixIcon: const Icon(Icons.search, size: 20),
              isDense: true,
              border: const OutlineInputBorder(),
              suffixIcon: _searchCtrl.text.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.clear, size: 18),
                      onPressed: () {
                        _searchCtrl.clear();
                        setState(() {});
                      },
                    ),
            ),
          ),
          const SizedBox(height: XpSpacing.m),
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                _GroupChip(
                  label: '全部',
                  selected: _group == null,
                  onTap: () => setState(() => _group = null),
                ),
                for (final g in BrandGroup.values)
                  if (g == BrandGroup.currency ||
                      brandIconList.any((b) => b.group == g))
                    _GroupChip(
                      label: g.label,
                      selected: _group == g,
                      onTap: () => setState(() => _group = g),
                    ),
              ],
            ),
          ),
          const SizedBox(height: XpSpacing.s),
          Expanded(
            child: items.isEmpty
                ? Center(
                    child: Text(
                      '没有匹配的图标',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  )
                : GridView.builder(
                    padding: const EdgeInsets.only(bottom: XpSpacing.l),
                    gridDelegate:
                        const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 88,
                          mainAxisExtent: 78,
                          crossAxisSpacing: XpSpacing.xs,
                          mainAxisSpacing: XpSpacing.s,
                        ),
                    itemCount: items.length,
                    itemBuilder: (_, i) {
                      final item = items[i];
                      final on = widget.selected == item.ref;
                      return InkWell(
                        borderRadius: BorderRadius.circular(XpRadius.c),
                        onTap: () => Navigator.pop(context, item.ref),
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(XpRadius.c),
                            border: Border.all(
                              color: on ? scheme.primary : Colors.transparent,
                              width: 2,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (item.brand != null)
                                BrandIconView(icon: item.brand!, size: 40)
                              else
                                CurrencyFlagView(
                                  code: item.currencyCode!,
                                  size: 38,
                                ),
                              const SizedBox(height: XpSpacing.xs),
                              Text(
                                item.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.labelSmall,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
          if (widget.selected != null)
            Padding(
              padding: const EdgeInsets.only(bottom: XpSpacing.l),
              child: TextButton.icon(
                onPressed: () => Navigator.pop(context, ''),
                icon: const Icon(Icons.block, size: 18),
                label: const Text('不使用图标'),
              ),
            ),
        ],
      ),
    );
  }
}

/// 选择器单元格：品牌图标或币种旗帜二选一。
class _PickerEntry {
  const _PickerEntry({
    required this.ref,
    required this.label,
    this.brand,
    this.currencyCode,
  });

  final String ref;
  final String label;
  final BrandIcon? brand;
  final String? currencyCode;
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
