import 'dart:ui' show Offset;

import 'package:flutter/foundation.dart';

import '../../core/utils/amount.dart';
import '../../core/utils/amount_expression.dart';

/// 计算器面板的显示模式。
///
/// 两种模式共用同一个 [AmountKeyboardController]，切换只改面板矩形，
/// 不销毁输入状态、也不创建第二个计算器实例。
enum CalculatorMode {
  /// 悬浮卡片：可拖动、默认居中。
  floating,

  /// 页面内全屏：不可拖动、铺满记账页可用区域。
  fullscreen,
}

/// 金额键盘的唯一状态入口：表达式文本 + 显示模式 + 上次悬浮位置。
///
/// 输入规则直接沿用原记账页 `_append/_withOperator/_appendToOperand/_equals`
/// 的既有逻辑，纯数值解析/求值仍走 `amount_expression.dart`。
/// 页面顶部金额区与计算器面板监听同一份文本，因此切换模式、收起面板都不会丢金额。
class AmountKeyboardController {
  AmountKeyboardController({String initialText = ''})
    : _text = ValueNotifier(initialText);

  final ValueNotifier<String> _text;
  final ValueNotifier<CalculatorMode> _mode = ValueNotifier(
    CalculatorMode.floating,
  );

  /// 金额表达式文本（窄粒度刷新：键盘按键只重建金额显示区）。
  ValueListenable<String> get textListenable => _text;

  String get text => _text.value;

  set text(String value) {
    if (_text.value != value) _text.value = value;
  }

  /// 当前面板模式。
  ValueListenable<CalculatorMode> get modeListenable => _mode;

  CalculatorMode get mode => _mode.value;

  bool get isFullscreen => _mode.value == CalculatorMode.fullscreen;

  void setFullscreen(bool fullscreen) {
    final next = fullscreen
        ? CalculatorMode.fullscreen
        : CalculatorMode.floating;
    if (_mode.value != next) _mode.value = next;
  }

  void toggleFullscreen() => setFullscreen(!isFullscreen);

  /// 上次悬浮位置（按可用空白区域的 0~1 归一化锚点保存）。
  ///
  /// 关闭面板后仍保留在控制器里，再次打开时恢复；不保存绝对像素，
  /// 旋转/窗口尺寸变化后会重新按边界钳制。
  Offset? floatingAnchor;

  /// 键盘统一入口：运算符走 [_withOperator]，其余按最后一段操作数追加。
  void append(String ch) {
    final cur = _text.value;
    final next = isAmountOperatorChar(ch)
        ? _withOperator(cur, ch)
        : _appendToOperand(cur, ch);
    if (next != cur) _text.value = next;
  }

  /// 追加运算符：末尾已是运算符则替换（避免 `12+×`）；
  /// 末尾是孤立小数点先去掉（`12.` + → `12+`）。空输入不接受运算符。
  String _withOperator(String cur, String op) {
    if (cur.isEmpty) return cur;
    if (isAmountOperatorChar(cur[cur.length - 1])) {
      return '${cur.substring(0, cur.length - 1)}$op';
    }
    final base = cur.endsWith('.') ? cur.substring(0, cur.length - 1) : cur;
    return '$base$op';
  }

  /// 追加数字 / 小数点 / `00`：限制只作用于最后一段操作数
  /// （整数 ≤9 位、小数 ≤2 位，`.` 不重复，`00` 受整数位上限约束）。
  String _appendToOperand(String cur, String ch) {
    final operand = lastAmountOperand(cur);
    final prefix = cur.substring(0, cur.length - operand.length);
    var next = operand;
    if (ch == '.') {
      if (!operand.contains('.')) next = operand.isEmpty ? '0.' : '$operand.';
    } else if (ch == '00') {
      if (operand.isNotEmpty && operand != '0' && !operand.contains('.')) {
        // 与单数字键一致受 9 位整数上限约束（operand 无小数点时 length 即整数位数）。
        if (operand.length + 2 <= 9) next = '${operand}00';
      }
    } else {
      // 数字
      final intPart = operand.split('.').first;
      if (operand.contains('.')) {
        final frac = operand.split('.')[1];
        if (frac.length < 2) next = operand + ch; // 最多两位小数
      } else if (intPart.length < 9) {
        next = operand == '0' ? ch : operand + ch;
      }
    }
    return '$prefix$next';
  }

  /// 「=」：把算式折叠成结果；纯数字输入不动。
  ///
  /// 返回 false 表示算式无效（除零/格式非法），由视图给用户提示。
  bool applyEquals() {
    final cur = _text.value;
    if (!hasAmountOperator(cur)) return true;
    final value = evaluateAmountExpression(cur);
    if (value == null) return false;
    _text.value = formatYuan(value);
    return true;
  }

  void backspace() {
    final cur = _text.value;
    if (cur.isNotEmpty) _text.value = cur.substring(0, cur.length - 1);
  }

  void clear() => _text.value = '';

  void dispose() {
    _text.dispose();
    _mode.dispose();
  }
}
