/// 识屏记账：自动监测 + 手动识别 + 可选 AI 识图（合并原「自动记账」与「截图记账」）。
///
/// 页面职责：
/// 1. 两个入口开关：自动监测（无障碍节点监听）与手动识别（状态栏「识别」入口），
///    两者都需要无障碍权限；
/// 2. AI 识别开关：仅 AI 已配置且图片理解能力已验证时显示；不开时识图和以前
///    一样走本机 OCR，不消耗 Token；
/// 3. 列出待确认候选，点进去核对入账；说明隐私边界与 ROM 后台设置。
///
/// 采集本身由原生无障碍服务完成，页面不参与采集。
library;

import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/utils/amount.dart';
import '../../data/auto_capture/auto_capture_platform.dart';
import '../../data/auto_capture/auto_capture_template_store.dart';
import '../../data/database/app_database.dart';
import '../../data/notifications/notification_permission.dart';
import '../../domain/ai/ai_capability.dart';
import '../../domain/ai/ai_config.dart';
import '../../domain/auto_capture/auto_capture_models.dart';
import '../../domain/auto_capture/auto_capture_snapshot.dart';
import '../../domain/auto_capture/auto_capture_template.dart';
import '../../state/auto_capture_provider.dart';
import '../../state/root_capture_provider.dart';
import '../../state/screen_capture_provider.dart';
import '../layout/xp_page_scaffold_mixin.dart';
import '../tokens/design_tokens.dart';
import 'auto_capture_result_page.dart';
import 'help/auto_capture_help_page.dart';
import 'root_capture_page.dart';
import '../widgets/auto_capture_learn_sheet.dart';
import '../widgets/xp_button.dart';
import '../widgets/xp_card.dart';
import '../widgets/xp_empty_state.dart';
import '../widgets/xp_param_row.dart';
import '../widgets/xp_switch.dart';
import '../widgets/xp_sheet.dart';
import '../widgets/xp_snack.dart';

class AutoCapturePage extends ConsumerStatefulWidget {
  const AutoCapturePage({super.key});

  @override
  ConsumerState<AutoCapturePage> createState() => _AutoCapturePageState();
}

