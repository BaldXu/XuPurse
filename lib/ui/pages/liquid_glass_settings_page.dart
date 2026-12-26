import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/liquid_glass_provider.dart';
import '../layout/xp_page_scaffold_mixin.dart';
import '../liquid_glass/glass_config.dart';
import '../tokens/design_tokens.dart';
import '../tokens/xp_accents.dart';
import '../widgets/xp_card.dart';
import '../widgets/xp_list.dart';
import '../widgets/xp_param_row.dart';
import '../widgets/xp_switch.dart';
import '../widgets/xp_snack.dart';
import 'nav_bar_style_page.dart';

/// 液态玻璃总入口：按组件分别开关玻璃效果。
///
/// 每个开关只有两档语义——开 = 最高档（premium 真折射 + 色散），
/// 关 = 最低档（minimal 纯磨砂模糊，不跑着色器）。导航栏形态与预览
/// 收在「导航栏样式」二级页里（悬浮导航栏由 liquid_glass_widgets 提供）。
class LiquidGlassSettingsPage extends ConsumerStatefulWidget {
  const LiquidGlassSettingsPage({super.key});

  @override
  ConsumerState<LiquidGlassSettingsPage> createState() =>
      _LiquidGlassSettingsPageState();
}

class _LiquidGlassSettingsPageState
    extends ConsumerState<LiquidGlassSettingsPage>
    with XpPageScaffold<LiquidGlassSettingsPage> {
  @override
  Widget build(BuildContext context) {
    final config = ref.watch(liquidGlassProvider);
    final notifier = ref.read(liquidGlassProvider.notifier);
    final scheme = Theme.of(context).colorScheme;

    void update(GlassConfig next) => notifier.update(next);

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
          XpListCard(
            children: [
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
                    '组件玻璃',
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                ),
              ),
              XpParamRow(
                label: '切换开关',
                subtitle: '设置页里的开关；开启后按下会抬升成折射镜片',
                leadingIcon: Icons.toggle_on_outlined,
                accent: XpAccent.glassSwitch,
                showChevron: false,
                valueWidget: XpSwitch(
                  value: config.switchGlass,
                  onChanged: (value) =>
                      update(config.copyWith(switchGlass: value)),
                ),
              ),
              XpParamRow(
                label: '分段选择器',
                subtitle: '「全部 / 支出 / 收入」这类滑块单选栏',
                leadingIcon: Icons.view_week_outlined,
                accent: XpAccent.glassSegmented,
                showChevron: false,
                valueWidget: XpSwitch(
                  value: config.segmentedGlass,
                  onChanged: (value) =>
                      update(config.copyWith(segmentedGlass: value)),
                ),
              ),
              XpParamRow(
                label: '下拉菜单',
                subtitle: '账户 / 分类 / 币种 / 排序这类展开选择菜单',
                leadingIcon: Icons.expand_circle_down_outlined,
                accent: XpAccent.glassMenu,
                showChevron: false,
                valueWidget: XpSwitch(
                  value: config.menuGlass,
                  onChanged: (value) =>
                      update(config.copyWith(menuGlass: value)),
                ),
              ),
              XpParamRow(
                label: '提示条',
                subtitle: '底部弹出的 toast 胶囊',
                leadingIcon: Icons.notifications_active_outlined,
                accent: XpAccent.glassToast,
                showChevron: false,
                valueWidget: XpSwitch(
                  value: config.toastGlass,
                  onChanged: (value) {
                    update(config.copyWith(toastGlass: value));
                    // 立即用新档位弹一条，让用户直接看到开/关的差别。
                    showXpSnack(context, value ? '提示条：液态玻璃已开启' : '提示条：纯色模式');
                  },
                ),
              ),
              XpParamRow(
                label: '滑动选择条',
                subtitle: '圆角 / 材质这类拖动滑块',
                leadingIcon: Icons.tune_outlined,
                accent: XpAccent.glassSlider,
                showChevron: false,
                valueWidget: XpSwitch(
                  value: config.sliderGlass,
                  onChanged: (value) =>
                      update(config.copyWith(sliderGlass: value)),
                ),
              ),
            ],
          ),
          const SizedBox(height: XpSpacing.m),
          XpCard(
            padding: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: XpParamRow(
              label: '导航栏样式',
              subtitle: config.navStyle == GlassNavStyle.floating
                  ? '悬浮胶囊 · liquid_glass_widgets GlassTabBar'
                  : '横条导航栏 · 不叠加液态玻璃',
              leadingIcon: Icons.dock_outlined,
              accent: XpAccent.navStyle,
              value: config.navStyle.label,
              onTap: () => Navigator.of(
                context,
              ).push(XpRoute(builder: (_) => const NavBarStylePage())),
            ),
          ),
          const SizedBox(height: XpSpacing.m),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: XpSpacing.xs),
            child: Text(
              '开关只决定该组件用哪种材质：开 = 真折射（premium，Impeller 下带色散与曲面高光），'
              '关 = 纯色模式（不折射、不跑着色器，滑块是纯色块）。'
              'Web / 桌面端（Skia）拿不到 shader filter，本来就只有模糊与白雾。',
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }
}
