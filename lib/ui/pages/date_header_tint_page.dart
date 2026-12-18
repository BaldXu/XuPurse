import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/date_header_tint_provider.dart';
import '../layout/xp_page_scaffold_mixin.dart';
import '../tokens/design_tokens.dart';
import '../widgets/color_picker_dialog.dart';
import '../widgets/xp_card.dart';
import '../widgets/xp_list.dart';
import '../widgets/xp_param_row.dart';

/// 日期条背景色设置页：
///
/// 首页每个「日期 + 当日小计」条目的背景色，四选一：
/// 透明（直接用卡片底色）/ 使用主题色 / 随机多彩色 / 自定义色。
/// 独立全局偏好，点选立即生效并落盘，不参与主题页的保存/回滚流程。
class DateHeaderTintPage extends ConsumerStatefulWidget {
  const DateHeaderTintPage({super.key});

  @override
  ConsumerState<DateHeaderTintPage> createState() => _DateHeaderTintPageState();
}

class _DateHeaderTintPageState extends ConsumerState<DateHeaderTintPage>
    with XpPageScaffold<DateHeaderTintPage> {
  Future<void> _pickCustomColor() async {
    final setting = ref.read(dateHeaderTintProvider);
    final initial =
        setting.customColor ?? Theme.of(context).colorScheme.primary;
    final picked = await showColorPickerDialog(
      context,
      initial: initial,
      title: '选择日期条背景色',
    );
    if (picked == null || !mounted) return;
    await ref.read(dateHeaderTintProvider.notifier).setCustomColor(picked);
  }

  Future<void> _onModeTap(DateHeaderTintMode mode) async {
    if (mode == DateHeaderTintMode.custom) {
      // 选自定义色即打开取色器，确认后写入颜色并切到自定义模式。
      await _pickCustomColor();
      return;
    }
    await ref.read(dateHeaderTintProvider.notifier).setMode(mode);
  }

  @override
  Widget build(BuildContext context) {
    final setting = ref.watch(dateHeaderTintProvider);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return buildXpScaffold(
      appBar: AppBar(title: const Text('日期条背景色')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          XpSpacing.l,
          XpSpacing.s,
          XpSpacing.l,
          32,
        ),
        children: [
          Text(
            '首页每天日期条（日期 + 当日小计那一行）的背景色，点选立即生效。',
            style: textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: XpSpacing.m),
          XpListCard(
            children: [
              for (final mode in DateHeaderTintMode.values)
                XpParamRow(
                  leading: _ModeSwatch(mode: mode, setting: setting),
                  label: mode.label,
                  subtitle: _subtitleOf(mode, setting),
                  showChevron: false,
                  valueWidget: Icon(
                    setting.mode == mode
                        ? Icons.check_circle
                        : Icons.radio_button_unchecked,
                    size: 22,
                    color: setting.mode == mode
                        ? scheme.primary
                        : scheme.outline,
                  ),
                  onTap: () => _onModeTap(mode),
                ),
            ],
          ),
          if (setting.mode == DateHeaderTintMode.custom) ...[
            const SizedBox(height: XpSpacing.m),
            XpCard(
              padding: EdgeInsets.zero,
              clipBehavior: Clip.antiAlias,
              child: XpParamRow(
                leading: _ColorChip(
                  color: setting.customColor ?? scheme.primary,
                ),
                label: '自定义颜色',
                subtitle: _hexOf(setting.customColor ?? scheme.primary),
                onTap: _pickCustomColor,
              ),
            ),
          ],
          const SizedBox(height: XpSpacing.m),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: XpSpacing.xs),
            child: Text(
              '主题色 / 随机多彩 / 自定义色都按 14% 不透明度叠加在卡片上，'
              '保证日期文字清晰；透明 = 不叠色，直接用卡片底色。'
              '随机多彩相邻两天不会同色。',
              style: textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _subtitleOf(DateHeaderTintMode mode, DateHeaderTintSetting setting) {
    switch (mode) {
      case DateHeaderTintMode.transparent:
        return '不叠加颜色，直接使用卡片底色';
      case DateHeaderTintMode.theme:
        return '跟随当前主题主色';
      case DateHeaderTintMode.random:
        return '每天随机低饱和彩色，相邻两天不重复';
      case DateHeaderTintMode.custom:
        final c = setting.customColor;
        return c == null ? '自己选择一个颜色' : '当前 ${_hexOf(c)}';
    }
  }

  static String _hexOf(Color c) =>
      '#${c.toARGB32().toRadixString(16).substring(2).toUpperCase()}';
}

/// 选项行前导预览块：展示该模式实际叠加在卡片上的视觉效果。
class _ModeSwatch extends StatelessWidget {
  const _ModeSwatch({required this.mode, required this.setting});

  final DateHeaderTintMode mode;
  final DateHeaderTintSetting setting;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(XpRadius.s);
    final border = Border.all(color: scheme.outlineVariant);
    final alpha = kDateHeaderTintAlpha;

    Widget box({Color? color, Widget? child}) => Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        color: color,
        borderRadius: radius,
        border: border,
      ),
      clipBehavior: Clip.antiAlias,
      alignment: Alignment.center,
      child: child,
    );

    switch (mode) {
      case DateHeaderTintMode.transparent:
        return box(
          child: Icon(
            Icons.format_color_reset_outlined,
            size: 15,
            color: scheme.outline,
          ),
        );
      case DateHeaderTintMode.theme:
        return box(color: scheme.primary.withValues(alpha: alpha));
      case DateHeaderTintMode.random:
        return box(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final c in kDateHeaderTintPalette.take(3))
                Expanded(
                  child: ColoredBox(color: c.withValues(alpha: alpha)),
                ),
            ],
          ),
        );
      case DateHeaderTintMode.custom:
        final base = setting.customColor ?? scheme.primary;
        return box(color: base.withValues(alpha: alpha));
    }
  }
}

/// 自定义色当前颜色块。
class _ColorChip extends StatelessWidget {
  const _ColorChip({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(XpRadius.s),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
    );
  }
}
