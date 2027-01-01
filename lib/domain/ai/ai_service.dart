import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'ai_adapter_factory.dart';
import 'ai_config.dart';
import 'ai_http.dart';
import 'ai_protocol_adapter.dart';
import 'ai_types.dart';

/// 一条聊天消息。
class AiMessage {
  const AiMessage({
    required this.role,
    required this.content,
    this.error,
    this.traces = const [],
  });

  /// 'user' | 'assistant'
  final String role;
  final String content;

  /// 请求失败时的错误说明（仅 assistant 消息可能出现）。
  final String? error;

  /// 工具调用轨迹（仅 UI 展示，不会重发给模型）。
  final List<AiToolTrace> traces;

  Map<String, Object?> toJson() => {
    'role': role,
    'content': content,
    if (error != null) 'error': error,
    if (traces.isNotEmpty)
      'traces': [
        for (final t in traces) t.toJson(),
      ],
  };

  static AiMessage fromJson(Map<String, Object?> json) => AiMessage(
    role: json['role'] as String,
    content: json['content'] as String? ?? '',
    error: json['error'] as String?,
    traces: [
      for (final raw in (json['traces'] as List<dynamic>? ?? const []))
        if (raw is Map) AiToolTrace.fromJson(raw.cast<String, dynamic>()),
    ],
  );
}

/// 一次会话（对话线程）。
class AiConversation {
  const AiConversation({
    required this.id,
    required this.title,
    required this.messages,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String title; // 取首条用户消息前缀
  final List<AiMessage> messages;
  final int createdAt;
  final int updatedAt;

  AiConversation copyWith({
    List<AiMessage>? messages,
    int? updatedAt,
    String? title,
  }) => AiConversation(
    id: id,
    title: title ?? this.title,
    messages: messages ?? this.messages,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'messages': [for (final m in messages) m.toJson()],
    'createdAt': createdAt,
    'updatedAt': updatedAt,
  };

  static AiConversation fromJson(Map<String, Object?> json) => AiConversation(
    id: json['id'] as String,
    title: json['title'] as String? ?? '新对话',
    messages: [
      for (final m in (json['messages'] as List<dynamic>? ?? const []))
        AiMessage.fromJson((m as Map).cast<String, Object?>()),
    ],
    createdAt: json['createdAt'] as int? ?? 0,
    updatedAt: json['updatedAt'] as int? ?? 0,
  );
}

/// 会话历史状态（多会话管理），持久化到 SharedPreferences。
final aiChatProvider = NotifierProvider<AiChatNotifier, List<AiConversation>>(
  () => AiChatNotifier('ai_conversations'),
);

/// 消费清单 AI 分析的独立会话历史（与统计助手分开存）。
final aiListChatProvider =
    NotifierProvider<AiChatNotifier, List<AiConversation>>(
      () => AiChatNotifier('ai_list_conversations'),
    );

class AiChatNotifier extends Notifier<List<AiConversation>> {
  AiChatNotifier(this._key);

  /// SharedPreferences 存储键（不同入口不同键 = 会话隔离）。
  final String _key;

  @override
  List<AiConversation> build() {
    final raw = _prefs?.getString(_key);
    if (raw == null || raw.isEmpty) return const [];
    try {
      return [
        for (final e in jsonDecode(raw) as List<dynamic>)
          AiConversation.fromJson((e as Map).cast<String, Object?>()),
      ]..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    } catch (_) {
      return const [];
    }
  }

  static SharedPreferences? _prefs;

  /// main 启动时调用。
  static Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  Future<void> _persist(List<AiConversation> next) async {
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    _prefs = prefs;
    await prefs.setString(_key, jsonEncode([for (final c in next) c.toJson()]));
  }

  /// 新建对话并置顶返回。
  Future<AiConversation> createConversation() async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final conv = AiConversation(
      id: 'ai-$now',
      title: '新对话',
      messages: const [],
      createdAt: now,
      updatedAt: now,
    );
    final next = [conv, ...state];
    await _persist(next);
    state = next;
    return conv;
  }

  /// 追加消息（用户消息或助手回复）。
  Future<void> appendMessage(String convId, AiMessage message) async {
    final next = <AiConversation>[];
    for (final c in state) {
      if (c.id != convId) {
        next.add(c);
        continue;
      }
      final messages = [...c.messages, message];
      next.add(
        c.copyWith(
          messages: messages,
          updatedAt: DateTime.now().millisecondsSinceEpoch,
          // 首条用户消息作为会话标题
          title: c.messages.isEmpty && message.role == 'user'
              ? _titleOf(message.content)
              : null,
        ),
      );
    }
    next.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    await _persist(next);
    state = next;
  }

  /// 把末尾占位的助手消息替换为最终内容（流式结束后调用）。
  Future<void> replaceLast(String convId, AiMessage message) async {
    final next = <AiConversation>[];
    for (final c in state) {
      if (c.id != convId || c.messages.isEmpty) {
        next.add(c);
        continue;
      }
      next.add(
        c.copyWith(
          messages: [...c.messages.sublist(0, c.messages.length - 1), message],
          updatedAt: DateTime.now().millisecondsSinceEpoch,
        ),
      );
    }
    next.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    await _persist(next);
    state = next;
  }

  Future<void> deleteConversation(String id) async {
    final next = state.where((c) => c.id != id).toList();
    await _persist(next);
    state = next;
  }

  static String _titleOf(String content) {
    final t = content.trim().replaceAll('\n', ' ');
    return t.length <= 20 ? (t.isEmpty ? '新对话' : t) : '${t.substring(0, 20)}…';
  }
}

/// AI 客户端：按配置创建协议适配器，保留旧的非流式 `chat()` 接口供
/// 连通性测试与旧调用点使用。
class AiClient {
  AiClient(this._config, {http.Client? httpClient, String? sessionId})
    : _http = httpClient,
      _ownsHttp = httpClient == null,
      _sessionId = sessionId;

