import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'ai_config.dart';
import 'ai_http.dart';
import 'ai_protocol_adapter.dart';
import 'ai_types.dart';

/// OpenAI 兼容协议（Chat Completions）：`{base}/chat/completions`。
class OpenAiChatAdapter extends AiProtocolAdapter {
  OpenAiChatAdapter(this._config, this._client, {String? sessionId})
    : _sessionId = sessionId ?? newAiSessionId();

  final AiConfig _config;
  final http.Client _client;
  final String _sessionId;
  int _seq = 0;

  @override
  bool get supportsThinkingParam => true;

  @override
  bool get supportsFileInput => false;

  @override
  bool get supportsNativeJsonMode => true;

  @override
  bool get supportsTools => true;

  @override
  Stream<AiStreamEvent> run(AiRequest request) async* {
    final resp = await sendAiPost(
      _client,
      joinAiUrl(_config.baseUrl, '/chat/completions'),
      {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer ${_config.apiKey}',
        ...openCodeRequestHeaders(_config.baseUrl, _sessionId),
        if (request.stream) 'Accept': 'text/event-stream',
      },
      _buildBody(request),
      request.timeout,
    );
    if (resp.statusCode != 200) {
      final text = await readAiBody(resp, request.timeout);
      throw aiApiExceptionFromResponse(resp.statusCode, text);
    }
    final contentType = (resp.headers['content-type'] ?? '').toLowerCase();
    final isSse = request.stream &&
        contentType.contains('text/event-stream');
    if (!isSse) {
      final text = await readAiBody(resp, request.timeout);
      final json = decodeJsonMap(text);
      if (json == null) {
        throw const AiApiException(
          'AI 返回内容无法解析',
          kind: AiApiErrorKind.invalidRequest,
        );
      }
      final result = _parseFull(json);
      if (result.text.isNotEmpty) yield AiTextDeltaEvent(result.text);
      yield AiTurnDoneEvent(result);
      return;
    }
    yield* _readSse(resp, request.timeout);
  }

  Map<String, dynamic> _buildBody(AiRequest r) {
    final messages = <Map<String, dynamic>>[];
    if (r.systemPrompt.trim().isNotEmpty) {
      messages.add({'role': 'system', 'content': r.systemPrompt});
    }
    for (var i = 0; i < r.messages.length; i++) {
      final m = r.messages[i];
      final isLast = i == r.messages.length - 1;
      if (m.role == 'user') {
        final att = isLast ? r.attachment : null;
        if (att != null && att.kind == 'image') {
          messages.add({
            'role': 'user',
            'content': [
              {'type': 'text', 'text': m.content},
              {
                'type': 'image_url',
                'image_url': {
                  'url':
                      'data:${att.mimeType};base64,${base64Encode(att.bytes)}',
                },
              },
            ],
          });
        } else {
          messages.add({'role': 'user', 'content': m.content});
        }
      } else if (m.role == 'assistant') {
        if (m.toolCalls.isNotEmpty) {
          messages.add({
            'role': 'assistant',
            'content': m.content.isEmpty ? null : m.content,
            'tool_calls': [
              for (final c in m.toolCalls)
                {
                  'id': c.id,
                  'type': 'function',
                  'function': {'name': c.name, 'arguments': c.argumentsJson},
                },
            ],
          });
        } else {
          messages.add({'role': 'assistant', 'content': m.content});
        }
      } else if (m.role == 'tool') {
        messages.add({
          'role': 'tool',
          'tool_call_id': m.toolCallId ?? '',
          'content': m.content,
        });
      }
    }
    return {
      'model': r.model,
      'messages': messages,
      if (r.stream) 'stream': true,
      if (_temp(r) != null) 'temperature': _temp(r),
      if (r.maxTokens != null) 'max_tokens': r.maxTokens,
      if (!r.thinkingLevel.enabled && r.topP != null) 'top_p': r.topP,
      if (r.tools.isNotEmpty)
        'tools': [
          for (final t in r.tools)
            {
              'type': 'function',
              'function': {
                'name': t.name,
                'description': t.description,
                'parameters': t.parameters,
              },
            },
        ],
      if (r.tools.isNotEmpty && r.toolChoice != AiToolChoice.auto)
        'tool_choice': r.toolChoice == AiToolChoice.required
            ? 'required'
            : 'none',
      if (r.jsonMode) 'response_format': {'type': 'json_object'},
      ..._thinkingPayload(r),
    };
  }

  /// 思考强度参数：火山方舟 / DeepSeek 官方用 thinking 开关；其余 OpenAI
  /// 兼容端点用标准 reasoning_effort（low/medium/high）。
  Map<String, dynamic> _thinkingPayload(AiRequest r) {
    if (!r.thinkingLevel.enabled) return const {};
    final host = Uri.tryParse(_config.baseUrl.trim())?.host.toLowerCase() ?? '';
    if (host.contains('volces.com') || host.contains('deepseek.com')) {
      return {
        'thinking': {'type': 'enabled'},
      };
    }
    return {'reasoning_effort': r.thinkingLevel.name};
  }

  double? _temp(AiRequest r) {
    // 思考模式下不传 temperature（不兼容的网关会直接拒绝）。
    return r.thinkingLevel.enabled ? null : r.temperature;
  }

