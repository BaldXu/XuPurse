import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:xupurse/domain/ai/ai_config.dart';
import 'package:xupurse/domain/ai/ai_http.dart';
import 'package:xupurse/domain/ai/ai_protocol_adapter.dart';
import 'package:xupurse/domain/ai/ai_types.dart';
import 'package:xupurse/domain/ai/anthropic_adapter.dart';
import 'package:xupurse/domain/ai/gemini_adapter.dart';
import 'package:xupurse/domain/ai/openai_chat_adapter.dart';
import 'package:xupurse/domain/ai/openai_responses_adapter.dart';

class _FakeClient extends http.BaseClient {
  _FakeClient(this.body, {this.contentType = 'text/event-stream'});

  final String body;
  final String contentType;
  String? lastRequestBody;
  Map<String, String> lastHeaders = const {};

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    if (request is http.Request) lastRequestBody = request.body;
    lastHeaders = request.headers;
    return http.StreamedResponse(
      Stream<List<int>>.value(utf8.encode(body)),
      200,
      headers: {'content-type': contentType},
    );
  }
}

String? _header(Map<String, String> headers, String name) {
  final want = name.toLowerCase();
  for (final e in headers.entries) {
    if (e.key.toLowerCase() == want) return e.value;
  }
  return null;
}

AiConfig _config(AiProtocol protocol) => AiConfig(
  id: 'cfg',
  name: 'test',
  protocol: protocol,
  baseUrl: 'https://example.invalid/v1',
  apiKey: 'sk-test',
  model: 'test-model',
);

AiRequest _request({
  bool stream = true,
  AiThinkingLevel thinkingLevel = AiThinkingLevel.off,
}) => AiRequest(
  model: 'test-model',
  systemPrompt: 'sys',
  messages: [AiWireMessage.user('hi')],
  tools: const [
    AiToolDefinition(
      name: 'probe_echo',
      description: '回显',
      parameters: {
        'type': 'object',
        'properties': {
          'text': {'type': 'string'},
        },
        'required': ['text'],
        'additionalProperties': false,
      },
    ),
  ],
  stream: stream,
  thinkingLevel: thinkingLevel,
  timeout: const Duration(seconds: 5),
);

Future<AiTurnResult> _collect(AiProtocolAdapter adapter, AiRequest req) async {
  AiTurnResult? result;
  final text = StringBuffer();
  await for (final ev in adapter.run(req)) {
    if (ev is AiTextDeltaEvent) text.write(ev.text);
    if (ev is AiTurnDoneEvent) result = ev.result;
  }
  expect(result, isNotNull);
  final r = result!;
  expect(r.text, text.toString());
  return r;
}

String _sse(List<String> frames) => frames.join('\n');

