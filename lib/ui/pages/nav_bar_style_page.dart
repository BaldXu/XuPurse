import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../../state/liquid_glass_provider.dart';
import '../layout/xp_page_scaffold_mixin.dart';
import '../liquid_glass/glass_config.dart';
import '../liquid_glass/glass_quality_map.dart';
import '../liquid_glass/nav_glass_theme.dart';
import '../tokens/design_tokens.dart';
import '../widgets/xp_expandable.dart';
import '../widgets/xp_param_row.dart';
import '../widgets/xp_slider.dart';
import '../widgets/xp_sliding_segmented.dart';
import '../widgets/xp_switch.dart';
import 'liquid_glass_preview_backdrop.dart';

/// 液态玻璃设置页：导航栏形态、材质参数与实时预览。
///
/// 悬浮导航栏直接使用 `liquid_glass_widgets` 的 `GlassTabBar.bottom`；
/// 用户可调的五项（模糊、色差、光照角度、折射率、白雾）只在液态玻璃
/// 开启时生效，关闭后底栏回落到该组件的基础 minimal 样式。
class NavBarStylePage extends ConsumerStatefulWidget {
  const NavBarStylePage({super.key});

  @override
  ConsumerState<NavBarStylePage> createState() => _NavBarStylePageState();
}

class _NavBarStylePageState extends ConsumerState<NavBarStylePage>
    with XpPageScaffold<NavBarStylePage> {
  int _previewIndex = 0;

  @override
  Widget build(BuildContext context) {
    final config = ref.watch(liquidGlassProvider);
    final notifier = ref.read(liquidGlassProvider.notifier);
    final scheme = Theme.of(context).colorScheme;

    void update(GlassConfig next) => notifier.update(next);
    final floating = config.navStyle == GlassNavStyle.floating;

    return buildXpScaffold(
      appBar: AppBar(title: const Text('导航栏样式')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          XpSpacing.l,
          XpSpacing.s,
          XpSpacing.l,
          32,
        ),
        children: [
          // 选中哪个形态，哪张卡就向下展开它的子设置；未选中的只剩标题行。
          _NavStyleOption(
            selected: floating,
            icon: Icons.bubble_chart_outlined,
            title: '悬浮导航栏',
            subtitle: '浮在页面底部的玻璃胶囊，由 liquid_glass_widgets 渲染',
            onTap: () =>
                update(config.copyWith(navStyle: GlassNavStyle.floating)),
            child: Column(
              children: [
                XpParamRow(
                  label: '液态玻璃',
                  subtitle: config.enabled
                      ? 'GlassTabBar.bottom 的 premium 档：实时折射背景'
                      : '关闭后降级为 minimal 档：只保留磨砂，不跑着色器',
                  leadingIcon: Icons.blur_on,
                  showChevron: false,
                  valueWidget: XpSwitch(
                    value: config.enabled,
                    onChanged: (value) =>
                        update(config.copyWith(enabled: value)),
                  ),
                ),
                const XpParamDivider(),
                if (config.enabled) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      XpSpacing.l,
                      XpSpacing.m,
                      XpSpacing.l,
                      XpSpacing.s,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '玻璃质感',
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                        const SizedBox(height: XpSpacing.xs),
                        Text(
                          '磨砂带白雾；清透无白雾、偏折射',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                        const SizedBox(height: XpSpacing.s),
                        XpSlidingSegmented<NavGlassMaterial>(
                          items: const [
                            XpSegmentedItem(
                              value: NavGlassMaterial.frosted,
                              label: '磨砂玻璃',
                            ),
                            XpSegmentedItem(
                              value: NavGlassMaterial.clear,
                              label: '清透玻璃',
                            ),
                          ],
                          selected: config.navGlassMaterial,
                          onChanged: (value) =>
                              update(config.copyWith(navGlassMaterial: value)),
                        ),
                      ],
                    ),
                  ),
                  const XpParamDivider(),
                ],
                Padding(
                  padding: const EdgeInsets.all(XpSpacing.l),
                  child: _PreviewCard(
                    config: config,
                    index: _previewIndex,
                    onIndexChanged: (index) =>
                        setState(() => _previewIndex = index),
                  ),
                ),
                const XpParamDivider(),
                if (config.enabled) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      XpSpacing.l,
                      XpSpacing.l,
                      XpSpacing.l,
                      XpSpacing.xs,
                    ),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        '玻璃材质',
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                    ),
                  ),
                  _SliderRow(
                    label: '模糊程度',
                    value: config.navBlur,
                    min: 0,
                    max: 8,
                    divisions: 80,
                    // 展示换算成滑块区间的百分比（0~100%），底层参数值不变。
                    valueText:
                        '${((config.navBlur / 8) * 100).round().clamp(0, 100)}%',
                    onChanged: (value) =>
                        update(config.copyWith(navBlur: value)),
                  ),
                  _SliderRow(
                    label: '色差程度',
                    value: config.navChromaticAberration,
                    min: 0,
                    max: 0.1,
                    divisions: 100,
                    valueText:
                        '${((config.navChromaticAberration / 0.1) * 100).round().clamp(0, 100)}%',
                    onChanged: (value) =>
                        update(config.copyWith(navChromaticAberration: value)),
                  ),
                  _SliderRow(
                    label: '光照角度',
                    value: config.navLightAngle,
                    min: 0,
                    max: math.pi * 2,
                    divisions: 360,
                    valueText:
                        '${(config.navLightAngle * 180 / math.pi).round()}°',
                    onChanged: (value) =>
                        update(config.copyWith(navLightAngle: value)),
                  ),
                  _SliderRow(
                    label: '折射率',
                    value: config.navRefractiveIndex,
                    min: 1.0,
                    max: 2.0,
                    divisions: 100,
                    valueText:
                        '${((config.navRefractiveIndex - 1.0) * 100).round().clamp(0, 100)}%',
                    onChanged: (value) =>
                        update(config.copyWith(navRefractiveIndex: value)),
                  ),
                  _SliderRow(
                    label: '白雾',
                    value: config.navWhiten,
                    min: 0,
                    max: 1,
                    divisions: 100,
                    valueText: '${(config.navWhiten * 100).round()}%',
                    onChanged: (value) =>
                        update(config.copyWith(navWhiten: value)),
                  ),
                  const XpParamDivider(),
                ],
                Padding(
                  padding: const EdgeInsets.all(XpSpacing.l),
                  child: Text(
                    config.enabled
                        ? '悬浮导航栏使用 liquid_glass_widgets 的 '
                              'GlassTabBar.bottom；磨砂/清透切换胶囊玻璃的'
                              '基底预设，模糊、色差、光照角度、折射率、白雾'
                              '叠加在基底上，选中镜片保持组件默认。'
                        : '液态玻璃已关闭：底栏使用最基础样式，上面的材质'
                              '参数不生效。',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: XpSpacing.m),
          _NavStyleOption(
            selected: !floating,
            icon: Icons.dock_outlined,
            title: '横条导航栏',
            subtitle: '以前的全宽底栏，不叠加液态玻璃',
            onTap: () =>
                update(config.copyWith(navStyle: GlassNavStyle.classic)),
            child: Padding(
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
                    '横条导航栏沿用以前的旧样式，液态玻璃只对悬浮导航栏生效。'
                    '切回「悬浮导航栏」后，玻璃预览会重新展开。',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: XpSpacing.m),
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

/// 导航栏形态选项卡：选中时向下展开该形态的子设置。
class _NavStyleOption extends StatelessWidget {
  const _NavStyleOption({
    required this.selected,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    required this.child,
  });

  final bool selected;
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(16);
    return Card(
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      color: selected ? scheme.surface : scheme.surfaceContainerHighest,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(
          color: selected ? scheme.primary : scheme.outlineVariant,
          width: selected ? 2 : 1,
        ),
      ),
      child: Column(
        children: [
          InkWell(
            borderRadius: radius,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(XpSpacing.l),
              child: Row(
                children: [
                  Icon(
                    icon,
                    size: 22,
                    color: selected ? scheme.primary : scheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: XpSpacing.m),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(
                                color: selected ? scheme.primary : null,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    selected
                        ? Icons.check_circle
                        : Icons.radio_button_unchecked,
                    size: 22,
                    color: selected ? scheme.primary : scheme.outline,
                  ),
                ],
              ),
            ),
          ),
          XpExpandable(expanded: selected, child: child),
        ],
      ),
    );
  }
}

