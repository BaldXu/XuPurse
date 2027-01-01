import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'ai_config.dart';
import 'ai_http.dart';
import 'ai_protocol_adapter.dart';
import 'ai_types.dart';

/// OpenAI Responses API：`{base}/responses`。
class OpenAiResponsesAdapter extends AiProtocolAdapter {
  OpenAiResponsesAdapter(this._config, this._client, {String? sessionId})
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
      joinAiUrl(_config.baseUrl, '/responses'),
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
    final input = <Map<String, dynamic>>[];
    for (var i = 0; i < r.messages.length; i++) {
      final m = r.messages[i];
      final isLast = i == r.messages.length - 1;
      if (m.role == 'user') {
        final content = <Map<String, dynamic>>[
          {'type': 'input_text', 'text': m.content},
        ];
        final att = isLast ? r.attachment : null;
        if (att != null && att.kind == 'image') {
          content.add({
            'type': 'input_image',
            'image_url':
                'data:${att.mimeType};base64,${base64Encode(att.bytes)}',
          });
        }
        input.add({'role': 'user', 'content': content});
      } else if (m.role == 'assistant') {
        if (m.content.isNotEmpty) {
          input.add({
            'role': 'assistant',
            'content': [
              {'type': 'output_text', 'text': m.content},
            ],
          });
        }
        for (final c in m.toolCalls) {
          input.add({
            'type': 'function_call',
            'call_id': c.id,
            'name': c.name,
            'arguments': c.argumentsJson,
          });
        }
      } else if (m.role == 'tool') {
        input.add({
          'type': 'function_call_output',
          'call_id': m.toolCallId ?? '',
          'output': m.content,
        });
      }
    }
    return {
      'model': r.model,
      if (r.systemPrompt.trim().isNotEmpty) 'instructions': r.systemPrompt,
      'input': input,
      if (r.stream) 'stream': true,
      if (!r.thinkingLevel.enabled && r.temperature != null)
        'temperature': r.temperature,
      if (r.maxTokens != null) 'max_output_tokens': r.maxTokens,
      if (!r.thinkingLevel.enabled && r.topP != null) 'top_p': r.topP,
      if (r.thinkingLevel.enabled)
        'reasoning': {'effort': r.thinkingLevel.name},
      if (r.tools.isNotEmpty)
        'tools': [
          for (final t in r.tools)
            {
              'type': 'function',
              'name': t.name,
              'description': t.description,
              'parameters': t.parameters,
            },
        ],
      if (r.tools.isNotEmpty && r.toolChoice != AiToolChoice.auto)
        'tool_choice': r.toolChoice == AiToolChoice.required
            ? 'required'
            : 'none',
      if (r.jsonMode) 'text': {'format': {'type': 'json_object'}},
    };
  }

  Stream<AiStreamEvent> _readSse(
    http.StreamedResponse resp,
    Duration timeout,
  ) async* {
    final buf = <int, _ResponsesCallAcc>{};
    final text = StringBuffer();
    final thinking = StringBuffer();
    String? finish;
    AiUsage? usage;
    var streamedText = false;
    try {
      await for (final frame in parseSse(resp.stream).timeout(timeout)) {
        final data = frame.data.trim();
        if (data.isEmpty) continue;
        final json = decodeJsonMap(data);
        if (json == null) continue;
        final type = frame.event ?? (json['type'] as String? ?? '');
        if (type == 'error' || type == 'response.failed') {
          throw aiApiExceptionFromMessage(
            extractAiErrorMessage(jsonEncode(json)),
          );
        }
        if (type == 'response.output_text.delta') {
          final delta = json['delta'];
          if (delta is String && delta.isNotEmpty) {
            streamedText = true;
            text.write(delta);
            yield AiTextDeltaEvent(delta);
          }
        } else if (type == 'response.reasoning_summary_text.delta' ||
            type == 'response.reasoning_text.delta') {
          final delta = json['delta'];
          if (delta is String && delta.isNotEmpty) {
            thinking.write(delta);
            yield AiThinkingDeltaEvent(delta);
          }
        } else if (type == 'response.output_item.added') {
          final idx = (json['output_index'] as num?)?.toInt() ?? 0;
          final item = json['item'];
          if (item is Map && item['type'] == 'function_call') {
            final acc = buf.putIfAbsent(idx, _ResponsesCallAcc.new);
            acc.id = item['call_id'] as String? ?? acc.id;
            acc.name = item['name'] as String? ?? acc.name;
            if (item['arguments'] is String) {
              acc.args.write(item['arguments'] as String);
            }
          }
        } else if (type == 'response.function_call_arguments.delta') {
          final idx = (json['output_index'] as num?)?.toInt() ?? 0;
          final delta = json['delta'];
          if (delta is String) {
            buf.putIfAbsent(idx, _ResponsesCallAcc.new).args.write(delta);
          }
        } else if (type == 'response.function_call_arguments.done') {
          final idx = (json['output_index'] as num?)?.toInt() ?? 0;
          final args = json['arguments'];
          if (args is String) {
            final acc = buf.putIfAbsent(idx, _ResponsesCallAcc.new);
            acc.args..clear()..write(args);
          }
        } else if (type == 'response.output_item.done') {
          final idx = (json['output_index'] as num?)?.toInt() ?? 0;
          final item = json['item'];
          if (item is Map && item['type'] == 'function_call') {
            final acc = buf.putIfAbsent(idx, _ResponsesCallAcc.new);
            acc.id = item['call_id'] as String? ?? acc.id;
            acc.name = item['name'] as String? ?? acc.name;
            if (item['arguments'] is String) {
              acc.args..clear()..write(item['arguments'] as String);
            }
          }
        } else if (type == 'response.completed' ||
            type == 'response.incomplete') {
          final response = json['response'];
          if (response is Map) {
            finish = response['status'] as String? ?? finish;
            usage = _usageFrom(response['usage']) ?? usage;
            final output = response['output'];
            if (output is List) {
              for (var i = 0; i < output.length; i++) {
                final item = output[i];
                if (item is! Map) continue;
                if (item['type'] == 'function_call') {
                  final acc = buf.putIfAbsent(
                    (item['output_index'] as num?)?.toInt() ?? i,
                    _ResponsesCallAcc.new,
                  );
                  acc.id = item['call_id'] as String? ?? acc.id;
                  acc.name = item['name'] as String? ?? acc.name;
                  if (item['arguments'] is String) {
                    acc.args
                      ..clear()..write(item['arguments'] as String);
                  }
                } else if (!streamedText && item['type'] == 'message') {
                  text.write(_extractOutputText(item));
                }
              }
            }
          }
        } else if (type == 'response.output_text.done') {
          final t = json['text'];
          if (!streamedText && t is String) {
            text.write(t);
            yield AiTextDeltaEvent(t);
          }
        }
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

  List<AiToolCall> _finishCalls(Map<int, _ResponsesCallAcc> buf) {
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
    var text = '';
    final calls = <AiToolCall>[];
    final output = json['output'];
    if (output is List) {
      for (final item in output) {
        if (item is! Map) continue;
        if (item['type'] == 'message') {
          text += _extractOutputText(item);
        } else if (item['type'] == 'function_call') {
          calls.add(
            AiToolCall(
              id: item['call_id'] as String? ?? 'call_${_seq++}',
              name: item['name'] as String? ?? '',
              arguments: _parseArgs(
                item['arguments'] is String
                    ? item['arguments'] as String
                    : jsonEncode(item['arguments']),
              ),
            ),
          );
        }
      }
    }
    return AiTurnResult(
      text: text,
      toolCalls: calls,
      finishReason: json['status'] as String?,
      usage: _usageFrom(json['usage']),
      streamed: false,
    );
  }

  String _extractOutputText(dynamic item) {
    final content = item['content'];
    if (content is! List) return '';
    final buf = StringBuffer();
    for (final part in content) {
      if (part is Map && part['type'] == 'output_text') {
        buf.write(part['text'] as String? ?? '');
      }
    }
    return buf.toString();
  }

  AiUsage? _usageFrom(dynamic raw) {
    if (raw is! Map) return null;
    final details = raw['output_tokens_details'];
    return AiUsage(
      inputTokens: (raw['input_tokens'] as num?)?.toInt(),
      outputTokens: (raw['output_tokens'] as num?)?.toInt(),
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
      // 交给参数校验给出错误。
    }
    return {'_raw_arguments': raw};
  }
}

class _ResponsesCallAcc {
  String id = '';
  String name = '';
  final StringBuffer args = StringBuffer();
}
