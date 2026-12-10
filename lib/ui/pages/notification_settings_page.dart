import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/activity/activity_message.dart';
import '../../state/activity_provider.dart';
import '../layout/xp_page_scaffold_mixin.dart';
import '../tokens/design_tokens.dart';
import '../widgets/xp_card.dart';
import '../widgets/xp_snack.dart';

/// 状态栏通知设置：总开关 + 系统权限 + 分类开关。
///
/// 权限规则：用户打开开关时才申请系统通知权限（permission_handler 弹系统
/// 对话框；被永久拒绝会直接跳系统设置页）。App 在前台不弹状态栏，真正的
/// 提醒时机是退到后台时补推。
class NotificationSettingsPage extends ConsumerStatefulWidget {
  const NotificationSettingsPage({super.key});

  @override
  ConsumerState<NotificationSettingsPage> createState() =>
      _NotificationSettingsPageState();
}

class _NotificationSettingsPageState
    extends ConsumerState<NotificationSettingsPage>
    with XpPageScaffold<NotificationSettingsPage> {
  /// 系统通知权限当前状态（null = 还在查）。
  bool? _granted;

  @override
  void initState() {
    super.initState();
    _refreshPermission();
  }

  Future<void> _refreshPermission() async {
    final granted = await ref
        .read(activityPushControllerProvider)
        .hasPermission();
    if (!mounted) return;
    setState(() => _granted = granted);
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

  /// 单独申请 / 重新检查权限（权限行右侧按钮）。
  Future<void> _requestPermissionOnly() async {
    final granted = await ref
        .read(activityPushControllerProvider)
        .requestPermission();
    if (!mounted) return;
    setState(() => _granted = granted);
    if (granted) {
      await ref.read(activityPushSettingsProvider.notifier).setEnabled(true);
      if (!mounted) return;
      showXpSnack(context, '通知权限已开启');
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(activityPushSettingsProvider);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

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
                  title: const Text('允许状态栏提醒'),
                  subtitle: const Text('App 退到后台时，把未读与待办合并成一条提醒'),
                  value: settings.enabled,
                  onChanged: _toggleEnabled,
                ),
                _divider(context),
                _permissionRow(scheme, textTheme),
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
                  onChanged: settings.enabled
                      ? (value) => ref
                            .read(activityPushSettingsProvider.notifier)
                            .setRecurring(value)
                      : null,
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
                _bullet('权限被拒时 App 内消息照常记录，只是不再弹提醒。'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 系统通知权限行：显示真实状态 + 「申请」按钮（不让人自己去设置里翻）。
  Widget _permissionRow(ColorScheme scheme, TextTheme textTheme) {
    final granted = _granted;
    final label = granted == null ? '检查中…' : (granted ? '已开启' : '未开启');
    final color = granted == true
        ? XpSemanticColors.income
        : scheme.onSurfaceVariant;
    return ListTile(
      title: const Text('系统通知权限'),
      subtitle: Text(label, style: textTheme.bodySmall?.copyWith(color: color)),
      trailing: granted == true
          ? null
          : TextButton(
              onPressed: _requestPermissionOnly,
              child: const Text('申请'),
            ),
    );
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
      onChanged: settings.enabled
          ? (value) => ref
                .read(activityPushSettingsProvider.notifier)
                .setCategory(category, value)
          : null,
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
