import '../ai_types.dart';
import 'ai_date.dart';
import 'ai_ledger.dart';
import 'ai_tool_policy.dart';

/// 工具规格：名称 / 用途 / 参数 schema / 是否只读 / 结果上限。
class AiToolSpec {
  const AiToolSpec({
    required this.name,
    required this.description,
    required this.parameters,
    this.readOnly = true,
    this.maxResultChars = 24000,
  });

  final String name;
  final String description;
  final Map<String, dynamic> parameters;
  final bool readOnly;
  final int maxResultChars;
}

/// 工具执行结果。
class AiToolResult {
  const AiToolResult.ok(this.data, {this.summary = ''})
    : ok = true,
      error = null;

  const AiToolResult.error(this.error)
    : ok = false,
      data = null,
      summary = '';

  final bool ok;
  final Object? data;
  final String? error;
  final String summary;
}

typedef AiToolHandler =
    Future<AiToolResult> Function(
      Map<String, dynamic> args,
      AiToolContext context,
    );

/// 一个可被模型调用的工具。
class AiTool {
  const AiTool({
    required this.spec,
    required this.handler,
    required this.label,
  });

  final AiToolSpec spec;
  final AiToolHandler handler;

  /// 面向用户的中文动作名（如「查询账单」）。
  final String label;

  AiToolDefinition toDefinition() => AiToolDefinition(
    name: spec.name,
    description: spec.description,
    parameters: spec.parameters,
    readOnly: spec.readOnly,
  );
}

/// 工具执行上下文：账本数据访问 + 由 AiScope 派生的权限策略 + 当前时间。
class AiToolContext {
  const AiToolContext({
    required this.ledger,
    required this.policy,
    required this.now,
  });

  final AiLedger ledger;
  final AiToolPolicy policy;
  final DateTime now;

  Future<({int? start, int end})> allowedWindow() =>
      ledger.allowedWindow(policy, now);
}

/// 校验查询区间是否落在已授权窗口内；越界返回面向模型的错误文案。
Future<String?> checkAiToolWindow(
  AiToolContext ctx,
  int start,
  int end,
) async {
  final w = await ctx.allowedWindow();
  final lower = w.start;
  if (lower != null && start < lower) {
    return '查询范围超出已授权的数据范围'
        '（${formatRangeText(lower, w.end)}）。'
        '请让用户在「数据范围设置」中调整时间范围/模式后再试。';
  }
  if (end > w.end) {
    return '查询范围超出已授权的数据范围'
        '（${formatRangeText(lower, w.end)}）。'
        '请让用户在「数据范围设置」中调整时间范围/模式后再试。';
  }
  return null;
}

String formatRangeText(int? startMs, int endMs) {
  final s = startMs == null ? '最早' : formatAiDate(startMs);
  final e = formatAiDate(endMs - 1);
  return '$s ~ $e';
}