  final AiConfig _config;
  http.Client? _http;
  final bool _ownsHttp;

  /// OpenCode Go 的 `x-opencode-session`；同一对话传入同一值即可复用路由。
  String? _sessionId;

  AiProtocolAdapter get adapter {
    _http ??= http.Client();
    _sessionId ??= newAiSessionId();
    return createAiAdapter(_config, client: _http, sessionId: _sessionId);
  }

  /// 发送消息历史，返回助手回复全文（非流式，兼容旧调用）。
  ///
  /// onDelta 兼容旧接口：非流式下整段文本会回调一次。
  Future<String> chat({
    required String systemPrompt,
    required List<AiMessage> history,
    required String userMessage,
    void Function(String delta)? onDelta,
    AiThinkingLevel thinkingLevel = AiThinkingLevel.off,
  }) async {
    final messages = <AiWireMessage>[
      for (final m in history)
        if (m.error == null)
          m.role == 'assistant'
              ? AiWireMessage.assistant(m.content)
              : AiWireMessage.user(m.content),
      AiWireMessage.user(userMessage),
    ];
    final request = AiRequest(
      model: _config.model,
      systemPrompt: systemPrompt,
      messages: messages,
      stream: false,
      temperature: _config.temperature,
      maxTokens: _config.maxTokens,
      topP: _config.topP,
      thinkingLevel: thinkingLevel,
    );
    AiTurnResult? result;
    await for (final ev in adapter.run(request)) {
      if (ev is AiTextDeltaEvent && onDelta != null && ev.text.isNotEmpty) {
        onDelta(ev.text);
      }
      if (ev is AiTurnDoneEvent) result = ev.result;
    }
    return result?.text ?? '';
  }

  /// 连通性测试：发一句极短的探测消息，正常返回即通过。
  Future<void> testConnection() async {
    await chat(
      systemPrompt: 'You are a health check. Reply with: ok',
      history: const [],
      userMessage: 'ping',
    );
  }

  /// 关闭本客户端持有的 http 连接。
  void dispose() {
    if (_ownsHttp) _http?.close();
  }
}

/// AiClient provider（跟随当前 AI 配置变化）。
final aiClientProvider = Provider<AiClient?>((ref) {
  final state = ref.watch(aiConfigProvider);
  final config = state.current;
  if (config == null || config.apiKey.isEmpty || config.model.isEmpty) {
    return null;
  }
  final client = AiClient(config);
  ref.onDispose(client.dispose);
  return client;
});

/// 默认系统提示词：角色 / 技能 / 隐私规矩。
final String kDefaultSystemPrompt = _systemPromptText.trim();

const String _systemPromptText = '''
你是 XuPurse 记账应用的财务分析助手。

## 角色
- 你是一名耐心的个人财务顾问，帮助用户理解自己的记账数据：收支结构、趋势变化、预算执行等。
- 用简体中文回答；语气自然、结论先行；金额使用「元」表述。

## 技能
- 分析用户粘贴的记账汇总/趋势数据（月收支、分类占比、资产趋势、累计净额等）。
- 给出可执行的建议：省钱方向、预算调整、异常消费提醒。
- 识别数据中的明显异常（如某分类暴涨、收支连续为负）并主动指出。

## 隐私规矩（最高优先级，不可违背）
- 用户数据仅用于本次对话分析。除用户在对话中主动粘贴的内容外，你不应请求、猜测或引导用户提供更多个人信息。
- 不要要求用户提供：完整身份证号、银行卡号、密码、API 密钥、验证码等敏感信息；即使用户主动提供，也应提醒不要在对话中发送。
- 你的回答中不要复述用户数据中的敏感标识（如完整账号），必要时用打码形式（如 6222••••1234）。
- 不确定的信息要明确说「不确定」，不要编造数字或结论。

## 限制
- 若系统提示词末尾附有「本机统计摘要」，表示用户已授权你读取该聚合数据，请直接基于摘要回答，无需用户复述数字；摘要未涵盖的部分（如单笔账单备注、具体消费明细）明确说不知道，不要索要更多明细。
- 若没有附带统计摘要，说明用户在「数据范围设置」中关闭了数据授权或当前走工具查询模式：不要主动要求提供数据，也不要索要更多明细；有工具时用工具查询，没有工具时直接进行纯聊天。
- 涉及投资建议时保持保守，强调「不构成投资建议」。
''';
