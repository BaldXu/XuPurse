/// 自动记账：识别结果页（查看 / 编辑 / 确认 / 放弃）。
///
/// 这是自动记账候选的**唯一详情入口**，从动态中心待办、自动记账状态页，
/// 以及以后的通知深链都可以复用 [AutoCaptureResultPage.open]。
///
/// 交互契约（与动态中心配合）：
/// - 确认 → 按识别结果入账，返回 [AutoCaptureResultAction.confirmed]；
/// - 编辑 → 直接把识别结果带进标准「编辑明细」页（[BookkeepingPage] 预填模式），
///   保存即入账，返回 [AutoCaptureResultAction.saved]；
/// - 放弃 → 候选置 ignored，返回 [AutoCaptureResultAction.discarded]；
/// - 什么都不做直接返回 → 返回 null，调用方保持待办原样。
///
/// **栈顶复用**：同一候选已经在栈顶时 [open] 直接返回，不再压入第二个页面。
library;

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/enums.dart';
import '../../core/utils/amount.dart';
import '../../data/database/app_database.dart';
import '../../domain/ai_bookkeeping/ai_source.dart';
import '../../domain/auto_capture/auto_capture_defaults.dart';
import '../../domain/auto_capture/auto_capture_models.dart';
import '../../domain/auto_capture/auto_capture_snapshot.dart';
import '../../state/auto_capture_provider.dart';
import '../../state/default_account_provider.dart';
import '../../state/providers.dart';
import '../layout/xp_page_scaffold_mixin.dart';
import '../tokens/design_tokens.dart';
import '../widgets/app_icon.dart';
import '../widgets/auto_capture_learn_sheet.dart';
import '../widgets/xp_button.dart';
import '../widgets/xp_card.dart';
import '../widgets/xp_empty_state.dart';
import '../widgets/xp_param_row.dart';
import '../widgets/xp_sheet.dart';
import '../widgets/xp_snack.dart';
import 'ai_draft_feedback_page.dart';
import 'bookkeeping_page.dart';

/// 用户在结果页做出的操作（返回给调用方决定提示与后续动作）。
enum AutoCaptureResultAction {
  /// 直接确认入账（未改动字段）。
  confirmed,

  /// 进入记账页改过字段后保存入账。
  saved,

  /// 放弃本次记账。
  discarded,
}

class AutoCaptureResultPage extends ConsumerStatefulWidget {
  const AutoCaptureResultPage({super.key, required this.draftId});

  /// 候选 id（不是候选对象）：页面自己从库里读最新状态，多入口打开都一致。
  final String draftId;

  static const String routePrefix = 'auto_capture_result/';

  /// 当前已经在栈顶展示的候选 id（栈顶复用用）。
  static String? _activeDraftId;

  /// 打开识别结果页。
  ///
  /// - 同一候选已经在栈顶：直接返回 null（复用现有页面，不再压栈）；
  /// - 其余情况正常 push，返回值是用户做出的操作。
  static Future<AutoCaptureResultAction?> open(
    BuildContext context,
    String draftId,
  ) {
    if (_activeDraftId == draftId) return Future.value();
    // 压栈前先占位：连点两下也只会有一次 push（initState 可能晚一帧）。
    _activeDraftId = draftId;
    try {
      return Navigator.of(context).push<AutoCaptureResultAction>(
        XpRoute<AutoCaptureResultAction>(
          settings: RouteSettings(name: '$routePrefix$draftId'),
          builder: (_) => AutoCaptureResultPage(draftId: draftId),
        ),
      );
    } catch (_) {
      if (_activeDraftId == draftId) _activeDraftId = null;
      rethrow;
    }
  }

  @override
  ConsumerState<AutoCaptureResultPage> createState() =>
      _AutoCaptureResultPageState();
}

