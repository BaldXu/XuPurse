/// 语音记账的 AI 前置门槛：已配置可用的 AI 模型，且能力检测确认支持
/// 「文本理解 + 结构化输出」。本地 ASR 模型是否安装是另一道独立门槛。
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/ai/ai_capability.dart';
import '../domain/ai/ai_config.dart';

const String kVoiceAiLockedMessage = '需要先配置可用的 AI 模型（支持文本理解与结构化输出）';

bool _capOk(AiCapabilityState s) =>
    s == AiCapabilityState.verified || s == AiCapabilityState.likely;

bool _readyOf(AiState state, AiCapabilityState text, AiCapabilityState json) {
  final config = state.current;
  if (!state.isConfigured || config == null) return false;
  return _capOk(text) && _capOk(json);
}

/// build 内用（watch：随配置 / 能力检测结果刷新）。
bool voiceBookkeepingAiReady(WidgetRef ref) {
  final state = ref.watch(aiConfigProvider);
  ref.watch(aiCapabilitiesProvider);
  final config = state.current;
  if (config == null) return false;
  final caps = ref.read(aiCapabilitiesProvider.notifier);
  return _readyOf(
    state,
    caps.stateOf(config, AiCapability.textChat),
    caps.stateOf(config, AiCapability.jsonOutput),
  );
}

/// 回调 / 异步流程里用（read：不建立订阅）。
bool voiceBookkeepingAiReadyRead(WidgetRef ref) {
  final state = ref.read(aiConfigProvider);
  final config = state.current;
  if (config == null) return false;
  final caps = ref.read(aiCapabilitiesProvider.notifier);
  return _readyOf(
    state,
    caps.stateOf(config, AiCapability.textChat),
    caps.stateOf(config, AiCapability.jsonOutput),
  );
}
