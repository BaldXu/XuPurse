import 'dart:async';
import 'dart:convert';

import '../ai_types.dart';
import 'ai_tool.dart';
import 'ai_tool_schema.dart';

class AiToolExecution {
  const AiToolExecution({
    required this.ok,
    required this.content,
    required this.trace,
  });

  final bool ok;

  /// 回填给模型的工具消息内容（JSON 文本，已截断到工具的结果上限）。
  final String content;
  final AiToolTrace trace;
}

/// 工具调度器：参数校验 → 权限（由注册表筛选）→ 执行 → 超时/异常兜底 →
/// 结果截断 → 生成轨迹。
class AiToolDispatcher {
  AiToolDispatcher({
    required this.tools,
    required this.context,
    this.timeout = const Duration(seconds: 20),
  });

  final List<AiTool> tools;
  final AiToolContext context;
  final Duration timeout;

  String labelFor(String name) {
    for (final t in tools) {
      if (t.spec.name == name) return t.label;
    }
    return name;
  }

  Future<AiToolExecution> execute(AiToolCall call) async {
    final watch = Stopwatch()..start();
    final tool = _find(call.name);
    if (tool == null) {
      final error = '未知工具：${call.name}';
      return AiToolExecution(
        ok: false,
        content: jsonEncode({'ok': false, 'error': error}),
        trace: _errorTrace(call, call.name, error, watch),
      );
    }
    final validation = validateAiToolArgs(tool.spec.parameters, call.arguments);
    if (validation != null) {
      return AiToolExecution(
        ok: false,
        content: jsonEncode({'ok': false, 'error': validation}),
        trace: _errorTrace(call, tool.label, validation, watch),
      );
    }
    AiToolResult result;
    try {
      result = await tool.handler(call.arguments, context).timeout(timeout);
    } on TimeoutException {
      result = const AiToolResult.error('工具执行超时');
    } catch (e) {
      result = AiToolResult.error('工具执行失败：$e');
    }
    final ok = result.ok;
    var content = ok
        ? jsonEncode({'ok': true, 'data': result.data})
        : jsonEncode({'ok': false, 'error': result.error ?? '工具执行失败'});
    if (content.length > tool.spec.maxResultChars) {
      content = '${content.substring(0, tool.spec.maxResultChars)}…（结果过长，已截断）';
    }
    var preview = ok ? _encode(result.data) : '';
    if (preview.length > 1200) preview = '${preview.substring(0, 1200)}…';
    final summary = ok
        ? (result.summary.isEmpty ? '${tool.label}完成' : result.summary)
        : '${tool.label}失败：${result.error ?? '未知错误'}';
    return AiToolExecution(
      ok: ok,
      content: content,
      trace: AiToolTrace(
        name: tool.spec.name,
        label: tool.label,
        arguments: call.arguments,
        status: ok ? 'ok' : 'error',
        summary: summary,
        error: result.error,
        resultPreview: preview.isEmpty ? null : preview,
        durationMs: watch.elapsedMilliseconds,
      ),
    );
  }

  AiTool? _find(String name) {
    for (final t in tools) {
      if (t.spec.name == name) return t;
    }
    return null;
  }

  AiToolTrace _errorTrace(
    AiToolCall call,
    String label,
    String error,
    Stopwatch watch,
  ) => AiToolTrace(
    name: call.name,
    label: label,
    arguments: call.arguments,
    status: 'error',
    summary: '失败：$error',
    error: error,
    durationMs: watch.elapsedMilliseconds,
  );

  String _encode(Object? data) {
    try {
      return jsonEncode(data);
    } catch (_) {
      return data?.toString() ?? '';
    }
  }
}
