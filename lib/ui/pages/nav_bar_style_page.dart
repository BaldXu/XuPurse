import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/liquid_glass_provider.dart';
import '../layout/xp_page_scaffold_mixin.dart';
import '../liquid_glass/glass_capture_host.dart';
import '../liquid_glass/glass_config.dart';
import '../liquid_glass/liquid_glass_nav_bar.dart';
import 'liquid_glass_preview_backdrop.dart';
import '../tokens/design_tokens.dart';
import '../widgets/xp_expandable.dart';
import '../widgets/xp_param_row.dart';
import '../widgets/xp_slider.dart';
import '../widgets/xp_switch.dart';

/// 液态玻璃设置页：导航栏形态、玻璃材质与实时预览。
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
            subtitle: '浮在页面底部的玻璃胶囊，实时采样背景做折射',
            onTap: () =>
                update(config.copyWith(navStyle: GlassNavStyle.floating)),
            child: Column(
              children: [
                XpParamRow(
                  label: '液态玻璃',
                  subtitle: config.enabled
                      ? '胶囊内实时折射背景，可调下面的材质与曲面参数'
                      : '已关闭：底栏退回同形态的磨砂胶囊，不建折射着色器',
                  leadingIcon: Icons.blur_on,
                  showChevron: false,
                  valueWidget: XpSwitch(
                    value: config.enabled,
                    onChanged: (value) =>
                        update(config.copyWith(enabled: value)),
                  ),
                ),
                const XpParamDivider(),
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
                      '玻璃材质',
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                  ),
                ),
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
                  label: '表面白雾',
                  value: config.tint,
                  min: 0,
                  max: 0.55,
                  valueText: '${(config.tint * 100).round()}%',
                  onChanged: (value) => update(config.copyWith(tint: value)),
                ),
                _SliderRow(
                  label: '曲面轮廓',
                  value: config.surfaceProfile,
                  min: 0,
                  max: 100,
                  valueText:
                      '${config.surfaceProfile.round()} · '
                      '${_profileStage(config.surfaceProfile)}',
                  startLabel: '原始圆弧',
                  endLabel: '压扁球体',
                  onChanged: (value) =>
                      update(config.copyWith(surfaceProfile: value)),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    XpSpacing.l,
                    0,
                    XpSpacing.l,
                    XpSpacing.s,
                  ),
                  child: Text(
                    '把玻璃当成弹性球体：平坦区扩大时，曲率会重新分布到'
                    '最外缘，形成大平顶和贴边急转的圆角，而不是把圆弧'
                    '直接切平。',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
                const XpParamDivider(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    XpSpacing.l,
                    XpSpacing.s,
                    XpSpacing.l,
                    0,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '表面反射',
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '跟随曲面轮廓联动；平坦中心不覆盖白色，反射聚在曲面带。',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                _SliderRow(
                  label: '反射强度',
                  value: config.surfaceReflection,
                  min: 0,
                  max: 1,
                  valueText: '${(config.surfaceReflection * 100).round()}%',
                  onChanged: (value) =>
                      update(config.copyWith(surfaceReflection: value)),
                ),
                _SliderRow(
                  label: '反射范围',
                  value: config.reflectionRange,
                  min: 0,
                  max: 1,
                  valueText: '${(config.reflectionRange * 100).round()}%',
                  onChanged: (value) =>
                      update(config.copyWith(reflectionRange: value)),
                ),
                const XpParamDivider(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    XpSpacing.l,
                    XpSpacing.m,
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
                  valueWidget: XpSwitch(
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
                  valueWidget: XpSwitch(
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
                    '切回「悬浮导航栏」后，材质、曲面轮廓和液滴设置会重新展开。',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: XpSpacing.m),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: XpSpacing.xs),
            child: Text(
              'Web / 桌面端（Skia）没有 ImageFilter.shader，曲面轮廓、表面反射、'
              '折射与色散都不生效，只能看到模糊、白雾与高光；Android / iOS'
              '（Impeller）会显示完整效果。',
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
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

String _profileStage(double value) {
  if (value < 12.5) return '圆弧';
  if (value < 37.5) return '开始受压';
  if (value < 62.5) return '平坦区扩大';
  if (value < 87.5) return '明显压扁';
  return '接近压扁';
}

/// 预览卡高度（dp）。
const double _kPreviewHeight = 252;

/// 预览卡底部底栏条带高度：8 + 68 + 16，safeBottom = 0。
const double _kPreviewBarStrip = 92;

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
  /// 预览也要走和正式底栏同一套捕获 + 着色器，否则曲面轮廓在设置页里
  /// 看不出来（只有真底栏用了 shader）。
  final GlassCaptureController _capture = GlassCaptureController();

  double _backgroundOffset = 0;
  double _dragStartY = 0;
  double _dragStartOffset = 0;

  @override
  void dispose() {
    _capture.dispose();
    super.dispose();
  }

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
                child: GlassCaptureHost(
                  controller: _capture,
                  stripHeight: _kPreviewBarStrip,
                  child: LiquidGlassPreviewBackdrop(offset: _backgroundOffset),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: LiquidGlassNavBar(
                  config: widget.config,
                  index: widget.index,
                  onIndexChanged: widget.onIndexChanged,
                  items: _items,
                  safeBottom: 0,
                  capture: _capture,
                ),
              ),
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
    this.startLabel,
    this.endLabel,
  });

  final String label;
  final double value;
  final double min;
  final double max;
  final String valueText;
  final ValueChanged<double> onChanged;

  /// 滑块两端的语义标注（可选）。
  final String? startLabel;
  final String? endLabel;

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
            value: value.clamp(min, max),
            min: min,
            max: max,
            onChanged: onChanged,
          ),
          if (startLabel != null || endLabel != null)
            Padding(
              padding: const EdgeInsets.only(bottom: XpSpacing.xs),
              child: Row(
                children: [
                  Text(
                    startLabel ?? '',
                    style: TextStyle(
                      fontSize: 11,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    endLabel ?? '',
                    style: TextStyle(
                      fontSize: 11,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