/// 预览卡高度（dp）。
const double _kPreviewHeight = 252;

/// 预览卡底部底栏区域高度：垂直留白 20×2 + barHeight 62。
const double _kPreviewBarStrip = 102;

class _PreviewCard extends StatefulWidget {
  const _PreviewCard({
    required this.config,
    required this.index,
    required this.onIndexChanged,
  });

  final GlassConfig config;
  final int index;
  final ValueChanged<int> onIndexChanged;

  @override
  State<_PreviewCard> createState() => _PreviewCardState();
}

class _PreviewCardState extends State<_PreviewCard> {
  double _backgroundOffset = 0;
  double _dragStartY = 0;
  double _dragStartOffset = 0;

  void _onDragStart(DragStartDetails details) {
    _dragStartY = details.localPosition.dy;
    _dragStartOffset = _backgroundOffset;
  }

  void _onDragUpdate(DragUpdateDetails details) {
    // 起始点在底栏条带内时不滚背景，把事件留给底栏自己做镜片拖动；
    // 起始点在上方才滚背景。外层 GestureDetector 同时负责把页面的
    // ListView 竖向滚动拦下来，避免「拖背景把整页也拖走」。
    if (_dragStartY >= _kPreviewHeight - _kPreviewBarStrip) {
      return;
    }
    const maxOffset = kLiquidGlassPreviewSceneHeight - _kPreviewHeight;
    final delta = details.localPosition.dy - _dragStartY;
    final next = (_dragStartOffset - delta).clamp(0.0, maxOffset);
    if (next != _backgroundOffset) {
      setState(() => _backgroundOffset = next);
    }
  }

