import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors.dart';
import '../../../core/utils/amount.dart';
import '../../../core/utils/money_display.dart';
import '../../../data/database/app_database.dart';
import '../../../domain/wish/wish_models.dart';
import '../../../state/providers.dart';
import '../../tokens/design_tokens.dart';
import '../../widgets/xp_button.dart';
import '../../widgets/xp_empty_state.dart';
import '../../widgets/xp_list.dart';
import '../../widgets/xp_sheet.dart';
import '../../widgets/xp_skeleton.dart';
import '../../widgets/xp_snack.dart';

/// 新增/修改储蓄记录。关联已有交易只做引用，不会生成新账单或改余额。
Future<WishProgressChange?> showWishSavingSheet({
  required BuildContext context,
  required String wishId,
  required String currencyCode,
  WishSavingRecord? record,
}) {
  return showXpSheet<WishProgressChange>(
    context: context,
    heightFactor: 0.78,
    builder: (_) => _WishSavingSheet(
      wishId: wishId,
      currencyCode: currencyCode,
      record: record,
    ),
  );
}

/// 新增一条价格记录；当前价与史低由服务层重新计算。
Future<WishProgressChange?> showWishPriceSheet({
  required BuildContext context,
  required String wishId,
  required String currencyCode,
}) {
  return showXpSheet<WishProgressChange>(
    context: context,
    heightFactor: 0.72,
    builder: (_) => _WishPriceSheet(wishId: wishId, currencyCode: currencyCode),
  );
}

class _WishSavingSheet extends ConsumerStatefulWidget {
  const _WishSavingSheet({
    required this.wishId,
    required this.currencyCode,
    this.record,
  });

  final String wishId;
  final String currencyCode;
  final WishSavingRecord? record;

  @override
  ConsumerState<_WishSavingSheet> createState() => _WishSavingSheetState();
}

class _WishSavingSheetState extends ConsumerState<_WishSavingSheet> {
  late final TextEditingController _amountCtrl;
  late final TextEditingController _noteCtrl;
  String? _linkedBillId;
  Bill? _linkedBill;
  bool _linkResolved = false;
  bool _saving = false;

  bool get _editing => widget.record != null;

  @override
  void initState() {
    super.initState();
    _amountCtrl = TextEditingController(
      text: widget.record == null ? '' : formatYuan(widget.record!.amount),
    );
    _noteCtrl = TextEditingController(text: widget.record?.note ?? '');
    _linkedBillId = widget.record?.linkedBillId;
    if (_linkedBillId == null) {
      _linkResolved = true;
    } else {
      _resolveLinkedBill(_linkedBillId!);
    }
  }

