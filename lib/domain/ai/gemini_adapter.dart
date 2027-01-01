import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'ai_config.dart';
import 'ai_http.dart';
import 'ai_protocol_adapter.dart';
import 'ai_types.dart';

/// Google Gemini 原生协议（generateContent / streamGenerateContent）。
class GeminiAdapter extends AiProtocolAdapter {
  GeminiAdapter(this._config, this._client, {String? sessionId})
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
  bool get supportsNativeJsonMode => true;

  @override
  bool get supportsTools => true;

  @override
  Stream<AiStreamEvent> run(AiRequest request) async* {
    final resp = await sendAiPost(
      _client,
      _url(request.stream),
      {
        'Content-Type': 'application/json',
        'x-goog-api-key': _config.apiKey,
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
      _checkError(json);
      final chunk = _parse(json);
      if (chunk.text.isNotEmpty) yield AiTextDeltaEvent(chunk.text);
      yield AiTurnDoneEvent(
        AiTurnResult(
          text: chunk.text,
          thinking: chunk.thinking,
          toolCalls: chunk.calls,
          finishReason: chunk.finish,
          usage: chunk.usage,
          streamed: false,
        ),
      );
      return;
    }
    yield* _readSse(resp, request.timeout);
  }

  String _base() {
    var b = _config.baseUrl.trim();
    while (b.endsWith('/')) {
      b = b.substring(0, b.length - 1);
    }
    if (b.endsWith('/models')) {
      b = b.substring(0, b.length - '/models'.length);
    }
    if (!RegExp(r'/v1(alpha|beta)?$').hasMatch(b)) {
      b = '$b/v1beta';
    }
    return b;
  }

  String _model() {
    final m = _config.model.trim();
    return m.startsWith('models/') ? m.substring(7) : m;
  }

  Uri _url(bool stream) {
    final action = stream
        ? 'streamGenerateContent?alt=sse'
        : 'generateContent';
    return Uri.parse('${_base()}/models/${_model()}:$action');
  }

  Map<String, dynamic> _buildBody(AiRequest r) {
    final gen = <String, dynamic>{};
    if (r.temperature != null) gen['temperature'] = r.temperature;
    if (r.maxTokens != null) gen['maxOutputTokens'] = r.maxTokens;
    if (r.topP != null) gen['topP'] = r.topP;
    if (r.jsonMode) gen['responseMimeType'] = 'application/json';
    if (r.thinkingLevel.enabled) {
      gen['thinkingConfig'] = {
        'includeThoughts': true,
        'thinkingBudget': switch (r.thinkingLevel) {
          AiThinkingLevel.low => 1024,
          AiThinkingLevel.medium => 4096,
          AiThinkingLevel.high => 8192,
          AiThinkingLevel.off => 0,
        },
      };
    }
    return {
      'contents': _contents(r),
      if (r.systemPrompt.trim().isNotEmpty)
        'systemInstruction': {
          'parts': [
            {'text': r.systemPrompt},
          ],
        },
      if (gen.isNotEmpty) 'generationConfig': gen,
      if (r.tools.isNotEmpty)
        'tools': [
          {
            'functionDeclarations': [
              for (final t in r.tools)
                {
                  'name': t.name,
                  'description': t.description,
                  'parameters': _cleanSchema(t.parameters),
                },
            ],
          },
        ],
      if (r.tools.isNotEmpty && r.toolChoice != AiToolChoice.auto)
        'toolConfig': {
          'functionCallingConfig': {
            'mode': r.toolChoice == AiToolChoice.required ? 'ANY' : 'NONE',
          },
        },
    };
  }

  List<Map<String, dynamic>> _contents(AiRequest r) {
    final out = <Map<String, dynamic>>[];
    void add(String role, List<Map<String, dynamic>> parts) {
      if (parts.isEmpty) return;
      if (out.isNotEmpty && out.last['role'] == role) {
        (out.last['parts'] as List).addAll(parts);
      } else {
        out.add({'role': role, 'parts': parts});
      }
    }

    for (var i = 0; i < r.messages.length; i++) {
      final m = r.messages[i];
      final isLast = i == r.messages.length - 1;
      if (m.role == 'user') {
        final parts = <Map<String, dynamic>>[];
        if (m.content.isNotEmpty) parts.add({'text': m.content});
        final att = isLast ? r.attachment : null;
        if (att != null && (att.kind == 'image' || att.kind == 'file')) {
          parts.add({
            'inlineData': {
              'mimeType': att.mimeType,
              'data': base64Encode(att.bytes),
            },
          });
        }
        add('user', parts);
      } else if (m.role == 'assistant') {
        final parts = <Map<String, dynamic>>[];
        if (m.content.isNotEmpty) parts.add({'text': m.content});
        for (final c in m.toolCalls) {
          parts.add({
            'functionCall': {'name': c.name, 'args': c.arguments},
          });
        }
        add('model', parts);
      } else if (m.role == 'tool') {
        add('user', [
          {
            'functionResponse': {
              'name': m.toolName ?? 'tool',
              'response': {
                'result': m.content,
                if (m.isError) 'is_error': true,
              },
            },
          },
        ]);
      }
    }
    return out;
  }

  dynamic _cleanSchema(dynamic node) {
    if (node is Map) {
      final out = <String, dynamic>{};
      node.forEach((k, v) {
        if (k == 'additionalProperties' || k == r'$schema') return;
        out[k.toString()] = _cleanSchema(v);
      });
      return out;
    }
    if (node is List) return [for (final e in node) _cleanSchema(e)];
    return node;
  }

  void _checkError(Map<String, dynamic> json) {
    if (json['error'] != null) {
      throw aiApiExceptionFromMessage(extractAiErrorMessage(jsonEncode(json)));
    }
    final fb = json['promptFeedback'];
    if (fb is Map) {
      final block = fb['blockReason'];
      if (block is String && block.isNotEmpty) {
        throw AiApiException(
          '请求被拒绝：$block',
          kind: AiApiErrorKind.invalidRequest,
        );
      }
    }
  }

  Stream<AiStreamEvent> _readSse(
    http.StreamedResponse resp,
    Duration timeout,
  ) async* {
    final text = StringBuffer();
    final thinking = StringBuffer();
    final calls = <AiToolCall>[];
    String? finish;
    AiUsage? usage;
    try {
      await for (final frame in parseSse(resp.stream).timeout(timeout)) {
        final data = frame.data.trim();
        if (data.isEmpty) continue;
        final json = decodeJsonMap(data);
        if (json == null) continue;
        _checkError(json);
        final chunk = _parse(json);
        if (chunk.text.isNotEmpty) {
          text.write(chunk.text);
          yield AiTextDeltaEvent(chunk.text);
        }
        if (chunk.thinking.isNotEmpty) {
          thinking.write(chunk.thinking);
          yield AiThinkingDeltaEvent(chunk.thinking);
        }
        calls.addAll(chunk.calls);
        finish = chunk.finish ?? finish;
        usage = chunk.usage ?? usage;
      }
    } on TimeoutException {
      throw const AiApiException('流式响应超时', kind: AiApiErrorKind.timeout);
    }
    yield AiTurnDoneEvent(
      AiTurnResult(
        text: text.toString(),
        thinking: thinking.toString(),
        toolCalls: calls,
        finishReason: finish,
        usage: usage,
        streamed: true,
      ),
    );
  }

  _GeminiChunk _parse(Map<String, dynamic> json) {
    var text = '';
    var thinking = '';
    final calls = <AiToolCall>[];
    String? finish;
    final candidates = json['candidates'];
    if (candidates is List && candidates.isNotEmpty) {
      final cand = candidates.first;
      if (cand is Map) {
        final f = cand['finishReason'];
        if (f is String) finish = f;
        final content = cand['content'];
        if (content is Map && content['parts'] is List) {
          for (final raw in content['parts'] as List) {
            if (raw is! Map) continue;
            final t = raw['text'];
            if (t is String && t.isNotEmpty) {
              if (raw['thought'] == true) {
                thinking += t;
              } else {
                text += t;
              }
            }
            final fc = raw['functionCall'];
            if (fc is Map) {
              final name = fc['name'] as String? ?? '';
              if (name.isNotEmpty) {
                calls.add(
                  AiToolCall(
                    id: fc['id'] as String? ?? 'gemini_${_seq++}',
                    name: name,
                    arguments: fc['args'] is Map
                        ? (fc['args'] as Map).cast<String, dynamic>()
                        : const {},
                  ),
                );
              }
            }
          }
        }
      }
    }
    final u = json['usageMetadata'];
    final usage = u is Map
        ? AiUsage(
            inputTokens: (u['promptTokenCount'] as num?)?.toInt(),
            outputTokens: (u['candidatesTokenCount'] as num?)?.toInt(),
            thinkingTokens: (u['thoughtsTokenCount'] as num?)?.toInt(),
          )
        : null;
    return _GeminiChunk(
      text: text,
      thinking: thinking,
      calls: calls,
      finish: finish,
      usage: usage,
    );
  }
}

class _GeminiChunk {
  const _GeminiChunk({
    required this.text,
    required this.thinking,
    required this.calls,
    required this.finish,
    required this.usage,
  });

  final String text;
  final String thinking;
  final List<AiToolCall> calls;
  final String? finish;
  final AiUsage? usage;
}
