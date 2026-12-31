import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../core/utils/amount.dart';
import '../../core/utils/keyboard_haptic.dart';
import '../../core/utils/amount_expression.dart';
import '../tokens/design_tokens.dart';
import 'amount_keyboard_controller.dart';
import 'xp_snack.dart';

/// 计算器面板的共享尺寸常量。
///
/// 悬浮高度按可用宽度反推，保证 4 列 × 5 行按键落在合适比例；
/// 容器和视图共用同一套常量，避免两边各自估算导致布局跳动。
abstract final class CalculatorLayout {
  /// 顶部控制栏高度（左上角缩放/全屏按钮 + 中间拖动手柄 + 右上角关闭按钮）。
  static const double headerHeight = 46;

  /// 面板左右内边距。
  static const double horizontalPadding = 14;

  /// 面板底部内边距。
  static const double bottomPadding = 14;

  /// 按键横纵间距。
  static const double gap = 10;

  /// 悬浮态金额显示区高度。
  static const double floatingAmountHeight = 82;

  /// 悬浮态按键舒适高度范围。
  static const double keyMinHeight = 48;
  static const double keyMaxHeight = 68;

  /// 悬浮态内容自然高度：标题栏 + 金额区 + 5 行按键。
  static double preferredFloatingHeight(double width) {
    final cellWidth = (width - horizontalPadding * 2 - gap * 3) / 4;
    final keyHeight = (cellWidth * 0.84)
        .clamp(keyMinHeight, keyMaxHeight)
        .toDouble();
    return headerHeight +
        floatingAmountHeight +
        keyHeight * 5 +
        gap * 4 +
        bottomPadding;
  }
}

/// 计算器 UI：金额显示 + 4×5 按键网格。
///
/// 不管理自身位置/窗口尺寸；模式切换、拖动、边界都由外层容器负责。
/// 20 个键完整保留原有能力：AC、00、⌫、四则运算符、=、确认、数字与小数点。
class CalculatorView extends StatelessWidget {
  const CalculatorView({
    super.key,
    required this.controller,
    required this.isFullscreen,
    required this.billCurrencySymbol,
    required this.convertedLabel,
    required this.haptic,
    required this.onConfirm,
    required this.onToggleFullscreen,
    required this.onClose,
    this.onDragStart,
    this.onDragUpdate,
    this.onDragEnd,
    this.onDragCancel,
  });

  final AmountKeyboardController controller;
  final bool isFullscreen;

  /// 记账币种符号（CNY 显示 ¥，外币显示币种代码）。
  final String billCurrencySymbol;

  /// 由页面按当前账户币种生成的换算提示（如 `≈ CNY 72.00`）。
  final String? Function(int? amountYuan) convertedLabel;

  /// 本次打开键盘时快照的震动强度（0 = 关闭）。
  final double haptic;

  final VoidCallback onConfirm;
  final VoidCallback onToggleFullscreen;

  /// 顶部右侧关闭按钮：收起计算器面板，保留金额表达式。
  final VoidCallback onClose;