  Future<void> _resolveLinkedBill(String id) async {
    final bill = await ref.read(billRepoProvider).getById(id);
    if (!mounted) return;
    setState(() {
      _linkedBill = bill;
      _linkResolved = true;
    });
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickBill() async {
    final choice = await _showWishBillPickerSheet(
      context,
      selectedId: _linkedBillId,
    );
    if (choice == null || !mounted) return;
    setState(() {
      _linkedBillId = choice.bill?.id;
      _linkedBill = choice.bill;
      _linkResolved = true;
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    final amount = parseYuanInput(_amountCtrl.text);
    if (amount == null || amount <= 0) {
      showXpSnack(context, '请输入大于 0 的储蓄金额', error: true);
      return;
    }
    setState(() => _saving = true);
    try {
      final service = ref.read(wishServiceProvider);
      final change = widget.record == null
          ? await service.addSaving(
              widget.wishId,
              amount: amount,
              note: _noteCtrl.text,
              linkedBillId: _linkedBillId,
            )
          : await service.updateSaving(
              widget.record!.id,
              amount: amount,
              note: _noteCtrl.text,
              linkedBillId: _linkedBillId,
              clearLink: _linkedBillId == null,
            );
      if (!mounted) return;
      Navigator.of(context).pop(change);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showXpSnack(
        context,
        e is AppException ? e.message : '保存储蓄记录失败：$e',
        error: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        XpSpacing.l,
        XpSpacing.s,
        XpSpacing.l,
        MediaQuery.viewInsetsOf(context).bottom + XpSpacing.l,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            _editing ? '修改储蓄记录' : '存一笔',
            style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: XpSpacing.xs),
          Text(
            '这是给愿望的攒钱记录，不会自动生成账单，也不会改动账户余额。',
            style: textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: XpSpacing.l),
          TextField(
            controller: _amountCtrl,
            autofocus: !_editing,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
            ],
            textInputAction: TextInputAction.next,
            style: textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w600)
                .tabular,
            decoration: InputDecoration(
              labelText: '储蓄金额',
              prefixText: '${currencyPrefix(widget.currencyCode)} ',
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: XpSpacing.m),
          TextField(
            controller: _noteCtrl,
            textInputAction: TextInputAction.done,
            decoration: const InputDecoration(
              labelText: '备注（可选）',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: XpSpacing.m),
          _LinkRow(
            label: '关联已有交易（可选）',
            value: _linkResolved
                ? (_linkedBillId == null
                      ? '不关联'
                      : (_linkedBill == null
                            ? '关联的交易已删除'
                            : '${_typeLabel(_linkedBill!.type)} · '
                                  '金额 ${formatYuan(_linkedBill!.amount)} · '
                                  '${_dateLabel(_linkedBill!.time)}'))
                : '读取中…',
            onTap: _saving ? null : _pickBill,
            onClear: _linkedBillId == null || _saving
                ? null
                : () => setState(() {
                    _linkedBillId = null;
                    _linkedBill = null;
                    _linkResolved = true;
                  }),
          ),
          const SizedBox(height: XpSpacing.xs),
          Text(
            '关联只是标记这笔钱来自哪条已有交易，同一条交易不能重复计入。',
            style: textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: XpSpacing.xl),
          XpButton(
            expand: true,
            variant: _editing ? XpButtonVariant.card : XpButtonVariant.positive,
            icon: _saving ? null : Icons.check,
            leading: _saving
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : null,
            onPressed: _saving ? null : _save,
            child: Text(_saving ? '保存中…' : (_editing ? '保存修改' : '存进愿望')),
          ),
        ],
      ),
    );
  }
}

class _WishPriceSheet extends ConsumerStatefulWidget {
  const _WishPriceSheet({required this.wishId, required this.currencyCode});

  final String wishId;
  final String currencyCode;

  @override
  ConsumerState<_WishPriceSheet> createState() => _WishPriceSheetState();
}

class _WishPriceSheetState extends ConsumerState<_WishPriceSheet> {
  final _priceCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  final _sourceCtrl = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _priceCtrl.dispose();
    _noteCtrl.dispose();
    _sourceCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final price = parseYuanInput(_priceCtrl.text);
    if (price == null || price <= 0) {
      showXpSnack(context, '请输入大于 0 的价格', error: true);
      return;
    }
    setState(() => _saving = true);
    try {
      final change = await ref
          .read(wishServiceProvider)
          .addPrice(
            widget.wishId,
            price: price,
            note: _noteCtrl.text,
            source: _sourceCtrl.text,
          );
      if (!mounted) return;
      Navigator.of(context).pop(change);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showXpSnack(context, '记录价格失败：$e', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        XpSpacing.l,
        XpSpacing.s,
        XpSpacing.l,
        MediaQuery.viewInsetsOf(context).bottom + XpSpacing.l,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '记录当前价格',
            style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: XpSpacing.xs),
          Text(
            '每次记录都会保留成历史；当前价取最新一条，史低取全部记录里的最低值。',
            style: textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: XpSpacing.l),
          TextField(
            controller: _priceCtrl,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
            ],
            textInputAction: TextInputAction.next,
            style: textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w600)
                .tabular,
            decoration: InputDecoration(
              labelText: '当前价格',
              prefixText: '${currencyPrefix(widget.currencyCode)} ',
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: XpSpacing.m),
          TextField(
            controller: _sourceCtrl,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: '购买渠道（可选）',
              hintText: '例如：京东自营 / 官方旗舰店',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: XpSpacing.m),
          TextField(
            controller: _noteCtrl,
            textInputAction: TextInputAction.done,
            decoration: const InputDecoration(
              labelText: '备注（可选）',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: XpSpacing.xl),
          XpButton(
            expand: true,
            icon: _saving ? null : Icons.check,
            leading: _saving
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : null,
            onPressed: _saving ? null : _save,
            child: Text(_saving ? '保存中…' : '记录价格'),
          ),
        ],
      ),
    );
  }
}

