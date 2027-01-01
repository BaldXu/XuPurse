import 'package:flutter_test/flutter_test.dart';
import 'package:xupurse/data/database/app_database.dart';
import 'package:xupurse/data/repositories/account_repository.dart';
import 'package:xupurse/data/repositories/ai_ledger_query_repository.dart';
import 'package:xupurse/data/repositories/bill_list_repository.dart';
import 'package:xupurse/data/repositories/category_repository.dart';
import 'package:xupurse/data/repositories/snapshot_repository.dart';
import 'package:xupurse/data/repositories/tag_repository.dart';
import 'package:xupurse/domain/ai/ai_agent.dart';
import 'package:xupurse/domain/ai/ai_config.dart';
import 'package:xupurse/domain/ai/ai_protocol_adapter.dart';
import 'package:xupurse/domain/ai/ai_types.dart';
import 'package:xupurse/domain/ai/ai_scope.dart';
import 'package:xupurse/domain/ai/tools/ai_ledger.dart';
import 'package:xupurse/domain/ai/tools/ai_tool.dart';
import 'package:xupurse/domain/ai/tools/ai_tool_dispatcher.dart';
import 'package:xupurse/domain/ai/tools/ai_tool_policy.dart';
import 'package:xupurse/domain/budget/budget_service.dart';

class _FakeAdapter extends AiProtocolAdapter {
  _FakeAdapter(this.responses);

  final List<AiTurnResult> responses;
  final List<AiRequest> requests = [];
  int _index = 0;

  @override
  bool get supportsThinkingParam => false;

  @override
  bool get supportsFileInput => false;

  @override
  bool get supportsNativeJsonMode => false;

  @override
  bool get supportsTools => true;

  @override
  Stream<AiStreamEvent> run(AiRequest request) async* {
    requests.add(request);
    final r = responses[_index < responses.length
        ? _index
        : responses.length - 1];
    _index++;
    if (r.text.isNotEmpty) yield AiTextDeltaEvent(r.text);
    yield AiTurnDoneEvent(r);
  }
}

AiToolContext _context(AiScope scope) {
  final db = AppDatabase.memory();
  return AiToolContext(
    ledger: AiLedger(
      query: AiLedgerQueryRepository(db),
      accountRepo: AccountRepository(db),
      categoryRepo: CategoryRepository(db),
      tagRepo: TagRepository(db),
      listRepo: BillListRepository(db),
      snapshotRepo: SnapshotRepository(db),
      budgetService: BudgetService(db),
      baseCurrency: 'CNY',
      rates: const {},
    ),
    policy: AiToolPolicy(scope),
    now: DateTime(2026, 1, 31),
  );
}

AiTool _echoTool(void Function() onCall) => AiTool(
  label: '测试工具',
  spec: const AiToolSpec(
    name: 'echo',
    description: '回显参数',
    parameters: {
      'type': 'object',
      'properties': {'text': {'type': 'string'}},
      'required': ['text'],
      'additionalProperties': false,
    },
  ),
  handler: (args, ctx) async {
    onCall();
    return const AiToolResult.ok({'echo': 'pong'}, summary: '回显完成');
  },
);

void main() {
  final config = const AiConfig(
    id: 'c1',
    name: 'test',
    protocol: AiProtocol.openai,
    baseUrl: 'https://example.invalid/v1',
    apiKey: 'k',
    model: 'm',
  );

  test('多轮工具调用：工具执行后把结果回填给模型并得到最终回答', () async {
    var calls = 0;
    final adapter = _FakeAdapter([
      const AiTurnResult(
        text: '',
        toolCalls: [
          AiToolCall(id: 'tc1', name: 'echo', arguments: {'text': 'ping'}),
        ],
      ),
      const AiTurnResult(text: '最终回答'),
    ]);
    final dispatcher = AiToolDispatcher(
      tools: [_echoTool(() => calls++)],
      context: _context(AiScope.defaultScope),
    );
    final runner = AiAgentRunner(adapter: adapter, config: config);
    final text = StringBuffer();
    final traces = <AiToolTrace>[];
    final outcome = await runner.run(
      systemPrompt: 'sys',
      history: const [],
      userText: '你好',
      dispatcher: dispatcher,
      stream: true,
      onText: text.write,
      onThinking: (_) {},
      onTraces: (next) {
        traces
          ..clear()
          ..addAll(next);
      },
      isCancelled: () => false,
    );
    expect(outcome.error, isNull);
    expect(outcome.text, '最终回答');
    expect(text.toString(), '最终回答');
    expect(calls, 1);
    expect(traces.length, 1);
    expect(traces.first.name, 'echo');
    expect(traces.first.ok, isTrue);
    expect(adapter.requests.length, 2);
    expect(adapter.requests.first.tools.length, 1);
    expect(adapter.requests.last.tools.length, 1);
    final secondMsgs = adapter.requests.last.messages;
    expect(secondMsgs.any((m) => m.role == 'tool'), isTrue);
    expect(secondMsgs.last.toolCallId, 'tc1');
  });

  test('重复相同调用会被跳过，轮次上限后不再开放工具并给出错误', () async {
    var calls = 0;
    final adapter = _FakeAdapter([
      const AiTurnResult(
        text: '',
        toolCalls: [
          AiToolCall(id: 'tc1', name: 'echo', arguments: {'text': 'ping'}),
        ],
      ),
    ]);
    final dispatcher = AiToolDispatcher(
      tools: [_echoTool(() => calls++)],
      context: _context(AiScope.defaultScope),
    );
    final runner = AiAgentRunner(
      adapter: adapter,
      config: config,
      maxRounds: 2,
      maxToolCalls: 5,
    );
    final outcome = await runner.run(
      systemPrompt: 'sys',
      history: const [],
      userText: '你好',
      dispatcher: dispatcher,
      stream: true,
      onText: (_) {},
      onThinking: (_) {},
      onTraces: (_) {},
      isCancelled: () => false,
    );
    expect(calls, 1);
    expect(outcome.stopReason, 'tools_disabled');
    expect(outcome.error, isNotNull);
    expect(adapter.requests.last.tools, isEmpty);
  });

  test('取消后立即返回 cancelled 且不发起请求', () async {
    final adapter = _FakeAdapter([const AiTurnResult(text: 'x')]);
    final dispatcher = AiToolDispatcher(
      tools: [_echoTool(() {})],
      context: _context(AiScope.defaultScope),
    );
    final runner = AiAgentRunner(adapter: adapter, config: config);
    final outcome = await runner.run(
      systemPrompt: 'sys',
      history: const [],
      userText: '你好',
      dispatcher: dispatcher,
      stream: true,
      onText: (_) {},
      onThinking: (_) {},
      onTraces: (_) {},
      isCancelled: () => true,
    );
    expect(outcome.cancelled, isTrue);
    expect(adapter.requests, isEmpty);
  });

  test('无工具调用时直接返回文本', () async {
    final adapter = _FakeAdapter([const AiTurnResult(text: '直接回答')]);
    final runner = AiAgentRunner(adapter: adapter, config: config);
    final outcome = await runner.run(
      systemPrompt: 'sys',
      history: const [],
      userText: '你好',
      stream: false,
      onText: (_) {},
      onThinking: (_) {},
      onTraces: (_) {},
      isCancelled: () => false,
    );
    expect(outcome.error, isNull);
    expect(outcome.text, '直接回答');
    expect(adapter.requests.single.tools, isEmpty);
  });
}
