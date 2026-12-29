import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/enums.dart';
import '../../../core/utils/amount.dart';
import '../../../data/database/app_database.dart';
import '../../../domain/quick/quick_types.dart';
import '../../../domain/recurring/recurrence.dart';
import '../../../domain/services/quick_entry_service.dart';
import '../../../state/providers.dart';
import '../../../state/quick_provider.dart';
import '../../layout/xp_page_scaffold_mixin.dart';
import '../../tokens/design_tokens.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/quick_bookkeeping_actions.dart';
import '../../widgets/quick_entry_visuals.dart';
import '../../widgets/xp_card.dart';
import '../../widgets/xp_empty_state.dart';
import '../../widgets/xp_sheet.dart';
import '../../widgets/xp_skeleton.dart';
import '../../widgets/xp_snack.dart';
import '../recurring/recurring_form_page.dart';

/// 快捷记账推荐页：手动刷新分析，展示「智能推荐」与「周期记账推荐」。
class QuickRecommendationsPage extends ConsumerStatefulWidget {
  const QuickRecommendationsPage({super.key});

  @override
  ConsumerState<QuickRecommendationsPage> createState() =>
      _QuickRecommendationsPageState();
}

class _QuickRecommendationsPageState
    extends ConsumerState<QuickRecommendationsPage>
    with XpPageScaffold<QuickRecommendationsPage> {
  bool _analyzing = false;

  /// 本次进页面后刚做过一次分析：状态流尚未回推时也能立刻展示结果。
  bool _analyzedInSession = false;

  @override
  Widget build(BuildContext context) {
    final stateAsync = ref.watch(quickRecommendationStateProvider);
    return buildXpScaffold(
      appBar: AppBar(
        title: const Text('快捷记账推荐'),
        actions: [
          IconButton(
            tooltip: '刷新推荐',
            onPressed: _analyzing ? null : _refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: stateAsync.when(
        loading: () => const XpSkeletonList(itemCount: 3),
        error: (e, _) => XpErrorState(
          title: '推荐状态加载失败',
          message: '$e',
          actionLabel: '重试',
          onAction: () => ref.invalidate(quickRecommendationStateProvider),
        ),
        data: (state) {
          if (_analyzing) return const _AnalyzingView();
          if (state == null && !_analyzedInSession) return _buildNeverAnalyzed();
          return _buildResults(state);
        },
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 未分析 / 分析中
  // ---------------------------------------------------------------------------

  Widget _buildNeverAnalyzed() {
    return ListView(
      padding: EdgeInsets.fromLTRB(
        XpSpacing.l,
        64,
        XpSpacing.l,
        32 + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        XpEmptyState(
          icon: Icons.auto_awesome_outlined,
          title: '还没有推荐',
          message: '点击刷新，会在本地分析你的历史账单，找出高频消费与周期消费',
          actionLabel: '开始分析',
          onAction: _refresh,
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // 结果列表
  // ---------------------------------------------------------------------------

  Widget _buildResults(QuickRecommendationState? state) {
    final recsAsync = ref.watch(quickRecommendationsProvider);
    final categories =
        ref.watch(categoriesProvider).value ?? const <Category>[];
    final catById = {for (final c in categories) c.id: c};
    final recs = recsAsync.value;
    if (recs == null) {
      if (recsAsync.hasError) {
        return XpErrorState(
          title: '推荐计算失败',
          message: '${recsAsync.error}',
          actionLabel: '重试',
          onAction: () => ref.invalidate(quickRecommendationsProvider),
        );
      }
      return const Center(child: CircularProgressIndicator());
    }

    return ListView(
      padding: EdgeInsets.fromLTRB(
        XpSpacing.l,
        XpSpacing.s,
        XpSpacing.l,
        32 + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        if (state != null)
          Padding(
            padding: const EdgeInsets.only(
              left: XpSpacing.xs,
              bottom: XpSpacing.s,
            ),
            child: Text(
              '上次分析：${_formatTime(state.analyzedAt)}',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        const _SectionHeader(title: '智能推荐'),
        if (recs.quick.isEmpty)
          const _EmptyHint('暂无高频消费推荐，再记一段时间账再来看看')
        else
          for (var i = 0; i < recs.quick.length; i++) ...[
            if (i > 0) const SizedBox(height: XpSpacing.s),
            _QuickSuggestionCard(
              suggestion: recs.quick[i],
              category: catById[recs.quick[i].categoryId],
              onHistory: () => showQuickMatchesSheet(
                context,
                recs.quick[i].name,
                recs.quick[i].matches,
              ),
              onIgnore: () => _ignoreSuggestion(
                recs.quick[i].fingerprint,
                'quick',
              ),
              onAccept: () => _acceptQuickSuggestion(recs.quick[i]),
            ),
          ],
        const SizedBox(height: XpSpacing.l),
        const _SectionHeader(title: '周期记账推荐'),
        if (recs.recurring.isEmpty)
          const _EmptyHint('暂无周期消费推荐')
        else
          for (var i = 0; i < recs.recurring.length; i++) ...[
            if (i > 0) const SizedBox(height: XpSpacing.s),
            _RecurringSuggestionCard(
              suggestion: recs.recurring[i],
              category: catById[recs.recurring[i].categoryId],
              onHistory: () => showQuickMatchesSheet(
                context,
                recs.recurring[i].name,
                recs.recurring[i].matches,
              ),
              onIgnore: () => _ignoreSuggestion(
                recs.recurring[i].fingerprint,
                'recurring',
              ),
              onAccept: () => _acceptRecurringSuggestion(recs.recurring[i]),
            ),
          ],
      ],
    );
  }

  static String _formatTime(int ms) {
    final d = DateTime.fromMillisecondsSinceEpoch(ms);
    String two(int v) => v.toString().padLeft(2, '0');
    return '${d.year}-${two(d.month)}-${two(d.day)} ${two(d.hour)}:${two(d.minute)}';
  }

  // ---------------------------------------------------------------------------
  // 刷新分析
  // ---------------------------------------------------------------------------

  Future<void> _refresh() async {
    if (_analyzing) return;

    // 自上次分析后新增明细不超过 3 条：不再重复分析，只提示。
    final state = ref.read(quickRecommendationStateProvider).value;
    if (state != null) {
      final bills = await ref.read(allBillsForRecommendationProvider.future);
      if (!mounted) return;
      final added = bills
          .where((b) => b.createdAt > state.analyzedAt)
          .length;
      if (added <= 3) {
        showXpSnack(context, '已经分析过啦，再新增 4 条以上明细再来刷新吧');
        return;
      }
    }
    if (!mounted) return;

    // 分析前先说明：全程本地脚本，不上传数据。
    final ok = await confirmXpDialog(
      context,
      title: '开始分析',
      content: '本次分析全部由本地规则脚本完成，不会上传你的账单数据，也不会泄露隐私。',
      confirmLabel: '开始分析',
      cancelLabel: '取消',
    );
    if (ok != true || !mounted) return;

    setState(() => _analyzing = true);
    final analyzedAt = DateTime.now().millisecondsSinceEpoch;
    try {
      final bills = await ref.read(allBillsForRecommendationProvider.future);
      // 给 loading 留一点展示时间，避免一瞬间闪过去。
      await Future<void>.delayed(const Duration(milliseconds: 400));
      if (!mounted) return;
      await ref
          .read(quickEntryRepoProvider)
          .saveRecommendationState(
            analyzedAt: analyzedAt,
            billCount: bills.length,
          );
      _analyzedInSession = true;
    } catch (e) {
      if (mounted) showXpSnack(context, '分析失败：$e', error: true);
    } finally {
      if (mounted) setState(() => _analyzing = false);
    }
  }

  // ---------------------------------------------------------------------------
  // 推荐操作
  // ---------------------------------------------------------------------------

  Future<void> _acceptQuickSuggestion(QuickSuggestion s) async {
    try {
      await ref
          .read(quickEntryServiceProvider)
          .create(
            QuickEntryInput(
              name: s.name,
              icon: s.icon,
              type: BillType.expense,
              amountMode: s.amountMode,
              amount: s.amount,
              categoryId: s.categoryId,
              accountId: s.accountId,
              comment: s.comment,
            ),
          );
      if (mounted) showXpSnack(context, '已添加到「我的快捷记账」');
    } catch (e) {
      if (mounted) showXpSnack(context, '添加失败：$e', error: true);
    }
  }

  Future<void> _acceptRecurringSuggestion(RecurringSuggestion s) async {
    final saved = await Navigator.of(context).push<bool>(
      XpRoute(
        builder: (_) => RecurringFormPage(
          prefill: RecurringPrefill(
            amount: s.amount,
            freq: s.freq,
            dayOfMonth: s.dayOfMonth,
            categoryId: s.categoryId,
            accountId: s.accountId,
            comment: s.comment,
            weekday: s.weekday,
            monthOfYear: s.monthOfYear,
            startAt: s.nextDate,
          ),
        ),
      ),
    );
    if (saved == true && mounted) {
      showXpSnack(context, '已创建周期记账');
    }
  }

  Future<void> _ignoreSuggestion(String fingerprint, String kind) async {
    try {
      await ref
          .read(quickBookkeepingControllerProvider)
          .ignoreRecommendation(fingerprint, kind);
      if (mounted) showXpSnack(context, '已忽略，90 天内不再推荐');
    } catch (e) {
      if (mounted) showXpSnack(context, '操作失败：$e', error: true);
    }
  }
}

// -----------------------------------------------------------------------------
// 局部组件
// -----------------------------------------------------------------------------

class _AnalyzingView extends StatelessWidget {
  const _AnalyzingView();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: XpSpacing.m),
          Text(
            '正在本地分析历史账单…',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        XpSpacing.xs,
        XpSpacing.s,
        XpSpacing.xs,
        XpSpacing.s,
      ),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          title,
          style: Theme.of(
            context,
          ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}

class _EmptyHint extends StatelessWidget {
  const _EmptyHint(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: XpSpacing.xs,
        vertical: XpSpacing.s,
      ),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          text,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

/// 推荐图标（分类色底 + 语义图标）。
class _SuggestionIcon extends StatelessWidget {
  const _SuggestionIcon({this.icon, required this.category});

  final String? icon;
  final Category? category;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = quickCategoryColor(category, scheme);
    return Container(
      width: 40,
      height: 40,
      decoration: ShapeDecoration(
        color: color.withValues(alpha: 0.14),
        shape: XpShape.smooth(borderRadius: BorderRadius.circular(XpRadius.m)),
      ),
      alignment: Alignment.center,
      child: AppIcon(
        name: icon ?? category?.icon,
        icon: Icons.bolt,
        size: 21,
        color: color,
      ),
    );
  }
}

class _QuickSuggestionCard extends StatelessWidget {
  const _QuickSuggestionCard({
    required this.suggestion,
    required this.category,
    required this.onHistory,
    required this.onIgnore,
    required this.onAccept,
  });

  final QuickSuggestion suggestion;
  final Category? category;
  final VoidCallback onHistory;
  final VoidCallback onIgnore;
  final VoidCallback onAccept;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final amountLabel = suggestion.amountMode == QuickAmountMode.fixed
        ? '固定 ¥${formatYuan(suggestion.amount)}'
        : (suggestion.amount > 0
              ? '可变 · 上次 ¥${formatYuan(suggestion.amount)}'
              : '可变金额');
    return XpCard(
      padding: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: onHistory,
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
                    children: [
                      _SuggestionIcon(
                        icon: suggestion.icon,
                        category: category,
                      ),
                      const SizedBox(width: XpSpacing.s),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              suggestion.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.bodyLarge?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${category?.name ?? '未分类'} · $amountLabel',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.labelSmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: XpSpacing.s),
                  for (final reason in suggestion.reasons)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 2),
                      child: Text(
                        '· $reason',
                        style: textTheme.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              XpSpacing.s,
              0,
              XpSpacing.s,
              XpSpacing.xs,
            ),
            child: Wrap(
              alignment: WrapAlignment.end,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 4,
              children: [
                TextButton(onPressed: onIgnore, child: const Text('忽略')),
                TextButton(onPressed: onHistory, child: const Text('查看记录')),
                FilledButton.tonal(
                  onPressed: onAccept,
                  child: const Text('添加为快捷记账'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RecurringSuggestionCard extends StatelessWidget {
  const _RecurringSuggestionCard({
    required this.suggestion,
    required this.category,
    required this.onHistory,
    required this.onIgnore,
    required this.onAccept,
  });

  final RecurringSuggestion suggestion;
  final Category? category;
  final VoidCallback onHistory;
  final VoidCallback onIgnore;
  final VoidCallback onAccept;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final next = suggestion.nextDate;
    final nextLabel =
        '${next.year}-${next.month.toString().padLeft(2, '0')}-'
        '${next.day.toString().padLeft(2, '0')}';
    return XpCard(
      padding: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: onHistory,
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
                    children: [
                      _SuggestionIcon(
                        icon: suggestion.icon,
                        category: category,
                      ),
                      const SizedBox(width: XpSpacing.s),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              suggestion.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.bodyLarge?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${_freqLabel(suggestion)} · 约 ¥${formatYuan(suggestion.amount)} · $nextLabel',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.labelSmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: XpSpacing.s),
                      Text(
                        '历史 ${suggestion.count} 次',
                        style: textTheme.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: XpSpacing.s),
                  for (final reason in suggestion.reasons)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 2),
                      child: Text(
                        '· $reason',
                        style: textTheme.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              XpSpacing.s,
              0,
              XpSpacing.s,
              XpSpacing.xs,
            ),
            child: Wrap(
              alignment: WrapAlignment.end,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 4,
              children: [
                TextButton(onPressed: onIgnore, child: const Text('忽略')),
                TextButton(onPressed: onHistory, child: const Text('查看记录')),
                FilledButton.tonal(
                  onPressed: onAccept,
                  child: const Text('创建周期记账'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static String _freqLabel(RecurringSuggestion s) {
    switch (s.freq) {
      case RecurrenceFreq.weekly:
        return '每周${weekdayLabel(s.weekday ?? 1)}';
      case RecurrenceFreq.monthly:
        return '每月 ${s.dayOfMonth} 日';
      case RecurrenceFreq.quarterly:
        return '每季度 ${s.dayOfMonth} 日';
      case RecurrenceFreq.yearly:
        return '每年 ${s.monthOfYear ?? 1} 月 ${s.dayOfMonth} 日';
      case RecurrenceFreq.daily:
        return '每天';
    }
  }
}
