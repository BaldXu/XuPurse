import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/amount.dart';
import '../../core/utils/money_display.dart';
import '../../data/database/app_database.dart';
import '../../domain/quick/quick_types.dart';
import '../../domain/services/quick_entry_service.dart';
import '../../state/quick_provider.dart';
import '../tokens/design_tokens.dart';
import 'xp_sheet.dart';
import 'xp_snack.dart';

/// 触发一次快捷记账：固定金额一键落账；可变金额由液态弹窗确认后传入金额。
///
/// 成功后展示轻量反馈（成功提示 + 金额 + 撤销），不跳转完整账单页。
Future<void> runQuickBooking(
  BuildContext context,
  QuickEntry entry, {
  int? amountOverride,
}) async {
  final mode = QuickAmountMode.parse(entry.amountMode);
  if (mode != QuickAmountMode.fixed && amountOverride == null) return;
  final container = ProviderScope.containerOf(context, listen: false);
  final controller = container.read(quickBookkeepingControllerProvider);
  try {
    final result = await controller.book(entry, amountOverride: amountOverride);
    // null = 被防连点拦下：静默忽略，不提示也不生成账单。
    if (result == null || !context.mounted) return;
    showXpSnack(
      context,
      '已记「${entry.name}」¥${formatYuan(result.amount)}',
      duration: const Duration(seconds: 3),
    );
  } on QuickEntryException catch (e) {
    if (!context.mounted) return;
    showXpSnack(context, e.message, error: true);
  } catch (e) {
    if (!context.mounted) return;
    showXpSnack(context, '记账失败：$e', error: true);
  }
}

/// 可变金额项目的液态弹窗内容：预填上次金额，可修改后确认记账。
class QuickAmountPopoverContent extends StatefulWidget {
  const QuickAmountPopoverContent({
    super.key,
    required this.entry,
    this.currencyCode,
    required this.onConfirm,
    required this.onCancel,
  });

  final QuickEntry entry;

  /// 项目未指定币种时的账户币种（用于金额符号）。
  final String? currencyCode;
  final ValueChanged<int> onConfirm;
  final VoidCallback onCancel;

  @override
  State<QuickAmountPopoverContent> createState() =>
      _QuickAmountPopoverContentState();
}

class _QuickAmountPopoverContentState extends State<QuickAmountPopoverContent> {
  /// 液态展开动画的收尾时长：`GlassPopover` 以 `MorphSpeed.normal` 打开时
  /// 弹簧约 420ms 落定，这里留一点余量，等面板完全展开后再唤起键盘。
  static const _expandSettleDelay = Duration(milliseconds: 480);

  late final TextEditingController _ctrl;
  late final FocusNode _focus;
  late final bool _inputMode;
  Timer? _focusTimer;
  String? _error;

  @override
  void initState() {
    super.initState();
    _inputMode =
        QuickAmountMode.parse(widget.entry.amountMode) == QuickAmountMode.input;
    _ctrl = TextEditingController(
      text: _inputMode || widget.entry.amount <= 0
          ? ''
          : formatYuan(widget.entry.amount),
    );
    _focus = FocusNode();
    if (_inputMode) {
      // 「每次输入」不预填金额：等液态展开结束后再聚焦输入框，
      // 键盘唤起节奏与用户手动点输入框一致。
      _focusTimer = Timer(_expandSettleDelay, () {
        if (mounted) _focus.requestFocus();
      });
    }
  }

  @override
  void dispose() {
    _focusTimer?.cancel();
    _ctrl.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _clear() {
    _ctrl.clear();
    if (_error != null) setState(() => _error = null);
    // 「每次输入」清空后保持输入态（键盘不收起）。
    if (_inputMode) _focus.requestFocus();
  }

  void _submit() {
    final amount = parseYuanInput(_ctrl.text);
    if (amount == null || amount <= 0) {
      setState(() => _error = '请输入有效金额');
      return;
    }
    widget.onConfirm(amount);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final code = widget.entry.currency ?? widget.currencyCode ?? 'CNY';
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        XpSpacing.l,
        XpSpacing.m,
        XpSpacing.l,
        XpSpacing.m,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.entry.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      widget.entry.amount > 0
                          ? '上次 ${formatMoney(widget.entry.amount, code)}'
                          : '输入金额',
                      style: textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: XpSpacing.xs),
              IconButton(
                onPressed: _clear,
                tooltip: '清空输入',
                icon: const Icon(Icons.refresh_rounded),
                iconSize: 20,
                style: IconButton.styleFrom(
                  foregroundColor: scheme.onSurfaceVariant,
                  minimumSize: const Size(32, 32),
                  padding: EdgeInsets.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  visualDensity: VisualDensity.compact,
                ),
              ),
            ],
          ),
          const SizedBox(height: XpSpacing.s),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                currencyPrefix(code),
                style: textTheme.headlineSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: XpSpacing.xs),
              Expanded(
                child: TextField(
                  controller: _ctrl,
                  focusNode: _focus,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                  ],
                  textAlign: TextAlign.center,
                  onSubmitted: (_) => _submit(),
                  onChanged: (_) {
                    if (_error != null) setState(() => _error = null);
                  },
                  style: textTheme.headlineMedium
                      ?.copyWith(fontWeight: FontWeight.w700)
                      .tabular,
                  decoration: const InputDecoration(
                    hintText: '0.00',
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ),
            ],
          ),
          if (_error != null) ...[
            const SizedBox(height: 2),
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: textTheme.bodySmall?.copyWith(color: scheme.error),
            ),
          ],
          const SizedBox(height: XpSpacing.m),
          Row(
            children: [
              Expanded(
                child: TextButton(
                  onPressed: widget.onCancel,
                  child: const Text('取消'),
                ),
              ),
              const SizedBox(width: XpSpacing.s),
              Expanded(
                child: FilledButton(
                  onPressed: _submit,
                  child: const Text('记一笔'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 推荐卡片点击后的「相关历史记录」弹窗。
Future<void> showQuickMatchesSheet(
  BuildContext context,
  String title,
  List<RecommendationBill> matches,
) {
  return showXpSheet<void>(
    context: context,
    heightFactor: 0.6,
    builder: (sheetCtx) => Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            XpSpacing.l,
            XpSpacing.s,
            XpSpacing.l,
            XpSpacing.s,
          ),
          child: Text(
            '$title · 相关历史',
            style: Theme.of(
              sheetCtx,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: XpSpacing.l),
            itemCount: matches.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final b = matches[i];
              final d = b.date;
              final name = (b.comment?.trim().isNotEmpty ?? false)
                  ? b.comment!.trim()
                  : b.categoryName;
              final dateLabel =
                  '${d.year}-${d.month.toString().padLeft(2, '0')}-'
                  '${d.day.toString().padLeft(2, '0')}';
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: XpSpacing.s + 2),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '$dateLabel · ${b.categoryName}',
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurfaceVariant,
                                ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: XpSpacing.s),
                    Text(
                      '¥${formatYuan(b.amount)}',
                      style: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(fontWeight: FontWeight.w600)
                          .tabular,
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    ),
  );
}
