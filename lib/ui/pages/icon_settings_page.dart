import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/brand/brand_registry.dart';
import '../../state/icon_pack_provider.dart';
import '../../state/theme_provider.dart';
import '../layout/xp_page_scaffold_mixin.dart';
import '../tokens/xp_accents.dart';
import '../widgets/app_icon.dart';
import '../widgets/xp_accent_icon.dart';
import '../widgets/xp_card.dart';
import '../widgets/xp_expandable.dart';
import '../widgets/xp_snack.dart';
import 'brand_icon_gallery_page.dart';
import '../tokens/design_tokens.dart';

/// 图标选择页：展示全部图标包，选择后点右上角「确认」应用，整个 App 刷新图标。
///
/// - 简约：Material Icons 单色线性图标（App 默认）。
/// - Twitter 表情：twemoji 彩色 SVG 表情，色彩更丰富。
/// 选择点「确认」后即时预览（整个 App 图标立即切换），但不落盘；
/// 返回主题页点右上角「保存」才长期生效。
class IconSettingsPage extends ConsumerStatefulWidget {
  const IconSettingsPage({super.key});

  @override
  ConsumerState<IconSettingsPage> createState() => _IconSettingsPageState();
}

class _IconSettingsPageState extends ConsumerState<IconSettingsPage>
    with XpPageScaffold<IconSettingsPage> {
  late IconPack _selected;

  @override
  void initState() {
    super.initState();
    _selected = ref.read(iconPackProvider);
  }

  Future<void> _confirm() async {
    if (_selected == ref.read(iconPackProvider)) {
      Navigator.pop(context);
      return;
    }
    // 默认主题（内置预设）的整体颜色/外观不可改，但图标风格允许更换：
    // 预设没有主题级图标配置，写进全局兜底图标包（立即落盘，无需主题页保存）。
    if (ref.read(themeProvider).current.isPreset) {
      await ref.read(legacyIconPackProvider.notifier).set(_selected);
      if (!mounted) return;
      showXpSnack(context, '图标风格已切换为「${_selected.label}」');
      Navigator.pop(context);
      return;
    }
    final ok = ref.read(themeProvider.notifier).setIconPackSilent(_selected);
    if (!mounted) return;
    if (!ok) {
      // 预设只读：需先在主题页复制为自定义主题。
      showXpSnack(context, '内置预设不可修改，请先在主题页复制为自定义主题');
      return;
    }
    // 先提示再返回：pop 后 context 失效，不能再用它弹 snack。
    // 预览模式：只改内存态，返回主题页点「保存」才落盘。
    showXpSnack(
      context,
      '已应用到「${ref.read(themeProvider).current.name}」，主题页点「保存」后长期生效',
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final current = ref.watch(iconPackProvider);
    final scheme = Theme.of(context).colorScheme;
    return buildXpScaffold(
      appBar: AppBar(
        title: const Text('图标'),
        actions: [
          TextButton(
            onPressed: _confirm,
            child: Text(
              '确认',
              style: TextStyle(
                color: scheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(XpSpacing.l),
        children: [
          Text('图标风格', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: XpSpacing.xs),
          Text(
            '选择图标包，点右上角「确认」后整 App 图标即时预览；返回主题页点「保存」后长期生效。',
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: XpSpacing.l),
          for (final pack in IconPack.values) ...[
            _IconPackCard(
              pack: pack,
              selected: _selected == pack,
              active: current == pack,
              accentMode: ref.watch(iconAccentModeProvider),
              onAccentModeChanged: (mode) =>
                  ref.read(iconAccentModeProvider.notifier).set(mode),
              onTap: () => setState(() => _selected = pack),
            ),
            const SizedBox(height: XpSpacing.l),
          ],
          Text('品牌图标', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: XpSpacing.xs),
          Text(
            '支付宝、美团、ChatGPT 等真实品牌的彩色图标。与上面的图标包无关，'
            '不随图标包切换变化，也不参与主题染色。',
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: XpSpacing.m),
          XpCard(
            padding: EdgeInsets.zero,
            child: ListTile(
              leading: const XpAccentIcon(
                accent: XpAccent.brand,
                icon: Icons.apps,
                tileSize: 36,
                iconSize: 20,
              ),
              title: const Text('品牌图标库'),
              subtitle: Text('${brandIconList.length} 个品牌 · 浏览与检索'),
              trailing: const Icon(Icons.chevron_right, size: 20),
              onTap: () => Navigator.of(context).push(
                XpRoute<void>(builder: (_) => const BrandIconGalleryPage()),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 单个图标包卡片：选中态描边 + 对勾；预览条强制按该包渲染。
///
/// 「简约」包被选中时卡片向下展开两个配色按钮（主题单色 / 多彩图标）；
/// Twitter 表情本身彩色，不展开配色选择。
class _IconPackCard extends StatelessWidget {
  const _IconPackCard({
    required this.pack,
    required this.selected,
    required this.active,
    required this.accentMode,
    required this.onAccentModeChanged,
    required this.onTap,
  });

  final IconPack pack;
  final bool selected;
  final bool active;
  final IconAccentMode accentMode;
  final ValueChanged<IconAccentMode> onAccentModeChanged;
  final VoidCallback onTap;

  /// 预览用语义名（覆盖常用分类/账户，两套图标均可渲染）。
  static const _previewNames = [
    'restaurant',
    'local_cafe',
    'shopping_cart',
    'commute',
    'savings',
    'pets',
    'mic',
    'school',
  ];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final titleColor = active ? scheme.primary : null;
    // 选中态描边卡：自定义 shape 描边 + 动态底色，XpCard 不支持 color/shape
    // 参数，保留裸 Card。
    return Card(
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      color: selected
          ? scheme.primaryContainer.withValues(alpha: 0.35)
          : scheme.surfaceContainerHighest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: selected ? scheme.primary : scheme.outlineVariant,
          width: selected ? 2 : 1,
        ),
      ),
      child: Column(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(XpSpacing.l),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        pack.label,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              color: titleColor,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                      const SizedBox(width: XpSpacing.s),
                      if (active)
                        Text(
                          '使用中',
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(color: scheme.primary),
                        ),
                      const Spacer(),
                      Icon(
                        selected
                            ? Icons.check_circle
                            : Icons.radio_button_unchecked,
                        size: 22,
                        color: selected ? scheme.primary : scheme.outline,
                      ),
                    ],
                  ),
                  const SizedBox(height: XpSpacing.m),
                  Text(
                    pack == IconPack.minimal
                        ? 'Material 线性图标；跟随主题色单色渲染，也可切换为多彩配色。'
                        : 'Twitter Emoji 彩色表情（twemoji），色彩丰富活泼。',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: XpSpacing.m),
                  // 预览条：强制按当前卡片图标包渲染，便于对比。
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      for (final name in _IconPackCard._previewNames)
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: scheme.surface.withValues(alpha: 0.6),
                            border: Border.all(color: scheme.outlineVariant),
                          ),
                          alignment: Alignment.center,
                          child: AppIcon(name: name, size: 24, pack: pack),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          // 配色按钮只在「简约」包被选中时向下展开；Twitter 包无此概念。
          if (pack == IconPack.minimal)
            XpExpandable(
              expanded: selected,
              child: _AccentChooser(
                mode: accentMode,
                onChanged: onAccentModeChanged,
              ),
            ),
        ],
      ),
    );
  }
}

/// 简约包的配色选择：并排两个按钮（主题单色 / 多彩图标）。
///
/// 点按立即生效并落盘（配色是全局独立偏好，不参与本页「确认」的图标包流程）。
class _AccentChooser extends StatelessWidget {
  const _AccentChooser({required this.mode, required this.onChanged});

  final IconAccentMode mode;
  final ValueChanged<IconAccentMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        XpSpacing.l,
        0,
        XpSpacing.l,
        XpSpacing.l,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(height: 1, color: xpDividerColor(scheme)),
          const SizedBox(height: XpSpacing.m),
          Text(
            '图标配色',
            style: textTheme.labelLarge?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: XpSpacing.s),
          Row(
            children: [
              Expanded(
                child: _AccentChoiceButton(
                  mode: IconAccentMode.mono,
                  selected: mode == IconAccentMode.mono,
                  onTap: () => onChanged(IconAccentMode.mono),
                ),
              ),
              const SizedBox(width: XpSpacing.s),
              Expanded(
                child: _AccentChoiceButton(
                  mode: IconAccentMode.colorful,
                  selected: mode == IconAccentMode.colorful,
                  onTap: () => onChanged(IconAccentMode.colorful),
                ),
              ),
            ],
          ),
          const SizedBox(height: XpSpacing.s),
          Text(
            mode == IconAccentMode.mono
                ? '跟随当前主题色，全 App 图标保持同一种颜色。'
                : '每个入口固定一种低饱和配色，换主题也不变，跨页面始终同色。',
            style: textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

/// 单个配色按钮：选中 = 主色描边 + 对勾；未选中 = 细描边。
class _AccentChoiceButton extends StatelessWidget {
  const _AccentChoiceButton({
    required this.mode,
    required this.selected,
    required this.onTap,
  });

  final IconAccentMode mode;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final fg = selected ? scheme.primary : scheme.onSurfaceVariant;
    final radius = BorderRadius.circular(XpRadius.s);
    return Material(
      color: scheme.surface.withValues(alpha: selected ? 1 : 0.6),
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(
          color: selected ? scheme.primary : scheme.outlineVariant,
          width: selected ? 1.5 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: SizedBox(
          height: 42,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _leading(context, fg),
              const SizedBox(width: XpSpacing.s),
              Flexible(
                child: Text(
                  mode.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodyMedium?.copyWith(
                    color: fg,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ),
              if (selected) ...[
                const SizedBox(width: XpSpacing.xs),
                Icon(Icons.check, size: 15, color: scheme.primary),
              ],
            ],
          ),
        ),
      ),
    );
  }

  /// 前导示意：单色 = 半明半暗的对比圆；多彩 = 三颗不同色相小圆点。
  Widget _leading(BuildContext context, Color fg) {
    if (mode == IconAccentMode.mono) {
      return Icon(Icons.contrast, size: 16, color: fg);
    }
    final brightness = Theme.of(context).colorScheme.brightness;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final accent in const [
          XpAccent.bookManage,
          XpAccent.recurring,
          XpAccent.billLists,
        ])
          Container(
            width: 7,
            height: 7,
            margin: const EdgeInsets.symmetric(horizontal: 1),
            decoration: BoxDecoration(
              color: accent.foreground(brightness),
              shape: BoxShape.circle,
            ),
          ),
      ],
    );
  }
}
