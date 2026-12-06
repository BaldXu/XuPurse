import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/keyboard_haptic_provider.dart';
import '../../state/location_precision_provider.dart';
import '../../state/screen_orientation_provider.dart';
import '../layout/xp_page_scaffold_mixin.dart';
import '../widgets/xp_card.dart';
import '../widgets/xp_param_row.dart';
import '../widgets/xp_sheet.dart';
import 'budget_manage_page.dart';
import 'category_manage_page.dart';
import 'currency_settings_page.dart';
import 'default_account_page.dart';
import 'ledger_manage_page.dart';
import 'liquid_glass_settings_page.dart';
import 'tag_manage_page.dart';
import '../tokens/design_tokens.dart';

/// 设置页：基础数据与偏好入口（默认账户/分类/标签/预算/业务记录/汇率）。
class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage>
    with XpPageScaffold<SettingsPage> {
  @override
  Widget build(BuildContext context) {
    final hapticOn = ref.watch(keyboardHapticProvider);
    final followRotation = ref.watch(screenRotationProvider);
    final locationPrecision = ref.watch(locationPrecisionProvider);
    return buildXpScaffold(
      appBar: AppBar(title: const Text('设置')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          XpSpacing.l,
          XpSpacing.s,
          XpSpacing.l,
          32,
        ),
        children: [
          XpCard(
            padding: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                _entry(
                  Icons.account_balance_wallet_outlined,
                  '默认账户',
                  subtitle: '记账时自动带出的收 / 支账户',
                  onTap: () => _push(context, const DefaultAccountPage()),
                ),
                const XpParamDivider(indent: kXpParamDividerIndentWithLeading),
                _entry(
                  Icons.category_outlined,
                  '分类管理',
                  onTap: () => _push(context, const CategoryManagePage()),
                ),
                const XpParamDivider(indent: kXpParamDividerIndentWithLeading),
                _entry(
                  Icons.label_outline,
                  '标签管理',
                  onTap: () => _push(context, const TagManagePage()),
                ),
                const XpParamDivider(indent: kXpParamDividerIndentWithLeading),
                _entry(
                  Icons.savings_outlined,
                  '预算管理',
                  onTap: () => _push(context, const BudgetManagePage()),
                ),
                const XpParamDivider(indent: kXpParamDividerIndentWithLeading),
                _entry(
                  Icons.handshake_outlined,
                  '业务记录',
                  subtitle: '借贷 / 报销 / 退款 / 分期',
                  onTap: () => _push(context, const LedgerManagePage()),
                ),
                const XpParamDivider(indent: kXpParamDividerIndentWithLeading),
                _entry(
                  Icons.currency_exchange,
                  '汇率设置',
                  subtitle: '本位币与汇率覆盖',
                  onTap: () => _push(context, const CurrencySettingsPage()),
                ),
                const XpParamDivider(indent: kXpParamDividerIndentWithLeading),
                _entry(
                  Icons.blur_on,
                  '液态玻璃',
                  subtitle: '悬浮导航栏 / 玻璃材质 / 折射',
                  onTap: () => _push(context, const LiquidGlassSettingsPage()),
                ),
                const XpParamDivider(indent: kXpParamDividerIndentWithLeading),
                // 偏好开关行：无跳转，右侧直接切换。
                XpParamRow(
                  leadingIcon: Icons.vibration,
                  label: '键盘震动',
                  subtitle: '记账键盘按键时触发震动反馈',
                  showChevron: false,
                  onTap: () =>
                      ref.read(keyboardHapticProvider.notifier).set(!hapticOn),
                  valueWidget: Switch(
                    value: hapticOn,
                    onChanged: (v) =>
                        ref.read(keyboardHapticProvider.notifier).set(v),
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
                const XpParamDivider(indent: kXpParamDividerIndentWithLeading),
                // 屏幕旋转：默认固定竖屏，开启后跟随设备旋转。
                XpParamRow(
                  leadingIcon: Icons.screen_rotation_outlined,
                  label: '跟随系统设置旋转',
                  subtitle: '关闭时固定竖屏使用，打开后随设备旋转',
                  showChevron: false,
                  onTap: () => ref
                      .read(screenRotationProvider.notifier)
                      .set(!followRotation),
                  valueWidget: Switch(
                    value: followRotation,
                    onChanged: (v) =>
                        ref.read(screenRotationProvider.notifier).set(v),
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
                const XpParamDivider(indent: kXpParamDividerIndentWithLeading),
                // 位置：档位单选（关闭 → 高精度），明细页的开关按这里的档位执行。
                XpParamRow(
                  leadingIcon: Icons.place_outlined,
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

  Widget _entry(
    IconData icon,
    String title, {
    String? subtitle,
    VoidCallback? onTap,
  }) {
    return XpParamRow(
      leadingIcon: icon,
      label: title,
      subtitle: subtitle,
      onTap: onTap,
    );
  }

  void _push(BuildContext context, Widget page) {
    Navigator.of(context).push(XpRoute(builder: (_) => page));
  }
}
