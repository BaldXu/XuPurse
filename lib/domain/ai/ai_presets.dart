import 'ai_config.dart';

/// 常见服务商预设：只预填协议与 Base URL（模型名与 Key 仍由用户填写，
/// 避免写死过时的模型列表）。用户随时可以改成任意兼容网关。
class AiProviderPreset {
  const AiProviderPreset({
    required this.id,
    required this.name,
    required this.protocol,
    required this.baseUrl,
    this.modelHint = '',
  });

  final String id;
  final String name;
  final AiProtocol protocol;
  final String baseUrl;
  final String modelHint;
}

const List<AiProviderPreset> kAiProviderPresets = [
  AiProviderPreset(
    id: 'openai',
    name: 'OpenAI',
    protocol: AiProtocol.openai,
    baseUrl: 'https://api.openai.com/v1',
    modelHint: 'gpt-4o-mini',
  ),
  AiProviderPreset(
    id: 'openai-responses',
    name: 'OpenAI Responses',
    protocol: AiProtocol.openaiResponses,
    baseUrl: 'https://api.openai.com/v1',
    modelHint: 'gpt-4o-mini',
  ),
  AiProviderPreset(
    id: 'anthropic',
    name: 'Anthropic',
    protocol: AiProtocol.anthropic,
    baseUrl: 'https://api.anthropic.com/v1',
    modelHint: 'claude-sonnet-4-5',
  ),
  AiProviderPreset(
    id: 'gemini',
    name: 'Google Gemini',
    protocol: AiProtocol.gemini,
    baseUrl: 'https://generativelanguage.googleapis.com/v1beta',
    modelHint: 'gemini-2.5-flash',
  ),
  AiProviderPreset(
    id: 'deepseek',
    name: 'DeepSeek',
    protocol: AiProtocol.openai,
    baseUrl: 'https://api.deepseek.com/v1',
    modelHint: 'deepseek-chat',
  ),
  AiProviderPreset(
    id: 'ark',
    name: '火山方舟',
    protocol: AiProtocol.openai,
    baseUrl: 'https://ark.cn-beijing.volces.com/api/v3',
    modelHint: '填入推理接入点 ID 或模型名',
  ),
  AiProviderPreset(
    id: 'opencode-go',
    name: 'OpenCode Go',
    protocol: AiProtocol.openai,
    baseUrl: 'https://opencode.ai/inference/go/openai/v1',
    modelHint: '如 deepseek-v4.1-flash / kimi-k3',
  ),
];
