import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors.dart';
import '../../../core/utils/money_display.dart';
import '../../../data/database/app_database.dart';
import '../../../domain/wish/wish_models.dart';
import '../../../state/providers.dart';
import '../../layout/xp_page_scaffold_mixin.dart';
import '../../tokens/design_tokens.dart';
import '../../widgets/wish_liquid_image.dart';
import '../../widgets/wish_price_chart.dart';
import '../../widgets/xp_button.dart';
import '../../widgets/xp_card.dart';
import '../../widgets/xp_empty_state.dart';
import '../../widgets/xp_list.dart';
import '../../widgets/xp_sheet.dart';
import '../../widgets/xp_snack.dart';
import 'wish_form_page.dart';
import 'wish_record_sheets.dart';
import 'wish_report_page.dart';

/// 愿望详情：封面液面、储蓄记录、价格历史与愿望管理。
class WishDetailPage extends ConsumerStatefulWidget {
  const WishDetailPage({super.key, required this.wishId});

  final String wishId;

  static Future<void> push(BuildContext context, String wishId) {
    return Navigator.of(
      context,
    ).push(XpRoute<void>(builder: (_) => WishDetailPage(wishId: wishId)));
  }

  @override
  ConsumerState<WishDetailPage> createState() => _WishDetailPageState();
}

