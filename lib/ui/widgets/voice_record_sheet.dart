/// 语音记账底部悬浮录音卡片（明细页「记一笔」FAB 长按 / 语音记账页共用）。
///
/// 状态机：准备 → 录音中（可暂停/继续）→ 本地识别中 → 文本确认（可编辑）→
/// 提交 AI 后关闭卡片（后台生成明细，状态栏通知进度与结果）。
///
/// 外观：底部悬浮的液态卡片（圆角 + 背景模糊 + 柔和投影 + 弹性展开动画），
/// 不是贴底全宽的 sheet；内容随键盘上移。
library;

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart' as ph;

import '../../state/asr_provider.dart';
import '../../state/voice_ai_gate.dart';
import '../../state/voice_ai_submitter.dart';
import '../../state/voice_record_session.dart';
import '../layout/xp_page_scaffold_mixin.dart';
import '../pages/ai_settings_page.dart';
import '../pages/voice_settings_page.dart';
import '../tokens/design_tokens.dart';
import '../widgets/xp_snack.dart';
import '../widgets/xp_text_field.dart';

/// 从底部展开悬浮语音录音卡片（自动开始录音）。
Future<void> showVoiceRecordSheet(BuildContext context) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: false,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: Colors.black.withValues(alpha: 0.16),
    transitionDuration: const Duration(milliseconds: 300),
    pageBuilder: (_, _, _) => const VoiceRecordSheet(),
    transitionBuilder: (_, animation, _, child) {
      final fade = CurvedAnimation(parent: animation, curve: Curves.easeOut);
      final slide = Tween<Offset>(
        begin: const Offset(0, 0.08),
        end: Offset.zero,
      ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic));
      // 略带弹性（easeOutBack）的缩放：卡片从底部轻微「液态」弹开。
      final scale = Tween<double>(begin: 0.88, end: 1).animate(
        CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutBack,
          reverseCurve: Curves.easeInCubic,
        ),
      );
      return FadeTransition(
        opacity: fade,
        child: SlideTransition(
          position: slide,
          child: ScaleTransition(
            scale: scale,
            alignment: Alignment.bottomCenter,
            child: child,
          ),
        ),
      );
    },
  );
}

class VoiceRecordSheet extends ConsumerStatefulWidget {
  const VoiceRecordSheet({super.key});

  @override
  ConsumerState<VoiceRecordSheet> createState() => _VoiceRecordSheetState();
}

