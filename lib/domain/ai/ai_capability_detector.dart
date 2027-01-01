import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:image/image.dart' as img;

import 'ai_adapter_factory.dart';
import 'ai_capability.dart';
import 'ai_config.dart';
import 'ai_protocol_adapter.dart';
import 'ai_types.dart';

/// 模型能力检测器：用真实请求探测，不依赖模型名或服务商宣传。
///
/// 探测只发固定探针提示词、探针工具与合成图片/文本，不发送任何用户数据。
class AiCapabilityDetector {
  AiCapabilityDetector({required this.config, http.Client? client})
    : _client = client;

  final AiConfig config;
  final http.Client? _client;
  bool _cancelled = false;

  void cancel() => _cancelled = true;

  Future<AiCapabilitySnapshot> detect() async {
    final client = _client ?? http.Client();
    final owns = _client == null;
    final adapter = createAiAdapter(config, client: client);
    final results = <AiCapability, AiCapabilityResult>{};
    for (final c in AiCapability.values) {
      results[c] = _result(c, AiCapabilityState.unknown, '');
    }
    try {
      await _runAll(adapter, results);
    } finally {
      if (owns) client.close();
    }
    if (_cancelled) {
      for (final c in AiCapability.values) {
        final r = results[c]!;
        if (r.state == AiCapabilityState.unknown && r.reason.isEmpty) {
          results[c] = _result(c, AiCapabilityState.unknown, '检测已取消');
        }
      }
    }
    return AiCapabilitySnapshot(
      configId: config.id,
      fingerprint: aiConfigFingerprint(config),
      results: results,
      checkedAt: DateTime.now().millisecondsSinceEpoch,
    );
  }

