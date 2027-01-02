/// 识屏记账结果 → 跟 AI 反馈调整识别结果。
///
/// 用户带着当前待确认的识别结果进入聊天，直接告诉 AI 哪里识别不对、应该
/// 怎么改；AI 回复说明，并在明确要修改时给出一个 `xu-adjust` JSON 代码块，
/// 用户确认后把调整应用到这条待确认草稿（仍然只改候选，不直接入账）。
library;

import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/amount.dart';
import '../../data/database/app_database.dart';
import '../../domain/ai/ai_capability.dart';
import '../../domain/ai/ai_config.dart';
import '../../domain/ai/ai_service.dart';
import '../../domain/ai/ai_types.dart';
import '../../domain/ai_bookkeeping/ai_bill_parser.dart';
import '../../state/auto_capture_provider.dart';
import '../../state/providers.dart';
import '../layout/xp_page_scaffold_mixin.dart';
import '../tokens/design_tokens.dart';
import '../widgets/ai_chat_bubble.dart';
import '../widgets/xp_button.dart';
import '../widgets/xp_card.dart';
import '../widgets/xp_empty_state.dart';
import '../widgets/xp_snack.dart';
import '../widgets/xp_text_field.dart';
import 'ai_settings_page.dart';

class AiDraftFeedbackPage extends ConsumerStatefulWidget {
  const AiDraftFeedbackPage({super.key, required this.draftId});

  /// 待确认草稿 id（和识别结果页用同一个候选）。
  final String draftId;

  @override
  ConsumerState<AiDraftFeedbackPage> createState() =>
      _AiDraftFeedbackPageState();
}

class _FeedbackTurn {
  _FeedbackTurn({
    required this.isUser,
    this.text = '',
    this.error,
    this.adjustment,
    this.changes = const [],
  });

  final bool isUser;
  final String text;
  final String? error;

  /// AI 给出的调整（单笔交易 JSON，来自 ```xu-adjust 代码块）。
  final Map<String, dynamic>? adjustment;

  /// 给用户看的改动摘要（"分类：咖啡 → 餐饮/咖啡"）。
  final List<String> changes;
}