class _AutoCaptureResultPageState extends ConsumerState<AutoCaptureResultPage>
    with XpPageScaffold<AutoCaptureResultPage> {
  AutoCaptureDraft? _draft;
  bool _loading = true;
  bool _saving = false;
  bool _rawExpanded = false;

  @override
  void initState() {
    super.initState();
    AutoCaptureResultPage._activeDraftId = widget.draftId;
    _load();
  }

  @override
  void dispose() {
    if (AutoCaptureResultPage._activeDraftId == widget.draftId) {
      AutoCaptureResultPage._activeDraftId = null;
    }
    super.dispose();
  }

  Future<void> _load() async {
    final draft = await ref.read(autoCaptureRepoProvider).byId(widget.draftId);
    if (!mounted) return;
    setState(() {
      _draft = draft;
      _loading = false;
    });
  }

  // ---------- 页面 ----------

  @override
  Widget build(BuildContext context) {
    final draft = _draft;
    final categories =
        ref.watch(categoriesProvider).value ?? const <Category>[];
    final accounts = ref.watch(accountsProvider).value ?? const <Account>[];

    return buildXpScaffold(
      loading: _loading,
      appBar: AppBar(title: const Text('识屏记账结果')),
      body: _loading
          ? const SizedBox.shrink()
          : draft == null
          ? _missing(context)
          : Stack(
              children: [
                Positioned.fill(child: _readBody(draft, categories, accounts)),
                // 悬浮在内容之上：不铺底部底栏背景，列表内容从按钮下方滚过。
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: _bottomBar(draft, categories),
                ),
              ],
            ),
    );
  }

  Widget _missing(BuildContext context) {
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

  Widget _readBody(
    AutoCaptureDraft draft,
    List<Category> categories,
    List<Account> accounts,
  ) {
    final prefs = ref.watch(defaultAccountProvider);
    final type = _billTypeOf(draft);
    final suggestedCategory = _resolveCategoryId(draft, categories, type);
    final defaultAccount = _resolveAccountId(draft, accounts, type, prefs);
    final isScreenAi = isAiBookkeepingSource(draft.sourceType);
    final aiNeeds = _aiNeedsConfirm(draft);
    final blockReason = _confirmBlockReason(draft, categories);

    return ListView(
      padding: EdgeInsets.fromLTRB(
        XpSpacing.l,
        XpSpacing.s,
        XpSpacing.l,
        XpSpacing.l +
            44 +
            XpSpacing.s +
            XpSpacing.m +
            MediaQuery.viewPaddingOf(context).bottom,
      ),
      children: [
        _HeroCard(draft: draft, type: type, amount: draft.amount),
        const SizedBox(height: XpSpacing.l),
        _sectionLabel('识别信息'),
        _detailCard(
          draft: draft,
          categoryName: _nameOfCategory(categories, suggestedCategory),
          accountName: _nameOfAccount(accounts, defaultAccount),
        ),
        if (draft.type == 'refund') ...[
          const SizedBox(height: XpSpacing.m),
          _warningCard(
            '这笔被识别成「退款」。退款需要关联原账单，不能直接入账；'
            '如果其实是普通支出/收入，点「编辑」在记账页里改一下类型再保存。',
          ),
        ],
        if (isScreenAi && blockReason != null && draft.type != 'refund') ...[
          const SizedBox(height: XpSpacing.m),
          _warningCard(blockReason),
        ],
        if (aiNeeds.isNotEmpty) ...[
          const SizedBox(height: XpSpacing.m),
          _warningCard('AI 需要你确认：\n${aiNeeds.map((e) => '· $e').join('\n')}'),
        ],
        if ((draft.rawText ?? '').trim().isNotEmpty) ...[
          const SizedBox(height: XpSpacing.l),
          _sectionLabel('识别原文'),
          _rawCard(draft),
        ],
        const SizedBox(height: XpSpacing.m),
        XpCard(
          padding: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          child: XpParamRow(
            leadingIcon: Icons.chat_bubble_outline,
            label: '跟 AI 反馈调整识别结果',
            subtitle: '告诉 AI 哪里识别不对、应该怎么改，确认后再应用',
            onTap: _saving ? null : _openAiFeedback,
          ),
        ),
        if (AutoCaptureSnapshot.tryParse(draft.pageSnapshot)
            case final snapshot? when snapshot.isUsable) ...[
          const SizedBox(height: XpSpacing.l),
          _sectionLabel('识别不准？'),
          XpCard(
            padding: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: XpParamRow(
              leadingIcon: Icons.school_outlined,
              label: '教它识别',
              subtitle: '点一下正确的金额 / 商户文字，下次同页面直接套用',
              onTap: () => _openLearn(draft, snapshot),
            ),
          ),
        ],
        const SizedBox(height: XpSpacing.l),
        Text(
          '识屏记账只生成待确认明细，你确认后才真正入账。',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  // ---------- 底部操作 ----------

  Widget _bottomBar(AutoCaptureDraft draft, List<Category> categories) {
    final scheme = Theme.of(context).colorScheme;
    final blockReason = _confirmBlockReason(draft, categories);
    final cardColor = Theme.of(context).cardTheme.color;
    // 「编辑」的白底：暗色模式 / 半透明卡色时退回不透明表面色，别透出页面底色。
    final whiteBg =
        Theme.of(context).brightness == Brightness.dark ||
            cardColor == null ||
            cardColor.a < 1.0
        ? scheme.surface
        : cardColor;
    final shape = XpShape.smooth(
      borderRadius: BorderRadius.circular(XpRadius.c),
    );
    const height = 44.0;
    // 悬浮按钮禁用态必须是实心灰（不透明），不要半透明色。
    final disabledBg = scheme.surfaceContainerHighest;
    final disabledFg = scheme.onSurfaceVariant;
    final shadowColor = Colors.black.withValues(alpha: 0.22);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          XpSpacing.l,
          XpSpacing.s,
          XpSpacing.l,
          XpSpacing.m,
        ),
        child: Row(
          children: [
            Expanded(
              child: XpButton(
                variant: XpButtonVariant.danger,
                onPressed: _saving ? null : _discard,
                height: height,
                expand: true,
                elevation: 3,
                disabledBackgroundColor: disabledBg,
                disabledForegroundColor: disabledFg,
                child: const Text('放弃'),
              ),
            ),
            const SizedBox(width: XpSpacing.s),
            Expanded(
              child: FilledButton(
                onPressed: _saving ? null : _edit,
                style: FilledButton.styleFrom(
                  backgroundColor: whiteBg,
                  foregroundColor: scheme.primary,
                  disabledBackgroundColor: disabledBg,
                  disabledForegroundColor: disabledFg,
                  minimumSize: const Size.fromHeight(height),
                  shape: shape,
                  elevation: 3,
                  shadowColor: shadowColor,
                  surfaceTintColor: Colors.transparent,
                ),
                child: const Text('编辑'),
              ),
            ),
            const SizedBox(width: XpSpacing.s),
            Expanded(
              flex: 2,
              child: FilledButton(
                onPressed: _saving || blockReason != null ? null : _confirm,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(height),
                  shape: shape,
                  elevation: 3,
                  shadowColor: shadowColor,
                  surfaceTintColor: Colors.transparent,
                  disabledBackgroundColor: disabledBg,
                  disabledForegroundColor: disabledFg,
                ),
                child: _saving
                    ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: scheme.onSurfaceVariant,
                        ),
                      )
                    : const Text('确认入账'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------- 只读部件 ----------

  Widget _sectionLabel(String text) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        XpSpacing.xs,
        0,
        XpSpacing.xs,
        XpSpacing.s,
      ),
      child: Text(
        text,
        style: Theme.of(
          context,
        ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
      ),
    );
  }

  Widget _detailCard({
    required AutoCaptureDraft draft,
    required String? categoryName,
    required String? accountName,
  }) {
    final note = (draft.note ?? '').trim();
    final txId = (draft.txId ?? '').trim();
    final merchant = (draft.merchant ?? '').trim();
    return XpCard(
      padding: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          XpParamRow(
            leadingIcon: Icons.storefront_outlined,
            label: '商户',
            value: merchant.isEmpty ? '未识别' : merchant,
            showChevron: false,
          ),
          const XpParamDivider(),
          XpParamRow(
            leadingIcon: Icons.category_outlined,
            label: '分类',
            value:
                categoryName ??
                (isAiBookkeepingSource(draft.sourceType) ? '未识别，请选择' : '其他'),
            showChevron: false,
          ),
          const XpParamDivider(),
          XpParamRow(
            leadingIcon: Icons.account_balance_wallet_outlined,
            label: '账户',
            value: accountName ?? '默认账户',
            showChevron: false,
          ),
          if ((draft.paymentHint ?? '').isNotEmpty) ...[
            const XpParamDivider(),
            XpParamRow(
              leadingIcon: Icons.credit_card,
              label: draft.type == 'income' ? '收款方式' : '付款方式',
              value: draft.paymentHint!,
              showChevron: false,
            ),
          ],
          const XpParamDivider(),
          XpParamRow(
            leadingIcon: Icons.schedule,
            label: '时间',
            value: _formatTime(draft.time ?? draft.capturedAt),
            showChevron: false,
          ),
          if (note.isNotEmpty) ...[
            const XpParamDivider(),
            XpParamRow(
              leadingIcon: Icons.sticky_note_2_outlined,
              label: '备注',
              value: note,
              showChevron: false,
            ),
          ],
          if (txId.isNotEmpty) ...[
            const XpParamDivider(),
            XpParamRow(
              leadingIcon: Icons.tag,
              label: '交易单号',
              value: txId,
              showChevron: false,
            ),
          ],
        ],
      ),
    );
  }

  Widget _rawCard(AutoCaptureDraft draft) {
    final scheme = Theme.of(context).colorScheme;
    return XpCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () => setState(() => _rawExpanded = !_rawExpanded),
            child: Row(
              children: [
                Icon(
                  Icons.article_outlined,
                  size: 18,
                  color: scheme.onSurfaceVariant,
                ),
                const SizedBox(width: XpSpacing.s),
                Expanded(
                  child: Text(
                    '页面文字（用于核对）',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
                AnimatedRotation(
                  turns: _rawExpanded ? 0.5 : 0,
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : XpMotion.micro,
                  child: Icon(
                    Icons.expand_more,
                    size: 18,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          AnimatedSize(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : XpMotion.micro,
            alignment: Alignment.topCenter,
            child: _rawExpanded
                ? Padding(
                    padding: const EdgeInsets.only(top: XpSpacing.s),
                    child: Text(
                      (draft.rawText ?? '').trim(),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                        height: 1.5,
                      ),
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }

  Widget _warningCard(String text) {
    return XpCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline,
            size: 18,
            color: XpSemanticColors.warning,
          ),
          const SizedBox(width: XpSpacing.s),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------- 动作 ----------

  /// 带着这条识别结果进入 AI 反馈聊天；用户确认应用调整后刷新本页。
  Future<void> _openAiFeedback() async {
    final draft = _draft;
    if (draft == null || _saving) return;
    final applied = await Navigator.of(context).push<bool>(
      XpRoute<bool>(builder: (_) => AiDraftFeedbackPage(draftId: draft.id)),
    );
    if (!mounted || applied != true) return;
    await _load();
    if (mounted) {
      showXpSnack(context, '已应用 AI 调整，请核对后再确认入账');
    }
  }

  Future<void> _openLearn(
    AutoCaptureDraft draft,
    AutoCaptureSnapshot snapshot,
  ) async {
    final saved = await showAutoCaptureLearnSheet(
      context,
      source: AutoCaptureLearnSource(
        packageName: draft.sourceApp ?? '',
        appLabel: autoCaptureAppLabel(draft.sourceApp, draft.appLabel),
        snapshot: snapshot,
        draft: draft,
      ),
    );
    if (!mounted || saved != true) return;
    await _load();
  }

  /// 编辑：带预填值进入标准记账页（编辑明细），保存后回写候选并关闭本页。
  Future<void> _edit() async {
    final draft = _draft;
    if (draft == null || _saving) return;
    final categories = ref.read(categoriesProvider).value ?? const <Category>[];
    final accounts = ref.read(accountsProvider).value ?? const <Account>[];
    final prefs = ref.read(defaultAccountProvider);
    // 退款候选没有「退款」账单类型：默认按支出去编辑，用户在记账页可切换。
    final type = _billTypeOf(draft);
    final categoryId = _resolveCategoryId(draft, categories, type);
    final accountId = _resolveAccountId(draft, accounts, type, prefs);
    final comment = [draft.merchant, draft.note]
        .where((e) => (e ?? '').trim().isNotEmpty)
        .map((e) => e!.trim())
        .join(' · ');

    String? billId;
    await Navigator.of(context).push(
      XpRoute<void>(
        builder: (_) => BookkeepingPage(
          prefill: BookkeepingPrefill(
            amount: draft.amount ?? 0,
            type: type,
            categoryId: categoryId,
            accountId: accountId,
            date: draft.time == null
                ? null
                : DateTime.fromMillisecondsSinceEpoch(draft.time!),
            comment: comment.isEmpty ? null : comment,
            tagIds: _tagIdsOf(draft),
            currencyCode: draft.currencyCode,
          ),
          onSaved: (id) => billId = id,
          // 与建账单同一事务：候选状态写失败会回滚这笔新建账单。
          onBillInserted: (id) => ref
              .read(autoCaptureControllerProvider)
              .markDraftConfirmed(draft.id, id),
        ),
      ),
    );
    if (!mounted || billId == null) return;
    Navigator.of(context).pop(AutoCaptureResultAction.saved);
  }

  Future<void> _confirm() async {
    final draft = _draft;
    if (draft == null) return;
    final categories = ref.read(categoriesProvider).value ?? const <Category>[];
    final blockReason = _confirmBlockReason(draft, categories);
    if (blockReason != null) {
      showXpSnack(context, blockReason, error: true);
      return;
    }
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await ref.read(autoCaptureControllerProvider).confirmDraft(draft);
      if (!mounted) return;
      Navigator.of(context).pop(AutoCaptureResultAction.confirmed);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      final message = e is StateError ? e.message : '$e';
      showXpSnack(context, '入账失败：$message', error: true);
    }
  }

  Future<void> _discard() async {
    final ok = await confirmXpDialog(
      context,
      title: '放弃这笔记账？',
      content: '不会生成账单，这条待确认会被标记为已处理。',
      confirmLabel: '放弃',
      danger: true,
    );
    if (ok != true || !mounted) return;
    await ref.read(autoCaptureControllerProvider).discardDraft(widget.draftId);
    if (!mounted) return;
    Navigator.of(context).pop(AutoCaptureResultAction.discarded);
  }

  // ---------- 小工具 ----------

  static bool _isAiDraft(AutoCaptureDraft draft) =>
      isAiBookkeepingSource(draft.sourceType);

  static BillType _billTypeOf(AutoCaptureDraft draft) {
    switch (draft.type) {
      case 'income':
        return BillType.income;
      case 'transfer':
        return _isAiDraft(draft) ? BillType.transfer : BillType.expense;
      default:
        return BillType.expense;
    }
  }

  /// AI 草稿的分类只认严格匹配结果，不回落「其他」；其它来源保持原规则。
  static String? _resolveCategoryId(
    AutoCaptureDraft draft,
    List<Category> categories,
    BillType type,
  ) {
    if (draft.categoryId != null) {
      for (final c in categories) {
        if (c.id == draft.categoryId && c.type == type.dbName) return c.id;
      }
    }
    if (_isAiDraft(draft)) return null;
    return AutoCaptureDefaults.categoryId(
      categories: categories,
      type: type,
      suggestedName: draft.suggestedCategoryName,
    );
  }

  static String? _resolveAccountId(
    AutoCaptureDraft draft,
    List<Account> accounts,
    BillType type,
    DefaultAccountPrefs prefs,
  ) {
    if (draft.accountId != null) {
      for (final a in accounts) {
        if (a.id == draft.accountId && a.enabled) return a.id;
      }
    }
    return AutoCaptureDefaults.accountId(
      accounts: accounts,
      sourceApp: draft.sourceApp,
      paymentHint: draft.paymentHint,
      prioritizePaymentHint: type != BillType.income,
      preferredAccountId: type == BillType.income
          ? prefs.incomeAccountId
          : prefs.expenseAccountId,
    );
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
    } catch (_) {
      // 坏数据当作没有标签。
    }
    return const [];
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

  /// 结果页「确认入账」的阻断原因；null = 可以直接确认。
  String? _confirmBlockReason(
    AutoCaptureDraft draft,
    List<Category> categories,
  ) {
    if (draft.amount == null || draft.amount! <= 0) {
      return '金额没识别出来，请点「编辑」补上后再入账';
    }
    if (draft.type == 'refund') {
      return '退款需要关联原账单，请点「编辑」改一下类型再入账';
    }
    if (_isAiDraft(draft)) {
      if (draft.type == 'transfer') {
        return '转账 / 还款需要选择转出与转入账户，请点「编辑」改一下再保存';
      }
      final type = _billTypeOf(draft);
      if (_resolveCategoryId(draft, categories, type) == null) {
        return '分类还没确认，请点「编辑」选择分类';
      }
      final base = (ref.read(baseCurrencyProvider).valueOrNull ?? '')
          .trim()
          .toUpperCase();
      final cur = (draft.currencyCode ?? '').trim().toUpperCase();
      if (base.isNotEmpty && cur.isNotEmpty && cur != base) {
        return '这笔是 $cur，与账本本位币 $base 不同，请点「编辑」确认币种后保存';
      }
    }
    return null;
  }

  static String? _nameOfCategory(List<Category> categories, String? id) {
    if (id == null) return null;
    for (final c in categories) {
      if (c.id == id) return c.name;
    }
    return null;
  }

  static String? _nameOfAccount(List<Account> accounts, String? id) {
    if (id == null) return null;
    for (final a in accounts) {
      if (a.id == id) return a.name;
    }
    return null;
  }

  static String _formatTime(int ms) {
    final dt = DateTime.fromMillisecondsSinceEpoch(ms);
    String two(int v) => v.toString().padLeft(2, '0');
    return '${dt.year}-${two(dt.month)}-${two(dt.day)} '
        '${two(dt.hour)}:${two(dt.minute)}';
  }
}

/// 顶部大金额卡：类型 / 置信度 / 来源 / 金额。
class _HeroCard extends StatelessWidget {
  const _HeroCard({
    required this.draft,
    required this.type,
    required this.amount,
  });

  final AutoCaptureDraft draft;
  final BillType type;
  final int? amount;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final color = amount == null
        ? XpSemanticColors.danger
        : (type == BillType.income
              ? XpSemanticColors.income
              : XpSemanticColors.expense);
    final appLabel = autoCaptureAppLabel(draft.sourceApp, draft.appLabel);
    final typeLabel = switch (draft.type) {
      'income' => '收入',
      'refund' => '退款',
      'transfer' => '转账',
      _ => '支出',
    };

    return XpCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _pill(typeLabel, color),
              const SizedBox(width: 6),
              _pill('置信度 ${draft.confidence}%', scheme.onSurfaceVariant),
              const Spacer(),
              _SourceChip(sourceApp: draft.sourceApp, label: appLabel),
            ],
          ),
          const SizedBox(height: XpSpacing.l),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: Text(
                  '¥',
                  style: textTheme.titleLarge?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Text(
                amount == null ? '金额待补' : formatYuan(amount!),
                style:
                    (amount == null
                            ? textTheme.headlineMedium
                            : textTheme.displaySmall)
                        ?.copyWith(
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                          color: color,
                        ),
              ),
            ],
          ),
          const SizedBox(height: XpSpacing.s),
          Text(
            amount == null ? '金额没识别出来，点「编辑」补上后再入账' : '识别结果仅供参考，确认后生成账单',
            style: textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _pill(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: XpSpacing.s, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(XpRadius.pill),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: color,
          height: 1.2,
        ),
      ),
    );
  }
}

/// 来源应用小标（品牌图标 + 名称）。
class _SourceChip extends StatelessWidget {
  const _SourceChip({required this.sourceApp, required this.label});

  final String? sourceApp;
  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final brand = targetOfPackage(sourceApp)?.accountType;
    final name = switch (brand) {
      'alipay' => 'brand:alipay',
      'wechat' => 'brand:wechat',
      _ => null,
    };
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (name != null)
          AppIcon(name: name, size: 16)
        else
          Icon(
            Icons.document_scanner_outlined,
            size: 15,
            color: scheme.onSurfaceVariant,
          ),
        const SizedBox(width: 4),
        Text(
          label,
          style: Theme.of(
            context,
          ).textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
        ),
      ],
    );
  }
}