class _WishDetailPageState extends ConsumerState<WishDetailPage>
    with
        TickerProviderStateMixin,
        WidgetsBindingObserver,
        XpPageScaffold<WishDetailPage> {
  late final AnimationController _wave;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _wave = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat();
    // 只在用户主动打开详情页时计一次；不随页面重建、后台刷新重复记。
    WidgetsBinding.instance.addPostFrameCallback((_) => _markViewed());
  }

  Future<void> _markViewed() async {
    try {
      await ref.read(wishServiceProvider).markViewed(widget.wishId);
    } catch (_) {
      // 统计不是关键路径，失败静默。
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _wave.stop();
    } else if (!_wave.isAnimating) {
      _wave.repeat();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (!MediaQuery.disableAnimationsOf(context) && !_wave.isAnimating) {
        _wave.repeat();
      }
    } else {
      _wave.stop();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _wave.dispose();
    super.dispose();
  }

  String get _currencyCode =>
      ref.read(wishProvider(widget.wishId)).valueOrNull?.currencyCode ?? 'CNY';

  void _feedback(WishProgressChange change) {
    if (!mounted) return;
    if (change.crossedTarget) {
      showXpSnack(context, '已经存到目标价啦，可以在下面确认实现');
    } else if (change.newlyReached.isNotEmpty) {
      showXpSnack(context, '愿望又向前了一点 · ${change.newlyReached.last}%');
    }
  }

  Future<void> _addSaving() async {
    final change = await showWishSavingSheet(
      context: context,
      wishId: widget.wishId,
      currencyCode: _currencyCode,
    );
    if (change == null) return;
    _feedback(change);
  }

  Future<void> _editSaving(WishSavingRecord record) async {
    final change = await showWishSavingSheet(
      context: context,
      wishId: widget.wishId,
      currencyCode: _currencyCode,
      record: record,
    );
    if (change == null) return;
    _feedback(change);
  }

  Future<void> _deleteSaving(WishSavingRecord record) async {
    final ok = await confirmXpDialog(
      context,
      title: '删除这条储蓄记录？',
      content:
          '将删除 ${formatMoney(record.amount, _currencyCode)} 的储蓄记录，愿望进度会重新计算。'
          '这不会改动任何账单、账户余额或收支统计。',
      confirmLabel: '删除',
      danger: true,
    );
    if (!ok || !mounted) return;
    try {
      await ref.read(wishServiceProvider).deleteSaving(record.id);
      if (!mounted) return;
      showXpSnack(context, '已删除这条储蓄记录');
    } catch (e) {
      if (!mounted) return;
      showXpSnack(
        context,
        e is AppException ? e.message : '删除失败：$e',
        error: true,
      );
    }
  }

  Future<void> _addPrice() async {
    final change = await showWishPriceSheet(
      context: context,
      wishId: widget.wishId,
      currencyCode: _currencyCode,
    );
    if (change == null) return;
    _feedback(change);
  }

  Future<void> _deletePrice(WishPriceRecord record) async {
    final ok = await confirmXpDialog(
      context,
      title: '删除这条价格记录？',
      content:
          '将删除 ${formatMoney(record.price, _currencyCode)} 的价格记录，当前价和我的记录史低会'
          '自动按剩余记录重新计算。',
      confirmLabel: '删除',
      danger: true,
    );
    if (!ok || !mounted) return;
    try {
      await ref.read(wishServiceProvider).deletePrice(record.id);
      if (!mounted) return;
      showXpSnack(context, '已删除这条价格记录');
    } catch (e) {
      if (!mounted) return;
      showXpSnack(
        context,
        e is AppException ? e.message : '删除失败：$e',
        error: true,
      );
    }
  }

  Future<void> _edit(WishSummary summary) async {
    final saved = await Navigator.of(
      context,
    ).push<bool>(XpRoute<bool>(builder: (_) => WishFormPage(initial: summary)));
    if (saved == true && mounted) showXpSnack(context, '愿望已更新');
  }

  Future<void> _complete(WishSummary summary) async {
    final reached = summary.reachedTarget;
    final ok = await confirmXpDialog(
      context,
      title: reached ? '这个愿望好像已经触手可及了' : '标记为已实现？',
      content: reached
          ? '要把它标记为已实现吗？之后会保存一份实现报告，记录下这一路。'
          : '当前已存 ${formatMoney(summary.savedTotal, summary.wish.currencyCode)}，'
                '当前价 ${formatMoney(summary.latestPrice ?? 0, summary.wish.currencyCode)}。'
                '仍要标记为已实现吗？之后会保存一份实现报告。',
      confirmLabel: '标记实现',
    );
    if (!ok || !mounted) return;
    try {
      final report = await ref
          .read(wishServiceProvider)
          .completeWish(widget.wishId);
      if (!mounted) return;
      await Navigator.of(context).push<void>(
        XpRoute<void>(builder: (_) => WishReportPage(report: report)),
      );
    } catch (e) {
      if (!mounted) return;
      showXpSnack(
        context,
        e is AppException ? e.message : '标记失败：$e',
        error: true,
      );
    }
  }

  Future<void> _openReport(Wish wish) async {
    final report = parseWishReport(wish.reportJson);
    if (report == null) {
      showXpSnack(context, '这份实现报告暂时无法读取', error: true);
      return;
    }
    await Navigator.of(
      context,
    ).push<void>(XpRoute<void>(builder: (_) => WishReportPage(report: report)));
  }

  Future<void> _archive() async {
    final ok = await confirmXpDialog(
      context,
      title: '归档这个愿望？',
      content: '归档后会收进「已归档」，记录都会保留，之后可以随时恢复。',
      confirmLabel: '归档',
    );
    if (!ok || !mounted) return;
    try {
      await ref.read(wishServiceProvider).archiveWish(widget.wishId);
      if (!mounted) return;
      showXpSnack(context, '已归档');
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      showXpSnack(
        context,
        e is AppException ? e.message : '归档失败：$e',
        error: true,
      );
    }
  }

  Future<void> _restore() async {
    try {
      await ref.read(wishServiceProvider).restoreWish(widget.wishId);
      if (!mounted) return;
      showXpSnack(context, '已恢复为进行中');
    } catch (e) {
      if (!mounted) return;
      showXpSnack(
        context,
        e is AppException ? e.message : '恢复失败：$e',
        error: true,
      );
    }
  }

  Future<void> _delete(WishSummary summary) async {
    final ok = await confirmXpDialog(
      context,
      title: '删除这个愿望？',
      content:
          '将删除「${summary.wish.title}」，以及它的 ${summary.savingCount} 条储蓄记录、'
          '${summary.priceCount} 条价格记录和实现报告（如有），并清理本地图片。'
          '不会影响任何账单、账户余额或收支统计。',
      confirmLabel: '删除愿望',
      danger: true,
    );
    if (!ok || !mounted) return;
    try {
      await ref.read(wishServiceProvider).deleteWish(widget.wishId);
      if (!mounted) return;
      showXpSnack(context, '愿望已删除');
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      showXpSnack(
        context,
        e is AppException ? e.message : '删除失败：$e',
        error: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final wishAsync = ref.watch(wishProvider(widget.wishId));
    final savingsAsync = ref.watch(wishSavingsProvider(widget.wishId));
    final pricesAsync = ref.watch(wishPricesProvider(widget.wishId));
    final wish = wishAsync.valueOrNull;
    final appBar = AppBar(
      title: Text(
        wish?.title ?? '愿望',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
    if (wishAsync.hasError) {
      return buildXpScaffold(
        appBar: appBar,
        body: XpErrorState(
          title: '愿望加载失败',
          message: '${wishAsync.error}',
          actionLabel: '重试',
          onAction: () => ref.invalidate(wishProvider(widget.wishId)),
        ),
      );
    }
    if (wish == null) {
      if (wishAsync.isLoading) {
        return buildXpScaffold(
          appBar: appBar,
          loading: true,
          body: const SizedBox.shrink(),
        );
      }
      return buildXpScaffold(
        appBar: appBar,
        body: const XpEmptyState(
          icon: Icons.auto_awesome_outlined,
          title: '愿望已不存在',
          message: '它可能已经被删除了',
        ),
      );
    }
    if (savingsAsync.hasError || pricesAsync.hasError) {
      return buildXpScaffold(
        appBar: appBar,
        body: XpErrorState(
          title: '愿望记录加载失败',
          message: '${savingsAsync.error ?? pricesAsync.error}',
          actionLabel: '重试',
          onAction: () {
            ref.invalidate(wishSavingsProvider(widget.wishId));
            ref.invalidate(wishPricesProvider(widget.wishId));
          },
        ),
      );
    }
    if (!savingsAsync.hasValue || !pricesAsync.hasValue) {
      return buildXpScaffold(
        appBar: appBar,
        loading: true,
        body: const SizedBox.shrink(),
      );
    }
    final savings = savingsAsync.requireValue;
    final prices = pricesAsync.requireValue;
    final summary = buildWishSummary(wish, savings, prices);

    return buildXpScaffold(
      appBar: appBar,
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          XpSpacing.l,
          XpSpacing.m,
          XpSpacing.l,
          40 + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          _hero(wish, summary),
          if (wish.status == WishStatus.completed) ...[
            const SizedBox(height: XpSpacing.l),
            _completedCard(wish),
          ] else if (wish.status == WishStatus.active &&
              summary.reachedTarget) ...[
            const SizedBox(height: XpSpacing.l),
            _reachCard(summary),
          ] else if (wish.status == WishStatus.archived) ...[
            const SizedBox(height: XpSpacing.l),
            _archivedCard(),
          ],
          const SizedBox(height: XpSpacing.xl),
          _savingsSection(wish, savings),
          const SizedBox(height: XpSpacing.xl),
          _priceSection(wish, summary, prices),
          const SizedBox(height: XpSpacing.xl),
          _managementSection(wish, summary),
        ],
      ),
    );
  }

  Widget _hero(Wish wish, WishSummary summary) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final completed = wish.status == WishStatus.completed;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 300),
            child: XpCard(
              padding: EdgeInsets.zero,
              clipBehavior: Clip.antiAlias,
              child: AspectRatio(
                aspectRatio: 4 / 5,
                child: WishImageByPath(
                  path: wish.imagePath,
                  progress: completed ? 1 : summary.progress,
                  wave: completed ? null : _wave,
                  animate: !completed,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: XpSpacing.l),
        Text(
          wish.title,
          textAlign: TextAlign.center,
          style: textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
            height: 1.25,
          ),
        ),
        if ((wish.note ?? '').isNotEmpty) ...[
          const SizedBox(height: XpSpacing.xs),
          Text(
            wish.note!,
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
        const SizedBox(height: XpSpacing.l),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '已存',
                    style: textTheme.labelMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 2),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: WishAnimatedAmount(
                      amount: summary.savedTotal,
                      prefix: currencyPrefix(wish.currencyCode),
                      style: textTheme.headlineMedium?.copyWith(
                        color: scheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: XpSpacing.m),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '当前价',
                  style: textTheme.labelMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  summary.latestPrice == null
                      ? '—'
                      : formatMoney(summary.latestPrice!, wish.currencyCode),
                  style: textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w600)
                      .tabular,
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: XpSpacing.s),
        ClipRRect(
          borderRadius: BorderRadius.circular(5),
          child: LinearProgressIndicator(
            minHeight: 8,
            value: summary.progress,
            backgroundColor: scheme.primary.withValues(alpha: 0.12),
            color: scheme.primary,
          ),
        ),
        const SizedBox(height: XpSpacing.xs),
        Align(
          alignment: Alignment.centerRight,
          child: Text(
            '${summary.percent}%',
            style: textTheme.labelMedium?.copyWith(
              color: scheme.onSurfaceVariant,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }

  Widget _reachCard(WishSummary summary) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return XpCard(
      color: scheme.primary.withValues(alpha: 0.07),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '这个愿望好像已经触手可及了',
            style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: XpSpacing.xs),
          Text(
            '已经攒到当前价格。要把它标记为已实现吗？不着急，准备好再确认。',
            style: textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: XpSpacing.m),
          XpButton(
            icon: Icons.auto_awesome_outlined,
            onPressed: () => _complete(summary),
            child: const Text('标记为已实现'),
          ),
        ],
      ),
    );
  }

  Widget _completedCard(Wish wish) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return XpCard(
      color: scheme.primary.withValues(alpha: 0.07),
      child: Row(
        children: [
          Icon(Icons.auto_awesome, color: scheme.primary),
          const SizedBox(width: XpSpacing.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '愿望已实现',
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '这一路已经被好好保存成一份报告。',
                  style: textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: XpSpacing.s),
          XpButton(
            onPressed: () => _openReport(wish),
            child: const Text('看报告'),
          ),
        ],
      ),
    );
  }

  Widget _archivedCard() {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return XpCard(
      color: scheme.surfaceContainerHighest.withValues(alpha: 0.45),
      child: Row(
        children: [
          Icon(Icons.inventory_2_outlined, color: scheme.onSurfaceVariant),
          const SizedBox(width: XpSpacing.m),
          Expanded(
            child: Text(
              '这个愿望已经归档，记录还在。想继续的时候，恢复它就好。',
              style: textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionHeader(String title, {Widget? trailing}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: XpSpacing.s),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }

  Widget _savingsSection(Wish wish, List<WishSavingRecord> savings) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final active = wish.status == WishStatus.active;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionHeader(
          '储蓄记录',
          trailing: active
              ? XpButton(
                  icon: Icons.add,
                  height: 34,
                  onPressed: _addSaving,
                  child: const Text('存一笔'),
                )
              : null,
        ),
        XpCard(
          padding: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          child: savings.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(XpSpacing.l),
                  child: Text(
                    '还没有储蓄记录。想存的时候，再存一点就好。',
                    style: textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                )
              : Column(
                  children: [
                    for (var i = 0; i < savings.length; i++) ...[
                      if (i > 0) const XpRowDivider(),
                      _SavingRow(
                        record: savings[i],
                        currencyCode: wish.currencyCode,
                        active: active,
                        onEdit: () => _editSaving(savings[i]),
                        onDelete: () => _deleteSaving(savings[i]),
                      ),
                    ],
                  ],
                ),
        ),
      ],
    );
  }

  Widget _priceSection(
    Wish wish,
    WishSummary summary,
    List<WishPriceRecord> prices,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final active = wish.status == WishStatus.active;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionHeader(
          '价格记录',
          trailing: active
              ? XpButton(
                  icon: Icons.add,
                  height: 34,
                  onPressed: _addPrice,
                  child: const Text('记录价格'),
                )
              : null,
        ),
        XpCard(
          padding: const EdgeInsets.all(XpSpacing.l),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: _PriceStat(
                      label: '当前价格',
                      value: summary.latestPrice == null
                          ? '—'
                          : formatMoney(
                              summary.latestPrice!,
                              wish.currencyCode,
                            ),
                    ),
                  ),
                  const SizedBox(width: XpSpacing.m),
                  Expanded(
                    child: _PriceStat(
                      label: '我的记录史低',
                      value: summary.lowPrice == null
                          ? '—'
                          : formatMoney(summary.lowPrice!, wish.currencyCode),
                      color: scheme.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: XpSpacing.m),
              if (prices.length >= 2)
                WishPriceChart(records: prices)
              else
                Text(
                  '再记录一次价格，就能看到走势。',
                  style: textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: XpSpacing.s),
        XpCard(
          padding: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          child: prices.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(XpSpacing.l),
                  child: Text(
                    '还没有价格记录。',
                    style: textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                )
              : Column(
                  children: [
                    for (var i = 0; i < prices.length; i++) ...[
                      if (i > 0) const XpRowDivider(),
                      _PriceRow(
                        record: prices[i],
                        currencyCode: wish.currencyCode,
                        isLatest: i == 0,
                        canDelete: active && prices.length > 1,
                        onDelete: () => _deletePrice(prices[i]),
                      ),
                    ],
                  ],
                ),
        ),
      ],
    );
  }

  Widget _managementSection(Wish wish, WishSummary summary) {
    final active = wish.status == WishStatus.active;
    final archived = wish.status == WishStatus.archived;
    final completed = wish.status == WishStatus.completed;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionHeader('愿望管理'),
        XpCard(
          padding: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              if (active) ...[
                _ManageRow(
                  icon: Icons.edit_outlined,
                  title: '编辑愿望',
                  subtitle: '名称、备注与图片',
                  onTap: () => _edit(summary),
                ),
                const XpRowDivider(),
                _ManageRow(
                  icon: Icons.auto_awesome_outlined,
                  title: '标记为已实现',
                  subtitle: '生成一份实现纪念报告',
                  onTap: () => _complete(summary),
                ),
                const XpRowDivider(),
                _ManageRow(
                  icon: Icons.inventory_2_outlined,
                  title: '归档愿望',
                  subtitle: '先放一放，之后可以恢复',
                  onTap: _archive,
                ),
                const XpRowDivider(),
              ],
              if (archived) ...[
                _ManageRow(
                  icon: Icons.restore,
                  title: '恢复为进行中',
                  subtitle: '继续记录储蓄和价格',
                  onTap: _restore,
                ),
                const XpRowDivider(),
              ],
              if (completed) ...[
                _ManageRow(
                  icon: Icons.article_outlined,
                  title: '查看实现报告',
                  subtitle: '那一刻的纪念卡',
                  onTap: () => _openReport(wish),
                ),
                const XpRowDivider(),
              ],
              _ManageRow(
                icon: Icons.delete_outline,
                title: '删除愿望',
                subtitle: '同时删除它的储蓄、价格与报告',
                danger: true,
                onTap: () => _delete(summary),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SavingRow extends StatelessWidget {
  const _SavingRow({
    required this.record,
    required this.currencyCode,
    required this.active,
    required this.onEdit,
    required this.onDelete,
  });

  final WishSavingRecord record;
  final String currencyCode;
  final bool active;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final meta = [
      _fmtDateTime(record.createdAt, withTime: true),
      if ((record.note ?? '').isNotEmpty) record.note!.trim(),
    ].join(' · ');
    return InkWell(
      onTap: active ? onEdit : null,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          XpSpacing.l,
          XpSpacing.m,
          XpSpacing.xs,
          XpSpacing.m,
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '+ ${formatMoney(record.amount, currencyCode)}',
                    style: textTheme.titleSmall
                        ?.copyWith(
                          color: scheme.primary,
                          fontWeight: FontWeight.w600,
                        )
                        .tabular,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    meta,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  if (record.linkedBillId != null) ...[
                    const SizedBox(height: 2),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.link,
                          size: 13,
                          color: scheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          '已关联一笔交易',
                          style: textTheme.labelSmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            if (active)
              IconButton(
                tooltip: '删除这条储蓄记录',
                icon: const Icon(Icons.delete_outline, size: 20),
                onPressed: onDelete,
              )
            else
              const SizedBox(width: XpSpacing.s),
          ],
        ),
      ),
    );
  }
}

class _PriceRow extends StatelessWidget {
  const _PriceRow({
    required this.record,
    required this.currencyCode,
    required this.isLatest,
    required this.canDelete,
    required this.onDelete,
  });

  final WishPriceRecord record;
  final String currencyCode;
  final bool isLatest;
  final bool canDelete;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final meta = [
      _fmtDateTime(record.createdAt, withTime: true),
      if ((record.source ?? '').isNotEmpty) record.source!.trim(),
      if ((record.note ?? '').isNotEmpty) record.note!.trim(),
    ].join(' · ');
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        XpSpacing.l,
        XpSpacing.m,
        XpSpacing.xs,
        XpSpacing.m,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      formatMoney(record.price, currencyCode),
                      style: textTheme.titleSmall
                          ?.copyWith(fontWeight: FontWeight.w600)
                          .tabular,
                    ),
                    if (isLatest) ...[
                      const SizedBox(width: XpSpacing.s),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: ShapeDecoration(
                          color: scheme.primary.withValues(alpha: 0.12),
                          shape: XpShape.smooth(
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                        child: Text(
                          '当前',
                          style: textTheme.labelSmall?.copyWith(
                            color: scheme.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  meta,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          if (canDelete)
            IconButton(
              tooltip: '删除这条价格记录',
              icon: const Icon(Icons.delete_outline, size: 20),
              onPressed: onDelete,
            )
          else
            const SizedBox(width: XpSpacing.s),
        ],
      ),
    );
  }
}

class _PriceStat extends StatelessWidget {
  const _PriceStat({required this.label, required this.value, this.color});

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: textTheme.titleMedium
              ?.copyWith(color: color, fontWeight: FontWeight.w600)
              .tabular,
        ),
      ],
    );
  }
}

class _ManageRow extends StatelessWidget {
  const _ManageRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.danger = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final color = danger ? XpSemanticColors.danger : scheme.onSurface;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: XpSpacing.l,
          vertical: XpSpacing.m + 2,
        ),
        child: Row(
          children: [
            Icon(icon, size: 20, color: danger ? color : scheme.primary),
            const SizedBox(width: XpSpacing.m),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: textTheme.bodyLarge?.copyWith(
                      color: color,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    subtitle,
                    style: textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right,
              size: 20,
              color: scheme.onSurfaceVariant.withValues(alpha: 0.5),
            ),
          ],
        ),
      ),
    );
  }
}

String _fmtDateTime(int ms, {bool withTime = false}) {
  final d = DateTime.fromMillisecondsSinceEpoch(ms);
  String two(int v) => v.toString().padLeft(2, '0');
  final date = '${d.year}/${two(d.month)}/${two(d.day)}';
  return withTime ? '$date ${two(d.hour)}:${two(d.minute)}' : date;
}
