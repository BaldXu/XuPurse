import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:drift/drift.dart' show Value;
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/auto_capture/auto_capture_platform.dart';
import '../../data/database/app_database.dart';
import '../../domain/activity/activity_aggregator.dart';
import '../../domain/activity/activity_message.dart';
import '../../domain/budget/budget_period.dart';
import '../../domain/wish/wish_models.dart';
import '../../state/activity_provider.dart';
import '../../state/auto_capture_provider.dart';
import '../../state/backup_reminder_provider.dart';
import '../../state/budget_providers.dart';
import '../../state/providers.dart';
import '../../state/recurring_provider.dart';
import '../../state/voice_ai_submitter.dart';
import '../layout/xp_page_scaffold_mixin.dart';
import '../tokens/design_tokens.dart';
import '../widgets/activity_message_tile.dart';
import '../widgets/app_icon.dart';
import '../widgets/auto_capture_todo_card.dart';
import '../widgets/backup_reminder_actions.dart';
import '../widgets/wish_card.dart';
import '../widgets/xp_empty_state.dart';
import '../widgets/xp_list.dart';
import '../widgets/xp_sheet.dart';
import '../widgets/xp_sliding_segmented.dart';
import '../widgets/xp_snack.dart';
import 'about_page.dart';
import 'auto_capture_result_page.dart';
import 'backup_page.dart';
import 'bookkeeping_page.dart';
import 'budget/budget_detail_page.dart';
import 'import_page.dart';
import 'notification_settings_page.dart';
import 'recurring/recurring_detail_page.dart';
import 'wishlist/wish_detail_page.dart';
import 'wishlist/wish_list_page.dart';

/// 动态中心：消息通知、待处理事项与数据动态的统一入口。
///
/// 规则（2026-12-10）：
/// - 「全部」页 = 两个互斥区域：待处理事项（卡堆）+ 最近动态（时间线）；
/// - 需要用户行动 → 待处理；其余 → 最近动态；
/// - 点待处理卡 → 卡包展开动画（堆叠竖向铺开成列表），点空白处收起；
/// - 长按列表里的待办 → **就地展开**出「标记为已处理」，点击后该条淡出、
///   剩余条目平滑重排（不弹窗，避免弹窗把展开态顶掉）；
/// - 最近动态标题行右侧「一键清除」灰胶囊（只清时间线，保留待处理）。
class ActivityCenterPage extends ConsumerStatefulWidget {
  const ActivityCenterPage({super.key, this.highlightId});

  final String? highlightId;

  static Future<void> push(BuildContext context, {String? highlightId}) {
    return Navigator.of(context).push(
      XpRoute<void>(
        builder: (_) => ActivityCenterPage(highlightId: highlightId),
      ),
    );
  }

  @override
  ConsumerState<ActivityCenterPage> createState() => _ActivityCenterPageState();
}

enum _ActivityTab { all, pending, notice, record }

