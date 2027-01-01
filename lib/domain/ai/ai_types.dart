import 'dart:convert';

/// AI 请求用量（部分服务商可能不返回）。
class AiUsage {
  const AiUsage({this.inputTokens, this.outputTokens, this.thinkingTokens});

  final int? inputTokens;
  final int? outputTokens;
  final int? thinkingTokens;

  Map<String, Object?> toJson() => {
    if (inputTokens != null) 'inputTokens': inputTokens,
    if (outputTokens != null) 'outputTokens': outputTokens,
    if (thinkingTokens != null) 'thinkingTokens': thinkingTokens,
  };
}

/// 思考强度档位：关闭 / 低 / 中 / 高。
///
/// 不同协议映射不同：
/// - OpenAI Chat 兼容：`reasoning_effort`（火山/DeepSeek 官方走 `thinking.enabled`）
/// - OpenAI Responses：`reasoning.effort`
/// - Anthropic：`thinking.budget_tokens`
/// - Gemini：`generationConfig.thinkingConfig.thinkingBudget`
enum AiThinkingLevel {
  off('关闭', 0),
  low('低', 1),
  medium('中', 2),
  high('高', 3);

  const AiThinkingLevel(this.label, this.rank);

  final String label;
  final int rank;

  bool get enabled => this != off;

  static AiThinkingLevel fromName(String? name) => values.firstWhere(
    (e) => e.name == name,
    orElse: () => AiThinkingLevel.off,
  );
}

/// 一条工具调用（模型产出）。
class AiToolCall {
  const AiToolCall({
    required this.id,
    required this.name,
    required this.arguments,
  });

  final String id;
  final String name;
  final Map<String, dynamic> arguments;

  String get argumentsJson => jsonEncode(arguments);
}

/// 提供给模型的工具定义。
class AiToolDefinition {
  const AiToolDefinition({
    required this.name,
    required this.description,
    required this.parameters,
    this.readOnly = true,
  });

  final String name;
  final String description;

  /// 通用 JSON Schema 子集（object/string/integer/number/boolean/array、enum、
  /// required、additionalProperties、minimum/maximum、minItems/maxItems）。
  final Map<String, dynamic> parameters;
  final bool readOnly;

  AiToolDefinition copyWith({Map<String, dynamic>? parameters}) =>
      AiToolDefinition(
        name: name,
        description: description,
        parameters: parameters ?? this.parameters,
        readOnly: readOnly,
      );
}

/// 工具调用策略（各协议映射不同字段）。
enum AiToolChoice { auto, required, none }

/// 探针用媒体附件（图片 / 文件），不进入业务聊天。
class AiMediaAttachment {
  const AiMediaAttachment({
    required this.kind,
    required this.mimeType,
    required this.bytes,
    this.filename,
  });

  /// 'image' | 'file'
  final String kind;
  final String mimeType;
  final List<int> bytes;
  final String? filename;
}

/// 中立请求：各协议适配器把它翻译成具体请求体。
class AiRequest {
  const AiRequest({
    required this.model,
    required this.systemPrompt,
    required this.messages,
    this.tools = const [],
    this.toolChoice = AiToolChoice.auto,
    this.stream = true,
    this.temperature,
    this.maxTokens,
    this.topP,
    this.thinkingLevel = AiThinkingLevel.off,
    this.jsonMode = false,
    this.attachment,
    this.timeout = const Duration(seconds: 60),
  });

  final String model;
  final String systemPrompt;
  final List<AiWireMessage> messages;
  final List<AiToolDefinition> tools;
  final AiToolChoice toolChoice;
  final bool stream;
  final double? temperature;
  final int? maxTokens;
  final double? topP;
  final AiThinkingLevel thinkingLevel;
  final bool jsonMode;
  final AiMediaAttachment? attachment;
  final Duration timeout;

  bool get enableThinking => thinkingLevel.enabled;
}

/// 中立消息：user / assistant / tool。
class AiWireMessage {
  const AiWireMessage({
    required this.role,
    this.content = '',
    this.toolCalls = const [],
    this.toolCallId,
    this.toolName,
    this.isError = false,
  });

  final String role;
  final String content;
  final List<AiToolCall> toolCalls;
  final String? toolCallId;
  final String? toolName;
  final bool isError;