class _VoiceRecordSheetState extends ConsumerState<VoiceRecordSheet>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final VoiceRecordSession _session;
  late final AnimationController _wave;
  final TextEditingController _textCtrl = TextEditingController();

  bool _starting = true;
  String? _preError;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _wave = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1300),
    );
    _session = VoiceRecordSession(
      resolveActiveModel: () => ref.read(asrProvider.notifier).activeModel(),
    );
    _session.addListener(_onSession);
    WidgetsBinding.instance.addPostFrameCallback((_) => _begin());
  }

  void _onSession() {
    if (!mounted) return;
    final phase = _session.phase;
    if (phase == VoiceRecordPhase.textReady &&
        _textCtrl.text != _session.transcript) {
      _textCtrl.text = _session.transcript;
      _textCtrl.selection = TextSelection.collapsed(
        offset: _textCtrl.text.length,
      );
    }
    if (phase == VoiceRecordPhase.recording) {
      if (!_wave.isAnimating) _wave.repeat();
    } else {
      _wave.stop();
    }
    setState(() {});
  }

  Future<void> _begin() async {
    if (!mounted) return;
    if (!_aiUsable()) {
      setState(() {
        _starting = false;
        _preError = '还没有可用的 AI 模型：$kVoiceAiLockedMessage';
      });
      return;
    }
    setState(() {
      _starting = true;
      _preError = null;
    });
    await _session.start();
    if (mounted) setState(() => _starting = false);
  }

  bool _aiUsable() => voiceBookkeepingAiReadyRead(ref);

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!mounted) return;
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      final p = _session.phase;
      if (p == VoiceRecordPhase.recording || p == VoiceRecordPhase.paused) {
        unawaited(_session.abortForBackground());
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _session.removeListener(_onSession);
    _session.dispose();
    _wave.dispose();
    _textCtrl.dispose();
    super.dispose();
  }

  Future<void> _close() async {
    await _session.cancel();
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _finish() async {
    await _session.finishAndRecognize();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    final text = _textCtrl.text.trim();
    if (text.isEmpty) {
      showXpSnack(context, '请先说点什么，或修改识别文本', error: true);
      return;
    }
    if (!_aiUsable()) {
      showXpSnack(context, 'AI 模型不可用，请先到「AI 设置」检查配置', error: true);
      return;
    }
    _submitting = true;
    FocusScope.of(context).unfocus();
    final queue = ref.read(voiceAiQueueProvider.notifier);
    final nav = Navigator.of(context);
    final snackCtx = nav.context;
    // 后台提交：入队后立即返回，不等待 AI；队列串行处理、进度与结果走通知。
    unawaited(queue.enqueue(text));
    await _session.cancel();
    if (!mounted) return;
    nav.pop();
    if (snackCtx.mounted) {
      showXpSnack(snackCtx, '已交由AI处理，稍后将会生成明细待处理项');
    }
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final keyboard = mq.viewInsets.bottom;
    final bottomLift = keyboard > 0
        ? keyboard + 12
        : mq.viewPadding.bottom + 16;
    return Align(
      alignment: Alignment.bottomCenter,
      child: AnimatedPadding(
        duration: XpMotion.micro,
        curve: XpMotion.easeOut,
        padding: EdgeInsets.only(left: 16, right: 16, bottom: bottomLift),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: AnimatedSize(
            duration: XpMotion.component,
            curve: XpMotion.easeOut,
            alignment: Alignment.bottomCenter,
            child: _VoiceCardSurface(child: _buildBody(context)),
          ),
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (_preError != null) {
      return _ErrorView(
        message: _preError!,
        primaryLabel: '去 AI 设置',
        onPrimary: _openAiSettings,
        onClose: () => Navigator.of(context).pop(),
      );
    }
    final phase = _session.phase;
    if (phase == VoiceRecordPhase.error) {
      final perm = _session.permanentlyDenied;
      final model = _session.suggestModelSettings;
      return _ErrorView(
        message: _session.errorMessage ?? '录音失败',
        primaryLabel: perm ? '去系统设置' : (model ? '去语音设置' : '重试'),
        onPrimary: () {
          if (perm) {
            unawaited(ph.openAppSettings());
            return;
          }
          if (model) {
            _openVoiceSettings();
            return;
          }
          _session.restart();
        },
        onClose: () => Navigator.of(context).pop(),
      );
    }
    if (_starting || phase == VoiceRecordPhase.idle) {
      return _PreparingView(onCancel: _close);
    }
    if (phase == VoiceRecordPhase.textReady) {
      return _buildTextCard(context);
    }
    return _buildRecordCard(context, phase);
  }

  Widget _buildRecordCard(BuildContext context, VoiceRecordPhase phase) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final recording = phase == VoiceRecordPhase.recording;
    final paused = phase == VoiceRecordPhase.paused;
    final recognizing = phase == VoiceRecordPhase.recognizing;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: XpSpacing.m,
                vertical: 5,
              ),
              decoration: ShapeDecoration(
                color: scheme.surfaceContainerHighest,
                shape: XpShape.smooth(
                  borderRadius: BorderRadius.circular(XpRadius.xl),
                ),
              ),
              child: Text(
                recognizing ? '识别中' : (paused ? '已暂停' : '录音中'),
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const Spacer(),
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: recording ? XpSemanticColors.danger : scheme.outline,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: XpSpacing.s),
            Text(
              _fmt(_session.seconds),
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: XpSpacing.l),
        if (recognizing)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: XpSpacing.m),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                const SizedBox(width: XpSpacing.s),
                Text(
                  '正在本地识别…',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          )
        else
          SizedBox(
            height: 52,
            width: double.infinity,
            child: AnimatedBuilder(
              animation: _wave,
              builder: (_, _) => CustomPaint(
                painter: _WavePainter(
                  t: paused ? 0.25 : _wave.value,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
        const SizedBox(height: XpSpacing.l),
        Row(
          children: [
            Expanded(
              child: _RoundButton(
                label: '取消',
                icon: Icons.close,
                background: XpSemanticColors.danger,
                foreground: Colors.white,
                onTap: _close,
              ),
            ),
            const SizedBox(width: XpSpacing.s),
            Expanded(
              child: _RoundButton(
                label: paused ? '继续' : '暂停',
                icon: paused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                background: scheme.surfaceContainerHighest,
                foreground: scheme.onSurface,
                onTap: recognizing
                    ? null
                    : paused
                    ? _session.resume
                    : _session.pause,
              ),
            ),
            const SizedBox(width: XpSpacing.s),
            Expanded(
              flex: 2,
              child: _RoundButton(
                label: '完成',
                icon: Icons.check_rounded,
                background: scheme.primary,
                foreground: scheme.onPrimary,
                onTap: recognizing ? null : _finish,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildTextCard(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(Icons.check_circle, size: 20, color: scheme.primary),
            const SizedBox(width: XpSpacing.xs),
            Expanded(
              child: Text(
                '识别完成${_session.decodeMs > 0 ? '（本地 ${_session.decodeMs} ms）' : ''}',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: XpSpacing.xs),
        Text(
          '可以点击下面的输入框修改文案，确认后提交给 AI 生成明细：',
          style: theme.textTheme.bodySmall?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: XpSpacing.s),
        XpTextField(
          controller: _textCtrl,
          hintText: '例如：昨天早上买早餐花了十五块，下午打车花了二十八块',
          minLines: 2,
          maxLines: 5,
        ),
        const SizedBox(height: XpSpacing.m),
        Row(
          children: [
            Expanded(
              child: _RoundButton(
                label: '重新录音',
                icon: Icons.refresh_rounded,
                background: scheme.surfaceContainerHighest,
                foreground: scheme.onSurface,
                onTap: () {
                  _textCtrl.clear();
                  _session.restart();
                },
              ),
            ),
            const SizedBox(width: XpSpacing.s),
            Expanded(
              flex: 2,
              child: _RoundButton(
                label: '提交给 AI',
                icon: Icons.auto_awesome_rounded,
                background: scheme.primary,
                foreground: scheme.onPrimary,
                onTap: _submit,
              ),
            ),
          ],
        ),
      ],
    );
  }

  void _openAiSettings() {
    final nav = Navigator.of(context);
    nav.pop();
    nav.push(XpRoute<void>(builder: (_) => const AiSettingsPage()));
  }

  void _openVoiceSettings() {
    final nav = Navigator.of(context);
    nav.pop();
    nav.push(XpRoute<void>(builder: (_) => const VoiceSettingsPage()));
  }

  static String _fmt(int seconds) {
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }
}

/// 悬浮卡片表面：圆角 + 背景模糊 + 柔和投影；不画描边（避免出现奇怪边框）。
class _VoiceCardSurface extends StatelessWidget {
  const _VoiceCardSurface({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final shape = XpShape.smooth(borderRadius: BorderRadius.circular(32));
    return DecoratedBox(
      decoration: ShapeDecoration(
        shape: shape,
        shadows: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.16),
            blurRadius: 34,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: ClipPath(
        clipper: ShapeBorderClipper(shape: shape),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
          child: ColoredBox(
            color: scheme.surface.withValues(alpha: 0.95),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

class _PreparingView extends StatelessWidget {
  const _PreparingView({required this.onCancel});

  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        const SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
        const SizedBox(width: XpSpacing.m),
        Expanded(child: Text('正在准备录音…', style: theme.textTheme.bodyMedium)),
        TextButton(onPressed: onCancel, child: const Text('取消')),
      ],
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({
    required this.message,
    required this.primaryLabel,
    required this.onPrimary,
    required this.onClose,
  });

  final String message;
  final String primaryLabel;
  final VoidCallback onPrimary;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.error_outline, color: scheme.error, size: 20),
            const SizedBox(width: XpSpacing.s),
            Expanded(
              child: Text(
                message,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.error,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: XpSpacing.m),
        Row(
          children: [
            Expanded(
              child: _RoundButton(
                label: '关闭',
                icon: Icons.close,
                background: scheme.surfaceContainerHighest,
                foreground: scheme.onSurface,
                onTap: onClose,
              ),
            ),
            const SizedBox(width: XpSpacing.s),
            Expanded(
              flex: 2,
              child: _RoundButton(
                label: primaryLabel,
                icon: Icons.arrow_forward_rounded,
                background: scheme.primary,
                foreground: scheme.onPrimary,
                onTap: onPrimary,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.label,
    required this.icon,
    required this.background,
    required this.foreground,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color background;
  final Color foreground;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final disabled = onTap == null;
    final bg = disabled
        ? Theme.of(context).colorScheme.outlineVariant
        : background;
    final fg = disabled
        ? Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.45)
        : foreground;
    return Material(
      color: bg,
      shape: XpShape.smooth(borderRadius: BorderRadius.circular(XpRadius.pill)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 46,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: fg),
              const SizedBox(width: 6),
              Text(
                label,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: fg,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 录音波形（纯装饰，跟真实音频电平无关）：围绕中线的对称竖条。
class _WavePainter extends CustomPainter {
  _WavePainter({required this.t, required this.color});

  final double t;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const bars = 29;
    final midY = size.height / 2;
    final gap = size.width / bars;
    final barWidth = math.max(2.4, gap * 0.36);
    final paint = Paint()
      ..color = color.withValues(alpha: 0.55)
      ..strokeCap = StrokeCap.round
      ..strokeWidth = barWidth;
    for (var i = 0; i < bars; i++) {
      final x = gap * (i + 0.5);
      final centerWeight = math.sin((i + 0.5) / bars * math.pi);
      final phase = t * 2 * math.pi;
      final wobble =
          (math.sin(phase + i * 0.55) * 0.5 +
                  math.sin(phase * 1.7 - i * 0.33) * 0.5)
              .abs();
      final h = math.max(
        3.0,
        centerWeight * (8 + wobble * (size.height * 0.78)),
      );
      canvas.drawLine(Offset(x, midY - h / 2), Offset(x, midY + h / 2), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _WavePainter oldDelegate) =>
      oldDelegate.t != t || oldDelegate.color != color;
}
