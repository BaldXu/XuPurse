import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/ai/ai_capability.dart';
import '../../domain/ai/ai_config.dart';
import '../../domain/ai/ai_presets.dart';
import '../../domain/ai/ai_service.dart';
import '../../domain/ai/ai_types.dart';
import '../layout/breakpoints.dart';
import '../layout/xp_page_scaffold_mixin.dart';
import '../tokens/design_tokens.dart';
import '../tokens/xp_accents.dart';
import '../widgets/app_icon.dart';
import '../widgets/xp_accent_icon.dart';
import '../widgets/xp_button.dart';
import '../widgets/xp_card.dart';
import '../widgets/xp_empty_state.dart';
import '../widgets/xp_expandable.dart';
import '../widgets/xp_fab.dart';
import '../widgets/xp_glass_menu.dart';
import '../widgets/xp_param_row.dart';
import '../widgets/xp_sheet.dart';
import '../widgets/xp_sliding_segmented.dart';
import '../widgets/xp_snack.dart';
import '../widgets/xp_swipe_action.dart';
import '../widgets/xp_text_field.dart';
import 'ai_capability_page.dart';
import 'auto_capture_page.dart';
import 'help/ai_help_page.dart';
import 'voice_settings_page.dart';

/// AI 设置页：多配置管理（新增/编辑/删除/启用停用/切换当前）+ 连通性测试
/// + 能力检测入口。
class AiSettingsPage extends ConsumerStatefulWidget {
  const AiSettingsPage({super.key});

  @override
  ConsumerState<AiSettingsPage> createState() => _AiSettingsPageState();
}

