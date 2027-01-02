/// 更多功能 → 语音记账：检查前置条件后从底部弹出录音卡片（与明细页长按 FAB 共用）。
///
/// 语音识别在本地完成（SenseVoiceSmall + sherpa-onnx），识别文本确认后才会发给
/// 用户配置的 AI 生成明细；AI 解析在后台进行，结果进待确认，确认前不入账。
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/ai/ai_capability.dart';
import '../../domain/ai/ai_config.dart';
import '../../domain/asr/asr_engine_factory.dart';
import '../../state/asr_provider.dart';
import '../../state/voice_ai_gate.dart';
import '../layout/xp_page_scaffold_mixin.dart';
import '../tokens/design_tokens.dart';
import '../widgets/voice_record_sheet.dart';
import '../widgets/xp_button.dart';
import '../widgets/xp_card.dart';
import '../widgets/xp_param_row.dart';
import 'ai_settings_page.dart';
import 'voice_settings_page.dart';

class VoiceBookkeepingPage extends ConsumerStatefulWidget {
  const VoiceBookkeepingPage({super.key});

  @override
  ConsumerState<VoiceBookkeepingPage> createState() =>
      _VoiceBookkeepingPageState();
}

class _VoiceBookkeepingPageState extends ConsumerState<VoiceBookkeepingPage>
    with XpPageScaffold<VoiceBookkeepingPage> {
  bool _scanned = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _scan());
  }

  Future<void> _scan() async {
    await ref.read(asrProvider.notifier).refresh();
    if (mounted) setState(() => _scanned = true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final asr = ref.watch(asrProvider);
    final aiState = ref.watch(aiConfigProvider);
    ref.watch(aiCapabilitiesProvider);
    final aiConfig = aiState.current;
    final aiConfigured =
        aiConfig != null &&
        aiConfig.apiKey.trim().isNotEmpty &&
        aiConfig.model.trim().isNotEmpty;
    final textCap = aiConfig == null
        ? AiCapabilityState.unknown
        : ref
              .read(aiCapabilitiesProvider.notifier)
              .stateOf(aiConfig, AiCapability.textChat);
    final aiUsable = aiConfigured && textCap != AiCapabilityState.unsupported;
    final model = asr.currentModel;
    final modelInstalled = model != null && asr.statusOf(model).installed;
    final scanning = !asr.loaded && !_scanned;
    final voiceAiReady = voiceBookkeepingAiReady(ref);
    final ready = kAsrPlatformSupported && voiceAiReady && modelInstalled;

    return buildXpScaffold(
      appBar: AppBar(
        title: const Text('语音记账'),
        actions: [
          IconButton(
            tooltip: '语音记账设置',
            icon: const Icon(Icons.tune),
            onPressed: () => Navigator.of(
              context,
            ).push(XpRoute(builder: (_) => const VoiceSettingsPage())),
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
          if (!kAsrPlatformSupported)
            XpCard(
              child: Text(
                '当前平台不支持本地语音识别（需要 Android / iOS 手机端）。',
                style: theme.textTheme.bodyMedium,
              ),
            )
          else ...[
            Text(
              '点击开始录音，把你要记的账说出来；本地语音识别完成后可以修改文字，'
              '再提交给 AI 生成待确认明细。',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                height: 1.5,
              ),
            ),
            const SizedBox(height: XpSpacing.l),
            Text(
              '使用前需要满足',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: XpSpacing.s),
            XpCard(
              padding: EdgeInsets.zero,
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  XpParamRow(
                    leadingIcon: Icons.smart_toy_outlined,
                    label: 'AI 模型',
                    subtitle: !aiConfigured
                        ? '还没有配置 AI 模型'
                        : (voiceAiReady
                              ? '能力检测通过（文本理解 + 结构化输出）'
                              : (aiUsable
                                    ? '需要先完成 AI 能力检测（文本 + 结构化输出）'
                                    : '当前模型不支持文本理解，请更换')),
                    value: voiceAiReady ? '可用' : '不可用',
                    onTap: () => Navigator.of(
                      context,
                    ).push(XpRoute(builder: (_) => const AiSettingsPage())),
                  ),
                  const XpParamDivider(),
                  XpParamRow(
                    leadingIcon: Icons.graphic_eq_rounded,
                    label: '本地语音模型',
                    subtitle: modelInstalled
                        ? '${model.name} · ${model.precisionLabel} · ${asr.language.label}'
                        : (scanning ? '正在检查…' : '未安装，需要先下载模型'),
                    value: modelInstalled ? '已安装' : '未安装',
                    onTap: () => Navigator.of(
                      context,
                    ).push(XpRoute(builder: (_) => const VoiceSettingsPage())),
                  ),
                  const XpParamDivider(),
                  XpParamRow(
                    leadingIcon: Icons.mic_none_outlined,
                    label: '麦克风权限',
                    subtitle: '首次录音时会请求授权',
                    value: '按需授权',
                    showChevron: false,
                  ),
                ],
              ),
            ),
            const SizedBox(height: XpSpacing.l),
            XpButton(
              onPressed: ready ? () => showVoiceRecordSheet(context) : null,
              variant: XpButtonVariant.positive,
              icon: Icons.mic_none_rounded,
              height: 52,
              expand: true,
              child: const Text('开始语音记账'),
            ),
            if (!ready) ...[
              const SizedBox(height: XpSpacing.s),
              Text(
                '补齐上面标为「不可用 / 未安装」的项目后即可开始；'
                '修改语音模型不会影响手动记账与其它功能。',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
            ],
            const SizedBox(height: XpSpacing.l),
            XpCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '隐私说明',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: XpSpacing.xs),
                  Text(
                    '· 录音只在本机内存里做语音识别，不上传音频、不长期保存。\n'
                    '· 语音识别完全离线运行，不消耗 AI Token。\n'
                    '· 只有你确认提交的文字才会发送给你配置的 AI 模型。\n'
                    '· AI 生成的明细先进入待确认，确认前不会入账。',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      height: 1.6,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
