import 'package:flutter/material.dart';

import '../../core/utils/money_display.dart';
import '../../domain/wish/wish_models.dart';
import '../tokens/design_tokens.dart';
import 'wish_liquid_image.dart';
import 'xp_card.dart';

/// 愿望列表卡：4:5 封面在左，名称/已存/当前价/进度在右。
///
/// 不展示「还差多少」「还要存多久」这类催促型文案。
class WishCard extends StatelessWidget {
  const WishCard({
    super.key,
    required this.summary,
    required this.onTap,
    this.wave,
  });

  final WishSummary summary;
  final VoidCallback onTap;
  final Animation<double>? wave;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final wish = summary.wish;
    final statusLabel = switch (wish.status) {
      WishStatus.completed => '已实现',
      WishStatus.archived => '已归档',
      _ => null,
    };
    return XpCard(
      padding: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      onTap: onTap,
      child: SizedBox(
        height: 168,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: 134,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  WishImageByPath(
                    path: wish.imagePath,
                    progress: wish.status == WishStatus.completed
                        ? 1
                        : summary.progress,
                    wave: wave,
                    cacheWidth: 600,
                  ),
                  if (statusLabel != null)
                    Positioned(
                      left: XpSpacing.s,
                      top: XpSpacing.s,
                      child: _StatusBadge(label: statusLabel),
                    ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  XpSpacing.m,
                  XpSpacing.m,
                  XpSpacing.m,
                  XpSpacing.m,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      wish.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        height: 1.25,
                      ),
                    ),
                    const Spacer(),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: WishAnimatedAmount(
                        amount: summary.savedTotal,
                        prefix: currencyPrefix(wish.currencyCode),
                        style: textTheme.titleMedium?.copyWith(
                          color: scheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      summary.latestPrice == null
                          ? '还没有价格记录'
                          : '当前价 ${formatMoney(summary.latestPrice!, wish.currencyCode)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: XpSpacing.s),
                    Row(
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              minHeight: 5,
                              value: summary.progress,
                              backgroundColor: scheme.primary.withValues(
                                alpha: 0.12,
                              ),
                              color: scheme.primary,
                            ),
                          ),
                        ),
                        const SizedBox(width: XpSpacing.s),
                        Text(
                          '${summary.percent}%',
                          style: textTheme.labelSmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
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

/// 动态中心「正在期待」的小卡：只展示一个进行中的愿望，像一张安静的便签。
class WishExpectationCard extends StatelessWidget {
  const WishExpectationCard({
    super.key,
    required this.summary,
    required this.onTap,
    this.wave,
  });

  final WishSummary summary;
  final VoidCallback onTap;
  final Animation<double>? wave;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final wish = summary.wish;
    return XpCard(
      padding: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      onTap: onTap,
      child: SizedBox(
        height: 112,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: 90,
              child: WishImageByPath(
                path: wish.imagePath,
                progress: summary.progress,
                wave: wave,
                cacheWidth: 420,
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(XpSpacing.m),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      wish.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: XpSpacing.xs),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: WishAnimatedAmount(
                        amount: summary.savedTotal,
                        prefix: currencyPrefix(wish.currencyCode),
                        style: textTheme.bodySmall?.copyWith(
                          color: scheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(height: XpSpacing.s),
                    Row(
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              minHeight: 4,
                              value: summary.progress,
                              backgroundColor: scheme.primary.withValues(
                                alpha: 0.12,
                              ),
                              color: scheme.primary,
                            ),
                          ),
                        ),
                        const SizedBox(width: XpSpacing.s),
                        Text(
                          '${summary.percent}%',
                          style: textTheme.labelSmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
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

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: ShapeDecoration(
        color: scheme.surface.withValues(alpha: 0.88),
        shape: XpShape.smooth(borderRadius: BorderRadius.circular(999)),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: scheme.onSurfaceVariant,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
