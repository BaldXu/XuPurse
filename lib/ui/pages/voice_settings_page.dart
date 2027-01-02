/// 语音记账设置：主要输入语言 + 本地 ASR 模型管理（下载/校验/删除/切换）。
///
/// 本地识别模型（SenseVoiceSmall + sherpa-onnx）不内置进安装包，由用户按需
/// 下载到应用私有目录；语音识别完全在手机本地进行，不上传音频。
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../domain/asr/asr_engine_factory.dart';
import '../../domain/asr/asr_models.dart';
import '../../domain/ai/ai_capability.dart';
import '../../domain/ai/ai_config.dart';
import '../../state/asr_provider.dart';
import '../../state/voice_ai_gate.dart';
import '../../state/voice_ui_provider.dart';
import '../layout/xp_page_scaffold_mixin.dart';
import '../tokens/design_tokens.dart';
import '../widgets/xp_button.dart';
import '../widgets/xp_card.dart';
import '../widgets/xp_param_row.dart';
import '../widgets/xp_sheet.dart';
import '../widgets/xp_sliding_segmented.dart';
import '../widgets/xp_snack.dart';
import '../widgets/xp_switch.dart';
import 'ai_settings_page.dart';
import 'voice_bookkeeping_page.dart';

class VoiceSettingsPage extends ConsumerStatefulWidget {
  const VoiceSettingsPage({super.key});

  @override
  ConsumerState<VoiceSettingsPage> createState() => _VoiceSettingsPageState();
}