class _ActivityCenterPageState extends ConsumerState<ActivityCenterPage>
    with XpPageScaffold<ActivityCenterPage> {
  _ActivityTab _tab = _ActivityTab.all;
  bool _searching = false;
  bool _unreadOnly = false;
  String _keyword = '';
  final _searchController = TextEditingController();

  /// 展开中的周期记账记录（一次只展开一条，点空白/再点收起）。
  String? _expandedId;

  /// 展开中的自动记账待办（消息指纹，和周期记账互不影响）。
  String? _expandedCaptureId;

  @override
  void initState() {
    super.initState();
    final id = widget.highlightId;
    if (id != null && id != kActivityCenterPayload) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ref.read(activityFlagsProvider.notifier).markRead(id);
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // ---------- 区域划分（互斥） ----------

  List<ActivityEntry> _todoZone(List<ActivityEntry> all) => [
    for (final e in all)
      if (e.isPending) e,
  ];

  List<ActivityEntry> _timelineZone(List<ActivityEntry> all) => [
    for (final e in all)
      if (!e.isPending) e,
  ];

  List<ActivityEntry> _byTab(List<ActivityEntry> all, _ActivityTab tab) {
    return switch (tab) {
      _ActivityTab.all => all,
      _ActivityTab.pending => _todoZone(all),
      _ActivityTab.notice => [
        for (final e in all)
          if (e.category == ActivityCategory.notice) e,
      ],
      _ActivityTab.record => [
        for (final e in all)
          if (e.category == ActivityCategory.record ||
              (e.category == ActivityCategory.pending && e.done))
            e,
      ],
    };
  }

  List<ActivityEntry> _applyQuery(List<ActivityEntry> entries) {
    final keyword = _keyword.trim().toLowerCase();
    return [
      for (final entry in entries)
        if ((!_unreadOnly || !entry.read) &&
            (keyword.isEmpty || entry.message.searchText.contains(keyword)))
          entry,
    ];
  }

  /// 用户当前「看得到」的列表：搜索/仅未读 → 筛选结果；分类 tab → 该 tab；
  /// 「全部」→ 全部（待处理 + 最近动态两个区域都可见）。
  ///
  /// 「标为已读」只作用于这个集合：看到什么才能标什么。
  List<ActivityEntry> _visible(List<ActivityEntry> all) {
    if (_searching || _unreadOnly) return _applyQuery(_byTab(all, _tab));
    if (_tab != _ActivityTab.all) return _byTab(all, _tab);
    return all;
  }

  // ---------- 动作 ----------

  /// 点击动态：标为已读；周期记账记录就地展开两个动作；自动记账待办
  /// 走定制的待办卡（本方法只兜底其他入口）。其余有关联对象就跳过去
  /// （**不会**直接办结）。
  Future<void> _open(ActivityEntry entry) async {
    await ref.read(activityFlagsProvider.notifier).markRead(entry.id);
    if (!mounted) return;
    // 周期记账 / 备份提醒：点一下就地展开操作区（不直接跳页，防误触）。
    if (entry.message.type == 'recurringGenerated' ||
        entry.message.type == 'backupOverdue' ||
        entry.message.type == 'voiceAiInterrupted') {
      setState(() {
        _expandedId = _expandedId == entry.id ? null : entry.id;
      });
      return;
    }
    // 预算提醒：点击直接进入对应周期的预算详情；临时免打扰在消息行下方
    // 常驻操作区里（见 _budgetInlineActions）。
    if (entry.message.type == 'budgetReminder') {
      final events = _budgetEventsRead(entry);
      final scopes = <BudgetScope>{
        for (final e in events) BudgetScopeX.parse(e.scope),
      };
      final scope = scopes.contains(BudgetScope.month)
          ? BudgetScope.month
          : scopes.contains(BudgetScope.week)
          ? BudgetScope.week
          : scopes.contains(BudgetScope.year)
          ? BudgetScope.year
          : BudgetScope.month;
      await _pushPage(BudgetDetailPage(initialScope: scope));
      return;
    }
    // 自动记账：兜底入口（例如时间线里的记录态）直接打开结果页。
    if (entry.message.type == 'autoCapturePending') {
      final draftId = entry.message.related?.id;
      if (draftId == null) return;
      // 回调里不能用 ref.watch，这里按 read 取一次当前候选。
      final drafts =
          ref.read(autoCapturePendingProvider).value ??
          const <AutoCaptureDraft>[];
      AutoCaptureDraft? draft;
      for (final d in drafts) {
        if (d.id == draftId) {
          draft = d;
          break;
        }
      }
      if (draft != null) await _viewCapture(draft);
      return;
    }
    final related = entry.message.related;
    const handledRelated = {
      'backup',
      'import',
      'update',
      'rule',
      'bill',
      'autoCapturePermission',
      'budget',
    };
    if (related == null || !handledRelated.contains(related.type)) {
      // 没有可跳转动作的通知/记录：单击就地展开/收起完整文本。
      if ((entry.message.body ?? '').trim().isNotEmpty) {
        setState(() {
          _expandedId = _expandedId == entry.id ? null : entry.id;
        });
      }
      return;
    }
    switch (related.type) {
      case 'backup':
        if (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS) {
          await _pushPage(const BackupPage());
        }
      case 'import':
        await _pushPage(const ImportPage());
      case 'update':
        await _pushPage(const AboutPage());
      case 'rule':
        if (related.id != null) {
          await _pushPage(RecurringDetailPage(ruleId: related.id!));
        }
      case 'bill':
        await _openBill(related.id);
      case 'autoCapturePermission':
        await _goAccessibilitySettings();
      case 'budget':
        await _pushPage(const BudgetDetailPage());
    }
  }

  Future<void> _pushPage(Widget page) async {
    await Navigator.of(context).push(XpRoute<void>(builder: (_) => page));
    if (!mounted) return;
    setState(() {});
  }

  /// 「正在期待」只选一个最近仍有记录变化的进行中愿望，不做催促。
  WishSummary? _expectationWish(List<WishSummary>? all) {
    if (all == null) return null;
    WishSummary? latest;
    for (final s in all) {
      if (!s.isActive) continue;
      if (latest == null || s.lastActivityAt > latest.lastActivityAt) {
        latest = s;
      }
    }
    return latest;
  }

  Future<void> _openWishList() async {
    await Navigator.of(
      context,
    ).push(XpRoute<void>(builder: (_) => const WishListPage()));
    if (mounted) setState(() {});
  }

  List<Widget> _wishSection(WishSummary summary) => [
    _SectionLabel(
      '正在期待',
      trailingWidget: TextButton(
        onPressed: _openWishList,
        child: const Text('全部愿望'),
      ),
    ),
    WishExpectationCard(
      summary: summary,
      onTap: () => WishDetailPage.push(context, summary.wish.id),
    ),
  ];

  Widget _wishOnlyList(WishSummary summary) {
    final scheme = Theme.of(context).colorScheme;
    return ListView(
      padding: EdgeInsets.fromLTRB(
        XpSpacing.l,
        0,
        XpSpacing.l,
        32 + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        ..._wishSection(summary),
        const SizedBox(height: XpSpacing.xl),
        Text(
          '暂时没有新的动态',
          textAlign: TextAlign.center,
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
        ),
      ],
    );
  }

  Future<void> _openBill(String? billId) async {
    if (billId == null) return;
    final bill = await ref.read(billRepoProvider).getById(billId);
    if (!mounted) return;
    if (bill == null) {
      showXpSnack(context, '关联明细已删除');
      return;
    }
    await _pushPage(BookkeepingPage(initialBill: bill));
  }

  /// 周期记记录对应的执行行（撤销 / 编辑都要它）。
  Future<RecurringExecution?> _executionOf(ActivityEntry entry) async {
    final id = entry.message.id;
    if (!id.startsWith('recurring:')) return null;
    return ref
        .read(recurringRepoProvider)
        .getExecution(id.substring('recurring:'.length));
  }

  /// 只编辑「这一笔」自动生成的账单（进入标准记账页）。
  Future<void> _editRecurring(ActivityEntry entry) async {
    final execution = await _executionOf(entry);
    final billId = execution?.billId;
    if (billId == null) {
      if (mounted) showXpSnack(context, '关联明细已删除');
      return;
    }
    final bill = await ref.read(billRepoProvider).getById(billId);
    if (!mounted) return;
    if (bill == null) {
      showXpSnack(context, '关联明细已删除');
      return;
    }
    await Navigator.of(
      context,
    ).push<void>(XpRoute(builder: (_) => BookkeepingPage(initialBill: bill)));
    if (!mounted) return;
    setState(() => _expandedId = null);
    await _syncExecutionFromBill(execution!, billId);
  }

  /// 编辑过本次账单后，把执行记录快照同步到最新，动态中心文案不停留在旧金额。
  Future<void> _syncExecutionFromBill(
    RecurringExecution execution,
    String billId,
  ) async {
    final bill = await ref.read(billRepoProvider).getById(billId);
    if (bill == null) return;
    String? accountCurrency;
    for (final a in ref.read(accountsProvider).value ?? const <Account>[]) {
      if (a.id == bill.accountId) {
        accountCurrency = a.currency;
        break;
      }
    }
    String? categoryName;
    for (final c in ref.read(categoriesProvider).value ?? const <Category>[]) {
      if (c.id == bill.categoryId) {
        categoryName = c.name;
        break;
      }
    }
    await ref
        .read(recurringRepoProvider)
        .updateExecution(
          execution.id,
          RecurringExecutionsCompanion(
            title: Value(categoryName ?? execution.title),
            settledAmount: Value(bill.amount),
            settledCurrencyCode: Value(
              accountCurrency ?? execution.settledCurrencyCode,
            ),
            amount: Value(bill.currencyAmount ?? execution.amount),
            currencyCode: Value(
              bill.currencyCode ??
                  accountCurrency ??
                  execution.settledCurrencyCode ??
                  execution.currencyCode,
            ),
          ),
        );
  }

  /// 撤销「这一笔」：删除账单 + 执行记录置 reverted；规则本身不动。
  Future<void> _undoRecurring(ActivityEntry entry) async {
    final execution = await _executionOf(entry);
    if (execution == null) {
      if (mounted) showXpSnack(context, '这条记录已失效');
      return;
    }
    if (!mounted) return;
    final ok = await confirmXpDialog(
      context,
      title: '撤销本次记账？',
      content: '会删除这笔自动生成的账单，余额与统计一起回滚；周期记账规则不受影响。',
      confirmLabel: '撤销',
      danger: true,
    );
    if (!ok || !mounted) return;
    await ref.read(recurringControllerProvider).revertExecution(execution);
    if (!mounted) return;
    setState(() => _expandedId = null);
    showXpSnack(context, '已撤销本次记账');
  }

  /// 展开区：编辑 / 撤销（都只针对本次，不涉及规则设置）。
  Widget _recurringActions(ActivityEntry entry) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () => _editRecurring(entry),
            icon: const Icon(Icons.edit_outlined, size: 17),
            label: const Text('编辑'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(38),
              padding: const EdgeInsets.symmetric(horizontal: XpSpacing.s),
            ),
          ),
        ),
        const SizedBox(width: XpSpacing.s),
        Expanded(
          child: TextButton.icon(
            onPressed: () => _undoRecurring(entry),
            icon: const Icon(Icons.undo, size: 17),
            label: const Text('撤销'),
            style: TextButton.styleFrom(
              foregroundColor: scheme.error,
              minimumSize: const Size.fromHeight(38),
              padding: const EdgeInsets.symmetric(horizontal: XpSpacing.s),
            ),
          ),
        ),
      ],
    );
  }

  // ---------- 自动记账待办（查看 / 放弃） ----------

  /// 当前候选流（动态中心所有自动记账卡片共用一份）。
  List<AutoCaptureDraft> get _captureDrafts =>
      ref.watch(autoCapturePendingProvider).value ?? const <AutoCaptureDraft>[];

  AutoCaptureDraft? _draftById(String draftId) {
    for (final d in _captureDrafts) {
      if (d.id == draftId) return d;
    }
    return null;
  }

  /// 查看：进入自动记账结果页（编辑 / 确认 / 放弃）。
  ///
  /// 页面返回操作结果：确认/保存/放弃都让候选不再是 pending，待办自动消失；
  /// 直接返回（null）则待办原样留着。
  Future<void> _viewCapture(AutoCaptureDraft draft) async {
    await ref
        .read(activityFlagsProvider.notifier)
        .markRead('autoCapture:${draft.id}');
    if (!mounted) return;
    final action = await AutoCaptureResultPage.open(context, draft.id);
    if (!mounted) return;
    // 用户做了动作（确认/保存/放弃）→ 这条待办算已处理；直接返回则原样保留。
    if (action != null) {
      await ref
          .read(activityFlagsProvider.notifier)
          .markDone('autoCapture:${draft.id}');
      if (!mounted) return;
    }
    switch (action) {
      case AutoCaptureResultAction.confirmed:
      case AutoCaptureResultAction.saved:
        showXpSnack(context, '已入账');
      case AutoCaptureResultAction.discarded:
        showXpSnack(context, '已放弃，未入账');
      case null:
        break;
    }
  }

  /// 放弃：放弃本次记账，并把这条待办标记为已处理。
  Future<void> _discardCapture(AutoCaptureDraft draft) async {
    final ok = await confirmXpDialog(
      context,
      title: '放弃这笔记账？',
      content: '不会生成账单，这条待办会从待处理里移除；以后需要时请手动记一笔。',
      confirmLabel: '放弃',
      danger: true,
    );
    if (ok != true || !mounted) return;
    await ref.read(autoCaptureControllerProvider).discardDraft(draft.id);
    if (!mounted) return;
    await ref
        .read(activityFlagsProvider.notifier)
        .markDone('autoCapture:${draft.id}');
    if (!mounted) return;
    setState(() => _expandedCaptureId = null);
    showXpSnack(context, '已放弃本次记账');
  }

  /// 定制的自动记账待办卡（展开态由 [_expandedCaptureId] 控制）。
  Widget _captureCard(AutoCaptureDraft draft) {
    final messageId = 'autoCapture:${draft.id}';
    return AutoCaptureTodoCard(
      draft: draft,
      expanded: _expandedCaptureId == messageId,
      onTap: () async {
        await ref.read(activityFlagsProvider.notifier).markRead(messageId);
        if (!mounted) return;
        setState(() {
          _expandedCaptureId = _expandedCaptureId == messageId
              ? null
              : messageId;
        });
      },
      onView: () => _viewCapture(draft),
      onDiscard: () => _discardCapture(draft),
    );
  }

  /// 时间线里的待办：长按走确认弹窗（这里没有展开态，弹窗不会顶掉什么）。
  Future<void> _confirmDone(ActivityEntry entry) async {
    final ok = await confirmXpDialog(
      context,
      title: '标记为已处理？',
      content: '「${entry.message.title}」会从待处理移到最近动态。',
      confirmLabel: '标记已处理',
    );
    if (!ok || !mounted) return;
    await _markDone(entry);
  }

  /// 标记已处理（卡包展开态与时间线共用）。
  Future<void> _markDone(ActivityEntry entry) async {
    await ref.read(activityFlagsProvider.notifier).markDone(entry.id);
    await ref
        .read(activityPushControllerProvider)
        .dismissSystemNotification(entry.id);
  }

  // ---------- 无障碍权限被关的待办（去处理 / 不处理） ----------

  /// 「去处理」：跳系统无障碍设置，回到 App 后复查权限。
  ///
  /// 返回 true = 权限已经拿到（待办会随状态源自动消失，调用方据此收起浮层）。
  Future<bool> _goAccessibilitySettings() async {
    final opened = await AutoCapturePlatform.openAccessibilitySettings();
    if (!mounted) return false;
    if (!opened) {
      showXpSnack(context, '打不开系统设置，请手动到「设置 → 无障碍」里开启', error: true);
      return false;
    }
    // 系统设置是外部 Activity：等 App 回到前台再查，别在离开前抢跑。
    if (!await _waitForResume()) return false;
    if (!mounted) return false;
    final regained = await _refreshCaptureStatus();
    if (!mounted) return false;
    if (regained) {
      showXpSnack(context, '无障碍权限已开启，识屏记账恢复运行');
    }
    return regained;
  }

  /// 等下一次「App 回到前台」（最长 3 分钟，超时按未返回处理）。
  Future<bool> _waitForResume() {
    final completer = Completer<bool>();
    late final _AppResumeWaiter waiter;
    waiter = _AppResumeWaiter(() {
      if (!completer.isCompleted) completer.complete(true);
    });
    WidgetsBinding.instance.addObserver(waiter);
    return completer.future
        .timeout(const Duration(minutes: 3), onTimeout: () => false)
        .whenComplete(() => WidgetsBinding.instance.removeObserver(waiter));
  }

  /// 从系统设置回来后刷新原生权限/服务状态（顺带按权限启停前台服务）。
  /// 返回权限是否已经拿到。
  Future<bool> _refreshCaptureStatus() async {
    await ref.read(autoCaptureControllerProvider).sync();
    if (!mounted) return false;
    try {
      final status = await ref.refresh(autoCaptureStatusProvider.future);
      return status.permissionEnabled;
    } catch (_) {
      // 原生通道异常时保持现状，不弹错。
      return false;
    }
  }

  Future<void> _markAllRead(List<ActivityEntry> entries) async {
    if (entries.isEmpty) return;
    await ref
        .read(activityFlagsProvider.notifier)
        .markAllRead(entries.map((e) => e.id));
    if (!mounted) return;
    showXpSnack(context, '已全部标为已读');
  }

  Future<void> _clearTimeline(List<ActivityEntry> entries) async {
    if (entries.isEmpty) return;
    final ok = await confirmXpDialog(
      context,
      title: '清除最近动态？',
      content: '将清空最近动态里的 ${entries.length} 条消息，待处理事项会保留。',
      confirmLabel: '清除',
      danger: true,
    );
    if (!ok || !mounted) return;
    await ref
        .read(activityFlagsProvider.notifier)
        .clearAll(entries.map((e) => e.id));
    if (!mounted) return;
    showXpSnack(context, '已清除');
  }

  /// 点待处理卡：卡包从堆叠竖向展开成列表（连续动画）。
  Future<void> _expandTodo(List<ActivityEntry> entries) async {
    if (entries.isEmpty) return;
    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.transparent,
      transitionDuration: Duration.zero,
      pageBuilder: (dialogContext, _, __) => _CardPackOverlay(
        entries: entries,
        // 单击卡片只标已读（**不关闭浮层**，避免「点一下整堆就没了」）
        onTapEntry: (entry) async {
          await ref.read(activityFlagsProvider.notifier).markRead(entry.id);
        },
        // 展开行里的「查看关联事项」才关闭浮层并跳转
        onOpenRelated: (entry) {
          Navigator.of(dialogContext).pop();
          _open(entry);
        },
        // 无障碍权限待办的「去处理」：跳系统设置；权限拿到后待办已消失，
        // 顺手把卡包收起，别留一张已失效的卡。
        onGoSettings: (entry) async {
          final regained = await _goAccessibilitySettings();
          if (!regained) return;
          // 权限拿到后待办已消失：收起卡包，别留一张失效的卡。
          if (!dialogContext.mounted) return;
          Navigator.of(dialogContext).pop();
        },
        onMarkDone: (entry) async {
          await _markDone(entry);
          if (!mounted) return;
          showXpSnack(context, '已标为处理完成，已移到最近动态');
        },
        onClosed: () => Navigator.of(dialogContext).pop(),
      ),
    );
  }

  // ---------- 页面 ----------

  @override
  Widget build(BuildContext context) {
    final all = ref.watch(activityMessagesProvider);
    // 「全部已读」只作用于用户当前看到的列表（见 _visible）。
    final visible = _visible(all);

    return buildXpScaffold(
      appBar: AppBar(
        title: const Text('动态中心'),
        actions: [
          IconButton(
            tooltip: _searching ? '关闭搜索' : '搜索',
            onPressed: () => setState(() {
              _searching = !_searching;
              if (!_searching) {
                _searchController.clear();
                _keyword = '';
              }
            }),
            icon: Icon(_searching ? Icons.close : Icons.search),
          ),
        ],
      ),
      body: Column(
        children: [
          // 分类查询视图（上）
          Padding(
            padding: const EdgeInsets.fromLTRB(
              XpSpacing.l,
              XpSpacing.s,
              XpSpacing.l,
              0,
            ),
            child: XpSlidingSegmented<_ActivityTab>(
              items: const [
                XpSegmentedItem(value: _ActivityTab.all, label: '全部'),
                XpSegmentedItem(value: _ActivityTab.pending, label: '待处理'),
                XpSegmentedItem(value: _ActivityTab.notice, label: '通知'),
                XpSegmentedItem(value: _ActivityTab.record, label: '记录'),
              ],
              selected: _tab,
              onChanged: (value) => setState(() => _tab = value),
            ),
          ),
          // 圆形磨砂按钮（下，靠右）
          Padding(
            padding: const EdgeInsets.fromLTRB(
              XpSpacing.l,
              XpSpacing.m,
              XpSpacing.l,
              0,
            ),
            child: Row(
              children: [
                const Spacer(),
                _GlassCircleButton(
                  icon: Icons.done_all,
                  tooltip: '把当前列表标为已读',
                  onPressed: visible.isEmpty
                      ? null
                      : () => _markAllRead(visible),
                ),
                const SizedBox(width: XpSpacing.s),
                _GlassCircleButton(
                  icon: Icons.tune,
                  tooltip: '通知设置',
                  onPressed: () => Navigator.of(context).push(
                    XpRoute<void>(
                      builder: (_) => const NotificationSettingsPage(),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_searching || _unreadOnly)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                XpSpacing.l,
                0,
                XpSpacing.l,
                XpSpacing.s,
              ),
              child: Row(
                children: [
                  Expanded(child: _searchField()),
                  const SizedBox(width: XpSpacing.s),
                  FilterChip(
                    label: const Text('仅未读'),
                    selected: _unreadOnly,
                    onSelected: (value) => setState(() => _unreadOnly = value),
                  ),
                ],
              ),
            ),
          Expanded(child: _body(all)),
        ],
      ),
    );
  }

  Widget _searchField() {
    return TextField(
      controller: _searchController,
      autofocus: true,
      textInputAction: TextInputAction.search,
      onChanged: (value) => setState(() => _keyword = value),
      decoration: InputDecoration(
        hintText: '搜索标题、金额、账户…',
        isDense: true,
        prefixIcon: const Icon(Icons.search, size: 20),
        filled: true,
        contentPadding: const EdgeInsets.symmetric(vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(XpRadius.s),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  Widget _body(List<ActivityEntry> all) {
    final activeWish = _expectationWish(
      ref.watch(wishSummariesProvider).valueOrNull,
    );
    if (all.isEmpty) {
      if (activeWish == null) {
        return const XpEmptyState(
          icon: Icons.inbox_outlined,
          title: '暂无动态',
          message: '备份、导入与新版本等消息会出现在这里',
        );
      }
      return _wishOnlyList(activeWish);
    }

    final queryActive = _searching || _unreadOnly;
    final visibleWish = queryActive ? null : activeWish;
    if (queryActive) {
      final results = _applyQuery(_byTab(all, _tab));
      if (results.isEmpty) {
        return const XpEmptyState(
          icon: Icons.search_off,
          title: '没有符合条件的动态',
          message: '换个关键词，或关掉「仅未读」再试',
        );
      }
      return _scrollable(_list(results));
    }

    if (_tab != _ActivityTab.all) {
      final entries = _byTab(all, _tab);
      if (entries.isEmpty) {
        return XpEmptyState(
          icon: Icons.inbox_outlined,
          title: '暂无${_tabLabel(_tab)}',
          message: _tab == _ActivityTab.pending ? '当前没有需要你处理的事项' : '暂时没有这一类的动态',
        );
      }
      return _scrollable(_list(entries));
    }

    final todo = _todoZone(all);
    final timeline = _timelineZone(all);
    // 自动记账待办用定制卡（单击展开「查看 / 放弃」），其他待处理仍走卡堆。
    final captureTodo = <AutoCaptureDraft>[];
    final otherTodo = <ActivityEntry>[];
    for (final entry in todo) {
      if (entry.message.type == 'autoCapturePending') {
        final draft = _draftOfEntry(entry);
        if (draft != null) captureTodo.add(draft);
      } else {
        otherTodo.add(entry);
      }
    }
    return ListView(
      padding: EdgeInsets.fromLTRB(
        XpSpacing.l,
        0,
        XpSpacing.l,
        32 + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        if (todo.isNotEmpty) ...[
          _SectionLabel('待处理事项', trailing: '${todo.length}'),
          for (final draft in captureTodo) ...[
            _captureCard(draft),
            const SizedBox(height: XpSpacing.m),
          ],
          if (otherTodo.isNotEmpty)
            _TodoStackCard(
              entries: otherTodo,
              onTap: () => _expandTodo(otherTodo),
              onAction: () {
                final first = otherTodo.first;
                if (first.message.related != null) {
                  _open(first);
                } else {
                  _expandTodo(otherTodo);
                }
              },
            ),
          const SizedBox(height: XpSpacing.xl),
        ],
        if (visibleWish != null) ...[
          ..._wishSection(visibleWish),
          const SizedBox(height: XpSpacing.xl),
        ],
        if (timeline.isNotEmpty) ...[
          _SectionLabel(
            '最近动态',
            trailingWidget: _ClearPill(onTap: () => _clearTimeline(timeline)),
          ),
          _list(timeline),
        ],
        if (todo.isEmpty && timeline.isEmpty)
          const XpEmptyState(
            icon: Icons.inbox_outlined,
            title: '暂无动态',
            message: '备份、导入与新版本等消息会出现在这里',
          ),
      ],
    );
  }

  /// 分类 tab / 搜索结果单独占满 body，需要自己可滚动（卡片可能很多）。
  Widget _scrollable(Widget child) {
    return ListView(
      padding: EdgeInsets.fromLTRB(
        XpSpacing.l,
        0,
        XpSpacing.l,
        32 + MediaQuery.paddingOf(context).bottom,
      ),
      children: [child],
    );
  }

  String _tabLabel(_ActivityTab tab) => switch (tab) {
    _ActivityTab.all => '动态',
    _ActivityTab.pending => '待处理',
    _ActivityTab.notice => '通知',
    _ActivityTab.record => '记录',
  };

  /// 展开态下附加在消息行下方的操作区（周期记账 / 备份提醒）。
  Widget? _footerFor(ActivityEntry entry) {
    if (_expandedId != entry.id) return null;
    return switch (entry.message.type) {
      'recurringGenerated' => _recurringActions(entry),
      'backupOverdue' => BackupReminderActions(
        onGoBackup: _goBackupFromReminder,
        onDisable: () => _disableBackupReminder(entry),
      ),
      'voiceAiInterrupted' => _voiceInterruptedActions(),
      _ => null,
    };
  }

  /// 上次退出 App 时遗留的语音记账：继续处理 / 取消。
  Widget _voiceInterruptedActions() {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: _continueVoiceInterrupted,
            icon: const Icon(Icons.play_arrow_rounded, size: 17),
            label: const Text('继续'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(38),
              padding: const EdgeInsets.symmetric(horizontal: XpSpacing.s),
            ),
          ),
        ),
        const SizedBox(width: XpSpacing.s),
        Expanded(
          child: TextButton.icon(
            onPressed: _cancelVoiceInterrupted,
            icon: const Icon(Icons.close, size: 17),
            label: const Text('取消'),
            style: TextButton.styleFrom(
              foregroundColor: scheme.error,
              minimumSize: const Size.fromHeight(38),
              padding: const EdgeInsets.symmetric(horizontal: XpSpacing.s),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _continueVoiceInterrupted() async {
    await ref.read(voiceAiQueueProvider.notifier).continueInterrupted();
    if (!mounted) return;
    showXpSnack(context, '已继续处理上次没完成的语音记账');
  }

  Future<void> _cancelVoiceInterrupted() async {
    final ok = await confirmXpDialog(
      context,
      title: '取消上次的语音记账？',
      content: '还没交给 AI 处理的语音识别文本会被丢弃；已经生成的明细不受影响。',
      confirmLabel: '取消处理',
    );
    if (!ok || !mounted) return;
    await ref.read(voiceAiQueueProvider.notifier).cancelInterrupted();
    if (!mounted) return;
    showXpSnack(context, '已取消上次遗留的语音记账');
  }

  /// 预算提醒行下方的临时免打扰操作：仅本周 / 本月（年度不需要单独免打扰，
  /// 点卡片本身即可查看预算详情）。
  Widget _budgetInlineActions(ActivityEntry entry) {
    final events = _budgetEventsOf(entry);
    if (events.isEmpty) return const SizedBox.shrink();
    final scopes = <BudgetScope>[
      for (final s in const [BudgetScope.week, BudgetScope.month])
        if (events.any((e) => e.scope == s.name)) s,
    ];
    if (scopes.isEmpty) return const SizedBox.shrink();
    return Wrap(
      spacing: XpSpacing.s,
      runSpacing: XpSpacing.xs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (final scope in scopes)
          TextButton(
            onPressed: () => _muteBudget(scope, events),
            style: TextButton.styleFrom(
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: XpSpacing.s),
            ),
            child: Text('${scope.label}不再提醒'),
          ),
      ],
    );
  }

  List<BudgetReminderEvent> _budgetEventsOf(ActivityEntry entry) {
    final related = entry.message.related?.id;
    if (related == null || !related.startsWith('batch:')) {
      return const [];
    }
    final batchId = related.substring(6);
    final center = ref.watch(budgetReminderCenterProvider).valueOrNull;
    if (center == null) return const [];
    return [
      for (final e in center.events)
        if (e.batchId == batchId) e,
    ];
  }

  List<BudgetReminderEvent> _budgetEventsRead(ActivityEntry entry) {
    final related = entry.message.related?.id;
    if (related == null || !related.startsWith('batch:')) {
      return const [];
    }
    final batchId = related.substring(6);
    final center = ref.read(budgetReminderCenterProvider).valueOrNull;
    if (center == null) return const [];
    return [
      for (final e in center.events)
        if (e.batchId == batchId) e,
    ];
  }

  Future<void> _muteBudget(
    BudgetScope scope,
    List<BudgetReminderEvent> events,
  ) async {
    String? periodKey;
    for (final e in events) {
      if (e.scope == scope.name) {
        periodKey = e.periodKey;
        break;
      }
    }
    final key = periodKey ?? BudgetPeriod.of(scope, DateTime.now()).key;
    await ref.read(budgetServiceProvider).mutePeriod(scope, key);
    if (!mounted) return;
    showXpSnack(context, '${scope.label}不再接收预算提醒，周期结束后自动恢复');
  }

  /// 备份提醒「去备份」：直接进备份页（手动/定时都在里面）。
  Future<void> _goBackupFromReminder() async {
    setState(() => _expandedId = null);
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) return;
    await _pushPage(const BackupPage());
  }

  /// 备份提醒「不再提醒」（长按 3 秒后触发）：关闭备份提醒开关。
  ///
  /// 等价于在数据管理页关掉开关；之后可在那里重新打开，重开是一条新提醒。
  Future<void> _disableBackupReminder(ActivityEntry entry) async {
    await ref.read(backupReminderProvider.notifier).setEnabled(false);
    await ref
        .read(activityPushControllerProvider)
        .dismissSystemNotification(entry.id);
    if (!mounted) return;
    setState(() => _expandedId = null);
    showXpSnack(context, '已关闭备份提醒，可在「数据管理」里重新打开');
  }

  AutoCaptureDraft? _draftOfEntry(ActivityEntry entry) {
    final id = entry.message.related?.id;
    return id == null ? null : _draftById(id);
  }

  Widget _list(List<ActivityEntry> entries) {
    // 自动记账待办在列表里也用自己的定制卡，不混进通用消息行的分组卡。
    final captureCards = <Widget>[];
    final others = <ActivityEntry>[];
    for (final entry in entries) {
      if (entry.message.type == 'autoCapturePending') {
        final draft = _draftOfEntry(entry);
        if (draft != null) captureCards.add(_captureCard(draft));
        continue;
      }
      others.add(entry);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final card in captureCards) ...[
          card,
          const SizedBox(height: XpSpacing.m),
        ],
        if (others.isNotEmpty)
          XpListCard(children: [for (final entry in others) _entryTile(entry)]),
      ],
    );
  }

  Widget _entryTile(ActivityEntry entry) {
    final tile = ActivityMessageTile(
      entry: entry,
      onTap: () => _open(entry),
      onLongPress: entry.isPending && entry.message.type != 'voiceAiInterrupted'
          ? () => _confirmDone(entry)
          : null,
      footer: _footerFor(entry),
      expanded: _expandedId == entry.id,
    );
    if (entry.message.type != 'budgetReminder') return tile;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        tile,
        Padding(
          padding: const EdgeInsets.fromLTRB(48, 0, XpSpacing.m, XpSpacing.m),
          child: _budgetInlineActions(entry),
        ),
      ],
    );
  }
}

/// 圆形磨砂半透明玻璃按钮（内容区第一行的工具按钮）。
class _GlassCircleButton extends StatelessWidget {
  const _GlassCircleButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final enabled = onPressed != null;
    return Tooltip(
      message: tooltip,
      child: ClipOval(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Material(
            color: Colors.white.withValues(alpha: 0.42),
            child: InkWell(
              onTap: onPressed,
              customBorder: const CircleBorder(),
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.55),
                  ),
                ),
                child: Icon(
                  icon,
                  size: 19,
                  color: enabled
                      ? scheme.onSurface.withValues(alpha: 0.85)
                      : scheme.onSurface.withValues(alpha: 0.3),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 「一键清除」灰胶囊。
class _ClearPill extends StatelessWidget {
  const _ClearPill({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(XpRadius.pill),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: XpSpacing.m,
          vertical: 3,
        ),
        decoration: BoxDecoration(
          color: scheme.onSurfaceVariant.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(XpRadius.pill),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.cleaning_services_outlined,
              size: 13,
              color: scheme.onSurfaceVariant,
            ),
            const SizedBox(width: 4),
            Text(
              '一键清除',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: scheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 待处理卡堆（折叠态）：前面一张完整卡 + 后面露 1~2 层边。
class _TodoStackCard extends StatelessWidget {
  const _TodoStackCard({
    required this.entries,
    required this.onTap,
    required this.onAction,
  });

  final List<ActivityEntry> entries;
  final VoidCallback onTap;
  final VoidCallback onAction;

  static const double _frontHeight = 126;
  static const Color _accent = XpSemanticColors.warning;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final newest = entries.first;
    final layers = math.min(entries.length - 1, 2);

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        height: _frontHeight + layers * 9,
        child: Stack(
          children: [
            for (var layer = layers; layer >= 1; layer--)
              Positioned(
                top: layer * 9.0,
                left: layer * 10.0,
                right: layer * 10.0,
                height: _frontHeight,
                child: Container(
                  decoration: BoxDecoration(
                    color: scheme.surface.withValues(
                      alpha: layer == 1 ? 0.92 : 0.72,
                    ),
                    borderRadius: BorderRadius.circular(XpRadius.m),
                    border: Border.all(
                      color: scheme.outlineVariant.withValues(alpha: 0.35),
                    ),
                  ),
                ),
              ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: _frontHeight,
              child: Container(
                padding: const EdgeInsets.fromLTRB(
                  XpSpacing.m,
                  XpSpacing.m,
                  XpSpacing.m,
                  XpSpacing.s,
                ),
                decoration: BoxDecoration(
                  color: scheme.surface,
                  borderRadius: BorderRadius.circular(XpRadius.m),
                  border: Border.all(color: _accent.withValues(alpha: 0.30)),
                  boxShadow: [
                    BoxShadow(
                      color: XpElevation.shadow.withValues(alpha: 0.06),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: _accent.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(XpRadius.c),
                          ),
                          child: const AppIcon(
                            icon: Icons.priority_high_rounded,
                            size: 20,
                            color: _accent,
                          ),
                        ),
                        const SizedBox(width: XpSpacing.s),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                newest.message.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.bodyLarge?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                newest.message.body ?? '',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.bodySmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                  height: 1.35,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    Row(
                      children: [
                        Icon(
                          Icons.schedule,
                          size: 14,
                          color: scheme.onSurfaceVariant.withValues(alpha: 0.7),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          activityRelativeTime(newest.time),
                          style: textTheme.labelSmall?.copyWith(
                            color: scheme.onSurfaceVariant.withValues(
                              alpha: 0.85,
                            ),
                          ),
                        ),
                        const Spacer(),
                        FilledButton.tonal(
                          onPressed: onAction,
                          style: FilledButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            padding: const EdgeInsets.symmetric(
                              horizontal: XpSpacing.m,
                            ),
                            minimumSize: const Size(0, 30),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: const Text('去处理'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 卡包展开动画：多层堆叠 → 竖向铺开成列表（连续插值）。
///
/// 展开完成后切换到「列表模式」：每张卡用 [AnimatedPositioned] 布局，
/// 长按就地展开操作行、点击「标记为已处理」该条淡出并让剩余卡片平滑重排。
/// 点卡片以外的空白处收起（不再需要右上角关闭按钮）。
class _CardPackOverlay extends StatefulWidget {
  const _CardPackOverlay({
    required this.entries,
    required this.onTapEntry,
    required this.onOpenRelated,
    required this.onGoSettings,
    required this.onMarkDone,
    required this.onClosed,
  });

  final List<ActivityEntry> entries;

  /// 单击卡片：只标已读（不关闭浮层）。
  final Future<void> Function(ActivityEntry) onTapEntry;

  /// 展开行里的「查看关联事项」：关闭浮层并跳转。
  final ValueChanged<ActivityEntry> onOpenRelated;

  /// 展开行里的「去处理」（无障碍权限待办）：跳系统设置，不关闭浮层。
  final Future<void> Function(ActivityEntry) onGoSettings;

  final Future<void> Function(ActivityEntry) onMarkDone;
  final VoidCallback onClosed;

  @override
  State<_CardPackOverlay> createState() => _CardPackOverlayState();
}

class _CardPackOverlayState extends State<_CardPackOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: XpMotion.container,
    // 退场比进场快：用户要它走的时候别磨蹭。
    reverseDuration: const Duration(milliseconds: 240),
  );
  late final Animation<double> _t = CurvedAnimation(
    parent: _controller,
    curve: XpMotion.easeOut,
    // 反向也用 easeOut：easeIn 会让收起动画先黏住再消失。
    reverseCurve: XpMotion.easeOut,
  );

  static const double _cardH = 104;
  static const double _expandedExtra = 46;
  static const double _gap = 8;
  static const double _stackStep = 9;
  static const double _startY = 84;
  static const Duration _reorderMs = Duration(milliseconds: 220);

  late List<ActivityEntry> _entries = List.of(widget.entries);

  /// 当前就地展开操作行的卡片 id。
  String? _expandedId;

  /// 正在淡出的卡片 id（动画结束后从列表移除）。
  final Set<String> _removing = {};

  bool _expandedMode = false;

  @override
  void initState() {
    super.initState();
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        // t=1 时 Stack 中卡片位置与 ListView 初始位置一致，切换无跳动。
        setState(() => _expandedMode = true);
      }
    });
    // 尊重系统「减少动画」：直接落到展开态，不做位移动画。
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
      if (reduce) {
        _controller.value = 1;
        setState(() => _expandedMode = true);
      } else {
        _controller.forward();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _close() async {
    if (_controller.isDismissed) return;
    await _controller.reverse();
    widget.onClosed();
  }

  double _lerp(double a, double b, double t) => a + (b - a) * t;

  double _heightOf(ActivityEntry entry) =>
      _expandedId == entry.id ? _cardH + _expandedExtra : _cardH;

  /// 展开动画的目标顶部（与展开完成后的 ListView 几何一致）。
  Map<String, double> _layoutTops() {
    final tops = <String, double>{};
    var top = _startY;
    for (final entry in _entries) {
      tops[entry.id] = top;
      top += _cardH + _gap;
    }
    return tops;
  }

  void _toggleExpand(ActivityEntry entry) {
    // 展开即视为查看过：顺带标为已读（不关闭浮层）。
    widget.onTapEntry(entry);
    setState(() {
      _expandedId = _expandedId == entry.id ? null : entry.id;
    });
  }

  Future<void> _markDone(ActivityEntry entry) async {
    if (_removing.contains(entry.id)) return;
    setState(() {
      _removing.add(entry.id);
      if (_expandedId == entry.id) _expandedId = null;
    });
    await widget.onMarkDone(entry);
    // 让淡出/缩放先跑完再真正移除，剩余卡片随后平滑重排。
    await Future<void>.delayed(const Duration(milliseconds: 170));
    if (!mounted) return;
    setState(() {
      _entries = [
        for (final e in _entries)
          if (e.id != entry.id) e,
      ];
      _removing.remove(entry.id);
      if (_entries.isEmpty) _expandedId = null;
    });
    if (_entries.isEmpty) {
      await _close();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final contentHeight = _entries.fold<double>(
            0,
            (sum, entry) => sum + _heightOf(entry) + _gap,
          );
          // 列表一直铺到屏幕底部（只让出安全区 + 一点呼吸位），
          // 不再预留底部提示条的空间——提示已移除，留白会露成一条灰带。
          final bottomInset =
              MediaQuery.paddingOf(context).bottom + XpSpacing.l;
          final availableHeight = constraints.maxHeight - _startY - bottomInset;
          final listHeight = math.min(contentHeight, availableHeight);

          return Stack(
            children: [
              // 遮罩只负责变暗，不参与手势命中。
              Positioned.fill(
                child: IgnorePointer(
                  child: AnimatedBuilder(
                    animation: _t,
                    builder: (context, _) => ColoredBox(
                      color: Colors.black.withValues(alpha: 0.45 * _t.value),
                    ),
                  ),
                ),
              ),
              // 空白处收起层在卡片后方；ListView/卡片自身负责滚动与长按。
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _close,
                ),
              ),
              if (_expandedMode)
                Positioned(
                  top: _startY,
                  // 与外层动画结束时的几何保持一致：左右不再加内边距，
                  // 卡片宽度只由 _PackCard 自身的 margin 决定（否则切换瞬间
                  // 卡片会突然变窄）。
                  left: 0,
                  right: 0,
                  height: listHeight.clamp(0.0, availableHeight),
                  child: _expandedList(),
                )
              else
                Positioned.fill(
                  child: AnimatedBuilder(
                    animation: _t,
                    builder: (context, _) =>
                        Stack(children: _interpolatedCards(_t.value)),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  /// 展开完成后切换为原生 ListView：滚动与长按由 Flutter 标准滚动手势处理，
  /// 不再用全屏 DragGestureRecognizer 与每张卡的 LongPressGestureRecognizer 竞争。
  ///
  /// 几何必须与展开动画的终态严格一致（高度 = 卡片高 + 间距，左右 0 内边距），
  /// 否则动画结束切到列表的那一帧会看到卡片「突然变窄变高」。
  Widget _expandedList() {
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: XpSpacing.s),
      itemCount: _entries.length,
      itemBuilder: (context, index) {
        final entry = _entries[index];
        final removing = _removing.contains(entry.id);
        final expanded = _expandedId == entry.id;
        final targetHeight = expanded ? _cardH + _expandedExtra : _cardH;
        final isPermission = entry.message.type == 'autoCapturePermissionLost';
        // 备份失败待办只给「标记为已处理」：失败原因/怎么办都写在正文里，
        // 展开后再跳备份页反而多余（用户本来就被要求去备份页重选目录）。
        final isBackupFailure = entry.message.type == 'backupFailed';
        final VoidCallback? openRelated = isPermission
            ? () => widget.onGoSettings(entry)
            : (isBackupFailure || entry.message.related == null)
            ? null
            : () => widget.onOpenRelated(entry);

        return AnimatedSize(
          duration: _reorderMs,
          curve: XpMotion.easeOut,
          alignment: Alignment.topCenter,
          child: AnimatedOpacity(
            opacity: removing ? 0 : 1,
            duration: const Duration(milliseconds: 150),
            child: Padding(
              padding: const EdgeInsets.only(bottom: _gap),
              child: SizedBox(
                height: removing ? 0 : targetHeight,
                child: removing
                    ? const SizedBox.shrink()
                    : _PackCard(
                        entry: entry,
                        expanded: expanded,
                        // 单击即展开操作行（再次单击收起）
                        onTap: () => _toggleExpand(entry),
                        onLongPress: null,
                        actionLabel: isPermission ? '去处理' : '查看关联',
                        doneLabel: isPermission ? '不处理' : '标记已处理',
                        onOpenRelated: openRelated,
                        onMarkDone: () => _markDone(entry),
                      ),
              ),
            ),
          ),
        );
      },
    );
  }

  /// 展开动画进行中的逐帧插值：堆叠位置 → 列表位置。
  List<Widget> _interpolatedCards(double t) {
    final cards = <Widget>[];
    final tops = _layoutTops();
    for (var i = _entries.length - 1; i >= 0; i--) {
      final entry = _entries[i];
      final stackTop = _startY + i * _stackStep;
      final listTop = tops[entry.id] ?? stackTop;
      final top = _lerp(stackTop, listTop, t);
      final inset = _lerp(i * 10.0, 0.0, t);
      cards.add(
        Positioned(
          top: top,
          left: inset,
          right: inset,
          height: _cardH,
          child: Opacity(
            opacity: i == 0 ? 1 : t.clamp(0.0, 1.0),
            child: _PackCard(
              entry: entry,
              expanded: false,
              onTap: null,
              onLongPress: null,
              onOpenRelated: null,
              onMarkDone: null,
            ),
          ),
        ),
      );
    }
    return cards;
  }
}

/// 展开态的一张待处理卡：长按就地展开操作行。
class _PackCard extends StatelessWidget {
  const _PackCard({
    required this.entry,
    required this.expanded,
    required this.onTap,
    required this.onLongPress,
    required this.onOpenRelated,
    required this.onMarkDone,
    this.actionLabel = '查看关联',
    this.doneLabel = '标记已处理',
  });

  final ActivityEntry entry;
  final bool expanded;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  /// 展开行里的「查看关联事项」（无障碍权限待办做成「去处理」）。
  final VoidCallback? onOpenRelated;
  final VoidCallback? onMarkDone;

  /// 主操作 / 次要操作的按钮文案（按待办类型定制）。
  final String actionLabel;
  final String doneLabel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    const accent = XpSemanticColors.warning;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: XpSpacing.l),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(XpRadius.m),
        border: Border.all(color: accent.withValues(alpha: 0.30)),
        boxShadow: [
          BoxShadow(
            color: XpElevation.shadow.withValues(alpha: 0.18),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        type: MaterialType.transparency,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          onLongPress: onLongPress,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              XpSpacing.m,
              XpSpacing.m,
              XpSpacing.m,
              XpSpacing.s,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(XpRadius.c),
                      ),
                      child: const AppIcon(
                        icon: Icons.priority_high_rounded,
                        size: 18,
                        color: accent,
                      ),
                    ),
                    const SizedBox(width: XpSpacing.s),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            entry.message.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.bodyLarge?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            entry.message.body ?? '',
                            // 两行：失败待办要把「为什么 + 怎么办」都露出来
                            // （系统字体放大时一行只剩十几个字）。
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      margin: const EdgeInsets.only(left: XpSpacing.s),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: accent,
                        borderRadius: BorderRadius.circular(XpRadius.pill),
                      ),
                      child: Text(
                        '待处理',
                        style: textTheme.labelSmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 10,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Icon(
                      Icons.schedule,
                      size: 13,
                      color: scheme.onSurfaceVariant.withValues(alpha: 0.7),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      activityRelativeTime(entry.time),
                      style: textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
                // 就地展开的操作行：高度动画由列表项的 AnimatedSize 统一负责，
                // 这里只决定「有没有这一行」，避免内外两层动画互相打架。
                if (expanded)
                  Padding(
                    padding: const EdgeInsets.only(top: XpSpacing.s),
                    child: SizedBox(
                      height: 34,
                      child: Row(
                        children: [
                          if (onOpenRelated != null) ...[
                            Expanded(
                              child: OutlinedButton(
                                onPressed: onOpenRelated,
                                style: OutlinedButton.styleFrom(
                                  visualDensity: VisualDensity.compact,
                                  padding: EdgeInsets.zero,
                                  textStyle: textTheme.labelLarge,
                                ),
                                child: Text(actionLabel),
                              ),
                            ),
                            const SizedBox(width: XpSpacing.s),
                          ],
                          Expanded(
                            child: FilledButton.tonalIcon(
                              onPressed: onMarkDone,
                              icon: const Icon(Icons.task_alt, size: 16),
                              label: Text(doneLabel),
                              style: FilledButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                                padding: EdgeInsets.zero,
                                textStyle: textTheme.labelLarge,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 分组小标题（卡片外，可带右侧控件）。
class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label, {this.trailing, this.trailingWidget});

  final String label;
  final String? trailing;
  final Widget? trailingWidget;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        XpSpacing.xs,
        0,
        XpSpacing.xs,
        XpSpacing.s,
      ),
      child: Row(
        children: [
          Text(
            label,
            style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
          ),
          if (trailing != null) ...[
            const SizedBox(width: XpSpacing.xs),
            Text(
              trailing!,
              style: textTheme.labelSmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
          const Spacer(),
          if (trailingWidget != null) trailingWidget!,
        ],
      ),
    );
  }
}

/// 等 App 回到前台的一次性监听（跳系统无障碍设置后复查权限用）。
class _AppResumeWaiter with WidgetsBindingObserver {
  _AppResumeWaiter(this._onResume);

  final VoidCallback _onResume;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _onResume();
  }
}
