import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/amount.dart';
import '../../data/database/app_database.dart';
import '../../data/repositories/bill_list_repository.dart';
import '../../domain/ai/ai_agent.dart';
import '../../domain/ai/ai_analysis_context.dart';
import '../../domain/ai/ai_capability.dart';
import '../../domain/ai/ai_config.dart';
import '../../domain/ai/ai_http.dart';
import '../../domain/ai/ai_service.dart';
import '../../domain/ai/ai_types.dart';
import '../../state/providers.dart';
import '../layout/xp_page_scaffold_mixin.dart';
import '../tokens/design_tokens.dart';
import '../widgets/ai_chat_bubble.dart';
import '../widgets/ai_thinking_control.dart';
import '../widgets/app_icon.dart';
import '../widgets/xp_snack.dart';
import '../widgets/xp_text_field.dart';
import 'ai_history_page.dart';

/// 消费清单 AI 分析：把整份清单（逐笔 + 清单内分类）交给 AI。
///
/// 进入即代表用户同意发送整份清单，因此没有额外范围设置；
/// 会话历史独立于统计助手。聊天走流式输出（不支持流式的模型自动回退
/// 非流式），条目仍整份注入 prompt，不启用工具系统。
class AiListChatPage extends ConsumerStatefulWidget {
  const AiListChatPage({
    super.key,
    required this.listName,
    required this.items,
    required this.sections,
  });

  final String listName;
  final List<BillListItemView> items;
  final List<BillListSection> sections;

  @override
  ConsumerState<AiListChatPage> createState() => _AiListChatPageState();
}

