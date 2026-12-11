import 'package:flutter/material.dart';

import '../../core/brand/brand_icon.dart';
import '../../core/brand/brand_registry.dart';
import '../layout/xp_page_scaffold_mixin.dart';
import '../tokens/design_tokens.dart';
import '../widgets/app_icon.dart';
import '../widgets/brand_icon_picker.dart';
import '../widgets/brand_icon_view.dart';
import '../widgets/xp_card.dart';
import '../widgets/xp_sheet.dart';
import '../widgets/xp_snack.dart';

/// 品牌图标库（浏览 / 验收页）。
///
/// 品牌图标目前只提供能力，还没有接入账户、账单等具体模块；
/// 这个页面用来确认图标显示正常、检索可用、选择器能返回 `brand:<id>`。
class BrandIconGalleryPage extends StatefulWidget {
  const BrandIconGalleryPage({super.key});

  @override
  State<BrandIconGalleryPage> createState() => _BrandIconGalleryPageState();
}

class _BrandIconGalleryPageState extends State<BrandIconGalleryPage>
    with XpPageScaffold<BrandIconGalleryPage> {
  final _searchCtrl = TextEditingController();
  BrandGroup? _group;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<BrandIcon> get _filtered => searchBrandIcons(_searchCtrl.text)
      .where((b) => _group == null || b.group == _group)
      .toList(growable: false);

  Future<void> _openPicker() async {
    final picked = await showBrandIconPicker(context);
    if (!mounted || picked == null) return;
    showXpSnack(
      context,
      picked.isEmpty ? '已选择：不使用品牌图标' : '已选择：$picked',
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final items = _filtered;

    return buildXpScaffold(
      appBar: AppBar(title: const Text('品牌图标库')),
      body: ListView(
        padding: const EdgeInsets.all(XpSpacing.l),
        children: [
          Text(
            '共 ${brandIconList.length} 个品牌 · 彩色原图，不参与图标包切换',
            style: theme.textTheme.bodySmall
                ?.copyWith(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: XpSpacing.m),
          TextField(
            controller: _searchCtrl,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              hintText: '搜索品牌，如 支付宝 / zfb / 星巴克',
              prefixIcon: Icon(Icons.search, size: 20),
              isDense: true,
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: XpSpacing.m),
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                _chip('全部', _group == null, () {
                  setState(() => _group = null);
                }),
                for (final g in BrandGroup.values)
                  if (brandIconList.any((b) => b.group == g))
                    _chip(g.label, _group == g, () {
                      setState(() => _group = g);
                    }),
              ],
            ),
          ),
          const SizedBox(height: XpSpacing.m),
          if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.all(XpSpacing.xl),
              child: Center(
                child: Text(
                  '没有匹配的品牌',
                  style: theme.textTheme.bodyMedium
                      ?.copyWith(color: scheme.onSurfaceVariant),
                ),
              ),
            )
          else
            Wrap(
              spacing: XpSpacing.l,
              runSpacing: XpSpacing.l,
              children: [
                for (final b in items)
                  _BrandCell(
                    icon: b,
                    onTap: () => _showDetail(b),
                  ),
              ],
            ),
          const SizedBox(height: XpSpacing.xl),
          XpCard(
            padding: const EdgeInsets.all(XpSpacing.l),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('对外接口', style: theme.textTheme.titleSmall),
                const SizedBox(height: XpSpacing.s),
                Text(
                  '· showBrandIconPicker(context) → Future<String?>，返回 brand:alipay\n'
                  '· brandIconOf(value) → BrandIcon?，解析存库值\n'
                  '· BrandIconView(icon: b, size: 40) → 渲染任意尺寸',
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: scheme.onSurfaceVariant, height: 1.6),
                ),
                const SizedBox(height: XpSpacing.m),
                FilledButton.tonal(
                  onPressed: _openPicker,
                  child: const Text('试一下选择器'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip(String label, bool selected, VoidCallback onTap) {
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

  Future<void> _showDetail(BrandIcon icon) {
    return showXpSheet<void>(
      context: context,
      heightFactor: 0.5,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: XpSpacing.l),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(icon.label, style: Theme.of(ctx).textTheme.titleMedium),
            const SizedBox(height: XpSpacing.s),
            Text(
              icon.ref,
              style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                fontFamily: 'monospace',
              ),
            ),
            const SizedBox(height: XpSpacing.xl),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final s in [24.0, 32.0, 40.0, 56.0]) ...[
                  BrandIconView(icon: icon, size: s),
                  const SizedBox(width: XpSpacing.l),
                ],
              ],
            ),
            const SizedBox(height: XpSpacing.xl),
            Text(
              '同一图标经 AppIcon(name: ref) 渲染：',
              style: Theme.of(ctx).textTheme.bodySmall,
            ),
            const SizedBox(height: XpSpacing.s),
            Row(
              children: [
                AppIcon(name: icon.ref, size: 24),
                const SizedBox(width: XpSpacing.l),
                AppIcon(name: icon.ref, size: 40),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _BrandCell extends StatelessWidget {
  const _BrandCell({required this.icon, required this.onTap});

  final BrandIcon icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(XpRadius.c),
      onTap: onTap,
      child: SizedBox(
        width: 76,
        child: Column(
          children: [
            BrandIconView(icon: icon, size: 48),
            const SizedBox(height: XpSpacing.xs),
            Text(
              icon.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall,
            ),
          ],
        ),
      ),
    );
  }
}
