import 'package:flutter/material.dart';

import '../tokens/design_tokens.dart';

/// 左滑露出单个操作按钮的通用行容器。
///
/// 向左滑动 [child] 露出右侧操作区；松手未过阈值回弹，过了阈值停在展开态。
/// 点击操作区执行 [onAction]（通常内部弹确认框再删除），执行完自动收回。
/// 竖向滚动由外层列表接管（这里只注册水平拖动手势）。
class XpSwipeAction extends StatefulWidget {
  const XpSwipeAction({
    super.key,
    required this.child,
    required this.actionLabel,
    required this.onAction,
    this.actionIcon = Icons.delete_outline,
    this.enabled = true,
  });

  final Widget child;
  final String actionLabel;
  final Future<void> Function() onAction;
  final IconData actionIcon;
  final bool enabled;

  @override
  State<XpSwipeAction> createState() => _XpSwipeActionState();
}

class _XpSwipeActionState extends State<XpSwipeAction> {
  static const double _actionWidth = 84;

  double _offset = 0;
  bool _dragging = false;
  bool _busy = false;
  bool _showAction = false;

  void _onDragUpdate(DragUpdateDetails d) {
    if (!widget.enabled || _busy) return;
    setState(() {
      _offset = (_offset + d.delta.dx)
          .clamp(-_actionWidth, 0.0)
          .toDouble();
      if (_offset != 0) _showAction = true;
    });
  }

  void _onDragEnd(DragEndDetails d) {
    if (!widget.enabled || _busy) return;
    final velocity = d.primaryVelocity ?? 0;
    final open = _offset < -_actionWidth * 0.35 || velocity < -300;
    setState(() {
      _dragging = false;
      _offset = open ? -_actionWidth : 0;
    });
  }

  Future<void> _runAction() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await widget.onAction();
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _offset = 0;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth;
        return Stack(
          children: [
            if (_showAction)
              Positioned(
                right: 0,
                top: 0,
                bottom: 0,
                width: _actionWidth,
                child: Material(
                color: XpSemanticColors.danger,
                shape: XpShape.smooth(
                  borderRadius: const BorderRadius.horizontal(
                    right: Radius.circular(XpRadius.m),
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: widget.enabled ? _runAction : null,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(widget.actionIcon, color: Colors.white, size: 20),
                      const SizedBox(height: 2),
                      Text(
                        widget.actionLabel,
                        style: Theme.of(context).textTheme.labelMedium
                            ?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            AnimatedSlide(
              duration: _dragging ? Duration.zero : XpMotion.micro,
              curve: XpMotion.easeOut,
              offset: Offset(maxWidth <= 0 ? 0 : _offset / maxWidth, 0),
              onEnd: () {
                if (!mounted) return;
                if (_offset == 0 && !_dragging && !_busy && _showAction) {
                  setState(() => _showAction = false);
                }
              },
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onHorizontalDragStart: (_) => _dragging = true,
                onHorizontalDragUpdate: _onDragUpdate,
                onHorizontalDragEnd: _onDragEnd,
                onHorizontalDragCancel: () {
                  if (_offset == 0) return;
                  setState(() {
                    _dragging = false;
                    _offset = 0;
                  });
                },
                child: widget.child,
              ),
            ),
          ],
        );
      },
    );
  }
}
