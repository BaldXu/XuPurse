import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/activity/activity_message.dart';
import '../../state/activity_provider.dart';
import '../layout/xp_page_scaffold_mixin.dart';
import '../tokens/design_tokens.dart';
import '../widgets/xp_card.dart';
import '../widgets/xp_snack.dart';
import '../widgets/xp_status_pill.dart';

/// 状态栏通知设置：总开关（带权限胶囊）+ 分类开关。
///
/// 权限规则：用户打开总开关时才申请系统通知权限（permission_handler 弹系统
/// 对话框；被永久拒绝会直接跳系统设置页）。App 在前台不弹状态栏，真正的
/// 提醒时机是退到后台时补推。
///
/// **权限与下方分类开关解耦**（2026-12-10 改）：App 内消息不需要任何权限，
/// 所以关闭总开关时下方几个提醒开关**不再跟着禁用 / 清空**——它们只是
/// 「允许弹状态栏时，哪些类别要弹」的偏好，保留下来，重新打开总开关即恢复。
class NotificationSettingsPage extends ConsumerStatefulWidget {
  const NotificationSettingsPage({super.key});

  @override
  ConsumerState<NotificationSettingsPage> createState() =>
      _NotificationSettingsPageState();
}

class _NotificationSettingsPageState
    extends ConsumerState<NotificationSettingsPage>
    with XpPageScaffold<NotificationSettingsPage>, WidgetsBindingObserver {
  /// 系统通知权限当前状态（null = 还在查）。
  bool? _granted;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refreshPermission();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// 从系统设置页返回时重查权限（用户可能刚在系统里打开了通知开关）。
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshPermission();
    }
  }

  Future<void> _refreshPermission() async {
    final controller = ref.read(activityPushControllerProvider);
    final granted = await controller.hasPermission();
    if (!mounted) return;
    setState(() => _granted = granted);
    // 没有权限 → 状态栏提醒不可能生效，同步关掉总开关。
    // 只在真有状态栏通道的平台这么做：Web/桌面 hasPermission 恒 false，
    // 照此关闭等于每次进页面都把用户设置清掉。
    if (!granted &&
        controller.supportsStatusBar &&
        ref.read(activityPushSettingsProvider).enabled) {
      await ref.read(activityPushSettingsProvider.notifier).setEnabled(false);
    }
  }

  Future<void> _toggleEnabled(bool value) async {
    final notifier = ref.read(activityPushSettingsProvider.notifier);
    if (!value) {
      await notifier.setEnabled(false);
      return;
    }
    // 打开开关 = 申请权限：先查 → 弹系统授权框 → 永久拒绝则跳系统设置。
    final granted = await ref
        .read(activityPushControllerProvider)
        .requestPermission();
    if (!mounted) return;
    setState(() => _granted = granted);
    await notifier.setEnabled(granted);
    if (!mounted) return;
    if (!granted) {
      showXpSnack(context, '系统通知权限未开启，状态栏提醒保持关闭', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(activityPushSettingsProvider);

    return buildXpScaffold(
      appBar: AppBar(title: const Text('通知设置')),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          XpSpacing.l,
          XpSpacing.l,
          XpSpacing.l,
          32 + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          const _SectionLabel('状态栏通知'),
          XpCard(
            padding: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                SwitchListTile(
                  title: Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: XpSpacing.s,
                    runSpacing: XpSpacing.xs,
                    children: [const Text('允许状态栏提醒'), _permissionPill()],
                  ),
                  subtitle: const Text('App 退到后台时，把未读与待办合并成一条提醒'),
                  value: settings.enabled,
                  onChanged: _toggleEnabled,
                ),
                _divider(context),
                _categorySwitch(
                  title: '待处理事项',
                  subtitle: '备份失败、导入异常等需要你处理的',
                  category: ActivityCategory.pending,
                ),
                _divider(context),
                _categorySwitch(
                  title: '通知',
                  subtitle: '新版本等只需知晓的消息',
                  category: ActivityCategory.notice,
                ),
                _divider(context),
                _categorySwitch(
                  title: '记录',
                  subtitle: '备份完成、导入完成等执行记录',
                  category: ActivityCategory.record,
                ),
                _divider(context),
                SwitchListTile(
                  title: const Text('周期记账扣款提醒'),
                  subtitle: const Text('扣款发生时立即提醒，可在动态中心编辑或撤销本次'),
                  value: settings.recurring,
                  onChanged: (value) => ref
                      .read(activityPushSettingsProvider.notifier)
                      .setRecurring(value),
                ),
              ],
            ),
          ),
          const SizedBox(height: XpSpacing.l),
          const _SectionLabel('说明'),
          XpCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _bullet('App 在前台时不弹状态栏，只更新「我的」页胶囊与底部红点。'),
                _bullet('周期记账扣款是例外：发生时就提醒（不等到切后台），方便马上核对。'),
                _bullet('退到后台时补推一次，同一条消息不会重复提醒。'),
                _bullet('清掉状态栏通知不会丢掉 App 内的消息。'),
                _bullet('没有通知权限也不影响动态中心与红点，App 内消息照常记录。'),
                _bullet('下面的分类开关只决定「弹状态栏时哪些类别要弹」，关掉总开关不会丢设置。'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 权限状态胶囊：绿=已开启 / 红=无权限 / 灰=检查中。
  Widget _permissionPill() {
    final granted = _granted;
    final (text, color) = switch (granted) {
      null => ('检查中…', Theme.of(context).colorScheme.onSurfaceVariant),
      true => ('已开启通知权限', XpSemanticColors.income),
      false => ('无通知权限', XpSemanticColors.expenseStrong),
    };
    return XpStatusPill(text: text, color: color);
  }

  Widget _categorySwitch({
    required String title,
    required String subtitle,
    required ActivityCategory category,
  }) {
    final settings = ref.watch(activityPushSettingsProvider);
    return SwitchListTile(
      title: Text(title),
      subtitle: Text(subtitle),
      value: settings.categories.contains(category),
      onChanged: (value) => ref
          .read(activityPushSettingsProvider.notifier)
          .setCategory(category, value),
    );
  }

  Widget _divider(BuildContext context) => Divider(
    height: 1,
    indent: XpSpacing.l,
    color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.5),
  );

  Widget _bullet(String text) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: XpSpacing.s),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Container(
              width: 4,
              height: 4,
              decoration: BoxDecoration(
                color: scheme.onSurfaceVariant,
                shape: BoxShape.circle,
              ),
            ),
          ),
          const SizedBox(width: XpSpacing.s),
          Expanded(
            child: Text(
              text,
              style: textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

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