class _AiDraftFeedbackPageState extends ConsumerState<AiDraftFeedbackPage>
    with XpPageScaffold<AiDraftFeedbackPage> {
  final TextEditingController _inputCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();
  final List<_FeedbackTurn> _turns = [];

  AutoCaptureDraft? _draft;
  bool _loading = true;
  bool _sending = false;
  bool _applying = false;

  @override
  void initState() {
    super.initState();
    _loadDraft();
  }

  @override
  void dispose() {
    _inputCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadDraft() async {
    final draft = await ref.read(autoCaptureRepoProvider).byId(widget.draftId);
    if (!mounted) return;
    setState(() {
      _draft = draft;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final aiState = ref.watch(aiConfigProvider);
    ref.watch(aiCapabilitiesProvider);
    final configured = aiState.isConfigured;
    final draft = _draft;
    return buildXpScaffold(
      loading: _loading,
      appBar: AppBar(title: const Text('跟 AI 反馈')),
      body: _loading
          ? const SizedBox.shrink()
          : draft == null
          ? _missing()
          : !configured
          ? _needConfig()
          : _chatBody(draft),
    );
  }

  Widget _missing() {
    return Center(
      child: XpEmptyState(
        icon: Icons.task_alt,
        title: '这条待确认已处理',
        message: '可能已经在别处确认或放弃了，返回看看其他待办。',
        actionLabel: '返回',
        onAction: () => Navigator.of(context).maybePop(),
      ),
    );
  }

  Widget _needConfig() {
    return Center(
      child: XpEmptyState(
        icon: Icons.smart_toy_outlined,
        title: '还没有可用的 AI 模型',
        message: '先到 AI 设置完成模型配置，再回来让 AI 帮你调整识别结果。',
        actionLabel: '去 AI 设置',
        onAction: () => Navigator.of(
          context,
        ).push(XpRoute(builder: (_) => const AiSettingsPage())),
      ),
    );
  }

  Widget _chatBody(AutoCaptureDraft draft) {
    final categories =
        ref.watch(categoriesProvider).value ?? const <Category>[];
    final accounts = ref.watch(accountsProvider).value ?? const <Account>[];
    final tags = ref.watch(tagsProvider).value ?? const <Tag>[];
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            XpSpacing.l,
            XpSpacing.s,
            XpSpacing.l,
            0,
          ),
          child: _contextCard(draft, categories, accounts, tags),
        ),
        const SizedBox(height: XpSpacing.s),
        Expanded(
          child: _turns.isEmpty && !_sending
              ? ListView(
                  padding: const EdgeInsets.fromLTRB(
                    XpSpacing.l,
                    XpSpacing.s,
                    XpSpacing.l,
                    XpSpacing.l,
                  ),
                  children: [_hintCard()],
                )
              : ListView.builder(
                  controller: _scrollCtrl,
                  padding: const EdgeInsets.fromLTRB(
                    XpSpacing.l,
                    XpSpacing.s,
                    XpSpacing.l,
                    XpSpacing.l,
                  ),
                  itemCount: _turns.length + (_sending ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index >= _turns.length) {
                      return const _ThinkingBubble();
                    }
                    final turn = _turns[index];
                    if (turn.isUser) {
                      return AiChatBubble(role: 'user', content: turn.text);
                    }
                    if (turn.error != null) {
                      return AiChatBubble(
                        role: 'assistant',
                        content: turn.error!,
                        error: turn.error,
                      );
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AiChatBubble(role: 'assistant', content: turn.text),
                        if (turn.adjustment != null && turn.changes.isNotEmpty)
                          _adjustmentCard(turn),
                      ],
                    );
                  },
                ),
        ),
        _inputBar(),
      ],
    );
  }

  Widget _contextCard(
    AutoCaptureDraft draft,
    List<Category> categories,
    List<Account> accounts,
    List<Tag> tags,
  ) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final merchant = (draft.merchant ?? '').trim();
    final amount = draft.amount == null
        ? '金额待补'
        : '¥${formatYuan(draft.amount!)}';
    final category = _categoryNameOf(draft, categories) ?? '分类待确认';
    final account = _accountNameOf(draft, accounts) ?? '账户待确认';
    return XpCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '正在调整的识别结果',
            style: theme.textTheme.labelSmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            '${_typeLabel(draft.type)} · $amount · ${merchant.isEmpty ? '商户待补' : merchant}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '$category · $account',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _hintCard() {
    final theme = Theme.of(context);
    return XpCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '直接告诉 AI 哪里识别得不对',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: XpSpacing.xs),
          Text(
            '比如：\n'
            '· “这是昨天早上的早餐，应该记到餐饮，用花呗”\n'
            '· “金额不对，应该是 19.9”\n'
            '· “分类应该是餐饮/咖啡，不是饮品”\n\n'
            'AI 会先理解你的意思；明确要改的字段会生成一份调整建议，'
            '你确认后才会应用到这条识别结果（不会直接入账）。',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _adjustmentCard(_FeedbackTurn turn) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: XpSpacing.m),
      child: XpCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.tune, size: 18, color: scheme.primary),
                const SizedBox(width: XpSpacing.s),
                Expanded(
                  child: Text(
                    'AI 建议这样调整',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: XpSpacing.xs),
            for (final line in turn.changes)
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text(
                  '· $line',
                  style: theme.textTheme.bodySmall?.copyWith(height: 1.4),
                ),
              ),
            const SizedBox(height: XpSpacing.s),
            XpButton(
              onPressed: _applying ? null : () => _applyAdjustment(turn),
              icon: Icons.check_rounded,
              height: 40,
              expand: true,
              child: Text(_applying ? '正在应用…' : '应用调整'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _inputBar() {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          XpSpacing.l,
          XpSpacing.s,
          XpSpacing.l,
          XpSpacing.s,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: XpTextField(
                controller: _inputCtrl,
                hintText: '告诉 AI 哪里识别不对、应该怎么改…',
                minLines: 1,
                maxLines: 4,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _send(),
              ),
            ),
            const SizedBox(width: XpSpacing.s),
            IconButton.filled(
              onPressed: _sending || _applying ? null : _send,
              tooltip: '发送',
              icon: _sending
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.arrow_upward, size: 20),
            ),
          ],
        ),
      ),
    );
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollCtrl.hasClients) return;
      _scrollCtrl.animateTo(
        _scrollCtrl.position.maxScrollExtent,
        duration: XpMotion.micro,
        curve: XpMotion.easeOut,
      );
    });
  }

  Future<void> _send() async {
    final text = _inputCtrl.text.trim();
    if (text.isEmpty || _sending || _applying) return;
    final draft = _draft;
    if (draft == null) return;
    final aiState = ref.read(aiConfigProvider);
    final config = aiState.current;
    if (config == null || !aiState.isConfigured) {
      showXpSnack(context, '请先到 AI 设置完成模型配置', error: true);
      return;
    }
    final cap = ref
        .read(aiCapabilitiesProvider.notifier)
        .stateOf(config, AiCapability.textChat);
    if (cap == AiCapabilityState.unsupported) {
      showXpSnack(context, '当前 AI 模型不支持文本对话，请到 AI 设置更换模型', error: true);
      return;
    }
    final history = [
      for (final t in _turns)
        if (t.error == null)
          AiMessage(role: t.isUser ? 'user' : 'assistant', content: t.text),
    ];
    _inputCtrl.clear();
    setState(() {
      _turns.add(_FeedbackTurn(isUser: true, text: text));
      _sending = true;
    });
    _scrollToBottom();
    final client = AiClient(config);
    try {
      final categories = await ref.read(categoriesProvider.future);
      final accounts = await ref.read(accountsProvider.future);
      final tags = await ref.read(tagsProvider.future);
      final base = (await ref.read(baseCurrencyProvider.future)).trim();
      final systemPrompt = _systemPrompt(
        draft: draft,
        categories: categories,
        accounts: accounts,
        tags: tags,
        baseCurrency: base,
      );
      final reply = await client
          .chat(
            systemPrompt: systemPrompt,
            history: history,
            userMessage: text,
            thinkingLevel: AiThinkingLevel.off,
          )
          .timeout(const Duration(seconds: 60));
      if (!mounted) return;
      final parsed = _parseReply(reply);
      Map<String, dynamic>? adjustment;
      List<String> changes = const [];
      if (parsed.tx != null) {
        final raw = parsed.tx!;
        final described = _describeChanges(
          draft,
          raw,
          categories,
          accounts,
          tags,
        );
        if (described.isNotEmpty) {
          adjustment = raw;
          changes = described;
        }
      }
      setState(() {
        _turns.add(
          _FeedbackTurn(
            isUser: false,
            text: parsed.display,
            adjustment: adjustment,
            changes: changes,
          ),
        );
        _sending = false;
      });
      _scrollToBottom();
    } on TimeoutException {
      if (!mounted) return;
      setState(() {
        _turns.add(_FeedbackTurn(isUser: false, error: 'AI 回复超时，请稍后重试'));
        _sending = false;
      });
      _scrollToBottom();
    } on AiApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _turns.add(
          _FeedbackTurn(
            isUser: false,
            error: e.kind == AiApiErrorKind.auth
                ? 'AI 配置错误：${e.message}'
                : 'AI 回复失败：${e.message}',
          ),
        );
        _sending = false;
      });
      _scrollToBottom();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _turns.add(_FeedbackTurn(isUser: false, error: 'AI 回复失败：$e'));
        _sending = false;
      });
      _scrollToBottom();
    } finally {
      client.dispose();
    }
  }

  Future<void> _applyAdjustment(_FeedbackTurn turn) async {
    final draft = _draft;
    final raw = turn.adjustment;
    if (draft == null || raw == null || _applying) return;
    setState(() => _applying = true);
    try {
      final categories = await ref.read(categoriesProvider.future);
      final accounts = await ref.read(accountsProvider.future);
      final tags = await ref.read(tagsProvider.future);
      final base = (await ref.read(baseCurrencyProvider.future)).trim();
      final payload = jsonEncode({
        'isTransaction': true,
        'reason': '',
        'transactions': [raw],
      });
      final ctx = AiBillParseContext(
        categories: categories,
        accounts: accounts,
        tags: tags,
        baseCurrency: base.isEmpty ? 'CNY' : base,
        nowMs: DateTime.now().millisecondsSinceEpoch,
      );
      final parsed = AiBillParser.parse(payload, context: ctx);
      if (!parsed.isTransaction || parsed.bills.isEmpty) {
        throw const AiBillFormatException('AI 没有给出有效的调整结果');
      }
      final bill = parsed.bills.first;
      String str(String key) => (raw[key] ?? '').toString().trim();
      final rawType = str('type');
      final rawAmount = str('amount');
      final rawTime = str('time');
      final rawMerchant = str('merchant');
      final rawCategory = str('category');
      final rawAccount = str('account');
      final rawTags = raw['tags'] is List
          ? [
              for (final e in raw['tags'] as List)
                if (e.toString().trim().isNotEmpty) e.toString().trim(),
            ]
          : const <String>[];
      final rawNote = str('note');
      final rawCurrency = str('currency');
      final rawTxId = str('txId');

      if (rawType.isNotEmpty &&
          !const [
            'expense',
            'income',
            'refund',
            'transfer',
          ].contains(bill.type)) {
        throw AiBillFormatException('AI 给出的类型「$rawType」无效');
      }
      if (rawAmount.isNotEmpty && bill.amount == null) {
        throw AiBillFormatException('AI 给出的金额「$rawAmount」无法解析');
      }
      if (rawTime.isNotEmpty && bill.time == null) {
        throw AiBillFormatException('AI 给出的时间「$rawTime」无法解析');
      }
      if (rawCategory.isNotEmpty && bill.categoryId == null) {
        throw AiBillFormatException('分类「$rawCategory」不在当前账本里，请让 AI 从可用分类里选');
      }
      if (rawAccount.isNotEmpty && bill.accountId == null) {
        throw AiBillFormatException('账户「$rawAccount」不在当前账本里，请让 AI 从可用账户里选');
      }
      if (rawTags.isNotEmpty && bill.tagIds.length != rawTags.length) {
        throw const AiBillFormatException('标签在当前账本里匹配不到，请让 AI 从可用标签里选');
      }

      final nextAmount = rawAmount.isNotEmpty
          ? (bill.amount ?? draft.amount)
          : draft.amount;
      final nextType = rawType.isNotEmpty ? bill.type : draft.type;
      final nextTime = rawTime.isNotEmpty
          ? (bill.time ?? draft.time)
          : draft.time;
      final nextMerchant = rawMerchant.isNotEmpty
          ? (bill.merchant ?? draft.merchant)
          : draft.merchant;
      final nextCategory = rawCategory.isNotEmpty
          ? bill.categoryId
          : draft.categoryId;
      final nextAccount = rawAccount.isNotEmpty
          ? bill.accountId
          : draft.accountId;
      final nextTags = rawTags.isNotEmpty ? bill.tagIds : null;
      final nextNote = rawNote.isNotEmpty ? rawNote : draft.note;
      final nextCurrency = rawCurrency.isNotEmpty
          ? rawCurrency.toUpperCase()
          : draft.currencyCode;
      final nextTxId = rawTxId.isNotEmpty ? rawTxId : draft.txId;
      final nextConfidence =
          raw.containsKey('confidence') && bill.confidence > 0
          ? bill.confidence
          : draft.confidence;

      String nextAiResult;
      try {
        final map = draft.aiResult == null || draft.aiResult!.trim().isEmpty
            ? <String, dynamic>{}
            : (jsonDecode(draft.aiResult!) as Map).cast<String, dynamic>();
        map['confidence'] = nextConfidence;
        map['needsConfirm'] = bill.needsConfirm;
        if ((bill.evidence ?? '').trim().isNotEmpty) {
          map['evidence'] = bill.evidence;
        }
        nextAiResult = jsonEncode(map);
      } catch (_) {
        nextAiResult = jsonEncode({'needsConfirm': bill.needsConfirm});
      }

      final changed =
          nextAmount != draft.amount ||
          nextType != draft.type ||
          nextTime != draft.time ||
          nextMerchant != draft.merchant ||
          nextCategory != draft.categoryId ||
          nextAccount != draft.accountId ||
          nextTags != null ||
          nextNote != draft.note ||
          nextCurrency != draft.currencyCode ||
          nextTxId != draft.txId ||
          nextConfidence != draft.confidence ||
          nextAiResult != draft.aiResult;
      if (!changed) {
        if (!mounted) return;
        setState(() => _applying = false);
        showXpSnack(context, 'AI 的调整和当前结果一致，没有需要应用的变化');
        return;
      }

      await ref
          .read(autoCaptureRepoProvider)
          .applyAdjustment(
            draft.id,
            amount: nextAmount,
            type: nextType,
            merchant: nextMerchant,
            time: nextTime,
            note: nextNote,
            txId: nextTxId,
            currencyCode: nextCurrency,
            categoryId: nextCategory,
            suggestedCategoryName: rawCategory.isNotEmpty
                ? bill.categoryName
                : null,
            accountId: nextAccount,
            tagIds: nextTags,
            confidence: nextConfidence,
            aiResult: nextAiResult,
          );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on AiBillFormatException catch (e) {
      if (!mounted) return;
      setState(() => _applying = false);
      showXpSnack(context, e.message, error: true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _applying = false);
      showXpSnack(context, '应用失败：$e', error: true);
    }
  }

  // ---------- 提示词与解析 ----------

  String _systemPrompt({
    required AutoCaptureDraft draft,
    required List<Category> categories,
    required List<Account> accounts,
    required List<Tag> tags,
    required String baseCurrency,
  }) {
    final byId = {for (final c in categories) c.id: c};
    final expense = <String>[];
    final income = <String>[];
    for (final c in categories) {
      final path = AiBillParser.categoryPathOf(c, byId);
      if (c.type == 'expense') {
        expense.add(path);
      } else if (c.type == 'income') {
        income.add(path);
      }
    }
    final accountNames = [
      for (final a in accounts)
        if (a.enabled) a.name,
    ];
    final tagNames = [for (final t in tags) t.name];
    final draftJson = jsonEncode(
      _draftContext(draft, categories, accounts, tags),
    );
    final rawText = (draft.rawText ?? '').trim();
    final now = _formatTime(DateTime.now().millisecondsSinceEpoch);
    return '''
你是 XuPurse 记账 App 的「识别结果调整助手」。用户正在核对一条待确认的记账识别结果，并会通过聊天告诉你哪里识别得不对、应该怎么调整。请先准确理解用户意图，用简短中文回复。

当用户明确要求修改这条识别结果时，请在回复末尾给出一个语言标记为 xu-adjust 的代码块，内容是一个 JSON 对象：
```xu-adjust
{"isTransaction": true, "reason": "", "transactions": [
  {"type": "expense", "amount": "9.90", "currency": "CNY", "time": "2027-01-01 08:30",
   "merchant": "瑞幸咖啡", "category": "餐饮/咖啡", "tags": [], "account": "支付宝",
   "txId": null, "note": "", "evidence": "", "confidence": 0.95, "needsConfirm": []}
]}
```
规则：
1. 代码块里只给出这一笔调整后的完整交易（未改动的字段保持当前结果里的值；无法确定的字段写 null）；不要输出多笔。
2. type 取值：expense 支出 / income 收入 / refund 退款 / transfer 转账或还款。
3. amount 为以元为单位的数字字符串；currency 为 ISO 4217 币种代码（一般 CNY）。
4. time 用绝对时间格式 YYYY-MM-DD HH:mm；只知道日期不知道时刻时写 00:00，并在 needsConfirm 中说明。
5. category 必须从下方分类列表里原样选择一个完整路径；account 必须从下方账户列表选择；tags 只能从下方标签列表选择；没有就写 null 或 []，禁止自创。
6. 不需要修改时不要输出代码块，只回复文字。
7. 只按用户这次的要求调整当前识别结果，不要生成或确认账单。
8. 如果用户只是提问/讨论，先用文字回答；只有明确要求修改时才带代码块。

当前时间：$now
本位币：${baseCurrency.isEmpty ? 'CNY' : baseCurrency}
当前待确认结果（JSON）：
$draftJson
原始识别文本：
${rawText.isEmpty ? '（无）' : rawText}

可用分类：
支出分类：${expense.isEmpty ? '（无）' : expense.join('、')}
收入分类：${income.isEmpty ? '（无）' : income.join('、')}
可用账户：${accountNames.isEmpty ? '（无）' : accountNames.join('、')}
可用标签：${tagNames.isEmpty ? '（无）' : tagNames.join('、')}
''';
  }

  Map<String, Object?> _draftContext(
    AutoCaptureDraft draft,
    List<Category> categories,
    List<Account> accounts,
    List<Tag> tags,
  ) {
    return {
      'type': draft.type,
      'amount': draft.amount == null ? null : formatYuan(draft.amount!),
      'currency': draft.currencyCode,
      'time': draft.time == null ? null : _formatTime(draft.time!),
      'merchant': draft.merchant,
      'category': _categoryNameOf(draft, categories),
      'account': _accountNameOf(draft, accounts),
      'tags': _tagNamesOf(draft, tags),
      'txId': draft.txId,
      'note': draft.note,
      'needsConfirm': _aiNeedsConfirm(draft),
      'confidence': (draft.confidence / 100).toStringAsFixed(2),
    };
  }

  ({String display, Map<String, dynamic>? tx}) _parseReply(String reply) {
    final re = RegExp(r'```(?:xu-adjust|json)?[ \t]*\r?\n([\s\S]*?)```');
    var display = reply;
    Map<String, dynamic>? tx;
    for (final m in re.allMatches(reply)) {
      final body = m.group(1) ?? '';
      try {
        final decoded = jsonDecode(body);
        if (decoded is! Map) continue;
        final map = decoded.cast<String, dynamic>();
        final list = map['transactions'];
        Map<String, dynamic>? candidate;
        if (list is List && list.isNotEmpty && list.first is Map) {
          candidate = (list.first as Map).cast<String, dynamic>();
        } else if (map.containsKey('type') ||
            map.containsKey('amount') ||
            map.containsKey('merchant') ||
            map.containsKey('category')) {
          candidate = map;
        }
        if (candidate != null) {
          tx = candidate;
          display = reply.replaceRange(m.start, m.end, '').trim();
          break;
        }
      } catch (_) {
        // 不是有效的调整代码块，按普通文字展示。
      }
    }
    return (display: display.isEmpty ? '（已生成调整建议）' : display, tx: tx);
  }

  List<String> _describeChanges(
    AutoCaptureDraft draft,
    Map<String, dynamic> raw,
    List<Category> categories,
    List<Account> accounts,
    List<Tag> tags,
  ) {
    final changes = <String>[];
    String str(String key) => (raw[key] ?? '').toString().trim();

    final rawType = str('type');
    if (rawType.isNotEmpty && rawType != draft.type) {
      changes.add('类型：${_typeLabel(draft.type)} → ${_typeLabel(rawType)}');
    }
    final rawAmount = str('amount');
    if (rawAmount.isNotEmpty) {
      final numeric = rawAmount.replaceAll(RegExp(r'[^0-9.\-]'), '');
      final target = double.tryParse(numeric);
      final current = draft.amount == null ? null : draft.amount! / 10000;
      if (target != null &&
          (current == null || (current - target).abs() > 1e-6)) {
        changes.add(
          '金额：${draft.amount == null ? '待补' : '¥${formatYuan(draft.amount!)}'} → ¥$rawAmount',
        );
      }
    }
    final rawTime = str('time');
    final currentTime = draft.time == null ? null : _formatTime(draft.time!);
    if (rawTime.isNotEmpty && rawTime != currentTime) {
      changes.add('时间：${currentTime ?? '待补'} → $rawTime');
    }
    final rawMerchant = str('merchant');
    final currentMerchant = (draft.merchant ?? '').trim();
    if (rawMerchant.isNotEmpty && rawMerchant != currentMerchant) {
      changes.add(
        '商户：${currentMerchant.isEmpty ? '待补' : currentMerchant} → $rawMerchant',
      );
    }
    final rawCategory = str('category');
    final currentCategory = _categoryNameOf(draft, categories);
    if (rawCategory.isNotEmpty && rawCategory != (currentCategory ?? '')) {
      changes.add('分类：${currentCategory ?? '待确认'} → $rawCategory');
    }
    final rawAccount = str('account');
    final currentAccount = _accountNameOf(draft, accounts);
    if (rawAccount.isNotEmpty && rawAccount != (currentAccount ?? '')) {
      changes.add('账户：${currentAccount ?? '待确认'} → $rawAccount');
    }
    if (raw['tags'] is List) {
      final rawTags = [
        for (final e in raw['tags'] as List)
          if (e.toString().trim().isNotEmpty) e.toString().trim(),
      ];
      final currentTags = _tagNamesOf(draft, tags);
      if (rawTags.isNotEmpty && !_sameList(rawTags, currentTags)) {
        changes.add(
          '标签：${currentTags.isEmpty ? '无' : currentTags.join('、')} → ${rawTags.join('、')}',
        );
      }
    }
    final rawNote = str('note');
    final currentNote = (draft.note ?? '').trim();
    if (rawNote.isNotEmpty && rawNote != currentNote) {
      changes.add('备注：${currentNote.isEmpty ? '无' : currentNote} → $rawNote');
    }
    final rawCurrency = str('currency');
    if (rawCurrency.isNotEmpty &&
        rawCurrency.toUpperCase() != (draft.currencyCode ?? '').toUpperCase()) {
      changes.add(
        '币种：${draft.currencyCode ?? '待定'} → ${rawCurrency.toUpperCase()}',
      );
    }
    return changes;
  }

  // ---------- 小工具 ----------

  static bool _sameList(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  static String? _categoryNameOf(
    AutoCaptureDraft draft,
    List<Category> categories,
  ) {
    final byId = {for (final c in categories) c.id: c};
    final cat = draft.categoryId == null ? null : byId[draft.categoryId];
    final name = cat != null
        ? AiBillParser.categoryPathOf(cat, byId)
        : (draft.suggestedCategoryName ?? '').trim();
    return name.isEmpty ? null : name;
  }

  static String? _accountNameOf(
    AutoCaptureDraft draft,
    List<Account> accounts,
  ) {
    if (draft.accountId == null) return null;
    for (final a in accounts) {
      if (a.id == draft.accountId) return a.name;
    }
    return null;
  }

  static List<String> _tagIdsOf(AutoCaptureDraft draft) {
    final raw = draft.tagIds;
    if (raw == null || raw.trim().isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return [
          for (final e in decoded)
            if (e is String && e.trim().isNotEmpty) e,
        ];
      }
    } catch (_) {}
    return const [];
  }

  static List<String> _tagNamesOf(AutoCaptureDraft draft, List<Tag> tags) {
    final ids = _tagIdsOf(draft);
    if (ids.isEmpty) return const [];
    final byId = {for (final t in tags) t.id: t};
    return [
      for (final id in ids)
        if (byId[id] != null) byId[id]!.name,
    ];
  }

  static List<String> _aiNeedsConfirm(AutoCaptureDraft draft) {
    final raw = draft.aiResult;
    if (raw == null || raw.trim().isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return const [];
      final list = decoded['needsConfirm'];
      if (list is! List) return const [];
      return [
        for (final e in list)
          if (e.toString().trim().isNotEmpty) e.toString(),
      ];
    } catch (_) {
      return const [];
    }
  }

  static String _typeLabel(String type) => switch (type) {
    'income' => '收入',
    'refund' => '退款',
    'transfer' => '转账',
    _ => '支出',
  };

  static String _formatTime(int ms) {
    final dt = DateTime.fromMillisecondsSinceEpoch(ms);
    String two(int v) => v.toString().padLeft(2, '0');
    return '${dt.year}-${two(dt.month)}-${two(dt.day)} '
        '${two(dt.hour)}:${two(dt.minute)}';
  }
}

class _ThinkingBubble extends StatelessWidget {
  const _ThinkingBubble();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: XpSpacing.s),
      child: Row(
        children: [
          const SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          const SizedBox(width: XpSpacing.s),
          Text(
            'AI 正在思考…',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
