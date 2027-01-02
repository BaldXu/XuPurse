/// AI 记账理解引擎：把「截图 / 文字」统一理解成结构化交易草稿。
///
/// 目前接入截图记账（图片输入）；后续语音记账与 AI 手动记账复用同一入口，
/// 只换输入形态，不各自维护一套分类与校验逻辑。
library;

import 'dart:async';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../ai/ai_adapter_factory.dart';
import '../ai/ai_config.dart';
import '../ai/ai_types.dart';
import 'ai_bill_draft.dart';
import 'ai_bill_parser.dart';

class AiBookkeepingEngine {
  AiBookkeepingEngine({http.Client? client}) : _client = client;

  final http.Client? _client;

  /// 系统提示词：把当前账本的分类 / 账户 / 标签与业务规则一起给模型。
  String buildSystemPrompt(AiBillParseContext context) {
    final byId = {for (final c in context.categories) c.id: c};
    final categoryLines = <String>[];
    for (final type in const ['expense', 'income']) {
      final label = type == 'expense' ? '支出分类' : '收入分类';
      final paths = <String>[
        for (final c in context.categories)
          if (c.type == type) AiBillParser.categoryPathOf(c, byId),
      ];
      categoryLines.add('$label：${paths.isEmpty ? '（无）' : paths.join('、')}');
    }
    final accountNames = [
      for (final a in context.accounts)
        if (a.enabled) a.name,
    ];
    final tagNames = [for (final t in context.tags) t.name];

    return '''
你是 XuPurse 记账 App 的交易理解引擎。请阅读用户提供的内容（截图或文字），提取其中真实发生的交易，只输出一个 JSON 对象，不要输出任何解释或 Markdown 代码块。

输出格式：
{
  "isTransaction": true,
  "reason": "",
  "transactions": [
    {
      "type": "expense",
      "amount": "12.50",
      "currency": "CNY",
      "time": "2026-01-01 12:30",
      "merchant": "瑞幸咖啡",
      "category": "餐饮/饮品",
      "tags": [],
      "account": "花呗",
      "txId": null,
      "note": "",
      "evidence": "支付成功 ¥12.50 瑞幸咖啡",
      "confidence": 0.9,
      "needsConfirm": []
    }
  ]
}

字段说明：
- type：expense 支出 / income 收入 / refund 退款 / transfer 转账或还款 / unknown 无法判断
- amount：以元为单位的数字字符串，只填内容中明确出现的金额，不带货币符号；没有就 null
- currency：ISO 4217 货币代码（¥ 一般视为 CNY）；无法判断就 null
- time：交易时间，格式 YYYY-MM-DD HH:mm；内容里没有明确时间就 null，禁止编造或推断
- merchant：商家、收款方或对方名称；没有就 null
- category：只能从下面的分类列表中原样选择一个完整路径；没有合适的就 null，禁止自创分类
- tags：只能从下面的标签列表中选择，没有就 []
- account：只能从下面的账户列表中原样选择；不确定就 null
- txId：交易单号 / 订单号，没有就 null
- note：交易备注、商品说明等简短文字
- needsConfirm：需要用户确认的因素，如「分类不确定」「金额可能包含优惠」；没有就 []
- confidence：0 到 1 的识别把握

当前账本：
- 当前时间：${_formatTime(context.nowMs)}
- 本位币：${context.baseCurrency}
${categoryLines.join('\n')}
- 账户列表：${accountNames.isEmpty ? '（无）' : accountNames.join('、')}
- 标签列表：${tagNames.isEmpty ? '（无）' : tagNames.join('、')}

规则：
1. 内容必须确实代表已经发生的交易才填 isTransaction=true。商品浏览页、支付页面但尚未完成、聊天记录、账单列表 / 汇总页、资产或设置页等，一律 isTransaction=false、transactions=[]，并在 reason 中说明原因。
2. 结合交易语义判断方向：不要简单按商家名称映射固定分类（例如瑞幸咖啡通常是餐饮 / 饮品、滴滴出行通常是交通 / 打车、Steam 通常是娱乐 / 游戏）；Apple.com/bill 等需要结合交易内容判断，不能直接认定为会员订阅；信用卡还款属于 transfer，不是普通消费。
3. 金额、时间、商家只能来自内容，禁止编造。缺失或不明确的字段填 null，并写入 needsConfirm。内容里说「今天 / 昨天 / 前天 / 早上 / 下午」等相对时间时，按上面的「当前时间」换算成具体的 YYYY-MM-DD HH:mm；只说了日期没说明时刻就不写时刻。金额可能是中文数字（如十五块、二十八）时换算成数字。
4. 分类必须结合当前账本的分类列表、交易内容与用户习惯选择，禁止自造；没有把握就 null。
5. 一次内容包含多笔交易时全部列出，不要合并成一笔。
6. 只输出 JSON。
''';
  }

  /// 分析图片输入（截图记账）。
  Future<AiBookkeepingResult> analyzeImage({
    required AiConfig config,
    required Uint8List imageBytes,
    required String systemPrompt,
    required String sourceLabel,
    required int capturedAt,
    required AiBillParseContext context,
    String mimeType = 'image/jpeg',
  }) {
    final time = _formatTime(capturedAt);
    final userText = '截图来源：$sourceLabel。\n截图时间：$time。\n请识别这张截图中的交易。';
    return _run(
      config: config,
      systemPrompt: systemPrompt,
      userText: userText,
      context: context,
      attachment: AiMediaAttachment(
        kind: 'image',
        mimeType: mimeType,
        bytes: imageBytes,
      ),
    );
  }

  /// 分析文本输入（后续语音记账 / 手动文本记账共用）。
  Future<AiBookkeepingResult> analyzeText({
    required AiConfig config,
    required String text,
    required String systemPrompt,
    required String sourceLabel,
    required AiBillParseContext context,
  }) {
    final userText = '输入来源：$sourceLabel。\n用户内容：\n$text';
    return _run(
      config: config,
      systemPrompt: systemPrompt,
      userText: userText,
      context: context,
    );
  }

  Future<AiBookkeepingResult> _run({
    required AiConfig config,
    required String systemPrompt,
    required String userText,
    required AiBillParseContext context,
    AiMediaAttachment? attachment,
  }) async {
    final client = _client ?? http.Client();
    final owns = _client == null;
    try {
      final adapter = createAiAdapter(config, client: client);
      final request = AiRequest(
        model: config.model,
        systemPrompt: systemPrompt,
        messages: [AiWireMessage.user(userText)],
        stream: false,
        temperature: config.temperature ?? 0.2,
        maxTokens: config.maxTokens ?? 2048,
        topP: config.topP,
        thinkingLevel: AiThinkingLevel.off,
        attachment: attachment,
        timeout: const Duration(seconds: 30),
      );
      AiTurnResult? result;
      await for (final ev in adapter.run(request)) {
        if (ev is AiTurnDoneEvent) result = ev.result;
      }
      final raw = result?.text ?? '';
      if (raw.trim().isEmpty) {
        throw const AiApiException(
          'AI 未返回识别结果',
          kind: AiApiErrorKind.invalidRequest,
        );
      }
      return AiBillParser.parse(raw, context: context);
    } finally {
      if (owns) client.close();
    }
  }

  static String _formatTime(int ms) {
    final dt = ms > 0
        ? DateTime.fromMillisecondsSinceEpoch(ms)
        : DateTime.now();
    String two(int v) => v.toString().padLeft(2, '0');
    return '${dt.year}-${two(dt.month)}-${two(dt.day)} '
        '${two(dt.hour)}:${two(dt.minute)}';
  }
}