class _LinkRow extends StatelessWidget {
  const _LinkRow({
    required this.label,
    required this.value,
    required this.onTap,
    this.onClear,
  });

  final String label;
  final String value;
  final VoidCallback? onTap;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Material(
      color: scheme.surfaceContainerHighest.withValues(alpha: 0.42),
      borderRadius: BorderRadius.circular(XpRadius.s),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(XpRadius.s),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: XpSpacing.m,
            vertical: XpSpacing.m,
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
              if (onClear != null)
                IconButton(
                  tooltip: '取消关联',
                  icon: const Icon(Icons.link_off, size: 18),
                  onPressed: onClear,
                ),
              Icon(
                Icons.chevron_right,
                size: 18,
                color: scheme.onSurfaceVariant.withValues(alpha: 0.55),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BillChoice {
  const _BillChoice(this.bill);

  /// null = 不关联。
  final Bill? bill;
}

Future<_BillChoice?> _showWishBillPickerSheet(
  BuildContext context, {
  String? selectedId,
}) {
  return showXpSheet<_BillChoice>(
    context: context,
    heightFactor: 0.8,
    builder: (_) => _BillPickerSheet(selectedId: selectedId),
  );
}

class _BillPickerSheet extends ConsumerWidget {
  const _BillPickerSheet({this.selectedId});

  final String? selectedId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final billsAsync = ref.watch(wishRecentBillsProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            XpSpacing.l,
            XpSpacing.s,
            XpSpacing.l,
            XpSpacing.s,
          ),
          child: Text(
            '关联一笔已有交易',
            style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
        XpRowDivider(inset: XpSpacing.l),
        Expanded(
          child: billsAsync.when(
            loading: () => const XpSkeletonList(itemCount: 6),
            error: (e, _) => XpErrorState(
              title: '交易加载失败',
              message: '$e',
              actionLabel: '重试',
              onAction: () => ref.invalidate(wishRecentBillsProvider),
            ),
            data: (bills) {
              return ListView(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.paddingOf(context).bottom + XpSpacing.l,
                ),
                children: [
                  _BillOption(
                    icon: Icons.link_off,
                    title: '不关联',
                    subtitle: '只记录储蓄金额，不引用任何交易',
                    selected: selectedId == null,
                    onTap: () =>
                        Navigator.of(context).pop(const _BillChoice(null)),
                  ),
                  XpRowDivider(inset: XpSpacing.l),
                  if (bills.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(XpSpacing.xl),
                      child: XpEmptyState(
                        icon: Icons.receipt_long_outlined,
                        title: '还没有可关联的交易',
                        message: '先去记一笔账，再回来关联吧',
                      ),
                    )
                  else
                    for (final bill in bills.take(50)) ...[
                      _BillOption(
                        icon: Icons.receipt_long_outlined,
                        title:
                            '${_typeLabel(bill.type)} · 金额 ${formatYuan(bill.amount)}',
                        subtitle: [
                          _dateLabel(bill.time),
                          if ((bill.comment ?? '').trim().isNotEmpty)
                            bill.comment!.trim(),
                        ].join(' · '),
                        selected: bill.id == selectedId,
                        onTap: () =>
                            Navigator.of(context).pop(_BillChoice(bill)),
                      ),
                      XpRowDivider(inset: XpSpacing.l),
                    ],
                  if (bills.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        XpSpacing.l,
                        XpSpacing.m,
                        XpSpacing.l,
                        0,
                      ),
                      child: Text(
                        '只显示最近 100 条交易；同一条交易不能重复关联。',
                        style: textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

class _BillOption extends StatelessWidget {
  const _BillOption({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: XpSpacing.l,
          vertical: XpSpacing.m,
        ),
        child: Row(
          children: [
            Icon(icon, size: 20, color: scheme.onSurfaceVariant),
            const SizedBox(width: XpSpacing.m),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: textTheme.bodyLarge),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            if (selected) Icon(Icons.check, size: 20, color: scheme.primary),
          ],
        ),
      ),
    );
  }
}

String _typeLabel(String type) => switch (type) {
  'income' => '收入',
  'transfer' => '转账',
  _ => '支出',
};

String _dateLabel(int ms) {
  final d = DateTime.fromMillisecondsSinceEpoch(ms);
  String two(int v) => v.toString().padLeft(2, '0');
  return '${d.year}/${two(d.month)}/${two(d.day)}';
}