  factory AiWireMessage.user(String text) =>
      AiWireMessage(role: 'user', content: text);

  factory AiWireMessage.assistant(
    String text, {
    List<AiToolCall> toolCalls = const [],
  }) => AiWireMessage(role: 'assistant', content: text, toolCalls: toolCalls);

  factory AiWireMessage.toolResult({
    required String toolCallId,
    String? toolName,
    required String content,
    bool isError = false,
  }) => AiWireMessage(
    role: 'tool',
    content: content,
    toolCallId: toolCallId,
    toolName: toolName,
    isError: isError,
  );
}

/// 一轮模型回复的结果。
class AiTurnResult {
  const AiTurnResult({
    this.text = '',
    this.thinking = '',
    this.toolCalls = const [],
    this.finishReason,
    this.usage,
    this.streamed = false,
  });

  final String text;
  final String thinking;
  final List<AiToolCall> toolCalls;
  final String? finishReason;
  final AiUsage? usage;

  /// 是否真正通过 SSE 增量收到（用于能力检测区分「服务端忽略了 stream」）。
  final bool streamed;
}

sealed class AiStreamEvent {
  const AiStreamEvent();
}

class AiTextDeltaEvent extends AiStreamEvent {
  const AiTextDeltaEvent(this.text);

  final String text;
}

class AiThinkingDeltaEvent extends AiStreamEvent {
  const AiThinkingDeltaEvent(this.text);

  final String text;
}

/// 唯一终态事件：携带累加后的完整文本、思考、工具调用。
class AiTurnDoneEvent extends AiStreamEvent {
  const AiTurnDoneEvent(this.result);

  final AiTurnResult result;
}

enum AiApiErrorKind {
  auth,
  rateLimit,
  server,
  network,
  timeout,
  unsupportedFeature,
  invalidRequest,
  unknown,
}

class AiApiException implements Exception {
  const AiApiException(
    this.message, {
    this.statusCode,
    this.kind = AiApiErrorKind.unknown,
    this.code,
    this.body,
  });

  final String message;
  final int? statusCode;
  final AiApiErrorKind kind;
  final String? code;
  final String? body;

  bool get isUnsupportedFeature => kind == AiApiErrorKind.unsupportedFeature;

  @override
  String toString() => message;
}

/// 工具轨迹：持久化到会话仅供 UI 展示，不重发给模型。
class AiToolTrace {
  const AiToolTrace({
    required this.name,
    required this.label,
    required this.arguments,
    required this.status,
    required this.summary,
    this.error,
    this.resultPreview,
    this.durationMs,
  });

  /// 工具名（如 query_bills）。
  final String name;

  /// 面向用户的中文动作名（如 查询账单）。
  final String label;

  final Map<String, dynamic> arguments;

  /// running / ok / error
  final String status;
  final String summary;
  final String? error;
  final String? resultPreview;
  final int? durationMs;

  bool get running => status == 'running';
  bool get ok => status == 'ok';

  AiToolTrace copyWith({
    String? status,
    String? summary,
    String? error,
    String? resultPreview,
    int? durationMs,
  }) => AiToolTrace(
    name: name,
    label: label,
    arguments: arguments,
    status: status ?? this.status,
    summary: summary ?? this.summary,
    error: error ?? this.error,
    resultPreview: resultPreview ?? this.resultPreview,
    durationMs: durationMs ?? this.durationMs,
  );

  Map<String, Object?> toJson() => {
    'name': name,
    'label': label,
    'arguments': arguments,
    'status': status,
    'summary': summary,
    if (error != null) 'error': error,
    if (resultPreview != null) 'resultPreview': resultPreview,
    if (durationMs != null) 'durationMs': durationMs,
  };

  static AiToolTrace fromJson(Map<String, dynamic> json) => AiToolTrace(
    name: json['name'] as String? ?? '',
    label: json['label'] as String? ?? '',
    arguments: (json['arguments'] as Map?)?.cast<String, dynamic>() ?? const {},
    status: json['status'] as String? ?? 'ok',
    summary: json['summary'] as String? ?? '',
    error: json['error'] as String?,
    resultPreview: json['resultPreview'] as String?,
    durationMs: (json['durationMs'] as num?)?.toInt(),
  );
}
