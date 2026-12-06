import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/liquid_glass_provider.dart';
import '../layout/xp_page_scaffold_mixin.dart';
import '../liquid_glass/glass_config.dart';
import '../liquid_glass/liquid_glass_nav_bar.dart';
import '../tokens/design_tokens.dart';
import '../widgets/xp_card.dart';
import '../widgets/xp_param_row.dart';
import '../widgets/xp_sliding_segmented.dart';

/// 液态玻璃设置页：导航栏形态、玻璃材质与实时预览。
class LiquidGlassSettingsPage extends ConsumerStatefulWidget {
  const LiquidGlassSettingsPage({super.key});

  @override
  ConsumerState<LiquidGlassSettingsPage> createState() =>
      _LiquidGlassSettingsPageState();
}

class _LiquidGlassSettingsPageState
    extends ConsumerState<LiquidGlassSettingsPage>
    with XpPageScaffold<LiquidGlassSettingsPage> {
  int _previewIndex = 0;

  @override
  Widget build(BuildContext context) {
    final config = ref.watch(liquidGlassProvider);
    final notifier = ref.read(liquidGlassProvider.notifier);
    final scheme = Theme.of(context).colorScheme;

    void update(GlassConfig next) => notifier.update(next);

    GlassConfig withMaterial(GlassStyle style) {
      final clear = style == GlassStyle.clear;
      return config.copyWith(
        style: style,
        blur: clear ? 30 : 34,
        tint: clear ? 0.0 : 0.28,
        refraction: clear ? 0.50 : 0.30,
        dispersion: clear ? 0.25 : 0.15,
        highlight: clear ? 0.50 : 0.45,
      );
    }

    return buildXpScaffold(
      appBar: AppBar(title: const Text('液态玻璃')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          XpSpacing.l,
          XpSpacing.s,
          XpSpacing.l,
          32,
        ),
        children: [
          _PreviewCard(
            config: config,
            index: _previewIndex,
            onIndexChanged: (index) => setState(() => _previewIndex = index),
          ),
          const SizedBox(height: XpSpacing.m),
          XpCard(
            padding: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                XpParamRow(
                  label: '液态玻璃',
                  subtitle: '关闭后底栏退回实心胶囊，不创建模糊层',
                  leadingIcon: Icons.blur_on,
                  showChevron: false,
                  valueWidget: Switch(
                    value: config.enabled,
                    onChanged: (value) =>
                        update(config.copyWith(enabled: value)),
                  ),
                ),
                const XpParamDivider(),
                Padding(
                  padding: const EdgeInsets.all(XpSpacing.l),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '导航栏样式',
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                      const SizedBox(height: XpSpacing.s),
                      XpSlidingSegmented<GlassNavStyle>(
                        selected: config.navStyle,
                        onChanged: (value) =>
                            update(config.copyWith(navStyle: value)),
                        items: const [
                          XpSegmentedItem(
                            value: GlassNavStyle.floating,
                            label: '悬浮导航栏',
                          ),
                          XpSegmentedItem(
                            value: GlassNavStyle.classic,
                            label: '横条导航栏',
                          ),
                        ],
                      ),
                      const SizedBox(height: XpSpacing.s),
                      Text(
                        config.navStyle == GlassNavStyle.floating
                            ? '胶囊悬浮在页面内容之上，液态玻璃材质会实时采样背景。'
                            : '使用原来的横条底部导航栏，不显示玻璃胶囊。',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: XpSpacing.m),
          XpCard(
            padding: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                XpParamRow(
                  label: '导航栏',
                  subtitle: '悬浮栏与横条栏都会使用液态玻璃',
                  leadingIcon: Icons.space_bar,
                  showChevron: false,
                  valueWidget: Switch(
                    value: config.navGlass,
                    onChanged: (value) =>
                        update(config.copyWith(navGlass: value)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: XpSpacing.m),
          XpCard(
            padding: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    XpSpacing.l,
                    XpSpacing.l,
                    XpSpacing.l,
                    XpSpacing.s,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '玻璃材质',
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                      const SizedBox(height: XpSpacing.s),
                      XpSlidingSegmented<GlassStyle>(
                        selected: config.style,
                        onChanged: (value) => update(withMaterial(value)),
                        items: const [
                          XpSegmentedItem(
                            value: GlassStyle.clear,
                            label: '清透',
                          ),
                          XpSegmentedItem(
                            value: GlassStyle.frosted,
                            label: '磨砂',
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const XpParamDivider(),
                _SliderRow(
                  label: '背景模糊',
                  value: config.blur,
                  min: 0,
                  max: 32,
                  valueText: '${config.blur.round()} dp',
                  onChanged: (value) => update(config.copyWith(blur: value)),
                ),
                _SliderRow(
                  label: '折射强度',
                  value: config.refraction,
                  min: 0,
                  max: 1,
                  valueText: '${(config.refraction * 100).round()}%',
                  onChanged: (value) =>
                      update(config.copyWith(refraction: value)),
                ),
                _SliderRow(
                  label: '色散',
                  value: config.dispersion,
                  min: 0,
                  max: 1,
                  valueText: '${(config.dispersion * 100).round()}%',
                  onChanged: (value) =>
                      update(config.copyWith(dispersion: value)),
                ),
                _SliderRow(
                  label: '边缘高光',
                  value: config.highlight,
                  min: 0,
                  max: 1,
                  valueText: '${(config.highlight * 100).round()}%',
                  onChanged: (value) =>
                      update(config.copyWith(highlight: value)),
                ),
                _SliderRow(
                  label: '表面白雾',
                  value: config.tint,
                  min: 0,
                  max: 0.55,
                  valueText: '${(config.tint * 100).round()}%',
                  onChanged: (value) => update(config.copyWith(tint: value)),
                ),
              ],
            ),
          ),
          const SizedBox(height: XpSpacing.m),
          XpCard(
            padding: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    XpSpacing.l,
                    XpSpacing.l,
                    XpSpacing.l,
                    XpSpacing.xs,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '液滴（跟随手指的镜片）',
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '加强折射会让液滴更“凸”；只在悬浮导航栏下生效。',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                _SliderRow(
                  label: '液滴折射',
                  value: config.lensRefraction,
                  min: 0,
                  max: 1,
                  valueText: '${(config.lensRefraction * 100).round()}%',
                  onChanged: (value) =>
                      update(config.copyWith(lensRefraction: value)),
                ),
                _SliderRow(
                  label: '液滴色散',
                  value: config.lensDispersion,
                  min: 0,
                  max: 1,
                  valueText: '${(config.lensDispersion * 100).round()}%',
                  onChanged: (value) =>
                      update(config.copyWith(lensDispersion: value)),
                ),
                _SliderRow(
                  label: '液滴高光',
                  value: config.lensHighlight,
                  min: 0,
                  max: 1,
                  valueText: '${(config.lensHighlight * 100).round()}%',
                  onChanged: (value) =>
                      update(config.copyWith(lensHighlight: value)),
                ),
                _SliderRow(
                  label: '液滴形变',
                  value: config.deform,
                  min: 0,
                  max: 1,
                  valueText: '${(config.deform * 100).round()}%',
                  onChanged: (value) => update(config.copyWith(deform: value)),
                ),
                const XpParamDivider(),
                XpParamRow(
                  label: '液态镜片',
                  subtitle: '选中区域的独立玻璃镜片',
                  leadingIcon: Icons.lens_blur,
                  showChevron: false,
                  valueWidget: Switch(
                    value: config.lens,
                    onChanged: (value) => update(config.copyWith(lens: value)),
                  ),
                ),
                const XpParamDivider(),
                XpParamRow(
                  label: '触感反馈',
                  subtitle: '拖动跨过 tab 时轻震一下',
                  leadingIcon: Icons.vibration,
                  showChevron: false,
                  valueWidget: Switch(
                    value: config.haptics,
                    onChanged: (value) =>
                        update(config.copyWith(haptics: value)),
                  ),
                ),
                _SliderRow(
                  label: '弹簧速度',
                  value: config.spring,
                  min: 0.6,
                  max: 1.6,
                  valueText: config.spring.toStringAsFixed(2),
                  onChanged: (value) => update(config.copyWith(spring: value)),
                ),
              ],
            ),
          ),
          const SizedBox(height: XpSpacing.m),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: XpSpacing.xs),
            child: Text(
              'Web / 桌面端（Skia）没有 ImageFilter.shader，只能看到模糊、'
              '白雾与高光；Android / iOS（Impeller）会额外显示边缘折射与色散。',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(height: XpSpacing.s),
          TextButton.icon(
            onPressed: notifier.reset,
            icon: const Icon(Icons.restart_alt, size: 18),
            label: const Text('恢复默认'),
          ),
        ],
      ),
    );
  }
}

class _PreviewCard extends StatelessWidget {
  const _PreviewCard({
    required this.config,
    required this.index,
    required this.onIndexChanged,
  });

  final GlassConfig config;
  final int index;
  final ValueChanged<int> onIndexChanged;

  static const _items = [
    LiquidGlassNavItem(
      icon: Icons.receipt_long_outlined,
      selectedIcon: Icons.receipt_long,
      label: '明细',
    ),
    LiquidGlassNavItem(
      icon: Icons.account_balance_wallet_outlined,
      selectedIcon: Icons.account_balance_wallet,
      label: '资产',
    ),
    LiquidGlassNavItem(
      icon: Icons.pie_chart_outline,
      selectedIcon: Icons.pie_chart,
      label: '统计',
    ),
    LiquidGlassNavItem(
      icon: Icons.person_outline,
      selectedIcon: Icons.person,
      label: '我的',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(XpRadius.l),
      child: SizedBox(
        height: 252,
        child: Stack(
          children: [
            const Positioned.fill(child: _PreviewBackdrop()),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: LiquidGlassNavBar(
                config: config,
                index: index,
                onIndexChanged: onIndexChanged,
                items: _items,
                safeBottom: 0,
              ),
            ),
            Positioned(
              left: 14,
              top: 12,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  child: Text(
                    '实时预览 · 可拖动',
                    style: TextStyle(fontSize: 11, color: Colors.white),
                  ),
                ),
              ),
            ),
            Positioned(
              right: 14,
              top: 12,
              child: Text(
                config.navStyle == GlassNavStyle.floating ? '悬浮' : '横条',
                style: TextStyle(
                  fontSize: 11,
                  color: scheme.onSurface.withValues(alpha: 0.7),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PreviewBackdrop extends StatelessWidget {
  const _PreviewBackdrop();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            scheme.primary,
            Color.alphaBlend(
              scheme.tertiary.withValues(alpha: 0.65),
              scheme.primary,
            ),
            scheme.secondary,
          ],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 46, 14, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 62,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.22),
                borderRadius: BorderRadius.circular(16),
              ),
              padding: const EdgeInsets.all(12),
              child: const Row(
                children: [
                  Icon(Icons.insights, color: Colors.white, size: 22),
                  SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '本月支出',
                        style: TextStyle(fontSize: 11, color: Colors.white70),
                      ),
                      Text(
                        '¥ 8,246.50',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < 8; i++)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(3),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(
                              alpha: 0.12 + 0.06 * i,
                            ),
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 96),
          ],
        ),
      ),
    );
  }
}

class _SliderRow extends StatelessWidget {
  const _SliderRow({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.valueText,
    required this.onChanged,
  });

  final String label;
  final double value;
  final double min;
  final double max;
  final String valueText;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        XpSpacing.l,
        XpSpacing.s,
        XpSpacing.l,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(label, style: Theme.of(context).textTheme.bodyMedium),
              const Spacer(),
              Text(
                valueText,
                style: TextStyle(
                  fontSize: 12,
                  color: scheme.primary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