  Future<void> _runAll(
    AiProtocolAdapter adapter,
    Map<AiCapability, AiCapabilityResult> results,
  ) async {
    // 1) 普通文本对话（所有后续探测的前置）。
    final textRes = await _run(
      adapter,
      _request(
        prompt: 'Reply with exactly: ok',
        system: 'You are a health check. Reply with: ok',
      ),
    );
    if (textRes.error != null) {
      final e = textRes.error!;
      results[AiCapability.textChat] = _result(
        AiCapability.textChat,
        AiCapabilityState.unknown,
        _reasonOf(e),
      );
      final reason = '前置对话检测失败：${_reasonOf(e)}';
      for (final c in AiCapability.values) {
        if (c == AiCapability.textChat) continue;
        results[c] = _result(c, AiCapabilityState.unknown, reason);
      }
      return;
    }
    results[AiCapability.textChat] = textRes.result!.text.trim().isEmpty
        ? _result(AiCapability.textChat, AiCapabilityState.unknown, '返回为空')
        : _result(AiCapability.textChat, AiCapabilityState.verified, '');
    if (_cancelled) return;

    // 2) 流式输出。
    final streamRes = await _run(
      adapter,
      _request(prompt: 'Reply with exactly: ok', stream: true),
    );
    if (streamRes.error != null) {
      results[AiCapability.streaming] = _fromError(
        AiCapability.streaming,
        streamRes.error!,
      );
    } else {
      final r = streamRes.result!;
      if (r.streamed) {
        results[AiCapability.streaming] = r.text.trim().isNotEmpty
            ? _result(AiCapability.streaming, AiCapabilityState.verified, '')
            : _result(
                AiCapability.streaming,
                AiCapabilityState.unknown,
                '收到 SSE 但没有文本内容',
              );
      } else {
        results[AiCapability.streaming] = _result(
          AiCapability.streaming,
          AiCapabilityState.unsupported,
          '服务端未返回 SSE 增量（忽略 stream 参数）',
        );
      }
    }
    if (_cancelled) return;

    // 3) 工具调用。
    final echo = _echoTool('probe_echo');
    final echo2 = _echoTool('probe_echo2');
    const toolPrompt =
        '请调用 probe_echo 工具，把 text 参数设为 "ping"。只返回工具调用，不要用文字回答。';
    final toolRes = await _run(
      adapter,
      _request(
        prompt: toolPrompt,
        tools: [echo],
      ),
    );
    AiTurnResult? toolTurn;
    AiToolCall? toolCall;
    if (toolRes.error != null) {
      results[AiCapability.tools] = _fromError(
        AiCapability.tools,
        toolRes.error!,
      );
    } else {
      toolTurn = toolRes.result;
      toolCall = _firstValidEcho(toolTurn);
      if (toolCall != null) {
        results[AiCapability.tools] = _result(
          AiCapability.tools,
          AiCapabilityState.verified,
          '',
        );
      } else {
        final forced = await _run(
          adapter,
          _request(
            prompt: toolPrompt,
            tools: [echo],
            toolChoice: AiToolChoice.required,
          ),
        );
        if (forced.error != null) {
          results[AiCapability.tools] = _result(
            AiCapability.tools,
            AiCapabilityState.unknown,
            '模型未主动调用工具；强制调用失败：${_reasonOf(forced.error!)}',
          );
        } else {
          toolTurn = forced.result;
          toolCall = _firstValidEcho(toolTurn);
          results[AiCapability.tools] = toolCall != null
              ? _result(AiCapability.tools, AiCapabilityState.verified, '')
              : _result(
                  AiCapability.tools,
                  AiCapabilityState.unknown,
                  '模型未发起工具调用',
                );
        }
      }
    }
    if (_cancelled) return;

    if (results[AiCapability.tools]!.state ==
        AiCapabilityState.unsupported) {
      results[AiCapability.multipleTools] = _result(
        AiCapability.multipleTools,
        AiCapabilityState.unsupported,
        '工具调用不支持',
      );
      results[AiCapability.multiToolLoop] = _result(
        AiCapability.multiToolLoop,
        AiCapabilityState.unsupported,
        '工具调用不支持',
      );
    } else if (toolCall == null ||
        results[AiCapability.tools]!.state != AiCapabilityState.verified) {
      results[AiCapability.multipleTools] = _result(
        AiCapability.multipleTools,
        AiCapabilityState.unknown,
        '前置工具调用未验证',
      );
      results[AiCapability.multiToolLoop] = _result(
        AiCapability.multiToolLoop,
        AiCapabilityState.unknown,
        '前置工具调用未验证',
      );
    } else {
      // 4) 一次返回多个工具调用。
      final multiRes = await _run(
        adapter,
        _request(
          prompt:
              '请同时调用 probe_echo 和 probe_echo2 两个工具：probe_echo 的 text 传 "ping"，'
              'probe_echo2 的 text 传 "ping"。只返回工具调用，不要用文字回答。',
          tools: [echo, echo2],
          toolChoice: AiToolChoice.required,
        ),
      );
      if (multiRes.error != null) {
        results[AiCapability.multipleTools] = _result(
          AiCapability.multipleTools,
          AiCapabilityState.unknown,
          '多工具探测失败：${_reasonOf(multiRes.error!)}',
        );
      } else {
        final names = multiRes.result!.toolCalls.map((c) => c.name).toSet();
        results[AiCapability.multipleTools] =
            names.contains('probe_echo') && names.contains('probe_echo2')
            ? _result(AiCapability.multipleTools, AiCapabilityState.verified, '')
            : _result(
                AiCapability.multipleTools,
                AiCapabilityState.unknown,
                '未观察到一次返回多个工具调用',
              );
      }
      if (_cancelled) return;

      // 5) 多轮工具调用：把工具结果回填后继续对话。
      final loopMessages = <AiWireMessage>[
        AiWireMessage.user(toolPrompt),
        AiWireMessage.assistant(
          toolTurn?.text ?? '',
          toolCalls: [toolCall],
        ),
        AiWireMessage.toolResult(
          toolCallId: toolCall.id,
          toolName: 'probe_echo',
          content: 'pong',
        ),
        AiWireMessage.user(
          '工具已返回结果 "pong"。请再调用 probe_echo2 工具，text 传 "pong"；或直接回复 ok。',
        ),
      ];
      final loopRes = await _run(
        adapter,
        _request(
          prompt: '',
          messages: loopMessages,
          tools: [echo, echo2],
        ),
      );
      if (loopRes.error != null) {
        results[AiCapability.multiToolLoop] = _fromError(
          AiCapability.multiToolLoop,
          loopRes.error!,
        );
      } else {
        final r = loopRes.result!;
        results[AiCapability.multiToolLoop] =
            (r.text.trim().isNotEmpty || r.toolCalls.isNotEmpty)
            ? _result(AiCapability.multiToolLoop, AiCapabilityState.verified, '')
            : _result(
                AiCapability.multiToolLoop,
                AiCapabilityState.unknown,
                '未获得有效的后续响应',
              );
      }
    }
    if (_cancelled) return;

    // 6) JSON / 结构化输出。
    final nativeJson = adapter.supportsNativeJsonMode;
    final jsonRes = await _run(
      adapter,
      _request(
        prompt: '只输出一个 JSON 对象：{"ok":true}。不要输出任何其他内容。',
        jsonMode: nativeJson,
        maxTokens: 256,
      ),
    );
    if (jsonRes.error != null) {
      results[AiCapability.jsonOutput] = _fromError(
        AiCapability.jsonOutput,
        jsonRes.error!,
      );
    } else if (_isExpectedJson(jsonRes.result!.text)) {
      results[AiCapability.jsonOutput] = nativeJson
          ? _result(AiCapability.jsonOutput, AiCapabilityState.verified, '')
          : _result(
              AiCapability.jsonOutput,
              AiCapabilityState.likely,
              '协议无原生 JSON 模式，提示词约束有效',
            );
    } else {
      results[AiCapability.jsonOutput] = _result(
        AiCapability.jsonOutput,
        AiCapabilityState.unknown,
        '未返回预期的 JSON 结构',
      );
    }
    if (_cancelled) return;

    // 7) 图片理解：发一张合成的纯红小图。
    final visionRes = await _run(
      adapter,
      _request(
        prompt: '这张图片主要是什么颜色？只回答颜色名称，例如：红色。',
        attachment: AiMediaAttachment(
          kind: 'image',
          mimeType: 'image/png',
          bytes: _redProbeImage(),
        ),
      ),
    );
    if (visionRes.error != null) {
      results[AiCapability.vision] = _fromError(
        AiCapability.vision,
        visionRes.error!,
      );
    } else {
      final ans = visionRes.result!.text.toLowerCase();
      if (ans.contains('red') || ans.contains('红')) {
        results[AiCapability.vision] = _result(
          AiCapability.vision,
          AiCapabilityState.verified,
          '识别出红色测试图',
        );
      } else if (ans.trim().isEmpty) {
        results[AiCapability.vision] = _result(
          AiCapability.vision,
          AiCapabilityState.unknown,
          '返回为空',
        );
      } else {
        results[AiCapability.vision] = _result(
          AiCapability.vision,
          AiCapabilityState.unknown,
          '返回内容与测试图不符（接口可能接受图片但识别不稳定）',
        );
      }
    }
    if (_cancelled) return;

    // 8) 文件处理：能提供文本文件入口的协议才探测。
    if (!adapter.supportsFileInput) {
      results[AiCapability.fileInput] = _result(
        AiCapability.fileInput,
        AiCapabilityState.unknown,
        '当前协议适配器未提供文件探针',
      );
    } else {
      final fileRes = await _run(
        adapter,
        _request(
          prompt: '读取附件内容，只回答其中的验证码（4 位字母数字）。',
          attachment: AiMediaAttachment(
            kind: 'file',
            mimeType: 'text/plain',
            filename: 'probe.txt',
            bytes: utf8.encode('附件中的验证码是 A7K3。'),
          ),
        ),
      );
      if (fileRes.error != null) {
        results[AiCapability.fileInput] = _fromError(
          AiCapability.fileInput,
          fileRes.error!,
        );
      } else if (fileRes.result!.text.toLowerCase().contains('a7k3')) {
        results[AiCapability.fileInput] = _result(
          AiCapability.fileInput,
          AiCapabilityState.verified,
          '',
        );
      } else {
        results[AiCapability.fileInput] = _result(
          AiCapability.fileInput,
          AiCapabilityState.unknown,
          '未从文件内容中读出验证码',
        );
      }
    }
    if (_cancelled) return;

    // 9) 推理能力：只有可观测信号（思考内容 / reasoning tokens）才验证。
    if (!adapter.supportsThinkingParam) {
      results[AiCapability.reasoning] = _result(
        AiCapability.reasoning,
        AiCapabilityState.unknown,
        '当前协议不支持显式思考参数',
      );
    } else {
      final thinkRes = await _run(
        adapter,
        _request(
          prompt: '请计算 12 × 7，只回答结果。',
          thinkingLevel: AiThinkingLevel.low,
          maxTokens: 2048,
        ),
      );
      if (thinkRes.error != null) {
        results[AiCapability.reasoning] = _result(
          AiCapability.reasoning,
          AiCapabilityState.unknown,
          '思考参数探测失败：${_reasonOf(thinkRes.error!)}',
        );
      } else {
        final r = thinkRes.result!;
        final tokens = r.usage?.thinkingTokens;
        if (r.thinking.trim().isNotEmpty || (tokens != null && tokens > 0)) {
          results[AiCapability.reasoning] = _result(
            AiCapability.reasoning,
            AiCapabilityState.verified,
            '检测到可观测的推理内容',
          );
        } else if (r.text.trim().isNotEmpty) {
          results[AiCapability.reasoning] = _result(
            AiCapability.reasoning,
            AiCapabilityState.likely,
            '接口接受思考参数，但未返回可观测的推理内容',
          );
        } else {
          results[AiCapability.reasoning] = _result(
            AiCapability.reasoning,
            AiCapabilityState.unknown,
            '未获得可观测的推理输出',
          );
        }
      }
    }
  }

