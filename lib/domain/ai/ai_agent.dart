import 'dart:async';
import 'dart:convert';

import 'ai_config.dart';
import 'ai_protocol_adapter.dart';
import 'ai_types.dart';
import 'tools/ai_tool_dispatcher.dart';

class AiAgentOutcome {
  const AiAgentOutcome({
    required this.text,
    required this.traces,
    this.error,
    this.cancelled = false,
    this.rounds = 0,
    this.stopReason,
  });

  final String text;
  final List<AiToolTrace> traces;
  final AiApiException? error;
  final bool cancelled;
  final int rounds;
  final String? stopReason;
}

/// 单轮用户提问的 Agent 循环：流式文本 + 多轮/多工具调用 + 上限与取消。
///
/// 历史只包含 user/assistant 文本；本轮的工具调用与结果只存在于本次循环，
/// 完成后由调用方把最终文本与轨迹写入会话（轨迹不重发给模型）。
class AiAgentRunner {
  AiAgentRunner({
    required this.adapter,
    required this.config,
    this.maxRounds = 6,
    this.maxToolCalls = 12,
    this.maxHistoryMessages = 20,
    this.maxHistoryChars = 40000,
  });

  final AiProtocolAdapter adapter;
  final AiConfig config;
  final int maxRounds;
  final int maxToolCalls;
  final int maxHistoryMessages;
  final int maxHistoryChars;

