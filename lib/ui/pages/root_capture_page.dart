import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/root_capture_provider.dart';
import '../../state/screen_capture_provider.dart';
import '../layout/xp_page_scaffold_mixin.dart';
import '../tokens/design_tokens.dart';
import '../widgets/xp_card.dart';
import '../widgets/xp_param_row.dart';
import '../widgets/xp_snack.dart';
import '../widgets/xp_switch.dart';

/// ROOT 权限（实验性）：用 root 代替无障碍完成识屏、支付监听与截图。
///
/// 页面顶部是「使用 ROOT 权限」开关；开启后识屏记账页的「无障碍权限」行
/// 会变成「ROOT权限」，点击时申请的是 root 而不是无障碍。
class RootCapturePage extends ConsumerStatefulWidget {
  const RootCapturePage({super.key});

  @override
  ConsumerState<RootCapturePage> createState() => _RootCapturePageState();
}

class _RootCapturePageState extends ConsumerState<RootCapturePage>
    with XpPageScaffold<RootCapturePage> {
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(rootCaptureSettingsProvider.notifier).check();
      }
    });
  }

  Future<void> _toggle(bool value) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      if (value) {
        final ok = await ref.read(rootCaptureSettingsProvider.notifier).enable();
        if (!mounted) return;
        if (!ok) {
          showXpSnack(
            context,
            '未获得 ROOT 权限：请在 Magisk / KernelSU 的授权弹窗里允许 XuPurse',
            error: true,
          );
        } else {
          await ref
              .read(screenCaptureSettingsProvider.notifier)
              .ensureTrigger();
          if (!mounted) return;
          showXpSnack(context, 'ROOT 权限已开启，识屏记账改走 ROOT 通道');
        }
      } else {
        await ref.read(rootCaptureSettingsProvider.notifier).disable();
        await ref.read(screenCaptureSettingsProvider.notifier).ensureTrigger();
        if (!mounted) return;
        showXpSnack(context, '已关闭 ROOT 权限，回退无障碍模式');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(rootCaptureSettingsProvider);
    return buildXpScaffold(
      appBar: AppBar(title: const Text('ROOT 权限')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          XpSpacing.l,
          XpSpacing.s,
          XpSpacing.l,
          32,
        ),
        children: [
          _SectionLabel('开关'),
          XpCard(
            padding: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: XpParamRow(
              leadingIcon: Icons.admin_panel_settings_outlined,
              label: '使用 ROOT 权限',
              subtitle: '用 root 代替无障碍读取页面文字与截图（实验性）',
              showChevron: false,
              onTap: _busy ? null : () => _toggle(!state.enabled),
              valueWidget: XpSwitch(
                value: state.enabled,
                onChanged: _busy ? null : _toggle,
                semanticLabel: '使用 ROOT 权限',
              ),
            ),
          ),
          const SizedBox(height: XpSpacing.l),

          _SectionLabel('当前状态'),
          XpCard(
            padding: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: XpParamRow(
              leadingIcon: Icons.verified_user_outlined,
              label: 'ROOT 授权',
              showChevron: false,
              subtitle: state.enabled
                  ? '已开启 ROOT 模式；点关闭可回退无障碍'
                  : '关闭时识屏记账使用无障碍权限',
              value: state.granted ? '已授权' : '未授权',
              valueStyle: state.granted
                  ? null
                  : const TextStyle(color: XpSemanticColors.danger),
            ),
          ),
          const SizedBox(height: XpSpacing.l),

          _SectionLabel('开启前必读'),
          XpCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _bullet(
                  'ROOT 模式不申请无障碍权限：通过 root 执行系统自带的 '
                  'uiautomator / screencap 读屏，不会出现在系统「无障碍」服务列表里，'
                  '也不会被 ROM 当成无障碍权限回收。'
                ),
                _bullet(
                  '手机必须已经 root（Magisk / KernelSU 等），并授予 XuPurse root 权限。'
                  '首次打开开关会弹出 root 授权框，点拒绝则无法使用 ROOT 模式。'
                ),
                _bullet(
                  '开启后「自动监测」和「手动识别」都改走 ROOT 通道：用 logcat 监听'
                  '前台应用变化触发，再按需读取页面节点树；节点读不到文字时用 root '
                  '截图 + 本机 OCR / AI 兜底。'
                ),
                _bullet(
                  '自动监测的监听范围、识别规则、隐私边界与无障碍模式一致：'
                  '只处理支付与主流电商应用的页面，只生成待确认账单，不会自动入账。'
                ),
                _bullet(
                  '实验性：不同 ROM 的 uiautomator / logcat 行为可能不同，系统升级后'
                  '可能需要适配。系统禁止截图的页面（FLAG_SECURE）截图会是黑屏，'
                  '这类页面只能依赖节点树。'
                ),
                _bullet(
                  'ROOT 模式不会修改系统设置，也不会关闭你的无障碍服务；'
                  '随时可以关掉这个开关回退到无障碍。'
                ),
                _bullet(
                  'root 权限本身不受「无障碍权限被关」影响，但进程被系统清理时监测'
                  '也会停止；建议同时把 XuPurse 设为电池「不限制」并允许自启动。'
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _bullet(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: XpSpacing.s),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('· ', style: Theme.of(context).textTheme.bodySmall),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 分组小标题（与识屏记账页同规格）。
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