class _AutoCapturePageState extends ConsumerState<AutoCapturePage>
    with XpPageScaffold<AutoCapturePage>, WidgetsBindingObserver {
  bool _syncing = false;
  bool _togglingManual = false;
  bool? _notificationGranted;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // 进页面先同步一次原生队列（用户可能刚从微信/支付宝切过来）。
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _sync();
      _refreshPermissions();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refreshPermissions();
  }

  Future<void> _refreshPermissions() async {
    var granted = false;
    try {
      granted = await NotificationPermission.isGranted();
    } catch (_) {
      granted = false;
    }
    // ROOT 模式：刷新一次 root 授权状态（不主动弹窗）。
    if (ref.read(rootCaptureSettingsProvider).enabled) {
      try {
        await ref.read(rootCaptureSettingsProvider.notifier).check();
      } catch (_) {
        // 检查失败按未授权处理。
      }
    }
    if (!mounted) return;
    setState(() => _notificationGranted = granted);
    ref.invalidate(autoCaptureStatusProvider);
    await ref.read(screenCaptureSettingsProvider.notifier).ensureTrigger();
  }

  /// 自动监测开关（无障碍节点监听）。
  Future<void> _toggle(bool value) async {
    await ref.read(autoCaptureSettingsProvider.notifier).setEnabled(value);
    if (!mounted || !value) return;
    final root = ref.read(rootCaptureSettingsProvider);
    if (root.enabled) {
      var rootOk = root.granted;
      if (!rootOk) {
        rootOk = await ref.read(rootCaptureSettingsProvider.notifier).request();
        if (rootOk) {
          await ref
              .read(screenCaptureSettingsProvider.notifier)
              .ensureTrigger();
        }
      }
      if (!mounted || rootOk) return;
      showXpSnack(context, 'ROOT 权限未开启：自动监测需要它');
      return;
    }
    var permissionOn = true;
    try {
      final status = await ref.refresh(autoCaptureStatusProvider.future);
      permissionOn = status.permissionEnabled;
    } catch (_) {
      // 原生通道异常时别拦提示。
    }
    if (!mounted || permissionOn) return;
    showXpSnack(context, '无障碍权限未开启：自动监测需要它，动态中心里有待办提醒');
  }

  /// 手动识别开关（状态栏常驻「识别」入口；需要通知权限 + 无障碍权限）。
  Future<void> _toggleManual(bool value) async {
    if (_togglingManual) return;
    setState(() => _togglingManual = true);
    try {
      if (!value) {
        await ref
            .read(screenCaptureSettingsProvider.notifier)
            .setEnabled(false);
        return;
      }
      final granted = await NotificationPermission.request();
      if (!mounted) return;
      if (!granted) {
        showXpSnack(context, '未授予通知权限：常驻状态栏入口无法显示', error: true);
        return;
      }
      await ref.read(screenCaptureSettingsProvider.notifier).setEnabled(true);
      if (!mounted) return;
      final root = ref.read(rootCaptureSettingsProvider);
      if (root.enabled) {
        if (!root.granted) {
          final ok = await ref
              .read(rootCaptureSettingsProvider.notifier)
              .request();
          if (!mounted) return;
          if (!ok) {
            showXpSnack(context, 'ROOT 权限未开启：手动识别需要它', error: true);
          } else {
            await ref
                .read(screenCaptureSettingsProvider.notifier)
                .ensureTrigger();
          }
        }
        return;
      }
      var status = AutoCaptureStatus.unsupported;
      try {
        status = await ref.refresh(autoCaptureStatusProvider.future);
      } catch (_) {
        // 原生通道异常时按未授权处理，走下面的引导。
      }
      if (!mounted) return;
      if (!status.permissionEnabled) await _guideAccessibility();
    } finally {
      if (mounted) setState(() => _togglingManual = false);
    }
  }

  /// AI 识别开关：只有当前 AI 图片理解能力已验证时才允许打开。
  Future<void> _toggleAi(bool value) async {
    final config = ref.read(aiConfigProvider).current;
    final vision = config == null
        ? AiCapabilityState.unknown
        : ref
              .read(aiCapabilitiesProvider.notifier)
              .stateOf(config, AiCapability.vision);
    if (value && vision != AiCapabilityState.verified) {
      showXpSnack(context, '请先检测 AI 能力，确认模型支持图片输入', error: true);
      return;
    }
    await ref.read(screenCaptureSettingsProvider.notifier).setAiEnabled(value);
  }

  Future<void> _detectAi() async {
    final config = ref.read(aiConfigProvider).current;
    if (config == null) return;
    await ref.read(aiCapabilitiesProvider.notifier).detect(config);
    if (!mounted) return;
    // 能力结果可能变化：同步原生实际是否走 AI。
    await ref.read(screenCaptureSettingsProvider.notifier).syncAiConfig();
  }

  Future<void> _guideAccessibility() async {
    final go = await confirmXpDialog(
      context,
      title: '还需要无障碍权限',
      content: '识屏记账通过无障碍服务读取页面文字或截取当前屏幕。\n\n请到系统设置 → 无障碍里开启 XuPurse，再回到本页。',
      confirmLabel: '去开启',
    );
    if (go == true) {
      await AutoCapturePlatform.openAccessibilitySettings();
    }
  }

  Future<void> _sync() async {
    if (_syncing) return;
    setState(() => _syncing = true);
    try {
      final result = await ref.read(autoCaptureControllerProvider).sync();
      if (!mounted) return;
      if (result.drained > 0) {
        showXpSnack(
          context,
          '同步 ${result.drained} 条：新增 ${result.inserted}，合并 ${result.merged}',
        );
      }
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(autoCaptureSettingsProvider);
    final screenSettings = ref.watch(screenCaptureSettingsProvider);
    final aiState = ref.watch(aiConfigProvider);
    final capState = ref.watch(aiCapabilitiesProvider);
    final statusAsync = ref.watch(autoCaptureStatusProvider);
    final draftsAsync = ref.watch(autoCaptureDraftsProvider);
    final drafts = draftsAsync.value ?? const <AutoCaptureDraft>[];
    final status = statusAsync.value ?? AutoCaptureStatus.unsupported;
    final rootState = ref.watch(rootCaptureSettingsProvider);
    final useRoot = rootState.enabled;
    final permissionOn = useRoot ? rootState.granted : status.permissionEnabled;

    final aiConfig = aiState.current;
    final aiConfigured =
        aiConfig != null &&
        aiConfig.apiKey.trim().isNotEmpty &&
        aiConfig.model.trim().isNotEmpty;
    final capabilityNotifier = ref.read(aiCapabilitiesProvider.notifier);
    final visionState = aiConfig == null
        ? AiCapabilityState.unknown
        : capabilityNotifier.stateOf(aiConfig, AiCapability.vision);
    final visionReason = aiConfig == null
        ? ''
        : (capabilityNotifier
                  .snapshotOf(aiConfig)
                  ?.resultOf(AiCapability.vision)
                  .reason ??
              '');
    final aiDetecting =
        aiConfig != null && capState.detecting.contains(aiConfig.id);
    final showAiSwitch =
        aiConfigured && visionState == AiCapabilityState.verified;

    return buildXpScaffold(
      appBar: AppBar(
        title: const Text('识屏记账'),
        actions: [
          IconButton(
            tooltip: '同步采集事件',
            onPressed: _syncing ? null : _sync,
            icon: _syncing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.sync),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          XpSpacing.l,
          XpSpacing.s,
          XpSpacing.l,
          32,
        ),
        children: [
          if (!status.supported) ...[
            _SectionLabel('当前平台'),
            XpCard(
              child: Text(
                '识屏记账依赖 Android 无障碍服务（或 ROOT 权限），'
                '当前平台（Web / 桌面）不支持。手机端安装 APK 后可用。',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
            const SizedBox(height: XpSpacing.l),
          ],

          _SectionLabel('功能开关'),
          XpCard(
            padding: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                XpParamRow(
                  leadingIcon: Icons.sensors_outlined,
                  label: '自动监测',
                  subtitle: '自动发现疑似交易，读取页面文字生成草稿',
                  showChevron: false,
                  onTap: () => _toggle(!settings.enabled),
                  valueWidget: XpSwitch(
                    value: settings.enabled,
                    onChanged: _toggle,
                  ),
                ),
                const XpParamDivider(),
                XpParamRow(
                  leadingIcon: Icons.photo_camera_outlined,
                  label: '手动识别',
                  subtitle: '状态栏常驻「识别」入口，点一下截取当前页面',
                  showChevron: false,
                  onTap: _togglingManual
                      ? null
                      : () => _toggleManual(!screenSettings.enabled),
                  valueWidget: XpSwitch(
                    value: screenSettings.enabled,
                    onChanged: _togglingManual ? null : _toggleManual,
                  ),
                ),
                if (showAiSwitch) ...[
                  const XpParamDivider(),
                  XpParamRow(
                    leadingIcon: Icons.auto_awesome_outlined,
                    label: 'AI 识别',
                    subtitle: '截图交给 AI 识别（会消耗 Token）；关闭时用本机 OCR',
                    showChevron: false,
                    onTap: () => _toggleAi(!screenSettings.aiEnabled),
                    valueWidget: XpSwitch(
                      value: screenSettings.aiEnabled,
                      onChanged: _toggleAi,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: XpSpacing.l),

          _SectionLabel('AI 识图'),
          XpCard(
            padding: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                if (!aiConfigured)
                  Padding(
                    padding: const EdgeInsets.all(XpSpacing.l),
                    child: Text(
                      '还没有配置 AI 模型：截图识别使用本机 OCR（和以前一样），'
                      '不联网、不消耗 Token。\n'
                      '配置好 AI 且模型支持图片输入后，这里会出现「AI 识别」开关。',
                      style: Theme.of(
                        context,
                      ).textTheme.bodyMedium?.copyWith(height: 1.4),
                    ),
                  )
                else ...[
                  XpParamRow(
                    leadingIcon: Icons.smart_toy_outlined,
                    label: '当前模型',
                    subtitle: aiConfig.name,
                    value: aiConfig.model,
                    showChevron: false,
                  ),
                  const XpParamDivider(),
                  XpParamRow(
                    leadingIcon: Icons.image_outlined,
                    label: '图片理解',
                    subtitle: visionReason.isNotEmpty
                        ? visionReason
                        : (visionState == AiCapabilityState.unknown
                              ? '尚未检测，点下方按钮用固定测试请求确认'
                              : null),
                    value: visionState.label,
                    showChevron: false,
                  ),
                  const XpParamDivider(),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      XpSpacing.l,
                      XpSpacing.m,
                      XpSpacing.l,
                      XpSpacing.m,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        XpButton(
                          onPressed: aiDetecting ? null : _detectAi,
                          icon: Icons.network_check_outlined,
                          child: Text(aiDetecting ? '正在检测…' : '检测 AI 能力'),
                        ),
                        const SizedBox(height: XpSpacing.s),
                        Text(
                          '检测只发送固定测试请求（含一张纯色测试图），不含你的数据；'
                          '换模型后自动失效。只有检测通过（支持图片输入）才会出现'
                          '「AI 识别」开关。',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                                height: 1.4,
                              ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: XpSpacing.l),

          _SectionLabel('能力状态'),
          XpCard(
            padding: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                XpParamRow(
                  leadingIcon: Icons.notifications_outlined,
                  label: '通知权限',
                  subtitle: '手动识别的常驻状态栏入口需要它',
                  value: _notificationGranted == null
                      ? '检查中…'
                      : (_notificationGranted! ? '已开启' : '未开启'),
                  onTap: () async {
                    if (_notificationGranted == true) return;
                    await NotificationPermission.request();
                    await _refreshPermissions();
                  },
                ),
                const XpParamDivider(),
                XpParamRow(
                  leadingIcon: useRoot
                      ? Icons.admin_panel_settings_outlined
                      : Icons.accessibility_new,
                  label: useRoot ? 'ROOT权限' : '无障碍权限',
                  subtitle: useRoot
                      ? '自动监测与手动识别都通过 ROOT 读取页面'
                      : '自动监测与手动识别都需要它',
                  value: permissionOn ? '已开启' : '未开启',
                  valueStyle: permissionOn
                      ? null
                      : const TextStyle(color: XpSemanticColors.danger),
                  onTap: () =>
                      useRoot ? _requestRoot() : _openAccessibilitySettings(),
                ),
                const XpParamDivider(),
                XpParamRow(
                  leadingIcon: Icons.schedule,
                  label: '最近一次捕获',
                  showChevron: false,
                  value: status.lastCaptureAt == 0
                      ? '还没有'
                      : _formatTime(status.lastCaptureAt),
                ),
                const XpParamDivider(),
                XpParamRow(
                  leadingIcon: Icons.filter_alt_off_outlined,
                  label: '最近一次未生成',
                  showChevron: false,
                  value: _rejectLabel(status.lastRejectReason),
                  subtitle: status.lastRejectAt == 0
                      ? '还没有被跳过的页面'
                      : '发生在 ${_formatTime(status.lastRejectAt)}',
                ),
                const XpParamDivider(),
                XpParamRow(
                  leadingIcon: Icons.inbox_outlined,
                  label: '待同步事件',
                  showChevron: false,
                  value: '${status.queueSize} 条',
                ),
              ],
            ),
          ),
          const SizedBox(height: XpSpacing.l),

          if (status.lastSampleReason.isNotEmpty) ...[
            _SectionLabel('最近一次页面（诊断）'),
            XpCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '判定：${_rejectLabel(status.lastSampleReason)}',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  if (status.lastSampleClass.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      '窗口：${status.lastSampleClass}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                  const SizedBox(height: XpSpacing.s),
                  if (status.lastSampleTexts.isEmpty)
                    Text(
                      '没有读到文字：遍历 ${status.lastSampleNodeCount} 个节点、'
                      '${status.lastSampleWindowCount} 个窗口。'
                      '若节点数也是 0，说明这个页面对无障碍是空白（自绘界面），只能等 OCR。',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: XpSemanticColors.danger,
                      ),
                    )
                  else
                    Text(
                      status.lastSampleTexts.take(6).join(' ｜ '),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                ],
              ),
            ),
            const SizedBox(height: XpSpacing.l),
          ],

          _SectionLabel('待确认（${drafts.length}）'),
          if (drafts.isEmpty)
            XpCard(
              child: XpEmptyState(
                icon: Icons.receipt_long_outlined,
                title: '还没有待确认账单',
                message: settings.enabled || screenSettings.enabled
                    ? (kReleaseMode
                          ? '在支付宝 / 微信 / 美团 / 淘宝等已监听应用完成支付，或点状态栏「识别」后回到这里看看。'
                          : '在支付宝 / 微信 / 美团 / 淘宝等已监听应用完成支付，或点状态栏「识别」后回到这里看看。也可以先用下面的「模拟一条」验证链路。')
                    : '先打开上面的「自动监测」或「手动识别」，并授予无障碍（或 ROOT）权限。',
              ),
            )
          else
            XpCard(
              padding: EdgeInsets.zero,
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (var i = 0; i < drafts.length; i++) ...[
                    if (i > 0) const XpParamDivider(),
                    _draftRow(drafts[i]),
                  ],
                ],
              ),
            ),
          const SizedBox(height: XpSpacing.l),

          _SectionLabel('说明'),
          XpCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _bullet(
                  '识屏记账 = 自动监测 + 手动识别，两种方式都需要无障碍权限；'
                  '开启「ROOT权限（实验性）」后改由 ROOT 权限完成，不再需要无障碍。'
                  '手动识别额外需要通知权限（常驻状态栏入口）。',
                ),
                _bullet(
                  '自动监测覆盖支付宝 / 微信 / 美团 / 淘宝 / 京东等主流应用，'
                  '支付后读取页面文字生成待确认；节点读不到金额时自动截一张当前页面兜底。',
                ),
                _bullet(
                  '没开「AI 识别」（或没配置 AI）时，截图和以前一样走本机 OCR，'
                  '不联网、不消耗 Token；开了「AI 识别」且 AI 支持图片输入时，截图交给'
                  '你配置的 AI 服务商识别（消耗 Token），AI 识别的临时截图处理完即删。',
                ),
                _bullet('页面里能看到支付方式时会自动匹配对应账户，看不到就用默认付款账户。'),
                _bullet('识别结果只生成「待确认账单」，你确认后才真正入账。'),
                _bullet(
                  '识别到的账单同时会作为待办出现在「动态中心」，'
                  '点「查看」可以编辑 / 确认 / 放弃。',
                ),
                _bullet('小米 / Redmi 需要允许自启动并关闭电池优化，否则服务会被杀。'),
                _bullet(
                  '手动识别只在点击状态栏「识别」那一刻截图；'
                  '自动监测只在节点读不到金额且可读文字很少时兜底截图（带冷却和频控）。',
                ),
                const SizedBox(height: XpSpacing.s),
                if (!kReleaseMode) ...[
                  XpParamRow(
                    leadingIcon: Icons.science_outlined,
                    label: '模拟一条（开发用）',
                    subtitle: '插入假候选，验证「动态中心待办 → 结果页 → 入账」',
                    onTap: _simulateDraft,
                  ),
                  const XpParamDivider(),
                ],
                if (status.supported) ...[
                  XpParamRow(
                    leadingIcon: Icons.school_outlined,
                    label: '教它识别',
                    subtitle: '选一张截图（或最近一次手动识别）教它金额 / 商户位置和默认分类',
                    onTap: _learnFromScreenshot,
                  ),
                  const XpParamDivider(),
                  XpParamRow(
                    leadingIcon: Icons.bookmark_border,
                    label: '我的识别模板',
                    subtitle: '查看 / 删除已保存的页面识别模板',
                    onTap: _openTemplates,
                  ),
                  const XpParamDivider(),
                ],
                XpParamRow(
                  leadingIcon: Icons.help_outline,
                  label: '识屏记账说明',
                  subtitle: '自动监测 / 手动识别 / AI 识图与隐私边界',
                  onTap: () => Navigator.of(
                    context,
                  ).push(XpRoute(builder: (_) => const AutoCaptureHelpPage())),
                ),
              ],
            ),
          ),
          const SizedBox(height: XpSpacing.l),
          XpCard(
            padding: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: XpParamRow(
              leadingIcon: Icons.admin_panel_settings_outlined,
              label: 'ROOT权限（实验性）',
              subtitle: '用 ROOT 代替无障碍读取页面文字与截图',
              onTap: () => Navigator.of(
                context,
              ).push(XpRoute(builder: (_) => const RootCapturePage())),
            ),
          ),
        ],
      ),
    );
  }

  // ---------- 行 ----------

  Widget _draftRow(AutoCaptureDraft draft) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final missing = (draft.missingFields ?? '')
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    final typeLabel = switch (draft.type) {
      'income' => '收入',
      'refund' => '退款',
      'transfer' => '转账',
      'expense' => '支出',
      _ => '待定',
    };
    final subtitle = [
      typeLabel,
      draft.merchant ?? '商户待补',
      if ((draft.note ?? '').isNotEmpty) draft.note!,
      _formatTime(draft.time ?? draft.capturedAt),
    ].join(' · ');

    return InkWell(
      onTap: () => _openDraft(draft),
      onLongPress: () => _deleteDraft(draft),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: XpSpacing.l,
          vertical: XpSpacing.m,
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    draft.amount == null
                        ? '金额待补'
                        : '¥${formatYuan(draft.amount!)}',
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      fontFeatures: const [FontFeature.tabularFigures()],
                      color: draft.amount == null
                          ? XpSemanticColors.danger
                          : null,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            if (missing.isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: XpSpacing.s,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: XpSemanticColors.danger.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(XpRadius.s),
                ),
                child: Text(
                  '缺${missing.length}项',
                  style: textTheme.labelSmall?.copyWith(
                    color: XpSemanticColors.danger,
                  ),
                ),
              ),
            const SizedBox(width: XpSpacing.xs),
            Icon(
              Icons.chevron_right,
              size: 20,
              color: scheme.onSurfaceVariant.withValues(alpha: 0.5),
            ),
          ],
        ),
      ),
    );
  }

  // ---------- 动作 ----------

  Future<void> _openDraft(AutoCaptureDraft draft) async {
    final action = await AutoCaptureResultPage.open(context, draft.id);
    if (!mounted || action == null) return;
    switch (action) {
      case AutoCaptureResultAction.confirmed:
      case AutoCaptureResultAction.saved:
        showXpSnack(context, '已入账');
      case AutoCaptureResultAction.discarded:
        showXpSnack(context, '已放弃，未入账');
    }
  }

  Future<void> _deleteDraft(AutoCaptureDraft draft) async {
    final ok = await confirmXpDialog(
      context,
      title: '删除这条待确认？',
      content: '只删除这条识别记录，不会影响已有账单与余额。',
      confirmLabel: '删除',
      danger: true,
    );
    if (ok != true) return;
    await ref.read(autoCaptureRepoProvider).deleteById(draft.id);
  }

  Future<void> _simulateDraft() async {
    await ref.read(autoCaptureControllerProvider).simulateDraft();
    if (!mounted) return;
    showXpSnack(context, '已插入一条模拟候选，去「动态中心 → 待处理」看看');
  }

  Future<void> _openAccessibilitySettings() async {
    final ok = await AutoCapturePlatform.openAccessibilitySettings();
    if (!ok && mounted) {
      showXpSnack(context, '打不开系统设置，请手动到「设置 → 无障碍」里开启', error: true);
    }
  }

  /// 点击「ROOT权限」行：主动申请 root 授权（Magisk / KernelSU 弹窗）。
  Future<void> _requestRoot() async {
    final ok = await ref.read(rootCaptureSettingsProvider.notifier).request();
    if (!mounted) return;
    if (ok) {
      await ref.read(screenCaptureSettingsProvider.notifier).ensureTrigger();
      if (!mounted) return;
      showXpSnack(context, 'ROOT 权限已开启');
    } else {
      showXpSnack(
        context,
        '未获得 ROOT 权限：请在 root 管理器的授权弹窗里允许 XuPurse',
        error: true,
      );
    }
  }

  // ---------- 学习识别 ----------

  Future<void> _learnFromScreenshot() async {
    Map<String, dynamic>? sample;
    try {
      sample = await AutoCapturePlatform.latestLearnSample();
    } catch (_) {
      sample = null;
    }
    if (!mounted) return;
    if (sample != null) {
      final useLast = await _chooseLearnMethod();
      if (!mounted || useLast == null) return;
      if (useLast) {
        final source = AutoCaptureLearnSource.fromSampleJson(sample);
        if (source == null) {
          showXpSnack(context, '最近一次截图样本已失效，请从相册选图', error: true);
          return;
        }
        await showAutoCaptureLearnSheet(context, source: source);
        return;
      }
    }
    final target = await _pickTargetApp();
    if (!mounted || target == null) return;
    XFile? file;
    try {
      file = await ImagePicker().pickImage(source: ImageSource.gallery);
    } catch (e) {
      if (mounted) showXpSnack(context, '选择图片失败：$e', error: true);
      return;
    }
    if (file == null || !mounted) return;
    try {
      final ocr = await AutoCapturePlatform.ocrImage(file.path);
      if (!mounted) return;
      if (ocr.width <= 0 || ocr.height <= 0 || ocr.lines.isEmpty) {
        showXpSnack(context, '没识别到文字，换一张截图', error: true);
        return;
      }
      final snapshot = AutoCaptureSnapshot(
        width: ocr.width,
        height: ocr.height,
        windowClass: 'ocr',
        nodes: ocr.lines,
      );
      await showAutoCaptureLearnSheet(
        context,
        source: AutoCaptureLearnSource(
          packageName: target.packageName,
          appLabel: target.label,
          snapshot: snapshot,
        ),
      );
    } catch (e) {
      if (mounted) showXpSnack(context, '识别失败：$e', error: true);
    }
  }

  Future<bool?> _chooseLearnMethod() {
    return showXpSheet<bool>(
      context: context,
      heightFactor: 0.36,
      builder: (sheetCtx) => Padding(
        padding: const EdgeInsets.fromLTRB(
          XpSpacing.l,
          0,
          XpSpacing.l,
          XpSpacing.l,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.history),
              title: const Text('最近一次手动识别截图'),
              subtitle: const Text('识别没成功或不对时，直接用这张图教它'),
              onTap: () => Navigator.of(sheetCtx).pop(true),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('从相册选一张截图'),
              onTap: () => Navigator.of(sheetCtx).pop(false),
            ),
          ],
        ),
      ),
    );
  }

  Future<AutoCaptureTarget?> _pickTargetApp() {
    return showXpSheet<AutoCaptureTarget>(
      context: context,
      heightFactor: 0.65,
      builder: (sheetCtx) => ListView(
        padding: const EdgeInsets.fromLTRB(
          XpSpacing.l,
          0,
          XpSpacing.l,
          XpSpacing.l,
        ),
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: XpSpacing.s),
            child: Text(
              '这张截图来自哪个应用？',
              style: Theme.of(
                sheetCtx,
              ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          for (final t in kAutoCaptureTargets)
            ListTile(
              title: Text(t.label),
              subtitle: Text(t.packageName),
              onTap: () => Navigator.of(sheetCtx).pop(t),
            ),
        ],
      ),
    );
  }

  Future<void> _openTemplates() async {
    await showXpSheet<void>(
      context: context,
      heightFactor: 0.65,
      builder: (_) => const _AutoCaptureTemplateListSheet(),
    );
  }

  // ---------- 文案 ----------

  String _rejectLabel(String reason) => switch (reason) {
    '' => '—',
    'ok' => '已通过：生成待确认',
    'ok_ocr' => '已通过：截图 OCR 识别',
    'ok_template' => '已通过：学习模板命中',
    'ok_result_page' => '已通过：收款/转账结果页',
    'chat_page' => '聊天/会话页（不是交易结果页）',
    'list_page' => '列表页（整屏多笔金额，不是单笔交易）',
    'no_payment_keyword' => '不是支付页面（有金额但没有支付特征）',
    'no_amount_no_txid' => '页面没有金额/单号',
    'root_unavailable' => '读不到窗口节点',
    'empty_tree' => '页面没有可读文字',
    'cooldown' => '同一页面冷却中（已处理过）',
    'service_not_connected' => '无障碍服务没在运行',
    'screenshot_unsupported' => '系统版本不支持截图（需 Android 11+）',
    'screenshot_decode_failed' => '截图解析失败',
    'ocr_empty' => 'OCR 没识别到文字',
    'not_target' => '当前页面无法识别（状态栏未收起或仍在本应用）',
    'disabled' => '自动监测已关闭',
    'screen_capture_disabled' => '手动识别已关闭',
    _ when reason.startsWith('screenshot_failed') => '截图失败（系统限制）',
    _ => reason,
  };

  String _formatTime(int ms) {
    if (ms <= 0) return '—';
    final dt = DateTime.fromMillisecondsSinceEpoch(ms);
    String two(int v) => v.toString().padLeft(2, '0');
    return '${dt.month}-${two(dt.day)} ${two(dt.hour)}:${two(dt.minute)}';
  }

  Widget _bullet(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: XpSpacing.s),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('· '),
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

