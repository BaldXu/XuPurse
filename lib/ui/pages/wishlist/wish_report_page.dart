import 'package:flutter/material.dart';

import '../../../core/utils/money_display.dart';
import '../../../domain/wish/wish_models.dart';
import '../../layout/xp_page_scaffold_mixin.dart';
import '../../tokens/design_tokens.dart';
import '../../widgets/wish_liquid_image.dart';
import '../../widgets/xp_card.dart';

/// 愿望实现报告：读取标记实现时保存的快照，不随之后的数据变化。
class WishReportPage extends StatefulWidget {
  const WishReportPage({super.key, required this.report});

  final WishReport report;

  @override
  State<WishReportPage> createState() => _WishReportPageState();
}

class _WishReportPageState extends State<WishReportPage>
    with XpPageScaffold<WishReportPage> {
  @override
  Widget build(BuildContext context) {
    final report = widget.report;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return buildXpScaffold(
      appBar: AppBar(title: const Text('愿望实现报告')),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          XpSpacing.l,
          XpSpacing.m,
          XpSpacing.l,
          40 + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          XpCard(
            padding: const EdgeInsets.all(XpSpacing.l),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(XpRadius.s),
                      child: SizedBox(
                        width: 112,
                        height: 140,
                        child: WishImageByPath(
                          path: report.imagePath,
                          progress: 1,
                          animate: false,
                        ),
                      ),
                    ),
                    const SizedBox(width: XpSpacing.l),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            report.title,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                              height: 1.25,
                            ),
                          ),
                          const SizedBox(height: XpSpacing.s),
                          Text(
                            '${_dateLabel(report.createdAt)} 开始',
                            style: textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${_dateLabel(report.completedAt)} 实现',
                            style: textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: XpSpacing.s),
                          Text(
                            report.durationDays == 0
                                ? '当天实现'
                                : '历时 ${report.durationDays} 天',
                            style: textTheme.titleSmall
                                ?.copyWith(
                                  color: scheme.primary,
                                  fontWeight: FontWeight.w600,
                                )
                                .tabular,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: XpSpacing.l),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final itemWidth = (constraints.maxWidth - XpSpacing.m) / 2;
                    return Wrap(
                      spacing: XpSpacing.m,
                      runSpacing: XpSpacing.m,
                      children: [
                        _StatTile(
                          width: itemWidth,
                          label: '累计储蓄',
                          value: formatMoney(
                            report.savedTotal,
                            report.currencyCode,
                          ),
                          accent: true,
                        ),
                        _StatTile(
                          width: itemWidth,
                          label: '储蓄次数',
                          value: '${report.savingCount} 次',
                        ),
                        _StatTile(
                          width: itemWidth,
                          label: '价格调整',
                          value: '${report.priceUpdateCount} 次',
                        ),
                        _StatTile(
                          width: itemWidth,
                          label: '我的记录史低',
                          value: report.recordLow == null
                              ? '—'
                              : formatMoney(
                                  report.recordLow!,
                                  report.currencyCode,
                                ),
                          accent: true,
                        ),
                        _StatTile(
                          width: itemWidth,
                          label: '总查看次数',
                          value: '${report.viewCount} 次',
                        ),
                        _StatTile(
                          width: itemWidth,
                          label: '最后一次查看',
                          value: report.lastViewedAt == null
                              ? '—'
                              : _dateLabel(report.lastViewedAt!),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: XpSpacing.xl),
          Text(
            '这一路',
            style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: XpSpacing.s),
          XpCard(
            padding: const EdgeInsets.fromLTRB(
              XpSpacing.l,
              XpSpacing.m,
              XpSpacing.l,
              XpSpacing.s,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < report.timeline.length; i++)
                  _TimelineRow(
                    event: report.timeline[i],
                    isLast: i == report.timeline.length - 1,
                  ),
              ],
            ),
          ),
          const SizedBox(height: XpSpacing.l),
          Text(
            '这份报告在标记实现时保存，之后修改储蓄或价格记录都不会改变它。',
            textAlign: TextAlign.center,
            style: textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.width,
    required this.label,
    required this.value,
    this.accent = false,
  });

  final double width;
  final String label;
  final String value;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Container(
      width: width,
      padding: const EdgeInsets.symmetric(
        horizontal: XpSpacing.m,
        vertical: XpSpacing.m,
      ),
      decoration: ShapeDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.42),
        shape: XpShape.smooth(borderRadius: BorderRadius.circular(XpRadius.s)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: textTheme.labelSmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.titleSmall
                ?.copyWith(
                  color: accent ? scheme.primary : null,
                  fontWeight: FontWeight.w600,
                )
                .tabular,
          ),
        ],
      ),
    );
  }
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({required this.event, required this.isLast});

  final WishTimelineEvent event;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Stack(
      children: [
        if (!isLast)
          Positioned(
            left: 4,
            top: 14,
            bottom: 0,
            child: Container(
              width: 1,
              color: scheme.outlineVariant.withValues(alpha: 0.55),
            ),
          ),
        Padding(
          padding: EdgeInsets.only(bottom: isLast ? XpSpacing.s : XpSpacing.l),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 5),
                child: Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    color: isLast ? scheme.primary : scheme.surface,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isLast
                          ? scheme.primary
                          : scheme.primary.withValues(alpha: 0.55),
                      width: 1.5,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: XpSpacing.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      event.title,
                      style: textTheme.bodyMedium?.copyWith(
                        fontWeight: isLast ? FontWeight.w600 : FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      _dateTimeLabel(event.time),
                      style: textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

String _dateLabel(int ms) {
  final d = DateTime.fromMillisecondsSinceEpoch(ms);
  return '${d.year}年${d.month}月${d.day}日';
}

String _dateTimeLabel(int ms) {
  final d = DateTime.fromMillisecondsSinceEpoch(ms);
  String two(int v) => v.toString().padLeft(2, '0');
  return '${d.year}/${two(d.month)}/${two(d.day)} '
      '${two(d.hour)}:${two(d.minute)}';
}