class _VoiceSettingsPageState extends ConsumerState<VoiceSettingsPage>
    with XpPageScaffold<VoiceSettingsPage>, WidgetsBindingObserver {
  bool _scanned = false;
  bool? _micGranted;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scan();
      _refreshMic();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshMic();
      _scan();
    }
  }

  Future<void> _scan() async {
    await ref.read(asrProvider.notifier).refresh();
    if (mounted) setState(() => _scanned = true);
  }

  Future<void> _refreshMic() async {
    var ok = false;
    try {
      ok = await Permission.microphone.isGranted;
    } catch (_) {
      ok = false;
    }
    if (!mounted) return;
    setState(() => _micGranted = ok);
  }

  Future<void> _requestMic() async {
    var status = await Permission.microphone.status;
    if (!status.isGranted) status = await Permission.microphone.request();
    final ok = status.isGranted;
    if (!mounted) return;
    setState(() => _micGranted = ok);
    if (!ok) {
      showXpSnack(context, '未授予麦克风权限：长按语音录音将无法使用', error: true);
    }
  }

  Future<void> _toggleFabLongPress(bool value) async {
    if (value) {
      if (!voiceBookkeepingAiReadyRead(ref)) {
        showXpSnack(context, kVoiceAiLockedMessage, error: true);
        return;
      }
      var status = await Permission.microphone.status;
      if (!status.isGranted) status = await Permission.microphone.request();
      if (!mounted) return;
      setState(() => _micGranted = status.isGranted);
      if (!status.isGranted) {
        showXpSnack(context, '未授予麦克风权限，无法开启长按语音记账', error: true);
        return;
      }
      await ref
          .read(voiceUiPrefsProvider.notifier)
          .setFabLongPressEnabled(true);
      if (!mounted) return;
      showXpSnack(context, '已开启：到明细页长按「记一笔」按钮即可语音记账');
    } else {
      await ref
          .read(voiceUiPrefsProvider.notifier)
          .setFabLongPressEnabled(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final asr = ref.watch(asrProvider);
    final aiState = ref.watch(aiConfigProvider);
    ref.watch(aiCapabilitiesProvider);
    final aiConfig = aiState.current;
    final aiConfigured =
        aiConfig != null &&
        aiConfig.apiKey.trim().isNotEmpty &&
        aiConfig.model.trim().isNotEmpty;
    final capNotifier = ref.read(aiCapabilitiesProvider.notifier);
    final textCap = aiConfig == null
        ? AiCapabilityState.unknown
        : capNotifier.stateOf(aiConfig, AiCapability.textChat);
    final aiUsable = aiConfigured && textCap != AiCapabilityState.unsupported;
    final current = asr.currentModel;
    final voiceUi = ref.watch(voiceUiPrefsProvider);
    final voiceAiReady = voiceBookkeepingAiReady(ref);

    return buildXpScaffold(
      appBar: AppBar(
        title: const Text('语音记账'),
        actions: [
          IconButton(
            tooltip: '刷新模型状态',
            icon: const Icon(Icons.refresh),
            onPressed: _scan,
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
          if (!kAsrPlatformSupported) ...[
            _sectionLabel('当前平台'),
            XpCard(
              child: Text(
                '本地语音识别目前只支持手机端（Android / iOS）。'
                '当前平台不支持本地 ASR 模型下载与识别。',
                style: theme.textTheme.bodyMedium,
              ),
            ),
            const SizedBox(height: XpSpacing.l),
          ],

          _sectionLabel('明细页快捷入口'),
          XpCard(
            padding: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                XpParamRow(
                  leadingIcon: Icons.touch_app_outlined,
                  label: '新增明细按钮-长按进行录音',
                  subtitle: voiceAiReady
                      ? '打开后，明细页「记一笔」按钮长按即可语音记账；点击仍是手动记账'
                      : kVoiceAiLockedMessage,
                  showChevron: false,
                  onTap: voiceAiReady
                      ? () => _toggleFabLongPress(!voiceUi.fabLongPressEnabled)
                      : null,
                  valueWidget: XpSwitch(
                    value: voiceUi.fabLongPressEnabled,
                    onChanged: voiceAiReady ? _toggleFabLongPress : null,
                  ),
                ),
                const XpParamDivider(),
                XpParamRow(
                  leadingIcon: Icons.mic_none_outlined,
                  label: '麦克风权限',
                  subtitle: '打开长按语音前会先申请；未授权时长按录音无法使用',
                  value: _micGranted == null
                      ? '检查中…'
                      : (_micGranted! ? '已授权' : '未授权'),
                  onTap: _requestMic,
                ),
              ],
            ),
          ),
          const SizedBox(height: XpSpacing.l),

          _sectionLabel('开始使用'),
          XpCard(
            padding: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: XpParamRow(
              leadingIcon: Icons.mic_none_outlined,
              label: '开始语音记账',
              subtitle: current == null
                  ? '需要先下载并安装一个语音识别模型'
                  : '${current.name} · ${current.precisionLabel} · ${asr.language.label}',
              onTap: () => Navigator.of(context).push(
                XpRoute<void>(builder: (_) => const VoiceBookkeepingPage()),
              ),
            ),
          ),
          const SizedBox(height: XpSpacing.l),

          if (!aiUsable)
            Padding(
              padding: const EdgeInsets.only(bottom: XpSpacing.l),
              child: XpCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      aiConfigured
                          ? '当前 AI 模型不支持文本理解，语音识别出的文字暂时无法生成明细。'
                          : '还没有配置 AI 模型：语音识别可以在本地完成，但识别出的文字需要'
                                '配置一个支持文本理解的 AI 才能生成记账明细。',
                      style: theme.textTheme.bodyMedium?.copyWith(height: 1.4),
                    ),
                    const SizedBox(height: XpSpacing.s),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: XpButton(
                        onPressed: () => Navigator.of(context).push(
                          XpRoute<void>(builder: (_) => const AiSettingsPage()),
                        ),
                        icon: Icons.settings_outlined,
                        child: const Text('去 AI 设置'),
                      ),
                    ),
                  ],
                ),
              ),
            ),

          _sectionLabel('语音识别设置'),
          XpCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('主要输入语言', style: theme.textTheme.titleSmall),
                const SizedBox(height: XpSpacing.xs),
                Text(
                  '只影响识别时使用的语言参数，切换不会重新下载模型。',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: XpSpacing.m),
                XpSlidingSegmented<AsrLanguage>(
                  items: [
                    for (final l in AsrLanguage.values)
                      XpSegmentedItem(value: l, label: l.label),
                  ],
                  selected: asr.language,
                  onChanged: (v) =>
                      ref.read(asrProvider.notifier).setLanguage(v),
                ),
                const SizedBox(height: XpSpacing.l),
                const XpParamDivider(),
                const SizedBox(height: XpSpacing.s),
                _kv('当前模型', current == null ? '未安装' : current.name),
                const SizedBox(height: XpSpacing.xs),
                _kv('当前精度', current == null ? '—' : current.precisionLabel),
                const SizedBox(height: XpSpacing.xs),
                _kv(
                  '模型状态',
                  current == null
                      ? '未安装'
                      : asr.statusOf(current).installed
                      ? '已安装'
                      : '异常',
                ),
                const SizedBox(height: XpSpacing.s),
                Text(
                  '语音识别完全在手机本地进行：不上传音频、不消耗 AI Token。'
                  '只有你确认识别文本后，文字才会发给你配置的 AI 模型生成明细。',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: XpSpacing.l),

          _sectionLabel('模型'),
          if (!asr.loaded && !_scanned)
            const Padding(
              padding: EdgeInsets.all(XpSpacing.xl),
              child: Center(child: CircularProgressIndicator()),
            )
          else
            for (final spec in kAsrModels) ...[
              _ModelCard(
                spec: spec,
                status: asr.statusOf(spec),
                isCurrent: asr.currentModelId == spec.id,
                onDownload: () => _confirmDownload(spec),
                onPause: () =>
                    ref.read(asrProvider.notifier).pauseDownload(spec),
                onCancel: () =>
                    ref.read(asrProvider.notifier).cancelDownload(spec),
                onDelete: () => _confirmDelete(spec),
                onVerify: () => _verify(spec),
                onSelect: () => _select(spec),
              ),
              const SizedBox(height: XpSpacing.m),
            ],
          const SizedBox(height: XpSpacing.s),

          _sectionLabel('说明'),
          XpCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _bullet('模型不内置在安装包里，需要时再下载到应用私有目录，卸载应用会一并删除。'),
                _bullet(
                  'INT8 量化版约 228 MB，默认推荐；FP32 原始精度版约 894 MB，'
                  '需要更多存储与运行内存，实际识别效果需真机测试后再判断。',
                ),
                _bullet(
                  '下载完成后会做 SHA-256 完整性校验，并通过一次推理引擎初始化自检；'
                  '校验不通过的文件不会被当成已安装。',
                ),
                _bullet('切换模型失败会保留原来可用的模型；删除正在使用的模型前会要求确认。'),
                _bullet(
                  '模型下载地址来自 sherpa-onnx 官方转换仓库（HuggingFace / 国内镜像）。'
                  'SenseVoiceSmall 权重由 FunAudioLLM 提供（FunASR 模型许可），'
                  '推理框架 sherpa-onnx（Apache-2.0）；本应用不内置模型。',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionLabel(String text) => Padding(
    padding: const EdgeInsets.fromLTRB(0, 0, 0, XpSpacing.s),
    child: Text(
      text,
      style: Theme.of(
        context,
      ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
    ),
  );

  Widget _kv(String label, String value) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SizedBox(
        width: 76,
        child: Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ),
      Expanded(
        child: Text(value, style: Theme.of(context).textTheme.bodyMedium),
      ),
    ],
  );

  Widget _bullet(String text) => Padding(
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

  Future<void> _confirmDownload(AsrModelSpec spec) async {
    final status = ref.read(asrProvider).statusOf(spec);
    if (status.phase == AsrModelPhase.failed ||
        status.phase == AsrModelPhase.paused) {
      // 失败重试 / 暂停后继续：直接开始续传，不再重复弹说明。
      await ref.read(asrProvider.notifier).download(spec);
      return;
    }
    final ok = await confirmXpDialog(
      context,
      title: '下载 ${spec.name} · ${spec.precisionLabel}',
      content:
          '预计下载大小：约 ${formatAsrBytes(spec.downloadBytes)}\n'
          '安装后占用：约 ${formatAsrBytes(spec.installBytes)}\n'
          '支持语言：${spec.languages}\n'
          '模型版本：${spec.version}\n\n'
          '语音识别在手机本地离线运行，不会上传音频。\n'
          '建议在 Wi-Fi 环境下下载；下载期间请尽量保持应用在前台，'
          '中断后可重新点下载继续。\n\n'
          '${spec.note}',
      confirmLabel: '下载',
    );
    if (ok != true || !mounted) return;
    await ref.read(asrProvider.notifier).download(spec);
  }

  Future<void> _confirmDelete(AsrModelSpec spec) async {
    final isCurrent = ref.read(asrProvider).currentModelId == spec.id;
    final ok = await confirmXpDialog(
      context,
      title: '删除 ${spec.name} · ${spec.precisionLabel}？',
      content: isCurrent
          ? '这是当前正在使用的语音模型。删除后语音记账将暂时不可用，'
                '直到重新下载一个模型；其它记账功能不受影响。'
          : '删除后需要重新下载才能使用这个模型；其它功能不受影响。',
      confirmLabel: '删除',
      danger: true,
    );
    if (ok != true || !mounted) return;
    final error = await ref.read(asrProvider.notifier).deleteModel(spec);
    if (!mounted) return;
    showXpSnack(context, error ?? '已删除模型', error: error != null);
  }

  Future<void> _verify(AsrModelSpec spec) async {
    final error = await ref.read(asrProvider.notifier).verifyModel(spec);
    if (!mounted) return;
    showXpSnack(context, error ?? '校验通过：模型文件完整', error: error != null);
  }

  Future<void> _select(AsrModelSpec spec) async {
    final error = await ref.read(asrProvider.notifier).selectModel(spec);
    if (!mounted) return;
    showXpSnack(context, error ?? '已切换为当前模型', error: error != null);
  }
}

