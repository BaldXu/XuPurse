import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/utils/amount.dart';
import '../../data/database/app_database.dart';
import '../../state/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../tokens/design_tokens.dart';
import 'xp_sheet.dart';
import 'xp_snack.dart';

/// 手动调账弹窗（算法二）：输入目标余额 → 可选生成调账账单 + MANUAL 快照。
class AdjustSheet extends ConsumerStatefulWidget {
  const AdjustSheet({
    super.key,
    required this.account,
    this.initialBalance,
    this.initialNote,
  });

  final Account account;

  /// 预填目标余额（万分之元）；识图调账等外部入口用。
  final int? initialBalance;

  /// 预填备注（如「识图调账」）。
  final String? initialNote;

  /// 返回 true 表示已确认保存（含目标余额与当前相同、无需变动的情况）。
  static Future<bool?> show(
    BuildContext context,
    Account account, {
    int? initialBalance,
    String? initialNote,
  }) {
    return showXpSheet<bool>(
      context: context,
      heightFactor: 0.6,
      extraHeight: 40,
      builder: (_) => AdjustSheet(
        account: account,
        initialBalance: initialBalance,
        initialNote: initialNote,
      ),
    );
  }

  @override
  ConsumerState<AdjustSheet> createState() => _AdjustSheetState();
}

class _AdjustSheetState extends ConsumerState<AdjustSheet> {
  final _balanceCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  bool _saving = false;

  /// 是否生成调账账单（默认不勾选：只调余额，不落账单流水）。
  bool _generateBill = false;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialBalance;
    if (initial != null) _balanceCtrl.text = formatYuan(initial);
    final note = widget.initialNote;
    if (note != null) _noteCtrl.text = note;
  }

  @override
  void dispose() {
    _balanceCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  int? get _newBalance => parseYuanInput(_balanceCtrl.text);

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final diff = _newBalance == null
        ? null
        : _newBalance! - widget.account.currentBalance;

    return Padding(
      padding: EdgeInsets.only(
        left: XpSpacing.l,
        right: XpSpacing.l,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '调账 · ${widget.account.name}',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: XpSpacing.xs),
          Text(
            '当前余额 ${formatYuan(widget.account.currentBalance)}',
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: colorScheme.onSurfaceVariant)
                .tabular,
          ),
          const SizedBox(height: XpSpacing.m),
          TextField(
            controller: _balanceCtrl,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
            ],
            decoration: const InputDecoration(
              labelText: '目标余额',
              prefixText: '¥ ',
              border: OutlineInputBorder(),
            ),
            style: Theme.of(context).textTheme.bodyLarge
                ?.copyWith(fontWeight: FontWeight.w600)
                .tabular,
            onChanged: (_) => setState(() {}),
          ),
          if (diff != null && diff != 0) ...[
            const SizedBox(height: XpSpacing.s),
            Text(
              '调整差额：${diff > 0 ? '+' : '-'}${formatYuan(diff.abs())}'
              '（${_generateBill ? '将生成一笔调账账单' : '不生成调账账单'}）',
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(
                    color: diff > 0
                        ? XpSemanticColors.income
                        : XpSemanticColors.expense,
                    fontWeight: FontWeight.w600,
                  )
                  .tabular,
            ),
          ],
          const SizedBox(height: XpSpacing.m),
          TextField(
            controller: _noteCtrl,
            decoration: const InputDecoration(
              labelText: '备注（可选）',
              border: OutlineInputBorder(),
            ),
          ),
          CheckboxListTile(
            value: _generateBill,
            onChanged: (v) => setState(() => _generateBill = v ?? false),
            controlAffinity: ListTileControlAffinity.leading,
            contentPadding: EdgeInsets.zero,
            dense: true,
            title: const Text('生成调账账单'),
            subtitle: const Text('在账单列表记录这笔余额调整（不计入收支统计）'),
          ),
          const SizedBox(height: XpSpacing.xs),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: Text(_saving ? '保存中…' : '确认调账'),
          ),
        ],
      ),
    );
  }

  Future<void> _save() async {
    final target = _newBalance;
    if (target == null) {
      _toast('请输入有效金额');
      return;
    }
    setState(() => _saving = true);
    try {
      await ref
          .read(accountServiceProvider)
          .setBalance(
            widget.account.id,
            target,
            note: _noteCtrl.text.trim(),
            generateBill: _generateBill,
          );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        _toast('调账失败：$e');
      }
    }
  }

  void _toast(String msg) {
    showXpSnack(context, msg);
  }
}
