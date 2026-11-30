import 'dart:async';

import 'package:flutter/material.dart';

import '../../domain/location/geo_fix.dart';
import '../tokens/design_tokens.dart';
import 'xp_sheet.dart';

/// 第三级「高精度定位」等待框。
///
/// 账目在弹窗出现前就已经保存成功，这里只负责等一个更好的位置：
/// - 拿到系统结果 → 立即返回；
/// - 用户点「使用当前最佳位置」→ 取消任务，返回 null（页面沿用已有位置）；
/// - [timeout] 到点 → 取消任务，返回 null。
///
/// 返回 null 的语义是「没有更好的结果，用调用方手上那个」，不是失败提示。
Future<GeoFix?> showXpLocationWaitDialog({
  required BuildContext context,
  required Future<GeoFix?> Function() acquire,
  required VoidCallback cancel,
  GeoFix? initial,
  Duration timeout = const Duration(seconds: 18),
}) {
  return showXpDialog<GeoFix?>(
    context: context,
    title: '正在获取更准确的位置',
    contentWidget: _LocationWaitBody(
      acquire: acquire,
      cancel: cancel,
      initial: initial,
      timeout: timeout,
    ),
    actions: const [],
  );
}

class _LocationWaitBody extends StatefulWidget {
  const _LocationWaitBody({
    required this.acquire,
    required this.cancel,
    required this.initial,
    required this.timeout,
  });

  final Future<GeoFix?> Function() acquire;
  final VoidCallback cancel;
  final GeoFix? initial;
  final Duration timeout;

  @override
  State<_LocationWaitBody> createState() => _LocationWaitBodyState();
}

class _LocationWaitBodyState extends State<_LocationWaitBody> {
  Timer? _timer;
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(widget.timeout, () => _finish(null));
    widget.acquire().then((fix) {
      if (!mounted) return;
      _finish(fix);
    });
  }

  void _finish(GeoFix? fix) {
    if (_finished) return;
    _finished = true;
    _timer?.cancel();
    if (!mounted) return;
    Navigator.of(context).pop(fix);
  }

  void _useBestNow() {
    widget.cancel();
    _finish(null);
  }

  @override
  void dispose() {
    _timer?.cancel();
    // 被返回键/点遮罩关掉时也要结束后台请求，别让它继续跑。
    if (!_finished) widget.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final best = widget.initial;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: XpSpacing.m),
            Expanded(
              child: Text(
                '账目已保存，正在尝试更精确的位置…',
                style: theme.textTheme.bodyMedium,
              ),
            ),
          ],
        ),
        const SizedBox(height: XpSpacing.s),
        Text(
          '不想等可以直接用当前最佳位置，账目和已记录的位置都不受影响。',
          style: theme.textTheme.bodySmall?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
        if (best != null) ...[
          const SizedBox(height: XpSpacing.m),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: XpSpacing.m,
              vertical: XpSpacing.s,
            ),
            decoration: ShapeDecoration(
              color: scheme.surfaceContainerHighest.withValues(alpha: 0.6),
              shape: XpShape.smooth(borderRadius: XpRadius.card),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.place_outlined,
                  size: 16,
                  color: scheme.onSurfaceVariant,
                ),
                const SizedBox(width: XpSpacing.xs),
                Expanded(
                  child: Text(
                    '当前最佳：${best.displayLabelWithAccuracy.isEmpty ? '无' : best.displayLabelWithAccuracy}'
                    '（${LocationSource.labelOf(best.source)}）',
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: XpSpacing.l),
        FilledButton(
          onPressed: _useBestNow,
          child: const Text('使用当前最佳位置'),
        ),
      ],
    );
  }
}