class _AiListChatPageState extends ConsumerState<AiListChatPage>
    with XpPageScaffold<AiListChatPage> {
  late final AiAnalysisData _data;
  late final String _sectionSummary;

  String? _convId;
  bool _sending = false;

  String _liveText = '';
  List<AiToolTrace> _liveTraces = [];
  AiClient? _activeClient;
  bool _cancelled = false;
  int _lastScrollAt = 0;

  /// 是否显示思考模式开关：以能力检测结果为准（已验证/可能支持）。
  bool get _supportsThinking {
    final config = ref.watch(aiConfigProvider).current;
    ref.watch(aiCapabilitiesProvider);
    if (config == null) return false;
    final st = ref
        .read(aiCapabilitiesProvider.notifier)
        .stateOf(config, AiCapability.reasoning);
    return st == AiCapabilityState.verified || st == AiCapabilityState.likely;
  }

  final _inputCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();

  static const _suggestions = [
    '这次一共花了多少？哪块最贵？',
    '前期准备里有哪些是没必要的？',
    '下次同样的行程，哪里可以省？',
  ];

  @override
  void initState() {
    super.initState();
    final sectionName = {for (final s in widget.sections) s.id: s.name};
    final sectionByBill = <String, String>{};
    for (final item in widget.items) {
      final name = sectionName[item.sectionId];
      if (name != null) sectionByBill[item.bill.id] = name;
    }
    final refunds =
        ref.read(refundTotalsProvider).valueOrNull ?? const <String, int>{};
    _data = AiAnalysisContext(ref).buildFromBills(
      bills: [for (final item in widget.items) item.bill],
      includeNotes: true,
      listName: widget.listName,
      sectionByBillId: sectionByBill,
      refundByBillId: refunds,
    );
    _sectionSummary = _buildSectionSummary(sectionName, refunds);
    _ensureConversation();
  }

  /// 各清单分类的小计，放在 system prompt 里便于 AI 直接引用。
  String _buildSectionSummary(
    Map<String, String?> sectionName,
    Map<String, int> refunds,
  ) {
    final total = <String, int>{};
    final count = <String, int>{};
    for (final item in widget.items) {
      if (item.bill.type == 'transfer') continue;
      final name = sectionName[item.sectionId] ?? '未分类';
      // 支出扣退款；收入（AA 回款/报销）抵扣该分类的花费。
      final int delta;
      if (item.bill.type == 'income') {
        delta = -item.bill.amount;
      } else {
        delta = item.bill.amount - (refunds[item.bill.id] ?? 0);
      }
      total.update(name, (v) => v + delta, ifAbsent: () => delta);
      count.update(name, (v) => v + 1, ifAbsent: () => 1);
    }
    if (total.isEmpty) return '';
    final buf = StringBuffer('各分类净花费（支出扣退款、收入已抵扣）：\n');
    total.forEach((name, amount) {
      buf.writeln('- $name：${count[name]} 笔，¥${formatYuan(amount)}');
    });
    return buf.toString();
  }

  @override
  void dispose() {
    _cancelled = true;
    _activeClient?.dispose();
    _inputCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _ensureConversation() async {
    final list = ref.read(aiListChatProvider);
    if (list.isNotEmpty) {
      setState(() => _convId = list.first.id);
      return;
    }
    final conv = await ref
        .read(aiListChatProvider.notifier)
        .createConversation();
    if (mounted) setState(() => _convId = conv.id);
  }

  AiConversation? _current(List<AiConversation> list) {
    if (_convId == null) return null;
    for (final c in list) {
      if (c.id == _convId) return c;
    }
    return null;
  }

  Future<void> _newConversation() async {
    final conv = await ref
        .read(aiListChatProvider.notifier)
        .createConversation();
    if (mounted) setState(() => _convId = conv.id);
  }

  /// 历史对话：跳转到聊天历史页选择，或返回后同步被删除的当前会话。
  Future<void> _showHistory() async {
    final picked = await Navigator.of(context).push<String>(
      XpRoute(
        builder: (_) => AiHistoryPage(
          scope: AiHistoryScope.list,
          currentId: _convId,
        ),
      ),
    );
    if (!mounted) return;
    final list = ref.read(aiListChatProvider);
    if (picked != null && list.any((c) => c.id == picked)) {
      setState(() => _convId = picked);
      return;
    }
    if (_convId == null || !list.any((c) => c.id == _convId)) {
      if (list.isNotEmpty) {
        setState(() => _convId = list.first.id);
      } else {
        final conv = await ref
            .read(aiListChatProvider.notifier)
            .createConversation();
        if (mounted) setState(() => _convId = conv.id);
      }
    }
  }

  String _systemPrompt() {
    return '$kDefaultSystemPrompt\n\n'
        '## 本机消费清单（用户已授权，逐笔）\n'
        '清单：「${widget.listName}」，共 ${_data.count} 笔，'
        '支出 ¥${formatYuan(_data.expense)}，'
        '收入 ¥${formatYuan(_data.income)}，'
        '实际花费 ¥${formatYuan(_data.expense - _data.income)}。\n'
        '注意：清单里的收入（如朋友 AA 回款、报销）应视为抵扣，'
        '回答「这次花了多少」时用实际花费口径。\n'
        '$_sectionSummary\n'
        'JSON 字段：t 时间；ty 类型（exp 支出 / inc 收入 / trf 转账）；'
        'a 金额（元，支出已扣减退款）；c 记账分类；sec 清单内分类；ac 账户；'
        'rf 退款金额；n 备注（*** 表示已脱敏）。\n'
        '请围绕「这次事件花了多少、花在哪、哪些可以省」回答；'
        '可直接引用具体账目，但不要整段复述 JSON。\n\n'
        '```json\n${_data.json}\n```';
  }

  List<AiWireMessage> _historyWire(List<AiMessage> messages) => [
    for (final m in messages)
      if (m.error == null && m.content.trim().isNotEmpty)
        m.role == 'assistant'
            ? AiWireMessage.assistant(m.content)
            : AiWireMessage.user(m.content),
  ];

  Future<AiAgentOutcome> _runListAgent({
    required AiClient client,
    required AiConfig config,
    required String text,
    required List<AiWireMessage> history,
    required AiThinkingLevel thinkingLevel,
    bool forceNonStream = false,
  }) async {
    final streamCap = ref
        .read(aiCapabilitiesProvider.notifier)
        .stateOf(config, AiCapability.streaming);
    final stream =
        !forceNonStream && streamCap != AiCapabilityState.unsupported;
    final runner = AiAgentRunner(adapter: client.adapter, config: config);
    return runner.run(
      systemPrompt: _systemPrompt(),
      history: history,
      userText: text,
      thinkingLevel: thinkingLevel,
      stream: stream,
      onText: (d) {
        if (!mounted) return;
        setState(() => _liveText += d);
        _maybeScrollToBottom();
      },
      onThinking: (d) {
        // 思考内容不直接展示。
      },
      onTraces: (t) {
        if (!mounted) return;
        setState(() => _liveTraces = List.of(t));
      },
      isCancelled: () => _cancelled,
    );
  }

  Future<void> _send() async {
    final text = _inputCtrl.text.trim();
    if (text.isEmpty || _sending) return;
    if (_data.overLimit) {
      showXpSnack(context, '上传失败', error: true);
      return;
    }
    final state = ref.read(aiConfigProvider);
    final config = state.current;
    final conv = _current(ref.read(aiListChatProvider));
    if (config == null || conv == null || !state.isConfigured) return;
    final thinkingLevel = config.thinkingLevel;

    final history = _historyWire(conv.messages);
    final chat = ref.read(aiListChatProvider.notifier);
    final client = AiClient(
      config,
      sessionId: openCodeSessionIdForConversation('list:${conv.id}'),
    );
    _activeClient = client;
    _inputCtrl.clear();
    setState(() {
      _sending = true;
      _cancelled = false;
      _liveText = '';
      _liveTraces = [];
    });
    await chat.appendMessage(
      conv.id,
      AiMessage(role: 'user', content: text),
    );
    _scrollToBottom();

    try {
      var outcome = await _runListAgent(
        client: client,
        config: config,
        text: text,
        history: history,
        thinkingLevel: thinkingLevel,
      );
      if (outcome.error != null &&
          outcome.error!.isUnsupportedFeature &&
          outcome.text.trim().isEmpty &&
          outcome.traces.isEmpty) {
        _resetLive();
        outcome = await _runListAgent(
          client: client,
          config: config,
          text: text,
          history: history,
          thinkingLevel: thinkingLevel,
          forceNonStream: true,
        );
      }
      if (!mounted) return;
      if (outcome.cancelled) {
        if (outcome.text.trim().isNotEmpty) {
          await chat.appendMessage(
            conv.id,
            AiMessage(
              role: 'assistant',
              content: outcome.text,
              traces: outcome.traces,
            ),
          );
        }
      } else if (outcome.error != null && outcome.text.trim().isEmpty) {
        await chat.appendMessage(
          conv.id,
          AiMessage(
            role: 'assistant',
            content: '请求失败：${outcome.error!.message}',
            error: outcome.error.toString(),
          ),
        );
      } else {
        final content = outcome.text.trim();
        await chat.appendMessage(
          conv.id,
          AiMessage(
            role: 'assistant',
            content: content.isEmpty
                ? '（未收到回复内容：模型可能把输出 tokens 用在了思考上。）'
                : content,
            error: content.isEmpty ? 'empty_reply' : null,
            traces: outcome.traces,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        await chat.appendMessage(
          conv.id,
          AiMessage(
            role: 'assistant',
            content: '请求失败：$e',
            error: e.toString(),
          ),
        );
      }
    } finally {
      _activeClient = null;
      client.dispose();
      if (mounted) {
        setState(() {
          _sending = false;
          _liveText = '';
          _liveTraces = [];
        });
      } else {
        _liveText = '';
        _liveTraces = [];
      }
      _scrollToBottom();
    }
  }

  void _stop() {
    if (!_sending) return;
    _cancelled = true;
    _activeClient?.dispose();
  }

  void _resetLive() {
    if (mounted) {
      setState(() {
        _liveText = '';
        _liveTraces = [];
      });
    } else {
      _liveText = '';
      _liveTraces = [];
    }
    _lastScrollAt = 0;
  }

  void _maybeScrollToBottom() {
    final now = DateTime.now().millisecondsSinceEpoch;
    if (now - _lastScrollAt < 120) return;
    _lastScrollAt = now;
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollCtrl.hasClients) return;
      _scrollCtrl.animateTo(
        _scrollCtrl.position.maxScrollExtent,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final currentConfig = ref.watch(aiConfigProvider).current;
    final conv = _current(ref.watch(aiListChatProvider));
    final messages = conv?.messages ?? const <AiMessage>[];

    return buildXpScaffold(
      appBar: AppBar(
        title: const Text('AI 分析清单'),
        actions: [
          if (_supportsThinking && currentConfig != null)
            AiThinkingControl(configId: currentConfig.id),
          IconButton(
            tooltip: '历史分析',
            icon: const AppIcon(icon: Icons.history, size: 22),
            onPressed: _sending ? null : _showHistory,
          ),
          IconButton(
            tooltip: '新建对话',
            icon: const AppIcon(icon: Icons.add_comment_outlined, size: 22),
            onPressed: _sending ? null : _newConversation,
          ),
          const SizedBox(width: XpSpacing.xs),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            color: scheme.surfaceContainerHighest,
            padding: const EdgeInsets.symmetric(
              horizontal: XpSpacing.l,
              vertical: XpSpacing.s,
            ),
            child: Text(
              '${widget.listName} · ${_data.count} 笔 · '
              '实际 ¥${formatYuan(_data.expense - _data.income)}'
              '${_data.income > 0 ? '（收入 ¥${formatYuan(_data.income)} 已抵扣）' : ''}'
              ' · 含备注（脱敏）',
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: messages.isEmpty && !_sending
                ? _EmptyHint(
                    suggestions: _suggestions,
                    onPick: (s) {
                      _inputCtrl.text = s;
                      _inputCtrl.selection = TextSelection.collapsed(
                        offset: s.length,
                      );
                    },
                  )
                : ListView.builder(
                    controller: _scrollCtrl,
                    padding: const EdgeInsets.all(XpSpacing.l),
                    itemCount: messages.length + (_sending ? 1 : 0),
                    itemBuilder: (context, i) {
                      if (i >= messages.length) {
                        return _LiveListAssistant(
                          text: _liveText,
                          traces: _liveTraces,
                        );
                      }
                      final m = messages[i];
                      return AiChatBubble(
                        role: m.role,
                        content: m.content,
                        error: m.error,
                        traces: m.traces,
                      );
                    },
                  ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                XpSpacing.l,
                0,
                XpSpacing.l,
                XpSpacing.m,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: XpTextField(
                      controller: _inputCtrl,
                      minLines: 1,
                      maxLines: 4,
                      hintText: '问问这次花了多少…',
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      borderRadius: XpRadius.pill,
                    ),
                  ),
                  const SizedBox(width: XpSpacing.s),
                  if (_sending)
                    IconButton.filled(
                      onPressed: _stop,
                      tooltip: '停止生成',
                      icon: const Icon(Icons.stop_rounded, size: 20),
                    )
                  else
                    IconButton.filled(
                      onPressed: _send,
                      tooltip: '发送',
                      icon: const Icon(Icons.arrow_upward, size: 20),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LiveListAssistant extends StatelessWidget {
  const _LiveListAssistant({required this.text, required this.traces});

  final String text;
  final List<AiToolTrace> traces;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    if (text.isEmpty && traces.isEmpty) {
      return Align(
        alignment: Alignment.centerLeft,
        child: Container(
          margin: const EdgeInsets.only(bottom: XpSpacing.s),
          padding: const EdgeInsets.symmetric(
            horizontal: XpSpacing.m,
            vertical: XpSpacing.s,
          ),
          decoration: ShapeDecoration(
            color: scheme.surfaceContainerHighest,
            shape: XpShape.smooth(
              borderRadius: BorderRadius.circular(XpRadius.m),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: XpSpacing.s),
              Text(
                'AI 正在阅读这份清单…',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (text.isNotEmpty) AiChatBubble(role: 'assistant', content: text),
        if (traces.isNotEmpty)
          ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.sizeOf(context).width * 0.86,
            ),
            child: AiTraceList(traces: traces),
          ),
      ],
    );
  }
}

class _EmptyHint extends StatelessWidget {
  const _EmptyHint({required this.suggestions, required this.onPick});

  final List<String> suggestions;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return ListView(
      padding: const EdgeInsets.all(XpSpacing.xl),
      children: [
        const SizedBox(height: XpSpacing.xl),
        AppIcon(icon: Icons.insights_outlined, size: 40, color: scheme.primary),
        const SizedBox(height: XpSpacing.m),
        Text(
          '这份清单已经交给 AI 了',
          textAlign: TextAlign.center,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: XpSpacing.xs),
        Text(
          '可以直接问，也可以点下面的问题。',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: XpSpacing.xl),
        for (final s in suggestions)
          Padding(
            padding: const EdgeInsets.only(bottom: XpSpacing.s),
            child: Material(
              color: scheme.surfaceContainerHighest,
              borderRadius: XpRadius.card,
              child: InkWell(
                borderRadius: XpRadius.card,
                onTap: () => onPick(s),
                child: Padding(
                  padding: const EdgeInsets.all(XpSpacing.m),
                  child: Text(s, style: theme.textTheme.bodyMedium),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
