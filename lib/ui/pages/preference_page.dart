import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/keyboard_haptic.dart';
import '../../state/bookkeeping_simple_mode_provider.dart';
import '../../state/date_header_tap_provider.dart';
import '../../state/instant_open_provider.dart';
import '../../state/keyboard_haptic_provider.dart';
import '../../state/location_precision_provider.dart';
import '../../state/quick_provider.dart';
import '../../state/screen_orientation_provider.dart';
import '../layout/xp_page_scaffold_mixin.dart';
import '../tokens/design_tokens.dart';
import '../tokens/xp_accents.dart';
import '../widgets/xp_card.dart';
import '../widgets/xp_glass_menu.dart';
import '../widgets/xp_param_row.dart';
import '../widgets/xp_switch.dart';
import '../widgets/xp_sheet.dart';
import '../widgets/xp_slider.dart';
import 'default_account_page.dart';

/// 偏好设置页：记账默认值 + 交互偏好。
///
/// 分类/标签/预算/业务记录/汇率已上移到「我的」页功能宫格，这里只留
/// 与「怎么记账、怎么操作」有关的偏好项。
class PreferencePage extends ConsumerStatefulWidget {
  const PreferencePage({super.key});

  @override
  ConsumerState<PreferencePage> createState() => _PreferencePageState();
}

