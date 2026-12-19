import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/wish/wish_models.dart';
import '../../../state/providers.dart';
import '../../layout/xp_page_scaffold_mixin.dart';
import '../../tokens/design_tokens.dart';
import '../../widgets/wish_card.dart';
import '../../widgets/xp_empty_state.dart';
import '../../widgets/xp_fab.dart';
import '../../widgets/xp_skeleton.dart';
import '../../widgets/xp_sliding_segmented.dart';
import 'wish_detail_page.dart';
import 'wish_form_page.dart';

enum _WishFilter { active, completed, archived }

extension on _WishFilter {
  String get label => switch (this) {
    _WishFilter.active => '进行中',
    _WishFilter.completed => '已实现',
    _WishFilter.archived => '已归档',
  };

  String get status => switch (this) {
    _WishFilter.active => WishStatus.active,
    _WishFilter.completed => WishStatus.completed,
    _WishFilter.archived => WishStatus.archived,
  };

  String get emptyTitle => switch (this) {
    _WishFilter.active => '还没有正在期待的愿望',
    _WishFilter.completed => '还没有实现的愿望',
    _WishFilter.archived => '没有归档的愿望',
  };

  String get emptyMessage => switch (this) {
    _WishFilter.active => '想买的东西，可以先在这里慢慢存；不催你，也不设期限',
    _WishFilter.completed => '实现一个愿望后，会把这一刻保存成纪念报告',
    _WishFilter.archived => '归档的愿望会安静地留在这里',
  };
}

/// 愿望单：按状态分组展示，默认只显示进行中。
class WishListPage extends ConsumerStatefulWidget {
  const WishListPage({super.key});

  @override
  ConsumerState<WishListPage> createState() => _WishListPageState();
}

class _WishListPageState extends ConsumerState<WishListPage>
    with
        TickerProviderStateMixin,
        WidgetsBindingObserver,
        XpPageScaffold<WishListPage> {
  _WishFilter _filter = _WishFilter.active;
  late final AnimationController _wave;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _wave = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat();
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

  Future<void> _create() async {
    final id = await Navigator.of(
      context,
    ).push<String>(XpRoute<String>(builder: (_) => const WishFormPage()));
    if (id == null || !mounted) return;
    await WishDetailPage.push(context, id);
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(wishSummariesProvider);
    return buildXpScaffold(
      appBar: AppBar(title: const Text('愿望单')),
      floatingActionButton: XpFab(
        icon: const Icon(Icons.add),
        label: const Text('新愿望'),
        onPressed: _create,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              XpSpacing.l,
              XpSpacing.s,
              XpSpacing.l,
              XpSpacing.s,
            ),
            child: XpSlidingSegmented<_WishFilter>(
              items: [
                for (final f in _WishFilter.values)
                  XpSegmentedItem(value: f, label: f.label),
              ],
              selected: _filter,
              onChanged: (value) => setState(() => _filter = value),
            ),
          ),
          Expanded(
            child: async.when(
              loading: () => const XpSkeletonList(
                itemCount: 4,
                padding: EdgeInsets.fromLTRB(
                  XpSpacing.l,
                  XpSpacing.m,
                  XpSpacing.l,
                  XpSpacing.l,
                ),
              ),
              error: (e, _) => XpErrorState(
                title: '愿望加载失败',
                message: '$e',
                actionLabel: '重试',
                onAction: () {
                  ref.invalidate(wishListProvider);
                  ref.invalidate(wishAllSavingsProvider);
                  ref.invalidate(wishAllPricesProvider);
                },
              ),
              data: (all) {
                final shown = all
                    .where((s) => s.wish.status == _filter.status)
                    .toList();
                if (shown.isEmpty) {
                  return XpEmptyState(
                    icon: Icons.auto_awesome_outlined,
                    title: _filter.emptyTitle,
                    message: _filter.emptyMessage,
                    actionLabel: _filter == _WishFilter.active ? '许一个愿望' : null,
                    onAction: _filter == _WishFilter.active ? _create : null,
                  );
                }
                return ListView.separated(
                  padding: EdgeInsets.fromLTRB(
                    XpSpacing.l,
                    XpSpacing.m,
                    XpSpacing.l,
                    96 + MediaQuery.paddingOf(context).bottom,
                  ),
                  itemCount: shown.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: XpSpacing.m),
                  itemBuilder: (context, i) {
                    final summary = shown[i];
                    return WishCard(
                      key: ValueKey(summary.wish.id),
                      summary: summary,
                      wave: _wave,
                      onTap: () =>
                          WishDetailPage.push(context, summary.wish.id),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