  AiRequest _request({
    required String prompt,
    String system =
        'You are a capability probe. Follow the instruction exactly. Reply briefly.',
    List<AiToolDefinition> tools = const [],
    AiToolChoice toolChoice = AiToolChoice.auto,
    bool stream = false,
    bool jsonMode = false,
    AiThinkingLevel thinkingLevel = AiThinkingLevel.off,
    int? maxTokens,
    AiMediaAttachment? attachment,
    List<AiWireMessage>? messages,
  }) => AiRequest(
    model: config.model,
    systemPrompt: system,
    messages: messages ?? [AiWireMessage.user(prompt)],
    tools: tools,
    toolChoice: toolChoice,
    stream: stream,
    jsonMode: jsonMode,
    thinkingLevel: thinkingLevel,
    maxTokens: maxTokens,
    attachment: attachment,
    timeout: const Duration(seconds: 30),
  );

  Future<_ProbeOutcome> _run(
    AiProtocolAdapter adapter,
    AiRequest request,
  ) async {
    try {
      AiTurnResult? result;
      await for (final ev in adapter.run(request)) {
        if (ev is AiTurnDoneEvent) result = ev.result;
      }
      if (result == null) {
        return _ProbeOutcome(
          error: const AiApiException(
            '未收到完整响应',
            kind: AiApiErrorKind.invalidRequest,
          ),
        );
      }
      return _ProbeOutcome(result: result);
    } on AiApiException catch (e) {
      return _ProbeOutcome(error: e);
    } on TimeoutException {
      return _ProbeOutcome(
        error: const AiApiException(
          '请求超时',
          kind: AiApiErrorKind.timeout,
        ),
      );
    } catch (e) {
      return _ProbeOutcome(error: AiApiException('请求失败：$e'));
    }
  }