  Stream<AiStreamEvent> _readSse(
    http.StreamedResponse resp,
    Duration timeout,
  ) async* {
    final buf = <int, _OpenAiToolAcc>{};
    final text = StringBuffer();
    final thinking = StringBuffer();
    String? finish;
    AiUsage? usage;
    try {
      await for (final frame in parseSse(resp.stream).timeout(timeout)) {
        final data = frame.data.trim();
        if (data.isEmpty) continue;
        if (data == '[DONE]') break;
        final json = decodeJsonMap(data);
        if (json == null) continue;
        if (json['error'] != null) {
          throw aiApiExceptionFromMessage(
            extractAiErrorMessage(jsonEncode(json)),
          );
        }
        usage = _usageFrom(json['usage']) ?? usage;
        final choices = json['choices'];
        if (choices is! List || choices.isEmpty) continue;
        final choice = choices.first;
        if (choice is! Map) continue;
        final delta = choice['delta'];
        if (delta is Map) {
          final c = delta['content'];
          if (c is String && c.isNotEmpty) {
            text.write(c);
            yield AiTextDeltaEvent(c);
          }
          final rc = delta['reasoning_content'] ?? delta['reasoning'];
          if (rc is String && rc.isNotEmpty) {
            thinking.write(rc);
            yield AiThinkingDeltaEvent(rc);
          }
          final tcs = delta['tool_calls'];
          if (tcs is List) {
            for (var j = 0; j < tcs.length; j++) {
              final raw = tcs[j];
              if (raw is! Map) continue;
              final idx = (raw['index'] as num?)?.toInt() ?? j;
              final acc = buf.putIfAbsent(idx, _OpenAiToolAcc.new);
              final id = raw['id'];
              if (id is String && id.isNotEmpty && acc.id.isEmpty) acc.id = id;
              final fn = raw['function'];
              if (fn is Map) {
                final name = fn['name'];
                if (name is String && name.isNotEmpty && acc.name.isEmpty) {
                  acc.name = name;
                }
                final args = fn['arguments'];
                if (args is String) acc.args.write(args);
              }
            }
          }
        }
        final f = choice['finish_reason'];
        if (f is String) finish = f;
      }
    } on TimeoutException {
      throw const AiApiException('流式响应超时', kind: AiApiErrorKind.timeout);
    }
    yield AiTurnDoneEvent(
      AiTurnResult(
        text: text.toString(),
        thinking: thinking.toString(),
        toolCalls: _finishCalls(buf),
        finishReason: finish,
        usage: usage,
        streamed: true,
      ),
    );
  }

  List<AiToolCall> _finishCalls(Map<int, _OpenAiToolAcc> buf) {
    final keys = buf.keys.toList()..sort();
    final out = <AiToolCall>[];
    for (final k in keys) {
      final acc = buf[k]!;
      if (acc.name.isEmpty) continue;
      out.add(
        AiToolCall(
          id: acc.id.isEmpty ? 'call_${_seq++}' : acc.id,
          name: acc.name,
          arguments: _parseArgs(acc.args.toString()),
        ),
      );
    }
    return out;
  }

  AiTurnResult _parseFull(Map<String, dynamic> json) {
    final choices = json['choices'];
    var text = '';
    var calls = const <AiToolCall>[];
    String? finish;
    if (choices is List && choices.isNotEmpty) {
      final choice = choices.first;
      if (choice is Map) {
        finish = choice['finish_reason'] as String?;
        final msg = choice['message'];
        if (msg is Map) {
          text = (msg['content'] as String?) ?? '';
          final rawCalls = msg['tool_calls'];
          if (rawCalls is List) {
            calls = [
              for (final raw in rawCalls)
                if (raw is Map && raw['function'] is Map)
                  AiToolCall(
                    id: raw['id'] as String? ?? 'call_${_seq++}',
                    name: raw['function']['name'] as String? ?? '',
                    arguments: _parseArgs(
                      raw['function']['arguments'] is String
                          ? raw['function']['arguments'] as String
                          : jsonEncode(raw['function']['arguments']),
                    ),
                  ),
            ];
          }
        }
      }
    }
    return AiTurnResult(
      text: text,
      toolCalls: calls,
      finishReason: finish,
      usage: _usageFrom(json['usage']),
      streamed: false,
    );
  }

  AiUsage? _usageFrom(dynamic raw) {
    if (raw is! Map) return null;
    final details = raw['completion_tokens_details'];
    return AiUsage(
      inputTokens: (raw['prompt_tokens'] as num?)?.toInt(),
      outputTokens: (raw['completion_tokens'] as num?)?.toInt(),
      thinkingTokens: details is Map
          ? (details['reasoning_tokens'] as num?)?.toInt()
          : null,
    );
  }

  Map<String, dynamic> _parseArgs(String raw) {
    final t = raw.trim();
    if (t.isEmpty) return {};
    try {
      final v = jsonDecode(t);
      if (v is Map) return v.cast<String, dynamic>();
    } catch (_) {
      // 保留原始内容，交给工具参数校验给出明确错误。
    }
    return {'_raw_arguments': raw};
  }
}

class _OpenAiToolAcc {
  String id = '';
  String name = '';
  final StringBuffer args = StringBuffer();
}
