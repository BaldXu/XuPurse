import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/mine_feature_order_provider.dart';
import '../layout/xp_page_scaffold_mixin.dart';
import '../tokens/design_tokens.dart';
import '../widgets/xp_accent_icon.dart';
import '../widgets/xp_feature_grid.dart';
import '../widgets/xp_list.dart';
import '../widgets/xp_sheet.dart';
import '../widgets/xp_snack.dart';
import 'page_registry.dart';

/// 调整功能顺序页。
///
/// - 列出全部「我的-功能」入口（[mineFeatureEntriesProvider]），前
///   [XpFeatureGrid.visibleCount] 个合在一块主题色描边的圆角区域内（底色仍
///   是卡片色），表示它们会显示在「我的」页，其余入口在普通卡片区域内；
/// - 长按整行拖动排序，只改本地草稿，不实时生效；
/// - 有改动才显示「保存」，确认后落盘并退出；
/// - 未保存时返回由 [PopScope] 拦截，弹「是否应用修改」让用户选择。
class FeatureOrderPage extends ConsumerStatefulWidget {
  const FeatureOrderPage({super.key});

  @override
  ConsumerState<FeatureOrderPage> createState() => _FeatureOrderPageState();
}

class _FeatureOrderPageState extends ConsumerState<FeatureOrderPage>
    with XpPageScaffold<FeatureOrderPage> {
  /// 进入页面时的顺序快照：判脏、以及「不保存」时丢弃草稿都以它为准。
  late final List<String> _initialIds;

  /// 当前草稿顺序（页面 id）。
  late final List<String> _draftIds;

  /// 放行一次 pop：保存 / 丢弃后退出，避免 PopScope 再次拦截。
  bool _allowPop = false;

  /// 正在写盘，防重入。
  bool _saving = false;

  /// 退出确认弹窗是否正在展示（防连续返回键弹出多个弹窗）。
  bool _confirmingLeave = false;

  bool get _dirty => !listEquals(_draftIds, _initialIds);

  @override
  void initState() {
    super.initState();
    _initialIds = [
      for (final entry in ref.read(mineFeatureEntriesProvider)) entry.id,
    ];
    _draftIds = List<String>.of(_initialIds);
  }

  void _onReorder(int oldIndex, int newIndex) {
    // onReorderItem 给的 newIndex 已经是「移除被拖项之后」的落位，不用再减一。
    if (oldIndex == newIndex) return;
    setState(() {
      final id = _draftIds.removeAt(oldIndex);
      _draftIds.insert(newIndex, id);
    });
  }

  Future<void> _onSavePressed() async {
    final pinned = XpFeatureGrid.visibleCount(_draftIds.length);
    final ok = await confirmXpDialog(
      context,
      title: '保存修改？',
      content: '前 $pinned 项功能将按当前顺序显示在「我的」页。',
      confirmLabel: '保存',
    );
    if (!ok || !mounted) return;
    await _saveAndLeave();
  }

  Future<void> _saveAndLeave() async {
    if (_saving) return;
    setState(() => _saving = true);
    final ok = await ref
        .read(mineFeatureOrderProvider.notifier)
        .save(List<String>.of(_draftIds));
    if (!mounted) return;
    if (!ok) {
      setState(() => _saving = false);
      showXpSnack(context, '保存失败，请重试', error: true);
      return;
    }
    _initialIds
      ..clear()
      ..addAll(_draftIds);
    _leaveNow();
  }

  Future<void> _confirmLeave() async {
    if (_saving || _confirmingLeave) return;
    _confirmingLeave = true;
    final choice = await showXpDialog<String>(
      context: context,
      title: '是否应用修改',
      content: '功能顺序已调整，退出前是否保存到「我的」页？',
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, 'stay'),
          child: const Text('取消'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, 'discard'),
          child: const Text('不保存'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, 'apply'),
          child: const Text('应用'),
        ),
      ],
    );
    if (!mounted) return;
    _confirmingLeave = false;
    if (choice == null) return;
    if (choice == 'apply') {
      await _saveAndLeave();
    } else if (choice == 'discard') {
      _leaveNow();
    }
  }

  /// 放行 PopScope 并在下一帧退出页面。
  void _leaveNow() {
    if (!mounted) return;
    setState(() {
      _allowPop = true;
      _saving = false;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).pop();
    });
  }

  Widget _buildHint(BuildContext context, int pinned) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: XpSpacing.m),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(
              Icons.drag_indicator,
              size: 16,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: XpSpacing.xs),
          Expanded(
            child: Text(
              '长按拖动调整顺序；主题色描边区域的前 $pinned 项会显示在「我的」页。',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final entries = ref.watch(mineFeatureEntriesProvider);
    final byId = <String, XpPageEntry>{
      for (final entry in entries) entry.id: entry,
    };
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final pinned = XpFeatureGrid.visibleCount(_draftIds.length);
    final cardCornerRadius = _cardCornerRadius(context);
    final cardRadius = Radius.circular(cardCornerRadius);
    final cardColor = theme.cardTheme.color ?? scheme.surfaceContainerLow;

    return PopScope<Object?>(
      canPop: !_dirty || _allowPop,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmLeave();
      },
      child: buildXpScaffold(
        appBar: AppBar(
          title: const Text('调整功能顺序'),
          actions: [
            if (_dirty)
              Padding(
                padding: const EdgeInsets.only(right: XpSpacing.l),
                child: Center(
                  child: TextButton(
                    onPressed: _saving ? null : _onSavePressed,
                    child: const Text('保存'),
                  ),
                ),
              ),
          ],
        ),
        body: ReorderableListView.builder(
          padding: const EdgeInsets.fromLTRB(
            XpSpacing.l,
            XpSpacing.s,
            XpSpacing.l,
            32,
          ),
          buildDefaultDragHandles: false,
          header: _buildHint(context, pinned),
          itemCount: _draftIds.length,
          onReorderItem: _onReorder,
          itemBuilder: (context, index) {
            final id = _draftIds[index];
            final entry = byId[id];
            if (entry == null) {
              return SizedBox(key: ValueKey(id), height: 0);
            }
            final inPinned = index < pinned;
            final isGroupStart = inPinned ? index == 0 : index == pinned;
            final isGroupEnd = inPinned
                ? index == pinned - 1
                : index == _draftIds.length - 1;
            final surfaceShape = XpShape.smooth(
              borderRadius: BorderRadius.only(
                topLeft: isGroupStart ? cardRadius : Radius.zero,
                topRight: isGroupStart ? cardRadius : Radius.zero,
                bottomLeft: isGroupEnd ? cardRadius : Radius.zero,
                bottomRight: isGroupEnd ? cardRadius : Radius.zero,
              ),
            );
            return Padding(
              key: ValueKey(entry.id),
              // 两组之间留空隙；组内各行贴合，只靠分隔线区分。
              padding: EdgeInsets.only(
                top: !inPinned && isGroupStart ? XpSpacing.s : 0,
              ),
              child: ReorderableDelayedDragStartListener(
                index: index,
                child: CustomPaint(
                  foregroundPainter: inPinned
                      ? _PinnedGroupBorderPainter(
                          color: scheme.primary.withValues(alpha: 0.7),
                          radius: cardCornerRadius,
                          isFirst: isGroupStart,
                          isLast: isGroupEnd,
                        )
                      : null,
                  child: Material(
                    color: cardColor,
                    shape: surfaceShape,
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _FeatureOrderTile(
                          entry: entry,
                          enabled: entry.isUnlocked?.call(ref) ?? true,
                        ),
                        if (!isGroupEnd) const XpRowDivider(),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// 列表行内容：图标 + 名称 + 拖动手柄。
///
/// 表面（圆角、底色、分隔线）由外层按「前 N 项 / 其余」分组绘制。
class _FeatureOrderTile extends StatelessWidget {
  const _FeatureOrderTile({required this.entry, required this.enabled});

  final XpPageEntry entry;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: XpSpacing.l,
        vertical: XpSpacing.m + 2,
      ),
      child: Row(
        children: [
          XpAccentIcon(
            accent: entry.accent,
            icon: entry.icon,
            tileSize: 36,
            iconSize: 20,
            enabled: enabled,
          ),
          const SizedBox(width: XpSpacing.m),
          Expanded(
            child: Text(
              entry.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: enabled ? null : scheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(width: XpSpacing.s),
          Icon(
            Icons.drag_indicator,
            size: 20,
            color: scheme.onSurfaceVariant.withValues(alpha: 0.6),
          ),
        ],
      ),
    );
  }
}

/// 当前主题的卡片圆角（主题设置里的 cardRadius，经 CardThemeData.shape 生效）。
double _cardCornerRadius(BuildContext context) {
  final shape = Theme.of(context).cardTheme.shape;
  final BorderRadiusGeometry? geometry = switch (shape) {
    RoundedRectangleBorder(:final borderRadius) => borderRadius,
    RoundedSuperellipseBorder(:final borderRadius) => borderRadius,
    _ => null,
  };
  final resolved = geometry is BorderRadius
      ? geometry
      : geometry?.resolve(Directionality.of(context));
  return resolved?.topLeft.x ?? XpRadius.m;
}

/// 前 N 项整块的主题色描边。
///
/// 行是 ReorderableListView 的独立 item，所以每行只画自己那一段：
/// 组首画顶部圆角、组尾画底部圆角、每行画左右竖边，拼起来正好是一个
/// 完整的圆角框。描边向内收半个线宽，保证不超出条目边界被裁掉。
class _PinnedGroupBorderPainter extends CustomPainter {
  const _PinnedGroupBorderPainter({
    required this.color,
    required this.radius,
    required this.isFirst,
    required this.isLast,
  });

  final Color color;
  final double radius;
  final bool isFirst;
  final bool isLast;

  static const double _strokeWidth = 1.5;

  @override
  void paint(Canvas canvas, Size size) {
    const sw = _strokeWidth;
    final inset = sw / 2;
    final w = size.width;
    final h = size.height;
    if (w <= sw || h <= sw) return;

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = sw
      ..isAntiAlias = true;

    final rect = Rect.fromLTWH(inset, inset, w - sw, h - sw);
    final r = math.min(radius, math.min(w, h) / 2);
    final corner = Radius.circular(math.max(0.0, r - inset));

    if (isFirst && isLast) {
      canvas.drawRRect(RRect.fromRectAndRadius(rect, corner), paint);
      return;
    }

    // 左右竖边：组首从顶部圆角结束处开始，组尾到底部圆角开始处结束。
    final sideTop = isFirst ? r : 0.0;
    final sideBottom = isLast ? h - r : h;
    canvas.drawLine(Offset(inset, sideTop), Offset(inset, sideBottom), paint);
    canvas.drawLine(
      Offset(w - inset, sideTop),
      Offset(w - inset, sideBottom),
      paint,
    );

    if (isFirst) {
      canvas.save();
      canvas.clipRect(Rect.fromLTWH(0, 0, w, r + sw));
      final topRr = RRect.fromRectAndCorners(
        rect,
        topLeft: corner,
        topRight: corner,
      );
      canvas.drawRRect(topRr, paint);
      canvas.restore();
    }

    if (isLast) {
      canvas.save();
      canvas.clipRect(Rect.fromLTWH(0, h - r - sw, w, r + sw));
      final bottomRr = RRect.fromRectAndCorners(
        rect,
        bottomLeft: corner,
        bottomRight: corner,
      );
      canvas.drawRRect(bottomRr, paint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _PinnedGroupBorderPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.radius != radius ||
        oldDelegate.isFirst != isFirst ||
        oldDelegate.isLast != isLast;
  }
}
