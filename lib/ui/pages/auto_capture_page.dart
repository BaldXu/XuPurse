/// 自动记账：状态页 + 待确认账单入口。
///
/// 页面只做三件事：
/// 1. 把「权限是否开 / 服务是否真的在跑」如实分开展示，并给对应的修复入口；
/// 2. 列出待确认候选，点进去核对入账；
/// 3. 说明隐私边界与小米系 ROM 的后台存活设置。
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
import '../../domain/auto_capture/auto_capture_models.dart';
import '../../domain/auto_capture/auto_capture_snapshot.dart';
import '../../domain/auto_capture/auto_capture_template.dart';
import '../../state/auto_capture_provider.dart';
import '../layout/xp_page_scaffold_mixin.dart';
import '../tokens/design_tokens.dart';
import 'auto_capture_result_page.dart';
import 'help/auto_capture_help_page.dart';
import '../widgets/auto_capture_learn_sheet.dart';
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
    with XpPageScaffold<AutoCapturePage> {
  bool _syncing = false;

  @override
  void initState() {
    super.initState();
    // 进页面先同步一次原生队列（用户可能刚从微信/支付宝切过来）。
    WidgetsBinding.instance.addPostFrameCallback((_) => _sync());
  }

  /// 总开关：打开时申请通知权限；通知权限 + 无障碍权限都在才启动状态栏
  /// 「一键识别」前台服务（缺无障碍权限时不显示常驻通知，改由动态中心待办提醒）。
  Future<void> _toggle(bool value) async {
    final granted = await ref
        .read(autoCaptureSettingsProvider.notifier)
        .setEnabled(value);
    if (!mounted || !value) return;
    if (!granted) {
      showXpSnack(
        context,
        '没有通知权限：状态栏一键识别不可用，可到系统设置里给 XuPurse 打开通知',
        error: true,
      );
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
    showXpSnack(context, '无障碍权限未开启：状态栏一键识别暂不可用，动态中心里有待办提醒');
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
    final statusAsync = ref.watch(autoCaptureStatusProvider);
    final draftsAsync = ref.watch(autoCaptureDraftsProvider);
    final drafts = draftsAsync.value ?? const <AutoCaptureDraft>[];
    final status = statusAsync.value ?? AutoCaptureStatus.unsupported;

    return buildXpScaffold(
      appBar: AppBar(
        title: const Text('自动记账'),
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
                '自动记账依赖 Android 无障碍服务，当前平台（Web / 桌面）不支持。'
                '手机端安装 APK 后可用。',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
            const SizedBox(height: XpSpacing.l),
          ],

          _SectionLabel('总开关'),
          XpCard(
            padding: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: XpParamRow(
              leadingIcon: Icons.document_scanner_outlined,
              label: '自动记账',
              subtitle: '支付后自动识别，或点状态栏通知手动识别',
              showChevron: false,
              onTap: () => _toggle(!settings.enabled),
              valueWidget: XpSwitch(
                value: settings.enabled,
                onChanged: _toggle,
              ),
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
                  leadingIcon: Icons.accessibility_new,
                  label: '无障碍权限',
                  subtitle: '系统设置里是否已开启',
                  value: status.permissionEnabled ? '已开启' : '未开启',
                  valueStyle: status.permissionEnabled
                      ? null
                      : const TextStyle(color: XpSemanticColors.danger),
                  onTap: () => _openAccessibilitySettings(),
                ),
                const XpParamDivider(),
                XpParamRow(
                  leadingIcon: Icons.sensors,
                  label: '服务状态',
                  subtitle: '进程被杀或被 ROM 限制时显示未连接',
                  value: status.connectionState.label,
                  valueStyle:
                      status.connectionState ==
                          AutoCaptureConnectionState.running
                      ? null
                      : const TextStyle(color: XpSemanticColors.danger),
                  onTap: () => _showServiceHelp(status),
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
                message: settings.enabled
                    ? (kReleaseMode
                          ? '在支付宝 / 微信 / 美团 / 淘宝等已监听应用完成支付，或点状态栏「识别」后回到这里看看。'
                          : '在支付宝 / 微信 / 美团 / 淘宝等已监听应用完成支付，或点状态栏「识别」后回到这里看看。也可以先用下面的「模拟一条」验证链路。')
                    : '先打开上面的总开关，并授予无障碍权限。',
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
                  '自动监听覆盖支付宝 / 微信 / 美团 / 淘宝 / 京东等主流应用；'
                  '其它应用可下拉状态栏点「识别」截图 OCR，一键识别不限制应用。',
                ),
                _bullet('页面里能看到支付方式时会自动匹配对应账户，看不到就用默认付款账户。'),
                _bullet(
                  '支付完成后自动读取页面文字生成待确认；节点读不到金额时会在监听应用内'
                  '自动截一张当前页面做本地 OCR 兜底（带冷却，不联网、不上传、不留截图）。',
                ),
                _bullet('识别结果只生成「待确认账单」，你确认后才真正入账。'),
                _bullet(
                  '识别到的账单同时会作为待办出现在「动态中心」，'
                  '点「查看」可以编辑 / 确认 / 放弃。',
                ),
                _bullet('小米 / Redmi 需要允许自启动并关闭电池优化，否则服务会被杀。'),
                _bullet(
                  '如果自动识别没触发：下拉通知栏，点「自动记账」里的「识别」按钮，'
                  '会截一张当前页面做本地 OCR 兜底（仅点击那一刻截图）。',
                ),
                _bullet(
                  'OCR 只在本机识别；手动「识别」的截图仅在应用私有目录保留最近一张，'
                  '供识别失败 / 有误时「教它识别」，下次手动识别会覆盖，不上传。',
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
                  label: '自动记账说明',
                  subtitle: '支持范围、付款账户如何匹配、隐私边界',
                  onTap: () => Navigator.of(
                    context,
                  ).push(XpRoute(builder: (_) => const AutoCaptureHelpPage())),
                ),
              ],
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

  Future<void> _showServiceHelp(AutoCaptureStatus status) async {
    if (status.connectionState == AutoCaptureConnectionState.noPermission) {
      await _openAccessibilitySettings();
      return;
    }
    if (status.connectionState == AutoCaptureConnectionState.running) {
      showXpSnack(context, '服务运行中');
      return;
    }
    final go = await confirmXpDialog(
      context,
      title: '服务未连接',
      content:
          '无障碍权限是开着的，但服务当前没有在运行：通常是系统清理了后台进程，'
          '或省电策略限制。\n\n可以到「应用信息 → 电池」设为「不限制」，'
          '并在系统管家里允许自启动。之后回到本页点右上角刷新。',
      confirmLabel: '去应用设置',
    );
    if (go == true) {
      await AutoCapturePlatform.openAppDetails();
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
    'disabled' => '自动记账已关闭',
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
                    '还没有模板。识别不准时，在自动记账页点「教它识别」保存一个。',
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