  /// 仅悬浮态提供；非空时顶部中间区域可拖动面板。
  final GestureDragStartCallback? onDragStart;
  final GestureDragUpdateCallback? onDragUpdate;
  final GestureDragEndCallback? onDragEnd;
  final VoidCallback? onDragCancel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final panelShape = XpShape.smooth(
      borderRadius: BorderRadius.circular(XpRadius.l),
    );
    final shadowColor = XpElevation.shadow.withValues(
      alpha: dark ? 0.36 : 0.18,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final h = constraints.maxHeight;
        final compact = h < 500;
        final bottomPadding = compact ? 8.0 : CalculatorLayout.bottomPadding;
        final amountHeight = isFullscreen
            ? (h * 0.16).clamp(80.0, 120.0).toDouble()
            : (compact ? 68.0 : CalculatorLayout.floatingAmountHeight);

        // 整个卡片区域先吸收命中：点在按键间隙/内边距上不能穿透到外层遮罩
        // 触发「点外部关闭」。
        return Listener(
          behavior: HitTestBehavior.opaque,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(XpRadius.l),
              boxShadow: [
                BoxShadow(
                  color: shadowColor,
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Material(
              color: xpCardSurfaceColor(theme),
              surfaceTintColor: Colors.transparent,
              shape: panelShape,
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  _buildHeader(context, scheme: scheme, compact: compact),
                  SizedBox(
                    height: amountHeight,
                    child: _buildAmountDisplay(context, compact: compact),
                  ),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        CalculatorLayout.horizontalPadding,
                        0,
                        CalculatorLayout.horizontalPadding,
                        bottomPadding,
                      ),
                      child: CalculatorKeypad(
                        controller: controller,
                        haptic: haptic,
                        onConfirm: onConfirm,
                        compact: compact,
                        isFullscreen: isFullscreen,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader(
    BuildContext context, {
    required ColorScheme scheme,
    required bool compact,
  }) {
    final canDrag =
        !isFullscreen && onDragStart != null && onDragUpdate != null;
    final grip = Container(
      width: 34,
      height: 4,
      decoration: BoxDecoration(
        color: scheme.onSurfaceVariant.withValues(alpha: 0.30),
        borderRadius: BorderRadius.circular(XpRadius.pill),
      ),
    );

    return SizedBox(
      height: CalculatorLayout.headerHeight,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: Row(
          children: [
            _HeaderIconButton(
              icon: isFullscreen
                  ? Icons.close_fullscreen_rounded
                  : Icons.open_in_full_rounded,
              tooltip: isFullscreen ? '缩小' : '全屏',
              onPressed: onToggleFullscreen,
            ),
            Expanded(
              child: canDrag
                  ? GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onPanStart: onDragStart,
                      onPanUpdate: onDragUpdate,
                      onPanEnd: onDragEnd,
                      onPanCancel: onDragCancel,
                      child: SizedBox.expand(child: Center(child: grip)),
                    )
                  : Center(
                      child: isFullscreen
                          ? const SizedBox.shrink()
                          : ExcludeSemantics(child: grip),
                    ),
            ),
            _HeaderIconButton(
              icon: Icons.close_rounded,
              tooltip: '关闭',
              onPressed: onClose,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAmountDisplay(BuildContext context, {required bool compact}) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final base = textTheme.displayLarge;
    final baseSize = base?.fontSize ?? 32;
    final amountSize =
        baseSize * (isFullscreen ? 1.22 : 1.0) * (compact ? 0.90 : 1.0);
    final amountStyle = base
        ?.copyWith(
          fontSize: amountSize,
          fontWeight: FontWeight.w700,
          height: 1.1,
        )
        .tabular;
    final symbolStyle = textTheme.titleLarge?.copyWith(
      color: scheme.primary,
      fontWeight: FontWeight.w700,
      fontSize:
          (textTheme.titleLarge?.fontSize ?? 22) * (isFullscreen ? 1.15 : 1.0),
    );
    final previewSize = (isFullscreen ? 14.0 : 12.0) * (compact ? 0.92 : 1.0);
    final previewStyle = textTheme.labelSmall?.copyWith(
      color: scheme.onSurfaceVariant,
      fontSize: previewSize,
      height: 1.3,
    );

    return ValueListenableBuilder<String>(
      valueListenable: controller.textListenable,
      builder: (context, text, _) {
        final input = parseAmountInput(text);
        final result = hasAmountOperator(text) ? input : null;
        final converted = convertedLabel(input);
        final spans = <InlineSpan>[
          if (result != null)
            TextSpan(
              text: '= ${formatYuan(result)}',
              style: TextStyle(
                color: scheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          if (result != null && converted != null) const TextSpan(text: '　'),
          if (converted != null) TextSpan(text: converted),
        ];

        return Padding(
          padding: EdgeInsets.fromLTRB(18, compact ? 0 : 2, 18, 0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                children: [
                  Text(billCurrencySymbol, style: symbolStyle),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        reverse: true,
                        child: Text(
                          text.isEmpty ? '0' : text,
                          maxLines: 1,
                          style: amountStyle,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: compact ? 2 : 4),
              SizedBox(
                height: previewSize * 1.5,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    reverse: true,
                    child: Text.rich(
                      TextSpan(children: spans),
                      maxLines: 1,
                      style: previewStyle,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// 计算器键盘（4 列 × 5 行按键）。
///
/// [CalculatorView]（悬浮/全屏计算器）与记账页简约模式（常驻键盘）共用同一套
/// 按键布局、配色与按压反馈，避免两套键盘视觉漂移。
class CalculatorKeypad extends StatelessWidget {
  const CalculatorKeypad({
    super.key,
    required this.controller,
    required this.haptic,
    required this.onConfirm,
    this.confirmLabel = '确认',
    this.saveAtEnd = false,
    this.compact = false,
    this.isFullscreen = false,
  });

  final AmountKeyboardController controller;
  final double haptic;
  final VoidCallback onConfirm;

  /// 确认键文案（标准计算器为「确认」，简约模式为「保存」）。
  final String confirmLabel;

  /// true：确认键放在右下角；false：保持原布局（确认第三列、`=` 最右）。
  final bool saveAtEnd;

  final bool compact;
  final bool isFullscreen;

  void _applyEquals(BuildContext context) {
    if (!controller.applyEquals()) showXpSnack(context, '算式无效');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final gap = compact ? 7.0 : CalculatorLayout.gap;
    final dark = theme.brightness == Brightness.dark;
    final textTheme = theme.textTheme;
    final titleLarge = textTheme.titleLarge;
    final digitSize =
        (titleLarge?.fontSize ?? 22) *
        (isFullscreen ? 1.18 : 1.0) *
        (compact ? 0.92 : 1.0);
    final smallSize = digitSize * 0.75;
    final digitStyle = titleLarge?.copyWith(
      color: scheme.onSurface,
      fontSize: digitSize,
      fontWeight: FontWeight.w600,
      height: 1.0,
    );
    final functionStyle = titleLarge?.copyWith(
      color: scheme.onSurface,
      fontSize: smallSize,
      fontWeight: FontWeight.w600,
      height: 1.0,
    );
    // 运算符使用低饱和的浅主题色底 + 主题色文字（与全站选中态/图标底
    // 10%~15% 色的做法一致），不再整块铺高饱和主色。
    final operatorStyle = titleLarge?.copyWith(
      color: scheme.primary,
      fontSize: digitSize * 1.06,
      fontWeight: FontWeight.w600,
      height: 1.0,
    );
    // 确认键同样走低饱和绿色底；文字用向文字色/白压过一档的绿，
    // 保证浅底/暗底上都有足够对比度。
    final confirmFg = dark
        ? Color.lerp(XpSemanticColors.income, Colors.white, 0.42)!
        : Color.lerp(XpSemanticColors.income, XpElevation.shadow, 0.45)!;
    final confirmStyle = titleLarge?.copyWith(
      color: confirmFg,
      fontSize: smallSize,
      fontWeight: FontWeight.w600,
      height: 1.0,
    );
    final deleteStyle = titleLarge?.copyWith(
      color: scheme.onErrorContainer,
      fontSize: digitSize,
      fontWeight: FontWeight.w600,
      height: 1.0,
    );

    final digitBg = scheme.surfaceContainerHighest.withValues(
      alpha: dark ? 0.34 : 0.38,
    );
    final functionBg = scheme.surfaceContainerHighest.withValues(
      alpha: dark ? 0.58 : 0.68,
    );
    // 键盘面板表面色与卡片一致；运算符/确认键的浅色底在同一表面色上合成，
    // 避免换成卡色后按键底块与面板出现色差。
    final panelSurface = xpCardSurfaceColor(theme);
    final operatorBg = Color.alphaBlend(
      scheme.primary.withValues(alpha: dark ? 0.22 : 0.11),
      panelSurface,
    );
    final deleteBg = scheme.errorContainer.withValues(alpha: 0.82);
    final confirmBg = Color.alphaBlend(
      XpSemanticColors.income.withValues(alpha: dark ? 0.24 : 0.15),
      panelSurface,
    );

    void append(String key) => controller.append(key);
    final div = amountOperators[3]; // ÷
    final mul = amountOperators[2]; // ×
    final minus = amountOperators[1]; // −
    final plus = amountOperators[0]; // +

    final rows = <List<_KeySpec>>[
      [
        _KeySpec(
          label: 'AC',
          style: functionStyle,
          background: functionBg,
          onTap: controller.clear,
        ),
        _KeySpec(
          label: '00',
          style: functionStyle,
          background: functionBg,
          onTap: () => append('00'),
        ),
        _KeySpec(
          icon: Icons.backspace_outlined,
          style: deleteStyle,
          background: deleteBg,
          onTap: controller.backspace,
          iconSize: digitSize * 1.02,
        ),
        _KeySpec(
          label: div,
          style: operatorStyle,
          background: operatorBg,
          onTap: () => append(div),
        ),
      ],
      [
        _KeySpec(
          label: '7',
          style: digitStyle,
          background: digitBg,
          onTap: () => append('7'),
        ),
        _KeySpec(
          label: '8',
          style: digitStyle,
          background: digitBg,
          onTap: () => append('8'),
        ),
        _KeySpec(
          label: '9',
          style: digitStyle,
          background: digitBg,
          onTap: () => append('9'),
        ),
        _KeySpec(
          label: mul,
          style: operatorStyle,
          background: operatorBg,
          onTap: () => append(mul),
        ),
      ],
      [
        _KeySpec(
          label: '4',
          style: digitStyle,
          background: digitBg,
          onTap: () => append('4'),
        ),
        _KeySpec(
          label: '5',
          style: digitStyle,
          background: digitBg,
          onTap: () => append('5'),
        ),
        _KeySpec(
          label: '6',
          style: digitStyle,
          background: digitBg,
          onTap: () => append('6'),
        ),
        _KeySpec(
          label: minus,
          style: operatorStyle,
          background: operatorBg,
          onTap: () => append(minus),
        ),
      ],
      [
        _KeySpec(
          label: '1',
          style: digitStyle,
          background: digitBg,
          onTap: () => append('1'),
        ),
        _KeySpec(
          label: '2',
          style: digitStyle,
          background: digitBg,
          onTap: () => append('2'),
        ),
        _KeySpec(
          label: '3',
          style: digitStyle,
          background: digitBg,
          onTap: () => append('3'),
        ),
        _KeySpec(
          label: plus,
          style: operatorStyle,
          background: operatorBg,
          onTap: () => append(plus),
        ),
      ],
      [
        _KeySpec(
          label: '0',
          style: digitStyle,
          background: digitBg,
          onTap: () => append('0'),
        ),
        _KeySpec(
          label: '.',
          style: digitStyle?.copyWith(fontSize: digitSize * 1.25),
          background: digitBg,
          onTap: () => append('.'),
        ),
        // 简约模式（saveAtEnd）：确认键落右下角，与常见记账键盘一致；
        // 原计算器布局保留「确认」在第三列、`=` 在最右。
        if (saveAtEnd) ...[
          _KeySpec(
            label: '=',
            style: operatorStyle,
            background: operatorBg,
            onTap: () => _applyEquals(context),
          ),
          _KeySpec(
            label: confirmLabel,
            style: confirmStyle,
            background: confirmBg,
            onTap: onConfirm,
          ),
        ] else ...[
          _KeySpec(
            label: confirmLabel,
            style: confirmStyle,
            background: confirmBg,
            onTap: onConfirm,
          ),
          _KeySpec(
            label: '=',
            style: operatorStyle,
            background: operatorBg,
            onTap: () => _applyEquals(context),
          ),
        ],
      ],
    ];

    return Column(
      children: [
        for (var r = 0; r < rows.length; r++) ...[
          if (r > 0) SizedBox(height: gap),
          Expanded(
            child: Row(
              // 按键必须撑满整行高度，否则 Row 默认按内容高度居中会缩成一条。
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var c = 0; c < rows[r].length; c++) ...[
                  if (c > 0) SizedBox(width: gap),
                  Expanded(
                    child: _CalculatorKey(spec: rows[r][c], haptic: haptic),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _KeySpec {
  const _KeySpec({
    required this.style,
    required this.background,
    required this.onTap,
    this.label,
    this.icon,
    this.iconSize,
  }) : assert(label != null || icon != null);

  final String? label;
  final IconData? icon;
  final double? iconSize;
  final TextStyle? style;
  final Color background;
  final VoidCallback onTap;
}

/// 顶部控制按钮：轻灰圆角底 + 图标，不用厚重按钮边框。
class _HeaderIconButton extends StatelessWidget {
  const _HeaderIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      icon: Icon(icon, size: 20),
      style: IconButton.styleFrom(
        fixedSize: const Size(38, 38),
        minimumSize: const Size(38, 38),
        maximumSize: const Size(38, 38),
        padding: EdgeInsets.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        backgroundColor: scheme.surfaceContainerHighest.withValues(alpha: 0.58),
        foregroundColor: scheme.onSurfaceVariant,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(XpRadius.c),
        ),
      ),
    );
  }
}

/// 单个计算器按键：按下 0.96 微缩放，松手复位；尊重 reduce-motion。
class _CalculatorKey extends StatefulWidget {
  const _CalculatorKey({required this.spec, required this.haptic});

  final _KeySpec spec;
  final double haptic;

  @override
  State<_CalculatorKey> createState() => _CalculatorKeyState();
}

class _CalculatorKeyState extends State<_CalculatorKey> {
  bool _pressed = false;

  void _onHighlightChanged(bool value) {
    if (MediaQuery.disableAnimationsOf(context)) return;
    if (_pressed != value) setState(() => _pressed = value);
  }

  /// 震动在按下瞬间触发（不用 onTap，onTap 要等松手才回调）。
  void _onPointerDown(PointerDownEvent event) {
    if (widget.haptic <= 0) return;
    // 鼠标右键/中键不算一次按键，按原 onTap 的口径过滤。
    if (event.kind == PointerDeviceKind.mouse &&
        (event.buttons & kPrimaryButton) == 0) {
      return;
    }
    KeyboardHaptic.play(widget.haptic);
  }

  @override
  Widget build(BuildContext context) {
    final spec = widget.spec;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final shape = XpShape.smooth(
      borderRadius: BorderRadius.circular(XpRadius.s),
    );
    final overlay =
        spec.style?.color ?? Theme.of(context).colorScheme.onSurface;

    return Listener(
      onPointerDown: _onPointerDown,
      child: AnimatedScale(
        scale: _pressed && !reduceMotion ? 0.96 : 1.0,
        duration: reduceMotion ? Duration.zero : XpMotion.micro,
        curve: XpMotion.easeOut,
        child: Material(
          color: spec.background,
          shape: shape,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: spec.onTap,
            onHighlightChanged: _onHighlightChanged,
            splashFactory: NoSplash.splashFactory,
            overlayColor: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.pressed)) {
                return overlay.withValues(alpha: 0.08);
              }
              if (states.contains(WidgetState.focused)) {
                return overlay.withValues(alpha: 0.12);
              }
              return null;
            }),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: spec.icon != null
                    ? Icon(
                        spec.icon,
                        size: spec.iconSize ?? 22,
                        color: spec.style?.color,
                      )
                    : FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          spec.label!,
                          maxLines: 1,
                          style: spec.style,
                        ),
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
