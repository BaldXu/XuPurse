import 'dart:async';

import 'package:flutter/material.dart';

/// 「按住 N 秒才触发」的通用手势外壳（只负责计时，外观交给 [builder]）。
///
/// 用途：高危操作防误触（清空数据、删除定时任务）与「不再提醒」这类
/// 需要用户明确表态、又不该一点就生效的操作。按住时 [LongPressHoldState]
/// 里能拿到剩余秒数与进度，松开 / 移开即取消。
class LongPressHoldButton extends StatefulWidget {
  const LongPressHoldButton({
    super.key,
    required this.seconds,
    required this.onConfirmed,
    required this.builder,
  });

  /// 需要按住的秒数（≥1）。
  final int seconds;

  /// 按满后触发（调用方通常在这里关闭弹窗 / 收起卡片）。
  final VoidCallback onConfirmed;

  /// 按钮外观：按 [LongPressHoldState.holding] 切换文字 / 进度。
  final Widget Function(BuildContext context, LongPressHoldState state) builder;

  @override
  State<LongPressHoldButton> createState() => _LongPressHoldButtonState();
}

/// 交给 [LongPressHoldButton.builder] 的按住状态。
class LongPressHoldState {
  const LongPressHoldState({
    required this.holding,
    required this.remainingSeconds,
    required this.progress,
  });

  /// 是否正在按住。
  final bool holding;

  /// 还差几秒触发（未按住时等于 [LongPressHoldButton.seconds]）。
  final int remainingSeconds;

  /// 进度 0~1（未按住时 0）。
  final double progress;
}

class _LongPressHoldButtonState extends State<LongPressHoldButton> {
  static const Duration _tick = Duration(milliseconds: 50);

  Timer? _timer;
  int _elapsedMs = 0;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _start() {
    if (_timer != null) return;
    _elapsedMs = 0;
    _timer = Timer.periodic(_tick, (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() => _elapsedMs += _tick.inMilliseconds);
      if (_elapsedMs >= widget.seconds * 1000) {
        t.cancel();
        _timer = null;
        // 先把「按时长满」的状态画出来，再回调：回调里通常会把按钮移除。
        setState(() {});
        widget.onConfirmed();
      }
    });
  }

  void _cancel() {
    if (_timer == null) return;
    _timer!.cancel();
    _timer = null;
    setState(() => _elapsedMs = 0);
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.seconds * 1000;
    final elapsed = _elapsedMs.clamp(0, total);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _start(),
      onTapUp: (_) => _cancel(),
      onTapCancel: _cancel,
      child: widget.builder(
        context,
        LongPressHoldState(
          holding: _timer != null,
          remainingSeconds: widget.seconds - (_elapsedMs / 1000).floor(),
          progress: elapsed / total,
        ),
      ),
    );
  }
}
