import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'ai_config.dart';
import 'ai_http.dart';
import 'ai_protocol_adapter.dart';
import 'ai_types.dart';

/// Anthropic Messages 协议：`{base}/messages`。
class AnthropicAdapter extends AiProtocolAdapter {
  AnthropicAdapter(this._config, this._client, {String? sessionId})
    : _sessionId = sessionId ?? newAiSessionId();

  final AiConfig _config;
  final http.Client _client;
  final String _sessionId;
  int _seq = 0;

  @override
  bool get supportsThinkingParam => true;

  @override
  bool get supportsFileInput => true;

  @override
  bool get supportsNativeJsonMode => false;

  @override
  bool get supportsTools => true;

  @override
  Stream<AiStreamEvent> run(AiRequest request) async* {
    final resp = await sendAiPost(
      _client,
      joinAiUrl(_config.baseUrl, '/messages'),
      {
        'Content-Type': 'application/json',
        'x-api-key': _config.apiKey,
        'anthropic-version': '2023-06-01',
        'anthropic-dangerous-direct-browser-access': 'true',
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
    final budget = switch (r.thinkingLevel) {
      AiThinkingLevel.off => 0,
      AiThinkingLevel.low => 1024,
      AiThinkingLevel.medium => 2048,
      AiThinkingLevel.high => 4096,
    };
    final thinkingEnabled = budget > 0;
    var maxTokens = r.maxTokens ?? (thinkingEnabled ? budget + 4096 : 4096);
    // thinking 要求 max_tokens 严格大于 budget_tokens，并给回答留出空间。
    if (thinkingEnabled && maxTokens <= budget + 1024) {
      maxTokens = budget + 2048;
    }
    return {
      'model': r.model,
      'max_tokens': maxTokens,
      if (r.systemPrompt.trim().isNotEmpty) 'system': r.systemPrompt,
      'messages': _messages(r),
      if (r.stream) 'stream': true,
      // 思考模式下 temperature / top_p 与 thinking 冲突，不发送。
      if (!thinkingEnabled && r.temperature != null)
        'temperature': r.temperature,
      if (!thinkingEnabled && r.topP != null) 'top_p': r.topP,
      if (r.tools.isNotEmpty)
        'tools': [
          for (final t in r.tools)
            {
              'name': t.name,
              'description': t.description,
              'input_schema': t.parameters,
            },
        ],
      if (r.tools.isNotEmpty && r.toolChoice != AiToolChoice.auto)
        'tool_choice': r.toolChoice == AiToolChoice.required
            ? {'type': 'any'}
            : {'type': 'none'},
      if (thinkingEnabled)
        'thinking': {'type': 'enabled', 'budget_tokens': budget},
    };
  }

  List<Map<String, dynamic>> _messages(AiRequest r) {
    final out = <Map<String, dynamic>>[];
    void add(String role, List<Map<String, dynamic>> blocks) {
      if (blocks.isEmpty) return;
      if (out.isNotEmpty && out.last['role'] == role) {
        (out.last['content'] as List).addAll(blocks);
      } else {
        out.add({'role': role, 'content': blocks});
      }
    }

    for (var i = 0; i < r.messages.length; i++) {
      final m = r.messages[i];
      final isLast = i == r.messages.length - 1;
      if (m.role == 'user') {
        final blocks = <Map<String, dynamic>>[
          {'type': 'text', 'text': m.content},
        ];
        final att = isLast ? r.attachment : null;
        if (att != null) {
          if (att.kind == 'image') {
            blocks.add({
              'type': 'image',
              'source': {
                'type': 'base64',
                'media_type': att.mimeType,
                'data': base64Encode(att.bytes),
              },
            });
          } else if (att.kind == 'file') {
            blocks.add({
              'type': 'document',
              'source': {
                'type': 'text',
                'media_type': 'text/plain',
                'data': utf8.decode(att.bytes, allowMalformed: true),
              },
              if (att.filename != null) 'title': att.filename,
            });
          }
        }
        add('user', blocks);
      } else if (m.role == 'assistant') {
        final blocks = <Map<String, dynamic>>[];
        if (m.content.isNotEmpty) {
          blocks.add({'type': 'text', 'text': m.content});
        }
        for (final c in m.toolCalls) {
          blocks.add({
            'type': 'tool_use',
            'id': c.id,
            'name': c.name,
            'input': c.arguments,
          });
        }
        add('assistant', blocks);
      } else if (m.role == 'tool') {
        add('user', [
          {
            'type': 'tool_result',
            'tool_use_id': m.toolCallId ?? '',
            'content': m.content,
            if (m.isError) 'is_error': true,
          },
        ]);
      }
    }
    return out;
  }

  Stream<AiStreamEvent> _readSse(
    http.StreamedResponse resp,
    Duration timeout,
  ) async* {
    final tools = <int, _AnthropicToolAcc>{};
    final text = StringBuffer();
    final thinking = StringBuffer();
    String? finish;
    int? inputTokens;
    int? outputTokens;
    try {
      await for (final frame in parseSse(resp.stream).timeout(timeout)) {
        final data = frame.data.trim();
        if (data.isEmpty) continue;
        final json = decodeJsonMap(data);
        if (json == null) continue;
        final type = frame.event ?? (json['type'] as String? ?? '');
        if (type == 'error' || json['error'] != null) {
          throw aiApiExceptionFromMessage(
            extractAiErrorMessage(jsonEncode(json)),
          );
        }
        if (type == 'message_start') {
          final msg = json['message'];
          if (msg is Map && msg['usage'] is Map) {
            inputTokens =
                (msg['usage']['input_tokens'] as num?)?.toInt() ?? inputTokens;
          }
        } else if (type == 'content_block_start') {
          final idx = (json['index'] as num?)?.toInt() ?? 0;
          final cb = json['content_block'];
          if (cb is Map) {
            final t = cb['type'];
            if (t == 'tool_use') {
              tools[idx] = _AnthropicToolAcc(
                id: cb['id'] as String? ?? '',
                name: cb['name'] as String? ?? '',
              );
            } else if (t == 'text' && cb['text'] is String) {
              final s = cb['text'] as String;
              if (s.isNotEmpty) {
                text.write(s);
                yield AiTextDeltaEvent(s);
              }
            } else if (t == 'thinking' && cb['thinking'] is String) {
              final s = cb['thinking'] as String;
              if (s.isNotEmpty) {
                thinking.write(s);
                yield AiThinkingDeltaEvent(s);
              }
            }
          }
        } else if (type == 'content_block_delta') {
          final idx = (json['index'] as num?)?.toInt() ?? 0;
          final delta = json['delta'];
          if (delta is Map) {
            final dt = delta['type'];
            if (dt == 'text_delta' && delta['text'] is String) {
              final s = delta['text'] as String;
              if (s.isNotEmpty) {
                text.write(s);
                yield AiTextDeltaEvent(s);
              }
            } else if (dt == 'thinking_delta' && delta['thinking'] is String) {
              final s = delta['thinking'] as String;
              if (s.isNotEmpty) {
                thinking.write(s);
                yield AiThinkingDeltaEvent(s);
              }
            } else if (dt == 'input_json_delta' &&
                delta['partial_json'] is String) {
              tools
                  .putIfAbsent(idx, _AnthropicToolAcc.new)
                  .args
                  .write(delta['partial_json']);
            }
          }
        } else if (type == 'message_delta') {
          final delta = json['delta'];
          if (delta is Map && delta['stop_reason'] is String) {
            finish = delta['stop_reason'] as String;
          }
          final usage = json['usage'];
          if (usage is Map) {
            outputTokens =
                (usage['output_tokens'] as num?)?.toInt() ?? outputTokens;
          }
        }
      }
    } on TimeoutException {
      throw const AiApiException('流式响应超时', kind: AiApiErrorKind.timeout);
    }
    final calls = <AiToolCall>[];
    final keys = tools.keys.toList()..sort();
    for (final k in keys) {
      final acc = tools[k]!;
      if (acc.name.isEmpty) continue;
      calls.add(
        AiToolCall(
          id: acc.id.isEmpty ? 'toolu_${_seq++}' : acc.id,
          name: acc.name,
          arguments: _parseArgs(acc.args.toString()),
        ),
      );
    }
    yield AiTurnDoneEvent(
      AiTurnResult(
        text: text.toString(),
        thinking: thinking.toString(),
        toolCalls: calls,
        finishReason: finish,
        usage: AiUsage(inputTokens: inputTokens, outputTokens: outputTokens),
        streamed: true,
      ),
    );
  }

  AiTurnResult _parseFull(Map<String, dynamic> json) {
    var text = '';
    var thinking = '';
    final calls = <AiToolCall>[];
    final content = json['content'];
    if (content is List) {
      for (final raw in content) {
        if (raw is! Map) continue;
        final type = raw['type'];
        if (type == 'text') {
          text += (raw['text'] as String?) ?? '';
        } else if (type == 'thinking') {
          thinking += (raw['thinking'] as String?) ?? '';
        } else if (type == 'tool_use') {
          calls.add(
            AiToolCall(
              id: raw['id'] as String? ?? 'toolu_${_seq++}',
              name: raw['name'] as String? ?? '',
              arguments: raw['input'] is Map
                  ? (raw['input'] as Map).cast<String, dynamic>()
                  : const {},
            ),
          );
        }
      }
    }
    final usage = json['usage'];
    return AiTurnResult(
      text: text,
      thinking: thinking,
      toolCalls: calls,
      finishReason: json['stop_reason'] as String?,
      usage: usage is Map
          ? AiUsage(
              inputTokens: (usage['input_tokens'] as num?)?.toInt(),
              outputTokens: (usage['output_tokens'] as num?)?.toInt(),
            )
          : null,
      streamed: false,
    );
  }

  Map<String, dynamic> _parseArgs(String raw) {
    final t = raw.trim();
    if (t.isEmpty) return {};
    try {
      final v = jsonDecode(t);
      if (v is Map) return v.cast<String, dynamic>();
    } catch (_) {
      // 交给工具参数校验给出明确错误。
    }
    return {'_raw_arguments': raw};
  }
}

class _AnthropicToolAcc {
  _AnthropicToolAcc({this.id = '', this.name = ''});

  final String id;
  final String name;
  final StringBuffer args = StringBuffer();
}