/// 分组小标题（与偏好设置页同规格）。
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

/// 自动记账学习模板列表（查看 / 删除）。
class _AutoCaptureTemplateListSheet extends StatefulWidget {
  const _AutoCaptureTemplateListSheet();

  @override
  State<_AutoCaptureTemplateListSheet> createState() =>
      _AutoCaptureTemplateListSheetState();
}

class _AutoCaptureTemplateListSheetState
    extends State<_AutoCaptureTemplateListSheet> {
  static const _store = AutoCaptureTemplateStore();
  bool _loading = true;
  List<AutoCaptureTemplate> _templates = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final templates = await _store.load();
    if (!mounted) return;
    setState(() {
      _templates = templates;
      _loading = false;
    });
  }

  Future<void> _delete(AutoCaptureTemplate template) async {
    final ok = await confirmXpDialog(
      context,
      title: '删除模板「${template.name}」？',
      content: '只删除这份识别模板，不影响已入账的账单。',
      confirmLabel: '删除',
      danger: true,
    );
    if (ok != true) return;
    final updated = await _store.remove(template.id);
    try {
      await AutoCapturePlatform.setTemplateAnchors(updated);
    } catch (_) {
      // 非 Android 平台无通道。
    }
    if (!mounted) return;
    setState(() => _templates = updated);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            XpSpacing.l,
            0,
            XpSpacing.l,
            XpSpacing.s,
          ),
          child: Text(
            '我的识别模板（${_templates.length}）',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _templates.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(XpSpacing.l),
                  child: Text(
                    '还没有模板。识别不准时，在识屏记账页点「教它识别」保存一个。',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(
                    XpSpacing.l,
                    0,
                    XpSpacing.l,
                    XpSpacing.l,
                  ),
                  children: [
                    for (final t in _templates)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(t.name),
                        subtitle: Text(
                          '${targetOfPackage(t.packageName)?.label ?? t.packageName} · '
                          '${_fieldCount(t)} 项 · 锚点：${t.anchors.join(' / ')}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: IconButton(
                          tooltip: '删除模板',
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () => _delete(t),
                        ),
                      ),
                  ],
                ),
        ),
      ],
    );
  }

  int _fieldCount(AutoCaptureTemplate t) {
    var count = 0;
    if (t.amount != null) count++;
    if (t.merchant != null) count++;
    if (t.time != null) count++;
    if (t.txId != null) count++;
    return count;
  }
}