  AiCapabilityResult _fromError(AiCapability cap, AiApiException e) =>
      _result(
        cap,
        e.isUnsupportedFeature
            ? AiCapabilityState.unsupported
            : AiCapabilityState.unknown,
        _reasonOf(e),
      );

  String _reasonOf(AiApiException e) {
    final m = e.message.replaceAll('\n', ' ').trim();
    return m.length > 160 ? '${m.substring(0, 160)}…' : m;
  }

  AiCapabilityResult _result(
    AiCapability cap,
    AiCapabilityState state,
    String reason,
  ) => AiCapabilityResult(
    capability: cap,
    state: state,
    reason: reason,
    checkedAt: DateTime.now().millisecondsSinceEpoch,
  );

  AiToolDefinition _echoTool(String name) => AiToolDefinition(
    name: name,
    description: '回显输入的文本（能力检测用测试工具，无副作用）。',
    parameters: {
      'type': 'object',
      'properties': {
        'text': {'type': 'string', 'description': '要回显的文本'},
      },
      'required': ['text'],
      'additionalProperties': false,
    },
  );

  AiToolCall? _firstValidEcho(AiTurnResult? turn) {
    if (turn == null) return null;
    for (final c in turn.toolCalls) {
      if (c.name != 'probe_echo') continue;
      final text = c.arguments['text'];
      if (text is String && text.toLowerCase().contains('ping')) return c;
    }
    return null;
  }

  bool _isExpectedJson(String text) {
    var t = text.trim();
    if (t.startsWith('```')) {
      final firstLineEnd = t.indexOf('\n');
      t = firstLineEnd >= 0 ? t.substring(firstLineEnd + 1).trim() : t.substring(3);
      if (t.endsWith('```')) {
        t = t.substring(0, t.length - 3).trim();
      }
    }
    try {
      var decoded = jsonDecode(t);
      if (decoded is Map && decoded['ok'] == true) return true;
      final s = t.indexOf('{');
      final e = t.lastIndexOf('}');
      if (s >= 0 && e > s) {
        decoded = jsonDecode(t.substring(s, e + 1));
        return decoded is Map && decoded['ok'] == true;
      }
    } catch (_) {
      // 非 JSON。
    }
    return false;
  }

  Uint8List _redProbeImage() {
    final image = img.Image(width: 48, height: 48);
    img.fill(image, color: img.ColorRgb8(220, 30, 30));
    return img.encodePng(image);
  }
}

class _ProbeOutcome {
  _ProbeOutcome({this.result, this.error});

  final AiTurnResult? result;
  final AiApiException? error;
}