class _AiSettingsPageState extends ConsumerState<AiSettingsPage>
    with XpPageScaffold<AiSettingsPage> {
  @override
  Widget build(BuildContext context) {
    final aiState = ref.watch(aiConfigProvider);
    final capState = ref.watch(aiCapabilitiesProvider);
    final notifier = ref.read(aiConfigProvider.notifier);
    final capNotifier = ref.read(aiCapabilitiesProvider.notifier);
    final currentConfig = aiState.current;
    final String screenCaptureSubtitle;
    if (currentConfig == null) {
      screenCaptureSubtitle = '未配置 AI 时识图走本机 OCR，不消耗 Token';
    } else {
      final vision = capNotifier.stateOf(currentConfig, AiCapability.vision);
      screenCaptureSubtitle = switch (vision) {
        AiCapabilityState.verified => '支持图片输入，可在识屏记账页开启 AI 识别',
        AiCapabilityState.likely => '可能支持图片输入，进入识屏记账页可重新检测',
        AiCapabilityState.unsupported => '当前模型不支持图片输入，识图走本机 OCR',
        AiCapabilityState.unknown => '图片能力未知，进入识屏记账页可主动检测',
      };
    }
    final String voiceSubtitle;
    if (currentConfig == null) {
      voiceSubtitle = '需要先配置可用的 AI 模型（文本理解）';
    } else {
      final textCap = capNotifier.stateOf(currentConfig, AiCapability.textChat);
      voiceSubtitle = switch (textCap) {
        AiCapabilityState.verified => '本地语音转文字，AI 生成明细；模型与语言在此管理',
        AiCapabilityState.likely => '本地语音转文字，AI 生成明细；模型与语言在此管理',
        AiCapabilityState.unsupported => '当前 AI 模型不支持文本理解，语音记账不可用',
        AiCapabilityState.unknown => '文本理解能力未知，可进入语音记账页检测',
      };
    }

    return buildXpScaffold(
      appBar: AppBar(title: const Text('AI 设置')),
      body: aiState.configs.isEmpty
          ? Column(
              children: [
                Expanded(
                  child: XpEmptyState(
                    icon: Icons.smart_toy_outlined,
                    title: '尚未配置 AI',
                    message:
                        '支持 OpenAI 兼容 / OpenAI Responses / Anthropic / Gemini\n'
                        '保存后会自动探测模型能力，可保存多份配置随时切换',
                    actionLabel: '新增配置',
                    onAction: () => _edit(context, null),
                  ),
                ),
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      XpSpacing.l,
                      0,
                      XpSpacing.l,
                      XpSpacing.m,
                    ),
                    child: _HelpEntry(onTap: () => _openHelp(context)),
                  ),
                ),
              ],
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(
                XpSpacing.l,
                XpSpacing.s,
                XpSpacing.l,
                32,
              ),
              children: [
                Text(
                  '已保存 ${aiState.configs.length} 份配置，点击卡片切换当前使用；'
                  '能力状态随模型配置独立保存',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: XpSpacing.s),
                for (final config in aiState.configs)
                  Padding(
                    padding: const EdgeInsets.only(bottom: XpSpacing.s),
                    child: XpSwipeAction(
                      actionLabel: '删除',
                      onAction: () => _confirmRemoveConfig(context, config),
                      child: _ConfigCard(
                        config: config,
                        isCurrent: aiState.current?.id == config.id,
                        snapshot: capNotifier.snapshotOf(config),
                        detecting: capState.detecting.contains(config.id),
                        onTap: () {
                          notifier.select(config.id);
                          // 换模型后重新检查相关能力：新配置还没有有效快照时
                          // 探测一次（识屏记账的 AI 识图按图片能力、后续语音按文本能力）。
                          if (capNotifier.snapshotOf(config) == null &&
                              config.apiKey.trim().isNotEmpty &&
                              config.model.trim().isNotEmpty) {
                            unawaited(capNotifier.detect(config));
                          }
                        },
                        onEdit: () => _edit(context, config),
                        onCapabilities: () => Navigator.of(context).push(
                          XpRoute(
                            builder: (_) =>
                                AiCapabilityPage(configId: config.id),
                          ),
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: XpSpacing.s),
                XpButton(
                  onPressed: () => _edit(context, null),
                  icon: Icons.add,
                  child: const Text('新增配置'),
                ),
                const SizedBox(height: XpSpacing.l),
                Text('功能入口', style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: XpSpacing.s),
                XpCard(
                  padding: EdgeInsets.zero,
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      XpParamRow(
                        leadingIcon: Icons.photo_camera_outlined,
                        accent: XpAccent.screenCapture,
                        label: '识屏记账',
                        subtitle: screenCaptureSubtitle,
                        onTap: () => Navigator.of(context).push(
                          XpRoute(builder: (_) => const AutoCapturePage()),
                        ),
                      ),
                      const XpParamDivider(),
                      XpParamRow(
                        leadingIcon: Icons.mic_none_outlined,
                        accent: XpAccent.ai,
                        label: '语音记账',
                        subtitle: voiceSubtitle,
                        onTap: () => Navigator.of(context).push(
                          XpRoute(builder: (_) => const VoiceSettingsPage()),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: XpSpacing.l),
                Text('隐私说明', style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: XpSpacing.xs),
                Text(
                  'API Key 仅保存在本机（浏览器本地存储），不会上传到除所配置 '
                  'AI 服务商以外的任何服务器；对话内容仅发送给你所配置的 '
                  'API 端点。能力检测只发送固定的测试请求，不含用户数据。'
                  '系统提示词内置隐私规矩，工具查询受「数据范围设置」授权约束。',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: XpSpacing.xl),
                _HelpEntry(onTap: () => _openHelp(context)),
              ],
            ),
      floatingActionButton: aiState.configs.isEmpty
          ? null
          : XpFab(
              tooltip: '新增配置',
              onPressed: () => _edit(context, null),
              icon: const Icon(Icons.add),
            ),
    );
  }

  Future<void> _edit(BuildContext context, AiConfig? existing) async {
    await Navigator.of(
      context,
    ).push(XpRoute(builder: (_) => _AiConfigEditPage(existing: existing)));
  }

  /// 打开「AI助手说明」页。
  void _openHelp(BuildContext context) {
    Navigator.of(context).push(XpRoute(builder: (_) => const AiHelpPage()));
  }

  Future<void> _confirmRemoveConfig(
    BuildContext context,
    AiConfig config,
  ) async {
    final ok = await confirmXpDialog(
      context,
      title: '删除配置',
      content: '确定删除「${config.name}」？此操作不可恢复。',
      confirmLabel: '删除',
      danger: true,
    );
    if (ok != true) return;
    final configNotifier = ref.read(aiConfigProvider.notifier);
    final capNotifier = ref.read(aiCapabilitiesProvider.notifier);
    await configNotifier.remove(config.id);
    await capNotifier.removeFor(config.id);
  }
}

/// 「AI助手说明」入口：点击跳转 AI 介绍页。
class _HelpEntry extends StatelessWidget {
  const _HelpEntry({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return XpCard(
      padding: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        leading: const XpAccentIcon(
          accent: XpAccent.help,
          icon: Icons.help_outline,
          tileSize: 36,
          iconSize: 20,
        ),
        title: const Text('AI助手说明'),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}

const List<AiCapability> _summaryCaps = [
  AiCapability.textChat,
  AiCapability.streaming,
  AiCapability.tools,
  AiCapability.vision,
];

String _shortCapLabel(AiCapability c) => switch (c) {
  AiCapability.textChat => '对话',
  AiCapability.streaming => '流式',
  AiCapability.tools => '工具',
  AiCapability.vision => '图片',
  _ => c.label,
};

Color _capabilityColor(BuildContext context, AiCapabilityState state) {
  final scheme = Theme.of(context).colorScheme;
  return switch (state) {
    AiCapabilityState.verified => XpSemanticColors.income,
    AiCapabilityState.likely => XpSemanticColors.warning,
    AiCapabilityState.unsupported => scheme.error,
    AiCapabilityState.unknown => scheme.onSurfaceVariant.withValues(alpha: 0.5),
  };
}

class _CapBadge extends StatelessWidget {
  const _CapBadge({required this.label, required this.state});

  final String label;
  final AiCapabilityState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(
            color: _capabilityColor(context, state),
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _ConfigCard extends StatelessWidget {
  const _ConfigCard({
    required this.config,
    required this.isCurrent,
    required this.snapshot,
    required this.detecting,
    required this.onTap,
    required this.onEdit,
    required this.onCapabilities,
  });

  final AiConfig config;
  final bool isCurrent;
  final AiCapabilitySnapshot? snapshot;
  final bool detecting;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onCapabilities;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return XpCard(
      padding: const EdgeInsets.fromLTRB(
        XpSpacing.l,
        XpSpacing.xl,
        XpSpacing.s,
        XpSpacing.s,
      ),
      onTap: onTap,
      child: Column(
        children: [
          Row(
            children: [
              Icon(
                isCurrent
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
                size: 20,
                color: isCurrent
                    ? theme.colorScheme.primary
                    : theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: XpSpacing.s),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            config.name,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: XpSpacing.s),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 1,
                          ),
                          decoration: ShapeDecoration(
                            color: theme.colorScheme.secondaryContainer,
                            shape: XpShape.smooth(
                              borderRadius: BorderRadius.circular(XpRadius.c),
                            ),
                          ),
                          child: Text(
                            config.protocol.label,
                            style: theme.textTheme.labelSmall,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${config.model} · ${config.baseUrl}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      'Key：${config.maskedKey}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: '编辑',
                icon: const Icon(Icons.edit_outlined, size: 20),
                onPressed: onEdit,
              ),
            ],
          ),
          const SizedBox(height: XpSpacing.xs),
          InkWell(
            borderRadius: BorderRadius.circular(XpRadius.s),
            onTap: onCapabilities,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: 10,
                      runSpacing: 4,
                      children: [
                        for (final cap in _summaryCaps)
                          _CapBadge(
                            label: _shortCapLabel(cap),
                            state:
                                snapshot?.stateOf(cap) ??
                                AiCapabilityState.unknown,
                          ),
                      ],
                    ),
                  ),
                  if (detecting)
                    const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  else
                    Icon(
                      Icons.chevron_right,
                      size: 18,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 配置编辑页（新增/编辑共用）：普通用户只填服务商/地址/Key/模型，
/// 专业参数收进「高级设置」并允许留空（自动管理）。
class _AiConfigEditPage extends ConsumerStatefulWidget {
  const _AiConfigEditPage({this.existing});

  final AiConfig? existing;

  @override
  ConsumerState<_AiConfigEditPage> createState() => _AiConfigEditPageState();
}

class _AiConfigEditPageState extends ConsumerState<_AiConfigEditPage>
    with XpPageScaffold {
  late AiProtocol _protocol;
  String? _presetId;
  bool _advanced = false;
  late TextEditingController _name;
  late TextEditingController _baseUrl;
  late TextEditingController _apiKey;
  late TextEditingController _model;
  late TextEditingController _temperature;
  late TextEditingController _maxTokens;
  late TextEditingController _topP;
  bool _testing = false;
  String? _testResult; // null=未测；'ok' 或错误信息
  bool _obscureKey = true;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _protocol = e?.protocol ?? AiProtocol.openai;
    _name = TextEditingController(text: e?.name ?? '');
    _baseUrl = TextEditingController(
      text: e?.baseUrl ?? _protocol.defaultBaseUrl,
    );
    _apiKey = TextEditingController(text: e?.apiKey ?? '');
    _model = TextEditingController(text: e?.model ?? '');
    _temperature = TextEditingController(
      text: e?.temperature?.toString() ?? '',
    );
    _maxTokens = TextEditingController(text: e?.maxTokens?.toString() ?? '');
    _topP = TextEditingController(text: e?.topP?.toString() ?? '');
    _presetId = _findPresetId(_protocol, _baseUrl.text);
  }

  String? _findPresetId(AiProtocol protocol, String baseUrl) {
    final url = baseUrl.trim();
    for (final p in kAiProviderPresets) {
      if (p.protocol == protocol && p.baseUrl == url) return p.id;
    }
    return null;
  }

  AiProviderPreset? get _selectedPreset {
    for (final p in kAiProviderPresets) {
      if (p.id == _presetId) return p;
    }
    return null;
  }

  bool get _isOpenCodeBase {
    final uri = Uri.tryParse(_baseUrl.text.trim());
    if (uri == null) return false;
    final host = uri.host.toLowerCase();
    return host == 'opencode.ai' || host.endsWith('.opencode.ai');
  }

  String? _openCodeBaseFor(AiProtocol protocol, {required bool go}) {
    final root = go
        ? 'https://opencode.ai/inference/go'
        : 'https://opencode.ai/inference';
    return switch (protocol) {
      AiProtocol.openai || AiProtocol.openaiResponses => '$root/openai/v1',
      AiProtocol.anthropic => '$root/anthropic/v1',
      AiProtocol.gemini => '$root/google/v1beta',
    };
  }

  void _onBaseUrlChanged(String value) {
    final preset = _selectedPreset;
    setState(() {
      if (preset != null && value.trim() != preset.baseUrl) {
        _presetId = null;
      }
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _baseUrl.dispose();
    _apiKey.dispose();
    _model.dispose();
    _temperature.dispose();
    _maxTokens.dispose();
    _topP.dispose();
    super.dispose();
  }

  void _applyPreset(AiProviderPreset preset) {
    setState(() {
      _presetId = preset.id;
      _protocol = preset.protocol;
      _baseUrl.text = preset.baseUrl;
      if (_name.text.trim().isEmpty) _name.text = preset.name;
    });
  }

  void _onProtocolChanged(AiProtocol next) {
    if (next == _protocol) return;
    setState(() {
      final oldDefault = _protocol.defaultBaseUrl;
      _protocol = next;
      final cur = _baseUrl.text.trim();
      final uri = Uri.tryParse(cur);
      final isOpenCode =
          uri != null &&
          (uri.host.toLowerCase() == 'opencode.ai' ||
              uri.host.toLowerCase().endsWith('.opencode.ai'));
      if (isOpenCode) {
        // OpenCode 四种协议走不同路径，换协议时自动改写为对应路径。
        final go = uri.path.contains('/go/');
        _baseUrl.text = _openCodeBaseFor(next, go: go) ?? cur;
        _presetId = go ? 'opencode-go' : null;
      } else if (cur.isEmpty || cur == oldDefault) {
        _baseUrl.text = next.defaultBaseUrl;
        _presetId = _findPresetId(_protocol, _baseUrl.text);
      } else {
        _presetId = _findPresetId(_protocol, cur);
      }
    });
  }

  String get _modelHint {
    for (final p in kAiProviderPresets) {
      if (p.id == _presetId && p.modelHint.isNotEmpty) return p.modelHint;
    }
    return _protocol.modelHint;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final selectedPreset = _selectedPreset;
    return buildXpScaffold(
      appBar: AppBar(title: Text(_isEditing ? '编辑配置' : '新增配置')),
      body: ContentWidthBox(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            XpSpacing.l,
            XpSpacing.l,
            XpSpacing.l,
            32,
          ),
          children: [
            // 服务商 + 协议
            XpCard(
              padding: const EdgeInsets.all(XpSpacing.l),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _fieldBlock(
                    context,
                    label: '服务商',
                    helper: '选择后自动填入协议与接口地址，也可以自行修改',
                    child: XpGlassMenu<AiProviderPreset?>(
                      selected: selectedPreset,
                      semanticLabel: '服务商：${selectedPreset?.name ?? '自定义'}',
                      menuSemanticLabel: '选择服务商',
                      menuWidth: 280,
                      trigger: _providerTrigger(context, selectedPreset),
                      options: [
                        for (final p in kAiProviderPresets)
                          XpMenuOption<AiProviderPreset?>(
                            value: p,
                            title: p.name,
                            subtitle: p.protocol.label,
                            leading: Icon(_presetIcon(p), size: 20),
                          ),
                        const XpMenuOption<AiProviderPreset?>(
                          value: null,
                          title: '自定义',
                          subtitle: '手动填写协议与接口地址',
                          leading: Icon(Icons.tune, size: 20),
                        ),
                      ],
                      onSelected: (preset) {
                        if (preset == null) {
                          setState(() => _presetId = null);
                        } else {
                          _applyPreset(preset);
                        }
                      },
                    ),
                  ),
                  const SizedBox(height: XpSpacing.l),
                  _fieldBlock(
                    context,
                    label: '接口协议',
                    child: XpSlidingSegmented<AiProtocol>(
                      items: [
                        for (final p in AiProtocol.values)
                          XpSegmentedItem(value: p, label: p.shortLabel),
                      ],
                      selected: _protocol,
                      onChanged: _onProtocolChanged,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: XpSpacing.l),
            // 连接信息
            XpCard(
              padding: const EdgeInsets.all(XpSpacing.l),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _fieldBlock(
                    context,
                    label: '配置名称 *',
                    child: XpTextField(
                      controller: _name,
                      textInputAction: TextInputAction.next,
                      hintText: '如：DeepSeek / 火山方舟 / Claude',
                    ),
                  ),
                  const SizedBox(height: XpSpacing.l),
                  _fieldBlock(
                    context,
                    label: 'Base URL *',
                    helper: _isOpenCodeBase
                        ? 'OpenCode 适配已生效：每次请求自动附带 x-opencode-session（同一对话内保持稳定）'
                        : '填服务商提供的接口地址，兼容网关也可以',
                    child: XpTextField(
                      controller: _baseUrl,
                      keyboardType: TextInputType.url,
                      textInputAction: TextInputAction.next,
                      onChanged: _onBaseUrlChanged,
                      hintText: _protocol.defaultBaseUrl,
                    ),
                  ),
                  const SizedBox(height: XpSpacing.l),
                  _fieldBlock(
                    context,
                    label: 'API Key *',
                    child: XpTextField(
                      controller: _apiKey,
                      obscureText: _obscureKey,
                      textInputAction: TextInputAction.next,
                      suffixIcon: IconButton(
                        tooltip: _obscureKey ? '显示 API Key' : '隐藏 API Key',
                        icon: Icon(
                          _obscureKey
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                        onPressed: () =>
                            setState(() => _obscureKey = !_obscureKey),
                      ),
                    ),
                  ),
                  const SizedBox(height: XpSpacing.l),
                  _fieldBlock(
                    context,
                    label: '模型名称 *',
                    child: XpTextField(
                      controller: _model,
                      textInputAction: TextInputAction.done,
                      hintText: _modelHint,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: XpSpacing.l),
            // 高级设置
            XpCard(
              padding: EdgeInsets.zero,
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  SwitchListTile(
                    value: _advanced,
                    onChanged: (v) => setState(() => _advanced = v),
                    secondary: const AppIcon(icon: Icons.tune),
                    title: const Text('高级设置'),
                    subtitle: const Text(
                      'Temperature / 最大输出 / Top P · 留空由软件自动管理',
                    ),
                  ),
                  XpExpandable(
                    expanded: _advanced,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        XpSpacing.l,
                        0,
                        XpSpacing.l,
                        XpSpacing.l,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: _fieldBlock(
                                  context,
                                  label: 'Temperature',
                                  child: XpTextField(
                                    controller: _temperature,
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                          decimal: true,
                                        ),
                                    hintText: '0.0 ~ 2.0',
                                  ),
                                ),
                              ),
                              const SizedBox(width: XpSpacing.m),
                              Expanded(
                                child: _fieldBlock(
                                  context,
                                  label: 'Top P',
                                  child: XpTextField(
                                    controller: _topP,
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                          decimal: true,
                                        ),
                                    hintText: '0.0 ~ 1.0',
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: XpSpacing.m),
                          _fieldBlock(
                            context,
                            label: '最大输出 tokens',
                            child: XpTextField(
                              controller: _maxTokens,
                              keyboardType: TextInputType.number,
                              hintText: '留空自动',
                            ),
                          ),
                          const SizedBox(height: XpSpacing.s),
                          Text(
                            '留空表示自动：由模型默认值决定，普通使用无需填写。',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: XpSpacing.l),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: XpSpacing.xs),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppIcon(
                    icon: Icons.info_outline,
                    size: 16,
                    color: scheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: XpSpacing.xs),
                  Expanded(
                    child: Text(
                      '保存后会向该接口发送少量固定测试请求以自动检测模型能力；'
                      'API Key 仅保存在本机。',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (_testResult != null) ...[
              const SizedBox(height: XpSpacing.m),
              _testResultBanner(context),
            ],
            const SizedBox(height: XpSpacing.l),
            Row(
              children: [
                Expanded(
                  child: XpButton(
                    onPressed: _testing ? null : _test,
                    leading: _testing
                        ? const SizedBox(
                            width: XpSpacing.l,
                            height: XpSpacing.l,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const AppIcon(icon: Icons.network_check),
                    child: Text(_testing ? '测试中…' : '测试连接'),
                  ),
                ),
                const SizedBox(width: XpSpacing.m),
                Expanded(
                  child: FilledButton(
                    onPressed: _save,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(40),
                    ),
                    child: Text(_isEditing ? '保存修改' : '保存'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _fieldBlock(
    BuildContext context, {
    required String label,
    required Widget child,
    String? helper,
  }) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          style: theme.textTheme.labelMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: XpSpacing.xs),
        child,
        if (helper != null)
          Padding(
            padding: const EdgeInsets.only(top: XpSpacing.xs),
            child: Text(
              helper,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                height: 1.35,
              ),
            ),
          ),
      ],
    );
  }

  Widget _providerTrigger(BuildContext context, AiProviderPreset? preset) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      constraints: const BoxConstraints(minHeight: 48),
      padding: const EdgeInsets.symmetric(
        horizontal: XpSpacing.m,
        vertical: XpSpacing.s,
      ),
      decoration: ShapeDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.55),
        shape: XpShape.smooth(borderRadius: BorderRadius.circular(XpRadius.c)),
      ),
      child: Row(
        children: [
          AppIcon(
            icon: preset == null ? Icons.tune : _presetIcon(preset),
            size: 18,
            color: scheme.primary,
          ),
          const SizedBox(width: XpSpacing.s),
          Expanded(
            child: Text(
              preset?.name ?? '自定义',
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Icon(Icons.expand_more, size: 20, color: scheme.onSurfaceVariant),
        ],
      ),
    );
  }

  Widget _testResultBanner(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final result = _testResult;
    if (result == null) return const SizedBox.shrink();
    final ok = result == 'ok';
    return XpCard(
      padding: const EdgeInsets.all(XpSpacing.m),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppIcon(
            icon: ok ? Icons.check_circle_outline : Icons.error_outline,
            size: 18,
            color: ok ? scheme.primary : scheme.error,
          ),
          const SizedBox(width: XpSpacing.s),
          Expanded(
            child: SelectableText(
              ok ? '连接成功' : '测试失败：$result',
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurface,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  IconData _presetIcon(AiProviderPreset p) => switch (p.id) {
    'openai' => Icons.auto_awesome_outlined,
    'openai-responses' => Icons.chat_bubble_outline,
    'anthropic' => Icons.psychology_outlined,
    'gemini' => Icons.diamond_outlined,
    'deepseek' => Icons.search_outlined,
    'ark' => Icons.cloud_outlined,
    'opencode-go' => Icons.terminal_outlined,
    _ => Icons.smart_toy_outlined,
  };
  AiConfig _collect() {
    double? parseNum(String raw) =>
        raw.trim().isEmpty ? null : double.tryParse(raw.trim());
    int? parseTok(String raw) =>
        raw.trim().isEmpty ? null : int.tryParse(raw.trim());
    return AiConfig(
      id: widget.existing?.id ?? '',
      name: _name.text.trim(),
      protocol: _protocol,
      baseUrl: _baseUrl.text.trim().isEmpty
          ? _protocol.defaultBaseUrl
          : _baseUrl.text.trim(),
      apiKey: _apiKey.text.trim(),
      model: _model.text.trim(),
      temperature: parseNum(_temperature.text),
      maxTokens: parseTok(_maxTokens.text),
      topP: parseNum(_topP.text),
      thinkingLevel: widget.existing?.thinkingLevel ?? AiThinkingLevel.off,
    );
  }

  bool _advancedValid() {
    final t = _temperature.text.trim();
    if (t.isNotEmpty) {
      final v = double.tryParse(t);
      if (v == null || v < 0 || v > 2) return false;
    }
    final p = _topP.text.trim();
    if (p.isNotEmpty) {
      final v = double.tryParse(p);
      if (v == null || v < 0 || v > 1) return false;
    }
    final m = _maxTokens.text.trim();
    if (m.isNotEmpty) {
      final v = int.tryParse(m);
      if (v == null || v < 1) return false;
    }
    return true;
  }

  Future<void> _test() async {
    final config = _collect();
    if (config.baseUrl.isEmpty ||
        config.apiKey.isEmpty ||
        config.model.isEmpty) {
      setState(() => _testResult = '请先填写 Base URL、API Key 和模型名称');
      return;
    }
    setState(() {
      _testing = true;
      _testResult = null;
    });
    final client = AiClient(config);
    try {
      await client.testConnection();
      if (mounted) setState(() => _testResult = 'ok');
    } catch (e) {
      if (mounted) {
        setState(
          () => _testResult = e.toString().replaceFirst('Exception: ', ''),
        );
      }
    } finally {
      client.dispose();
      if (mounted) setState(() => _testing = false);
    }
  }

  Future<void> _save() async {
    final config = _collect();
    if (config.name.isEmpty ||
        config.apiKey.isEmpty ||
        config.model.isEmpty ||
        config.baseUrl.isEmpty) {
      showXpSnack(context, '请完整填写名称、Base URL、API Key 和模型名称');
      return;
    }
    if (!_advancedValid()) {
      showXpSnack(
        context,
        '高级参数格式不正确（Temperature 0~2、Top P 0~1、tokens 为正整数）',
        error: true,
      );
      return;
    }
    final id = await ref.read(aiConfigProvider.notifier).upsert(config);
    final saved = config.copyWith(id: id);
    final capNotifier = ref.read(aiCapabilitiesProvider.notifier);
    unawaited(capNotifier.detect(saved));
    if (mounted) Navigator.of(context).pop();
  }
}
