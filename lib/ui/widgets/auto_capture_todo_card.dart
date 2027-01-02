/// 动态中心：自动记账待办卡（定制卡，不是通用消息行）。
///
/// 交互（用户定的）：
/// - 单击展开「查看 / 放弃」；
/// - 查看 → [AutoCaptureResultPage]（编辑 / 确认 / 放弃）；
/// - 放弃 → 放弃本次记账，调用方把待办置为已处理。
///
/// 只负责展示与回调，业务动作（入账 / 放弃）由动态中心调用 controller 完成，
/// 这样同一张卡以后也能被别的列表复用。
library;

import 'package:flutter/material.dart';

import '../../core/utils/amount.dart';
import '../../data/database/app_database.dart';
import '../../domain/ai_bookkeeping/ai_source.dart';
import '../../domain/auto_capture/auto_capture_models.dart';
import '../tokens/design_tokens.dart';
import 'app_icon.dart';
import 'xp_card.dart';

class AutoCaptureTodoCard extends StatelessWidget {
  const AutoCaptureTodoCard({
    super.key,
    required this.draft,
    required this.expanded,
    required this.onTap,
    required this.onView,
    required this.onDiscard,
  });

  final AutoCaptureDraft draft;
  final bool expanded;
  final VoidCallback onTap;
  final VoidCallback onView;
  final VoidCallback onDiscard;

  bool get _isIncome => draft.type == 'income';
  bool get _isRefund => draft.type == 'refund';

  Color get _amountColor => _isRefund
      ? XpSemanticColors.warning
      : (_isIncome ? XpSemanticColors.income : XpSemanticColors.expense);

  String get _typeLabel => _isRefund ? '退款' : (_isIncome ? '收入' : '支出');

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final appLabel = autoCaptureAppLabel(draft.sourceApp, draft.appLabel);
    final merchant = (draft.merchant ?? '').trim();
    final amount = draft.amount;
    final time = draft.time ?? draft.capturedAt;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : XpMotion.micro;

    return XpCard(
      padding: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                XpSpacing.l,
                XpSpacing.m,
                XpSpacing.m,
                XpSpacing.m,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _sourceTile(scheme),
                  const SizedBox(width: XpSpacing.m),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            _pill(
                              aiSourceShortLabel(draft.sourceType),
                              scheme.primary,
                              textTheme,
                            ),
                            _pill(
                              _isRefund ? '待处理' : '待确认',
                              XpSemanticColors.warning,
                              textTheme,
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        Text(
                          [
                            _typeLabel,
                            appLabel,
                            merchant.isEmpty ? '商户待补' : merchant,
                          ].join(' · '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${_formatTime(time)} · 置信度 ${draft.confidence}%',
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
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        amount == null ? '金额待补' : '¥${formatYuan(amount)}',
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                          color: amount == null
                              ? XpSemanticColors.danger
                              : _amountColor,
                        ),
                      ),
                      const SizedBox(height: 6),
                      AnimatedRotation(
                        turns: expanded ? 0.5 : 0,
                        duration: duration,
                        child: Icon(
                          Icons.expand_more,
                          size: 18,
                          color: scheme.onSurfaceVariant.withValues(alpha: 0.7),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            AnimatedSize(
              duration: duration,
              curve: XpMotion.easeOut,
              alignment: Alignment.topCenter,
              child: expanded ? _actions(scheme) : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sourceTile(ColorScheme scheme) {
    final brand = targetOfPackage(draft.sourceApp)?.accountType;
    final name = switch (brand) {
      'alipay' => 'brand:alipay',
      'wechat' => 'brand:wechat',
      _ => null,
    };
    return Container(
      width: 38,
      height: 38,
      decoration: ShapeDecoration(
        color: scheme.primary.withValues(alpha: 0.10),
        shape: XpShape.smooth(borderRadius: BorderRadius.circular(XpRadius.m)),
      ),
      child: Center(
        child: name != null
            ? AppIcon(name: name, size: 22)
            : Icon(
                switch (draft.sourceType) {
                  kAiSourceVoice => Icons.mic_none_rounded,
                  kAiSourceText => Icons.notes_rounded,
                  _ => Icons.document_scanner_outlined,
                },
                size: 20,
                color: scheme.primary,
              ),
      ),
    );
  }

  Widget _actions(ColorScheme scheme) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        XpSpacing.l,
        0,
        XpSpacing.m,
        XpSpacing.m,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Divider(height: 1, color: xpDividerColor(scheme)),
          const SizedBox(height: XpSpacing.m),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: FilledButton.tonal(
                  onPressed: onView,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(38),
                    shape: XpShape.smooth(
                      borderRadius: BorderRadius.circular(XpRadius.c),
                    ),
                  ),
                  child: const Text('查看'),
                ),
              ),
              const SizedBox(width: XpSpacing.s),
              Expanded(
                child: TextButton(
                  onPressed: onDiscard,
                  style: TextButton.styleFrom(
                    foregroundColor: XpSemanticColors.danger,
                    minimumSize: const Size.fromHeight(38),
                  ),
                  child: const Text('放弃'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _pill(String text, Color color, TextTheme textTheme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: XpSpacing.s, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(XpRadius.pill),
      ),
      child: Text(
        text,
        style: textTheme.labelSmall?.copyWith(
          color: color,
          fontWeight: FontWeight.w600,
          height: 1.2,
        ),
      ),
    );
  }

  static String _formatTime(int ms) {
    final dt = DateTime.fromMillisecondsSinceEpoch(ms);
    String two(int v) => v.toString().padLeft(2, '0');
    final now = DateTime.now();
    final sameYear = now.year == dt.year;
    final date = sameYear
        ? '${two(dt.month)}-${two(dt.day)}'
        : '${dt.year}-${two(dt.month)}-${two(dt.day)}';
    return '$date ${two(dt.hour)}:${two(dt.minute)}';
  }
}