  Future<AiAgentOutcome> run({
    required String systemPrompt,
    required List<AiWireMessage> history,
    required String userText,
    AiToolDispatcher? dispatcher,
    AiThinkingLevel thinkingLevel = AiThinkingLevel.off,
    required bool stream,
    required void Function(String delta) onText,
    required void Function(String delta) onThinking,
    required void Function(List<AiToolTrace> traces) onTraces,
    required bool Function() isCancelled,
  }) async {
    final wire = <AiWireMessage>[
      ..._trimHistory(history),
      AiWireMessage.user(userText),
    ];
    final traces = <AiToolTrace>[];
    final definitions = dispatcher == null
        ? const <AiToolDefinition>[]
        : [for (final t in dispatcher.tools) t.toDefinition()];
    final seen = <String>{};
    final text = StringBuffer();
    var rounds = 0;
    var calls = 0;
    while (true) {
      if (isCancelled()) {
        return AiAgentOutcome(
          text: text.toString(),
          traces: traces,
          cancelled: true,
          rounds: rounds,
        );
      }
      final allowTools =
          definitions.isNotEmpty &&
          calls < maxToolCalls &&
          rounds < maxRounds;
      final request = AiRequest(
        model: config.model,
        systemPrompt: systemPrompt,
        messages: List<AiWireMessage>.of(wire),
        tools: allowTools ? definitions : const [],
        stream: stream,
        temperature: config.temperature,
        maxTokens: config.maxTokens,
        topP: config.topP,
        thinkingLevel: thinkingLevel,
      );
      rounds++;
      AiTurnResult? turn;
      try {
        await for (final ev in adapter.run(request)) {
          if (isCancelled()) break;
          if (ev is AiTextDeltaEvent) {
            text.write(ev.text);
            onText(ev.text);
          } else if (ev is AiThinkingDeltaEvent) {
            onThinking(ev.text);
          } else if (ev is AiTurnDoneEvent) {
            turn = ev.result;
          }
        }
      } on AiApiException catch (e) {
        if (isCancelled()) {
          return AiAgentOutcome(
            text: text.toString(),
            traces: traces,
            cancelled: true,
            rounds: rounds,
          );
        }
        return AiAgentOutcome(
          text: text.toString(),
          traces: traces,
          error: e,
          rounds: rounds,
        );
      } on TimeoutException {
        if (isCancelled()) {
          return AiAgentOutcome(
            text: text.toString(),
            traces: traces,
            cancelled: true,
            rounds: rounds,
          );
        }
        return AiAgentOutcome(
          text: text.toString(),
          traces: traces,
          error: const AiApiException(
            '请求超时',
            kind: AiApiErrorKind.timeout,
          ),
          rounds: rounds,
        );
      } catch (e) {
        if (isCancelled()) {
          return AiAgentOutcome(
            text: text.toString(),
            traces: traces,
            cancelled: true,
            rounds: rounds,
          );
        }
        return AiAgentOutcome(
          text: text.toString(),
          traces: traces,
          error: AiApiException('请求失败：$e'),
          rounds: rounds,
        );
      }
      if (isCancelled()) {
        return AiAgentOutcome(
          text: text.toString(),
          traces: traces,
          cancelled: true,
          rounds: rounds,
        );
      }
      if (turn == null) {
        return AiAgentOutcome(
          text: text.toString(),
          traces: traces,
          error: const AiApiException(
            '未收到完整响应',
            kind: AiApiErrorKind.invalidRequest,
          ),
          rounds: rounds,
        );
      }
      if (turn.toolCalls.isEmpty) {
        return AiAgentOutcome(
          text: text.toString(),
          traces: traces,
          rounds: rounds,
          stopReason: calls >= maxToolCalls ? 'max_calls' : null,
        );
      }
      if (!allowTools) {
        // 已禁用工具仍返回工具调用：结束，把控制权交回界面。
        return AiAgentOutcome(
          text: text.toString(),
          traces: traces,
          rounds: rounds,
          stopReason: 'tools_disabled',
          error: text.toString().trim().isEmpty
              ? const AiApiException(
                  '已达到工具调用上限，模型未给出最终回答',
                  kind: AiApiErrorKind.invalidRequest,
                )
              : null,
        );
      }
      wire.add(AiWireMessage.assistant(turn.text, toolCalls: turn.toolCalls));
      for (final call in turn.toolCalls) {
        if (isCancelled()) {
          return AiAgentOutcome(
            text: text.toString(),
            traces: traces,
            cancelled: true,
            rounds: rounds,
          );
        }
        final key = '${call.name}|${jsonEncode(call.arguments)}';
        String content;
        bool isError;
        if (calls >= maxToolCalls) {
          content = jsonEncode({
            'ok': false,
            'error': '已达到本轮工具调用次数上限，请基于已有结果回答。',
          });
          isError = true;
        } else if (seen.contains(key)) {
          content = jsonEncode({
            'ok': false,
            'error': '重复的相同工具调用已跳过，请基于已有结果回答或换参数。',
          });
          isError = true;
        } else {
          seen.add(key);
          final idx = traces.length;
          final d = dispatcher!;
          final label = d.labelFor(call.name);
          traces.add(
            AiToolTrace(
              name: call.name,
              label: label,
              arguments: call.arguments,
              status: 'running',
              summary: '正在$label…',
            ),
          );
          onTraces(List.of(traces));
          final exec = await d.execute(call);
          traces[idx] = exec.trace;
          onTraces(List.of(traces));
          content = exec.content;
          isError = !exec.ok;
          calls++;
        }
        wire.add(
          AiWireMessage.toolResult(
            toolCallId: call.id,
            toolName: call.name,
            content: content,
            isError: isError,
          ),
        );
      }
    }
  }

  List<AiWireMessage> _trimHistory(List<AiWireMessage> history) {
    final list = history
        .where(
          (m) =>
              (m.role == 'user' || m.role == 'assistant') &&
              m.content.trim().isNotEmpty,
        )
        .toList();
    while (list.isNotEmpty && list.first.role != 'user') {
      list.removeAt(0);
    }
    if (list.length > maxHistoryMessages) {
      list.removeRange(0, list.length - maxHistoryMessages);
      while (list.isNotEmpty && list.first.role != 'user') {
        list.removeAt(0);
      }
    }
    var total = list.fold<int>(0, (s, m) => s + m.content.length);
    while (total > maxHistoryChars && list.length > 2) {
      final removed = list.removeAt(0);
      total -= removed.content.length;
      while (list.isNotEmpty && list.first.role != 'user') {
        total -= list.removeAt(0).content.length;
      }
    }
    return list;
  }
}