void main() {
  group('OpenAI Chat 适配器', () {
    test('SSE 流式文本 + 工具调用参数分片累积', () async {
      final client = _FakeClient(
        _sse([
          'data: {"choices":[{"delta":{"content":"ok"},"finish_reason":null}]}',
          '',
          'data: {"choices":[{"delta":{"tool_calls":[{"index":0,"id":"call_1","function":{"name":"probe_echo","arguments":"{\\"text\\":\\"pi"}}]},"finish_reason":null}]}',
          '',
          'data: {"choices":[{"delta":{"tool_calls":[{"index":0,"function":{"arguments":"ng\\"}"}}]},"finish_reason":"tool_calls"}]}',
          '',
          'data: [DONE]',
          '',
        ]),
      );
      final adapter = OpenAiChatAdapter(_config(AiProtocol.openai), client);
      final result = await _collect(adapter, _request());
      expect(result.text, 'ok');
      expect(result.streamed, isTrue);
      expect(result.toolCalls.length, 1);
      expect(result.toolCalls.first.id, 'call_1');
      expect(result.toolCalls.first.name, 'probe_echo');
      expect(result.toolCalls.first.arguments, {'text': 'ping'});
      final body = jsonDecode(client.lastRequestBody!) as Map<String, dynamic>;
      expect(body['stream'], true);
      expect(
        ((body['tools'] as List).first as Map)['function']['name'],
        'probe_echo',
      );
      expect(
        ((body['messages'] as List).first as Map)['role'],
        'system',
      );
    });

    test('非流式响应解析', () async {
      final client = _FakeClient(
        jsonEncode({
          'choices': [
            {
              'message': {
                'content': 'hello',
                'tool_calls': [
                  {
                    'id': 'c1',
                    'type': 'function',
                    'function': {'name': 'f', 'arguments': '{"a":1}'},
                  },
                ],
              },
              'finish_reason': 'tool_calls',
            },
          ],
          'usage': {'prompt_tokens': 1, 'completion_tokens': 2},
        }),
        contentType: 'application/json',
      );
      final adapter = OpenAiChatAdapter(_config(AiProtocol.openai), client);
      final result = await _collect(adapter, _request(stream: false));
      expect(result.text, 'hello');
      expect(result.streamed, isFalse);
      expect(result.toolCalls.single.arguments, {'a': 1});
      expect(result.usage?.inputTokens, 1);
    });
  });

  group('Anthropic 适配器', () {
    test('SSE 文本 + tool_use input_json_delta', () async {
      final client = _FakeClient(
        _sse([
          'event: message_start',
          'data: {"type":"message_start","message":{"usage":{"input_tokens":5}}}',
          '',
          'event: content_block_start',
          'data: {"type":"content_block_start","index":0,"content_block":{"type":"text","text":""}}',
          '',
          'event: content_block_delta',
          'data: {"type":"content_block_delta","index":0,"delta":{"type":"text_delta","text":"hi"}}',
          '',
          'event: content_block_start',
          'data: {"type":"content_block_start","index":1,"content_block":{"type":"tool_use","id":"toolu_1","name":"probe_echo"}}',
          '',
          'event: content_block_delta',
          'data: {"type":"content_block_delta","index":1,"delta":{"type":"input_json_delta","partial_json":"{\\"text\\":\\"ping\\"}"}}',
          '',
          'event: message_delta',
          'data: {"type":"message_delta","delta":{"stop_reason":"tool_use"},"usage":{"output_tokens":7}}',
          '',
          'event: message_stop',
          'data: {"type":"message_stop"}',
          '',
        ]),
      );
      final adapter = AnthropicAdapter(_config(AiProtocol.anthropic), client);
      final result = await _collect(adapter, _request());
      expect(result.text, 'hi');
      expect(result.streamed, isTrue);
      expect(result.toolCalls.single.name, 'probe_echo');
      expect(result.toolCalls.single.arguments, {'text': 'ping'});
      final body = jsonDecode(client.lastRequestBody!) as Map<String, dynamic>;
      expect(body['stream'], true);
      expect(
        (body['tools'] as List).first['input_schema'],
        isA<Map<String, dynamic>>(),
      );
      expect(body['max_tokens'], 4096);
    });
  });

  group('Gemini 适配器', () {
    test('SSE 文本 + functionCall 解析', () async {
      final client = _FakeClient(
        _sse([
          'data: {"candidates":[{"content":{"parts":[{"text":"hi"}]}}]}',
          '',
          'data: {"candidates":[{"content":{"parts":[{"functionCall":{"name":"probe_echo","args":{"text":"ping"}}}]},"finishReason":"STOP"}],"usageMetadata":{"promptTokenCount":3,"candidatesTokenCount":4}}',
          '',
        ]),
      );
      final adapter = GeminiAdapter(_config(AiProtocol.gemini), client);
      final result = await _collect(adapter, _request());
      expect(result.text, 'hi');
      expect(result.streamed, isTrue);
      expect(result.toolCalls.single.name, 'probe_echo');
      expect(result.toolCalls.single.arguments, {'text': 'ping'});
      expect(result.usage?.outputTokens, 4);
      final body = jsonDecode(client.lastRequestBody!) as Map<String, dynamic>;
      final decls = (body['tools'] as List).first['functionDeclarations'] as List;
      expect(decls.first['name'], 'probe_echo');
    });
  });

  group('OpenAI Responses 适配器', () {
    test('SSE 文本 + function_call 事件解析', () async {
      final client = _FakeClient(
        _sse([
          'data: {"type":"response.output_text.delta","sequence_number":1,"delta":"hi"}',
          '',
          'data: {"type":"response.output_item.added","output_index":0,"item":{"type":"function_call","call_id":"call_1","name":"probe_echo","arguments":""}}',
          '',
          'data: {"type":"response.function_call_arguments.delta","output_index":0,"delta":"{\\"text\\":\\"ping\\"}"}',
          '',
          'data: {"type":"response.output_item.done","output_index":0,"item":{"type":"function_call","call_id":"call_1","name":"probe_echo","arguments":"{\\"text\\":\\"ping\\"}"}}',
          '',
          'data: {"type":"response.completed","response":{"status":"completed","usage":{"input_tokens":1,"output_tokens":2},"output":[]}}',
          '',
        ]),
      );
      final adapter = OpenAiResponsesAdapter(
        _config(AiProtocol.openaiResponses),
        client,
      );
      final result = await _collect(adapter, _request());
      expect(result.text, 'hi');
      expect(result.streamed, isTrue);
      expect(result.toolCalls.single.name, 'probe_echo');
      expect(result.toolCalls.single.arguments, {'text': 'ping'});
      final body = jsonDecode(client.lastRequestBody!) as Map<String, dynamic>;
      expect((body['tools'] as List).first['type'], 'function');
      expect(((body['input'] as List).first as Map)['content'], isA<List>());
    });
  });

  group('OpenCode Go 适配', () {
    test('opencode.ai 自动附带 x-opencode-session 与自定义 UA', () async {
      final client = _FakeClient(
        jsonEncode({
          'choices': [
            {
              'message': {'content': 'ok'},
            },
          ],
        }),
        contentType: 'application/json',
      );
      const cfg = AiConfig(
        id: 'oc',
        name: 'OpenCode Go',
        protocol: AiProtocol.openai,
        baseUrl: 'https://opencode.ai/inference/go/openai/v1',
        apiKey: 'sk-test',
        model: 'deepseek-v4.1-flash',
      );
      final adapter = OpenAiChatAdapter(
        cfg,
        client,
        sessionId: 'ses_xupurse_stats_test',
      );
      await _collect(adapter, _request(stream: false));
      expect(
        _header(client.lastHeaders, 'x-opencode-session'),
        'ses_xupurse_stats_test',
      );
      expect(_header(client.lastHeaders, 'user-agent'), contains('XuPurse'));

      final normalClient = _FakeClient(
        jsonEncode({
          'choices': [
            {
              'message': {'content': 'ok'},
            },
          ],
        }),
        contentType: 'application/json',
      );
      final normal = OpenAiChatAdapter(
        _config(AiProtocol.openai),
        normalClient,
        sessionId: 'ses_x',
      );
      await _collect(normal, _request(stream: false));
      expect(_header(normalClient.lastHeaders, 'x-opencode-session'), isNull);
    });

    test('对话会话 id 稳定且只含安全字符', () {
      expect(
        openCodeSessionIdForConversation('stats:ai-123'),
        'ses_xupurse_stats_ai-123',
      );
      expect(openCodeSessionIdForConversation(''), 'ses_xupurse_conv');
    });
  });

  group('思考强度映射', () {
    test('OpenAI Chat: reasoning_effort，并省略 temperature', () async {
      final client = _FakeClient(
        jsonEncode({
          'choices': [
            {
              'message': {'content': 'ok'},
            },
          ],
        }),
        contentType: 'application/json',
      );
      final adapter = OpenAiChatAdapter(_config(AiProtocol.openai), client);
      await _collect(
        adapter,
        _request(stream: false, thinkingLevel: AiThinkingLevel.low),
      );
      final body = jsonDecode(client.lastRequestBody!) as Map<String, dynamic>;
      expect(body['reasoning_effort'], 'low');
      expect(body.containsKey('temperature'), isFalse);
    });

    test('OpenAI Responses: reasoning.effort', () async {
      final client = _FakeClient(
        jsonEncode({
          'status': 'completed',
          'output': [
            {
              'type': 'message',
              'content': [
                {'type': 'output_text', 'text': 'ok'},
              ],
            },
          ],
        }),
        contentType: 'application/json',
      );
      final adapter = OpenAiResponsesAdapter(
        _config(AiProtocol.openaiResponses),
        client,
      );
      await _collect(
        adapter,
        _request(stream: false, thinkingLevel: AiThinkingLevel.high),
      );
      final body = jsonDecode(client.lastRequestBody!) as Map<String, dynamic>;
      expect(body['reasoning'], {'effort': 'high'});
    });

    test('Anthropic: thinking.budget_tokens 与足够的 max_tokens', () async {
      final client = _FakeClient(
        jsonEncode({
          'content': [
            {'type': 'text', 'text': 'ok'},
          ],
          'stop_reason': 'end_turn',
        }),
        contentType: 'application/json',
      );
      final adapter = AnthropicAdapter(_config(AiProtocol.anthropic), client);
      await _collect(
        adapter,
        _request(stream: false, thinkingLevel: AiThinkingLevel.medium),
      );
      final body = jsonDecode(client.lastRequestBody!) as Map<String, dynamic>;
      expect(body['thinking'], {'type': 'enabled', 'budget_tokens': 2048});
      expect((body['max_tokens'] as int) > 2048, isTrue);
      expect(body.containsKey('temperature'), isFalse);
    });

    test('Gemini: thinkingConfig.thinkingBudget', () async {
      final client = _FakeClient(
        jsonEncode({
          'candidates': [
            {
              'content': {
                'parts': [
                  {'text': 'ok'},
                ],
              },
            },
          ],
        }),
        contentType: 'application/json',
      );
      final adapter = GeminiAdapter(_config(AiProtocol.gemini), client);
      await _collect(
        adapter,
        _request(stream: false, thinkingLevel: AiThinkingLevel.medium),
      );
      final body = jsonDecode(client.lastRequestBody!) as Map<String, dynamic>;
      final gen = body['generationConfig'] as Map<String, dynamic>;
      expect(
        (gen['thinkingConfig'] as Map<String, dynamic>)['thinkingBudget'],
        4096,
      );
    });
  });
}
