import 'package:http/http.dart' as http;

import 'ai_config.dart';
import 'ai_protocol_adapter.dart';
import 'anthropic_adapter.dart';
import 'gemini_adapter.dart';
import 'openai_chat_adapter.dart';
import 'openai_responses_adapter.dart';

/// 按配置创建协议适配器。`client` 可由调用方注入（测试/取消时共用）；
/// `sessionId` 用于 OpenCode Go 要求、同一对话内保持稳定的
/// `x-opencode-session` 头，省略时由适配器自生成一个。
AiProtocolAdapter createAiAdapter(
  AiConfig config, {
  http.Client? client,
  String? sessionId,
}) {
  final c = client ?? http.Client();
  return switch (config.protocol) {
    AiProtocol.openai => OpenAiChatAdapter(config, c, sessionId: sessionId),
    AiProtocol.anthropic => AnthropicAdapter(config, c, sessionId: sessionId),
    AiProtocol.openaiResponses => OpenAiResponsesAdapter(
      config,
      c,
      sessionId: sessionId,
    ),
    AiProtocol.gemini => GeminiAdapter(config, c, sessionId: sessionId),
  };
}