  static const _tabs = <GlassTab>[
    GlassTab(
      icon: Icon(Icons.receipt_long_outlined),
      activeIcon: Icon(Icons.receipt_long),
      label: '明细',
    ),
    GlassTab(
      icon: Icon(Icons.account_balance_wallet_outlined),
      activeIcon: Icon(Icons.account_balance_wallet),
      label: '资产',
    ),
    GlassTab(
      icon: Icon(Icons.pie_chart_outline),
      activeIcon: Icon(Icons.pie_chart),
      label: '统计',
    ),
    GlassTab(
      icon: Icon(Icons.person_outline),
      activeIcon: Icon(Icons.person),
      label: '我的',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final enabled = widget.config.enabled;
    final quality = glassQualityFor(enabled);
    final bar = GlassTabBar.bottom(
      tabs: _tabs,
      selectedIndex: widget.index,
      onTabSelected: widget.onIndexChanged,
      quality: quality,
      backgroundQuality: quality,
      settings: enabled ? navGlassSettings(context, widget.config) : null,
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(XpRadius.l),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onVerticalDragStart: _onDragStart,
        onVerticalDragUpdate: _onDragUpdate,
        child: SizedBox(
          height: _kPreviewHeight,
          child: Stack(
            children: [
              // 背景比预览卡高，可上下拖动；底栏玻璃实时采样这块背景。
              Positioned.fill(
                child: LiquidGlassPreviewBackdrop(offset: _backgroundOffset),
              ),
              Positioned(left: 0, right: 0, bottom: 0, child: bar),
              Positioned(
                left: 12,
                top: 12,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: const Color(0xCC0B1026),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.unfold_more,
                            size: 12,
                            color: Colors.white70,
                          ),
                          SizedBox(width: 4),
                          Text(
                            '上下拖背景 · 底栏可拖',
                            style: TextStyle(
                              fontSize: 10.5,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                right: 14,
                top: 12,
                child: IgnorePointer(
                  child: Text(
                    widget.config.navStyle == GlassNavStyle.floating
                        ? '悬浮'
                        : '横条',
                    style: TextStyle(
                      fontSize: 11,
                      color: scheme.onSurface.withValues(alpha: 0.7),
                    ),
                  ),
                ),
              ),
            ],
          ),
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
    this.divisions,
  });

  final String label;
  final double value;
  final double min;
  final double max;
  final String valueText;
  final ValueChanged<double> onChanged;
  final int? divisions;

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
          XpSlider(
            value: value.clamp(min, max).toDouble(),
            min: min,
            max: max,
            divisions: divisions,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