class _ModelCard extends StatelessWidget {
  const _ModelCard({
    required this.spec,
    required this.status,
    required this.isCurrent,
    required this.onDownload,
    required this.onPause,
    required this.onCancel,
    required this.onDelete,
    required this.onVerify,
    required this.onSelect,
  });

  final AsrModelSpec spec;
  final AsrModelStatus status;
  final bool isCurrent;
  final VoidCallback onDownload;
  final VoidCallback onPause;
  final VoidCallback onCancel;
  final VoidCallback onDelete;
  final VoidCallback onVerify;
  final VoidCallback onSelect;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final busy = status.busy;
    final installed = status.installed;
    return XpCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${spec.name} · ${spec.precisionLabel}',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '版本 ${spec.version} · ${spec.languages}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (isCurrent)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: XpSpacing.s,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: scheme.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(XpRadius.pill),
                  ),
                  child: Text(
                    '当前使用',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: scheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: XpSpacing.s),
          Text(
            '下载约 ${formatAsrBytes(spec.downloadBytes)} · '
            '安装后约 ${formatAsrBytes(spec.installBytes)}',
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: XpSpacing.xs),
          Text(
            spec.note,
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
              height: 1.4,
            ),
          ),
          const SizedBox(height: XpSpacing.m),

          if (busy) ...[
            if (status.phase == AsrModelPhase.downloading) ...[
              LinearProgressIndicator(value: status.progress),
              const SizedBox(height: XpSpacing.xs),
              Text(
                '已下载 ${formatAsrBytes(status.received)} / '
                '${formatAsrBytes(status.total)}'
                '（${(status.progress * 100).toStringAsFixed(0)}%）',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ] else ...[
              Row(
                children: [
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  const SizedBox(width: XpSpacing.s),
                  Text(
                    status.phase == AsrModelPhase.verifying
                        ? '正在校验模型文件…'
                        : '正在验证模型能否加载…',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ],
            if (status.phase == AsrModelPhase.downloading) ...[
              const SizedBox(height: XpSpacing.s),
              Row(
                children: [
                  Expanded(
                    child: XpButton(
                      onPressed: onPause,
                      variant: XpButtonVariant.card,
                      height: 40,
                      expand: true,
                      child: const Text('暂停下载'),
                    ),
                  ),
                  const SizedBox(width: XpSpacing.s),
                  Expanded(
                    child: XpButton(
                      onPressed: onCancel,
                      variant: XpButtonVariant.card,
                      height: 40,
                      expand: true,
                      child: const Text('取消下载'),
                    ),
                  ),
                ],
              ),
            ],
          ] else if (status.phase == AsrModelPhase.paused) ...[
            LinearProgressIndicator(value: status.progress),
            const SizedBox(height: XpSpacing.xs),
            Text(
              '已暂停：已下载 ${formatAsrBytes(status.received)} / '
              '${formatAsrBytes(status.total)}'
              '（${(status.progress * 100).toStringAsFixed(0)}%）',
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: XpSpacing.s),
            Row(
              children: [
                Expanded(
                  child: XpButton(
                    onPressed: onDownload,
                    icon: Icons.play_arrow_rounded,
                    height: 40,
                    expand: true,
                    child: const Text('继续下载'),
                  ),
                ),
                const SizedBox(width: XpSpacing.s),
                Expanded(
                  child: XpButton(
                    onPressed: onCancel,
                    variant: XpButtonVariant.card,
                    height: 40,
                    expand: true,
                    child: const Text('取消下载'),
                  ),
                ),
              ],
            ),
          ] else if (installed) ...[
            if (!isCurrent) ...[
              XpButton(
                onPressed: onSelect,
                icon: Icons.check_circle_outline,
                height: 40,
                child: const Text('设为当前模型'),
              ),
              const SizedBox(height: XpSpacing.s),
            ],
            Row(
              children: [
                Expanded(
                  child: XpButton(
                    onPressed: onVerify,
                    variant: XpButtonVariant.card,
                    height: 40,
                    expand: true,
                    child: const Text('校验完整性'),
                  ),
                ),
                const SizedBox(width: XpSpacing.s),
                Expanded(
                  child: XpButton(
                    onPressed: onDelete,
                    variant: XpButtonVariant.danger,
                    height: 40,
                    expand: true,
                    child: const Text('删除'),
                  ),
                ),
              ],
            ),
          ] else ...[
            if (status.error != null || status.detail.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: XpSpacing.s),
                child: Text(
                  status.error ?? status.detail,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.error,
                    height: 1.4,
                  ),
                ),
              ),
            Row(
              children: [
                Expanded(
                  child: XpButton(
                    onPressed: onDownload,
                    icon: Icons.download_outlined,
                    height: 40,
                    expand: true,
                    child: Text(
                      status.phase == AsrModelPhase.failed ? '重试' : '下载',
                    ),
                  ),
                ),
                if (status.phase == AsrModelPhase.damaged) ...[
                  const SizedBox(width: XpSpacing.s),
                  Expanded(
                    child: XpButton(
                      onPressed: onDelete,
                      variant: XpButtonVariant.danger,
                      height: 40,
                      expand: true,
                      child: const Text('删除'),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}