class _PreferencePageState extends ConsumerState<PreferencePage>
    with XpPageScaffold<PreferencePage> {
  @override
  Widget build(BuildContext context) {
    final instantOpen = ref.watch(instantOpenProvider);
    final simpleDetail = ref.watch(bookkeepingSimpleModeProvider);
    final headerTapAdd = ref.watch(dateHeaderTapAddProvider);
    final hapticIntensity = ref.watch(keyboardHapticProvider);
    final followRotation = ref.watch(screenRotationProvider);
    final locationPrecision = ref.watch(locationPrecisionProvider);
    final showQuickCard = ref.watch(quickHomeCardEnabledProvider);

    return buildXpScaffold(
      appBar: AppBar(title: const Text('偏好设置')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          XpSpacing.l,
          XpSpacing.s,
          XpSpacing.l,
          32,
        ),
        children: [
          const _SectionLabel('记账偏好'),
          XpCard(
            padding: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: XpParamRow(
              leadingIcon: Icons.account_balance_wallet_outlined,
              accent: XpAccent.bookManage,
              label: '默认账户',
              subtitle: '记账时自动带出的收 / 支账户',
              onTap: () => _push(context, const DefaultAccountPage()),
            ),
          ),
          const SizedBox(height: XpSpacing.l),
          const _SectionLabel('交互偏好'),
          XpCard(
            padding: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                // 秒开模式：打开 App 时直奔「新增明细」并弹出记账键盘。
                XpParamRow(
                  leadingIcon: Icons.bolt_outlined,
                  accent: XpAccent.quickEntry,
                  label: '秒开模式',
                  subtitle: '打开 App 直接进入新增明细并弹出键盘',
                  showChevron: false,
                  onTap: () =>
                      ref.read(instantOpenProvider.notifier).set(!instantOpen),
                  valueWidget: XpSwitch(
                    value: instantOpen,
                    onChanged: (v) =>
                        ref.read(instantOpenProvider.notifier).set(v),
                  ),
                ),
                const XpParamDivider(),
                // 首页显示快捷记账：开关打开且已有快捷项目时，首页才展示卡片。
                XpParamRow(
                  leadingIcon: Icons.grid_view_rounded,
                  accent: XpAccent.quickEntry,
                  label: '首页显示快捷记账',
                  subtitle: '开启后，首页展示已配置的快捷记账卡片',
                  showChevron: false,
                  onTap: () => ref
                      .read(quickHomeCardEnabledProvider.notifier)
                      .set(!showQuickCard),
                  valueWidget: XpSwitch(
                    value: showQuickCard,
                    onChanged: (v) =>
                        ref.read(quickHomeCardEnabledProvider.notifier).set(v),
                  ),
                ),
                const XpParamDivider(),
                // 明细页简约模式：记账键盘常驻底部，标题栏合并收支转账切换。
                XpParamRow(
                  leadingIcon: Icons.view_compact_outlined,
                  accent: XpAccent.simpleDetail,
                  label: '明细页简约模式',
                  subtitle: '键盘常驻底部，标题栏切换收支转账，参数收进胶囊条',
                  showChevron: false,
                  onTap: () => ref
                      .read(bookkeepingSimpleModeProvider.notifier)
                      .set(!simpleDetail),
                  valueWidget: XpSwitch(
                    value: simpleDetail,
                    onChanged: (v) =>
                        ref.read(bookkeepingSimpleModeProvider.notifier).set(v),
                  ),
                ),
                const XpParamDivider(),
                // 点击日期条新增当天明细：关闭后日期条仅展示、不响应点击。
                XpParamRow(
                  leadingIcon: Icons.touch_app_outlined,
                  accent: XpAccent.dateBar,
                  label: '点击日期条新增明细',
                  subtitle: '首页点日期条直接记一笔并自动带上该日期；关闭后日期条不可点击',
                  showChevron: false,
                  onTap: () => ref
                      .read(dateHeaderTapAddProvider.notifier)
                      .set(!headerTapAdd),
                  valueWidget: XpSwitch(
                    value: headerTapAdd,
                    onChanged: (v) =>
                        ref.read(dateHeaderTapAddProvider.notifier).set(v),
                  ),
                ),
                const XpParamDivider(),
                // 键盘震动：点开展开强度滑动条（最低 = 关闭），右上角可测试。
                XpGlassPopover(
                  width: 300,
                  semanticLabel: '键盘震动强度',
                  trigger: XpParamRow(
                    leadingIcon: Icons.vibration,
                    accent: XpAccent.haptics,
                    label: '键盘震动',
                    subtitle: '记账键盘按下按键即触发震动反馈',
                    value: hapticStrengthLabel(hapticIntensity),
                  ),
                  contentBuilder: (_, close) => const _HapticStrengthPopover(),
                ),
                const XpParamDivider(),
                // 屏幕旋转：默认固定竖屏，开启后跟随设备旋转。
                XpParamRow(
                  leadingIcon: Icons.screen_rotation_outlined,
                  accent: XpAccent.activity,
                  label: '跟随系统设置旋转',
                  subtitle: '关闭时固定竖屏使用，打开后随设备旋转',
                  showChevron: false,
                  onTap: () => ref
                      .read(screenRotationProvider.notifier)
                      .set(!followRotation),
                  valueWidget: XpSwitch(
                    value: followRotation,
                    onChanged: (v) =>
                        ref.read(screenRotationProvider.notifier).set(v),
                  ),
                ),
                const XpParamDivider(),
                // 位置：档位单选（关闭 → 高精度），明细页的开关按这里的档位执行。
                XpParamRow(
                  leadingIcon: Icons.place_outlined,
                  accent: XpAccent.location,
                  label: '记录位置',
                  subtitle: locationPrecision.hint,
                  value: locationPrecision.label,
                  onTap: () => _pickLocationPrecision(locationPrecision),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 位置档位单选：关闭 / 仅城市级（IP）/ 快速定位 / 高精度。
  Future<void> _pickLocationPrecision(LocationPrecision current) async {
    final picked = await showXpSheet<LocationPrecision>(
      context: context,
      wrapContent: true,
      builder: (sheetCtx) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final option in LocationPrecision.values)
            ListTile(
              title: Text(option.label),
              subtitle: Text(option.hint),
              trailing: option == current
                  ? Icon(
                      Icons.check,
                      color: Theme.of(sheetCtx).colorScheme.primary,
                    )
                  : null,
              onTap: () => Navigator.of(sheetCtx).pop(option),
            ),
          const SizedBox(height: XpSpacing.s),
        ],
      ),
    );
    if (picked == null || !mounted) return;
    await ref.read(locationPrecisionProvider.notifier).set(picked);
  }

  void _push(BuildContext context, Widget page) {
    Navigator.of(context).push(XpRoute(builder: (_) => page));
  }
}

/// 震动强度文案：0 = 关闭，其余按三档粗分。
String hapticStrengthLabel(double intensity) {
  if (intensity <= 0) return '关闭';
  if (intensity < 0.34) return '轻';
  if (intensity < 0.67) return '中';
  return '强';
}

/// 键盘震动强度弹层：滑动条（最低 = 关闭）+ 右上角测试按钮。
class _HapticStrengthPopover extends ConsumerWidget {
  const _HapticStrengthPopover();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final intensity = ref.watch(keyboardHapticProvider);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final active = intensity > 0;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        XpSpacing.l,
        XpSpacing.s,
        XpSpacing.l,
        XpSpacing.m,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '震动强度',
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              TextButton(
                onPressed: active
                    ? () =>
                          KeyboardHaptic.play(ref.read(keyboardHapticProvider))
                    : null,
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, 32),
                  padding: const EdgeInsets.symmetric(horizontal: XpSpacing.s),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  visualDensity: VisualDensity.compact,
                ),
                child: const Text('测试'),
              ),
            ],
          ),
          const SizedBox(height: XpSpacing.xs),
          Row(
            children: [
              Expanded(
                child: XpSlider(
                  value: intensity,
                  min: 0,
                  max: 1,
                  divisions: 20,
                  onChanged: (v) =>
                      ref.read(keyboardHapticProvider.notifier).set(v),
                ),
              ),
              const SizedBox(width: XpSpacing.s),
              SizedBox(
                width: 36,
                child: Text(
                  hapticStrengthLabel(intensity),
                  textAlign: TextAlign.right,
                  style: textTheme.bodySmall?.copyWith(
                    color: active ? scheme.primary : scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: XpSpacing.xs),
          Text(
            '调到最低即关闭震动',
            style: textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

/// 分组小标题。
class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        XpSpacing.xs,
        0,
        XpSpacing.xs,
        XpSpacing.s,
      ),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          label,
          style: Theme.of(
            context,
          ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}
