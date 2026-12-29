import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/enums.dart';
import '../../../core/utils/amount.dart';
import '../../../core/utils/app_colors.dart';
import '../../../core/utils/money_display.dart';
import '../../../data/database/app_database.dart';
import '../../../domain/recurring/recurrence.dart';
import '../../../domain/recurring/recurring_rule_x.dart';
import '../../../domain/recurring/recurring_types.dart';
import '../../../domain/services/currency_service.dart';
import '../../../domain/services/recurring_service.dart';
import '../../../state/providers.dart';
import '../../../state/recurring_provider.dart';
import '../../layout/xp_page_scaffold_mixin.dart';
import '../../tokens/design_tokens.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/xp_card.dart';
import '../../widgets/xp_list.dart';
import '../../widgets/xp_picker_sheet.dart';
import '../../widgets/xp_sliding_segmented.dart';
import '../../widgets/xp_snack.dart';
import '../../widgets/xp_sheet.dart';
import 'recurring_shared.dart';

/// 周期记账预填：从周期推荐进入时带入已识别的信息（用户可再修改后保存）。
class RecurringPrefill {
  const RecurringPrefill({
    required this.amount,
    required this.freq,
    required this.dayOfMonth,
    this.categoryId,
    this.accountId,
    this.comment,
    this.weekday,
    this.monthOfYear,
    this.startAt,
  });

  final int amount;
  final RecurrenceFreq freq;
  final int dayOfMonth;
  final String? categoryId;
  final String? accountId;
  final String? comment;
  final int? weekday;
  final int? monthOfYear;

  /// 推测的下一次执行日期：作为开始日期，避免保存后立刻历史补记。
  final DateTime? startAt;
}

/// 新建 / 编辑周期规则（整页表单）。
///
/// 字段较多，底部常驻「接下来 5 次」预览：月末夹取、每周多选这类配置对不对，
/// 用户当场就能看见。
class RecurringFormPage extends ConsumerStatefulWidget {
  const RecurringFormPage({super.key, this.rule, this.prefill});

  /// 非空 = 编辑模式。
  final RecurringRule? rule;

  /// 非空 = 从推荐带入预填（仅新建模式生效）。
  final RecurringPrefill? prefill;

  @override
  ConsumerState<RecurringFormPage> createState() => _RecurringFormPageState();
}

class _RecurringFormPageState extends ConsumerState<RecurringFormPage>
    with XpPageScaffold<RecurringFormPage> {
  late BillType _type;
  final _amountCtrl = TextEditingController();
  final _commentCtrl = TextEditingController();

  /// null = 跟随账户币种；非空 = 用户显式指定。
  String? _currencyOverride;
  String? _categoryId;
  String? _accountId;
  String? _toAccountId;

  late RecurrenceFreq _freq;
  int _intervalDays = 1;
  final Set<int> _weekdays = {};
  int _dayOfMonth = 1;
  int _monthOfYear = 1;

  late DateTime _startDate;
  DateTime? _endDate;
  late TimeOfDay _time;

  bool _saving = false;
  bool _initialized = false;

  bool get _isEdit => widget.rule != null;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _type = BillType.expense;
    _freq = RecurrenceFreq.monthly;
    _startDate = DateTime(now.year, now.month, now.day);
    _time = const TimeOfDay(hour: 9, minute: 0);
    _weekdays.add(now.weekday);
    _dayOfMonth = now.day;
    _monthOfYear = now.month;

    final rule = widget.rule;
    if (rule != null) {
      _type = rule.billType;
      _amountCtrl.text = formatYuan(rule.amount);
      _commentCtrl.text = rule.comment ?? '';
      _currencyOverride = rule.currencyCode;
      _categoryId = rule.categoryId;
      _accountId = rule.accountId;
      _toAccountId = rule.toAccountId;
      final spec = rule.specOf;
      _freq = spec.freq;
      _intervalDays = spec.intervalDays;
      _weekdays
        ..clear()
        ..addAll(spec.weekdays);
      _dayOfMonth = spec.dayOfMonth;
      _monthOfYear = spec.monthOfYear;
      _startDate = rule.startAtDate;
      _endDate = rule.endAtDate;
      _time = TimeOfDay(
        hour: rule.timeOfDay ~/ 60,
        minute: rule.timeOfDay % 60,
      );
    }

    final prefill = widget.prefill;
    if (rule == null && prefill != null) {
      _type = BillType.expense;
      _amountCtrl.text = formatYuan(prefill.amount);
      _commentCtrl.text = prefill.comment ?? '';
      _categoryId = prefill.categoryId;
      _accountId = prefill.accountId;
      _freq = prefill.freq;
      _dayOfMonth = prefill.dayOfMonth;
      if (prefill.weekday != null) {
        _weekdays
          ..clear()
          ..add(prefill.weekday!);
      }
      if (prefill.monthOfYear != null) {
        _monthOfYear = prefill.monthOfYear!;
      }
      _startDate = prefill.startAt != null
          ? dateOnly(prefill.startAt!)
          : DateTime(now.year, now.month, now.day);
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _initialized) return;
      _initialized = true;
      _applyDefaults();
    });
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _commentCtrl.dispose();
    super.dispose();
  }

  void _applyDefaults() {
    final accounts = ref.read(accountsProvider).value ?? const <Account>[];
    if (accounts.isEmpty) return;
    if (_accountId == null || !accounts.any((a) => a.id == _accountId)) {
      if (!mounted) return;
      setState(() => _accountId = accounts.first.id);
    }
  }

  String get _accountCurrency => _accountById(_accountId)?.currency ?? 'CNY';

  String get _effectiveCurrency => _currencyOverride ?? _accountCurrency;

  Account? _accountById(String? id) {
    if (id == null) return null;
    final accounts = ref.read(accountsProvider).value ?? const <Account>[];
    for (final a in accounts) {
      if (a.id == id) return a;
    }
    return null;
  }

  RecurrenceSpec get _spec => RecurrenceSpec(
    freq: _freq,
    intervalDays: _intervalDays,
    weekdays: _weekdays.toList()..sort(),
    dayOfMonth: _dayOfMonth,
    monthOfYear: _monthOfYear,
  ).normalized();

  int get _timeMinutes => _time.hour * 60 + _time.minute;

  int? get _previewConverted {
    final input = parseYuanInput(_amountCtrl.text);
    if (input == null || input <= 0) return null;
    final rates = ref.read(currencyServiceProvider);
    return convertAmount(input, _effectiveCurrency, _accountCurrency, rates);
  }

  // ---------- 保存 ----------

  Future<void> _save() async {
    if (_saving) return;
    final input = parseYuanInput(_amountCtrl.text);
    if (input == null || input <= 0) {
      showXpSnack(context, '请输入有效金额', error: true);
      return;
    }
    final accountId = _accountId;
    if (accountId == null) {
      showXpSnack(context, '请选择账户', error: true);
      return;
    }
    if (_type != BillType.transfer) {
      if (_categoryId == null) {
        showXpSnack(context, '请选择分类', error: true);
        return;
      }
    } else {
      if (_toAccountId == null) {
        showXpSnack(context, '请选择转入账户', error: true);
        return;
      }
      if (_toAccountId == accountId) {
        showXpSnack(context, '转出与转入账户不能相同', error: true);
        return;
      }
    }

    setState(() => _saving = true);
    final data = RecurringRuleInput(
      type: _type,
      amount: input,
      currencyCode: _effectiveCurrency,
      categoryId: _type == BillType.transfer ? null : _categoryId,
      accountId: accountId,
      toAccountId: _type == BillType.transfer ? _toAccountId : null,
      comment: _commentCtrl.text.trim().isEmpty
          ? null
          : _commentCtrl.text.trim(),
      spec: _spec,
      startAt: _startDate,
      endAt: _endDate,
      timeOfDay: _timeMinutes,
    );
    try {
      if (_isEdit) {
        await ref
            .read(recurringControllerProvider)
            .updateRule(widget.rule!.id, data);
      } else {
        await ref.read(recurringControllerProvider).createRule(data);
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showXpSnack(
        context,
        e is RecurringException ? e.message : '保存失败：$e',
        error: true,
      );
    }
  }

  // ---------- 选择器 ----------

  Future<void> _pickCategory() async {
    final categories = ref.read(categoriesProvider).value ?? const <Category>[];
    final byId = {for (final c in categories) c.id: c};
    final typeName = _type.name;
    final options = categories.where((c) => c.type == typeName).toList();
    if (options.isEmpty) return;
    final picked = await showXpSheet<String>(
      context: context,
      heightFactor: 0.78,
      builder: (sheetContext) => ListView(
        padding: const EdgeInsets.fromLTRB(
          XpSpacing.l,
          XpSpacing.s,
          XpSpacing.l,
          XpSpacing.xl,
        ),
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: XpSpacing.s),
            child: Text(
              '选择分类',
              style: Theme.of(sheetContext).textTheme.titleMedium,
            ),
          ),
          for (final c in options)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Container(
                width: 34,
                height: 34,
                decoration: ShapeDecoration(
                  color: hexToColor(c.color).withValues(alpha: 0.14),
                  shape: XpShape.smooth(
                    borderRadius: BorderRadius.circular(XpRadius.s),
                  ),
                ),
                child: AppIcon(
                  name: c.icon,
                  size: 18,
                  color: hexToColor(c.color),
                ),
              ),
              title: Text(c.name),
              subtitle: c.parentId == null
                  ? null
                  : Text(byId[c.parentId!]?.name ?? ''),
              trailing: c.id == _categoryId
                  ? const Icon(Icons.check, size: 20)
                  : null,
              onTap: () => Navigator.pop(sheetContext, c.id),
            ),
        ],
      ),
    );
    if (picked != null && mounted) {
      setState(() => _categoryId = picked);
    }
  }

  Future<void> _pickAccount({required bool to}) async {
    final accounts = ref.read(accountsProvider).value ?? const <Account>[];
    final current = to ? _toAccountId : _accountId;
    final choice = await showAccountPickerSheet(
      context: context,
      accounts: accounts,
      selectedId: current,
      title: to ? '选择转入账户' : '选择账户',
    );
    if (choice?.value == null || !mounted) return;
    setState(() {
      if (to) {
        _toAccountId = choice!.value;
      } else {
        _accountId = choice!.value;
      }
    });
  }

  Future<void> _pickCurrency() async {
    final choice = await showCurrencyPickerSheet(
      context: context,
      accountCurrency: _accountCurrency,
      currentCode: _currencyOverride,
    );
    if (choice == null || !mounted) return;
    setState(() => _currencyOverride = choice.value);
  }

  Future<void> _pickStartDate() async {
    final picked = await showXpDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _startDate = DateTime(picked.year, picked.month, picked.day);
      if (_endDate != null && _endDate!.isBefore(_startDate)) {
        _endDate = null;
      }
    });
  }

  Future<void> _pickEndDate() async {
    final picked = await showXpDatePicker(
      context: context,
      initialDate: _endDate ?? _startDate,
      firstDate: _startDate,
      lastDate: DateTime(2100),
    );
    if (picked == null || !mounted) return;
    setState(() => _endDate = DateTime(picked.year, picked.month, picked.day));
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(context: context, initialTime: _time);
    if (picked == null || !mounted) return;
    setState(() => _time = picked);
  }

  // ---------- UI ----------

  @override
  Widget build(BuildContext context) {
    final accounts = ref.watch(accountsProvider).value ?? const <Account>[];
    final categories =
        ref.watch(categoriesProvider).value ?? const <Category>[];
    final categoryById = {for (final c in categories) c.id: c};
    final accountById = {for (final a in accounts) a.id: a};
    final category = _categoryId == null ? null : categoryById[_categoryId];
    final isTransfer = _type == BillType.transfer;

    return buildXpScaffold(
      appBar: AppBar(
        title: Text(_isEdit ? '编辑周期记账' : '新建周期记账'),
        actions: [
          TextButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('保存'),
          ),
          const SizedBox(width: XpSpacing.s),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          XpSpacing.l,
          XpSpacing.s,
          XpSpacing.l,
          32 + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          XpSlidingSegmented<BillType>(
            items: const [
              XpSegmentedItem(value: BillType.expense, label: '支出'),
              XpSegmentedItem(value: BillType.income, label: '收入'),
              XpSegmentedItem(value: BillType.transfer, label: '转账'),
            ],
            selected: _type,
            onChanged: (value) => setState(() {
              if (value != _type) _categoryId = null;
              _type = value;
            }),
          ),
          const RecurringSectionLabel('记账内容'),
          XpCard(
            padding: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                _AmountRow(
                  controller: _amountCtrl,
                  currency: _effectiveCurrency,
                  onChanged: (_) => setState(() {}),
                ),
                _divider(),
                _ValueRow(
                  label: '币种',
                  value: _effectiveCurrency == _accountCurrency
                      ? '$_effectiveCurrency（跟随账户）'
                      : '$_effectiveCurrency → 按汇率折算',
                  trailing: const Icon(Icons.chevron_right, size: 20),
                  onTap: _pickCurrency,
                ),
                if (!isTransfer) ...[
                  _divider(),
                  _ValueRow(
                    label: '分类',
                    value: category?.name ?? '请选择',
                    muted: category == null,
                    leading: category == null
                        ? null
                        : AppIcon(
                            name: category.icon,
                            size: 18,
                            color: hexToColor(category.color),
                          ),
                    trailing: const Icon(Icons.chevron_right, size: 20),
                    onTap: _pickCategory,
                  ),
                ],
                _divider(),
                _ValueRow(
                  label: isTransfer ? '转出账户' : '账户',
                  value: accountById[_accountId]?.name ?? '请选择',
                  muted: accountById[_accountId] == null,
                  trailing: const Icon(Icons.chevron_right, size: 20),
                  onTap: () => _pickAccount(to: false),
                ),
                if (isTransfer) ...[
                  _divider(),
                  _ValueRow(
                    label: '转入账户',
                    value: accountById[_toAccountId]?.name ?? '请选择',
                    muted: accountById[_toAccountId] == null,
                    trailing: const Icon(Icons.chevron_right, size: 20),
                    onTap: () => _pickAccount(to: true),
                  ),
                ],
                _divider(),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: XpSpacing.l,
                    vertical: XpSpacing.xs,
                  ),
                  child: TextField(
                    controller: _commentCtrl,
                    textInputAction: TextInputAction.done,
                    decoration: const InputDecoration(
                      hintText: '备注（可选，比如「房租」）',
                      border: InputBorder.none,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const RecurringSectionLabel('周期'),
          XpCard(
            padding: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(XpSpacing.m),
                  child: XpSlidingSegmented<RecurrenceFreq>(
                    items: const [
                      XpSegmentedItem(value: RecurrenceFreq.daily, label: '每天'),
                      XpSegmentedItem(
                        value: RecurrenceFreq.weekly,
                        label: '每周',
                      ),
                      XpSegmentedItem(
                        value: RecurrenceFreq.monthly,
                        label: '每月',
                      ),
                      XpSegmentedItem(
                        value: RecurrenceFreq.quarterly,
                        label: '每季度',
                      ),
                      XpSegmentedItem(
                        value: RecurrenceFreq.yearly,
                        label: '每年',
                      ),
                    ],
                    selected: _freq,
                    onChanged: (value) => setState(() => _freq = value),
                  ),
                ),
                _divider(),
                ..._freqConfigRows(),
                _divider(),
                _ValueRow(
                  label: '开始日期',
                  value:
                      '${_startDate.year}年${_startDate.month}月${_startDate.day}日',
                  trailing: const Icon(Icons.chevron_right, size: 20),
                  onTap: _pickStartDate,
                ),
                _divider(),
                _ValueRow(
                  label: '结束日期',
                  value: _endDate == null
                      ? '不结束'
                      : '${_endDate!.year}年${_endDate!.month}月${_endDate!.day}日',
                  muted: _endDate == null,
                  trailing: _endDate == null
                      ? const Icon(Icons.chevron_right, size: 20)
                      : IconButton(
                          tooltip: '清除结束日期',
                          icon: const Icon(Icons.close, size: 18),
                          onPressed: () => setState(() => _endDate = null),
                        ),
                  onTap: _pickEndDate,
                ),
                _divider(),
                _ValueRow(
                  label: '执行时间',
                  value:
                      '${_time.hour.toString().padLeft(2, '0')}:'
                      '${_time.minute.toString().padLeft(2, '0')}',
                  trailing: const Icon(Icons.chevron_right, size: 20),
                  onTap: _pickTime,
                ),
              ],
            ),
          ),
          const RecurringSectionLabel('接下来'),
          _PreviewCard(
            dates: _spec.upcoming(
              DateTime.now(),
              start: _startDate,
              end: _endDate,
              count: kRecurringPreviewCount,
            ),
            time: _time,
            converted: _previewConverted,
            accountCurrency: _accountCurrency,
            ruleCurrency: _effectiveCurrency,
          ),
          if (dateOnly(_startDate).isBefore(dateOnly(DateTime.now())) &&
              !_isEdit) ...[
            const SizedBox(height: XpSpacing.m),
            Text(
              '开始日期早于今天：保存后会立刻补齐已到期的账单。',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
          const SizedBox(height: XpSpacing.xl),
          FilledButton(
            onPressed: _saving ? null : _save,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
            ),
            child: Text(_isEdit ? '保存修改' : '创建周期记账'),
          ),
        ],
      ),
    );
  }

  List<Widget> _freqConfigRows() {
    switch (_freq) {
      case RecurrenceFreq.daily:
        return [
          _StepperRow(
            label: '间隔',
            value: _intervalDays,
            min: 1,
            max: 365,
            suffix: '天',
            prefix: '每',
            onChanged: (v) => setState(() => _intervalDays = v),
          ),
        ];
      case RecurrenceFreq.weekly:
        return [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              XpSpacing.l,
              XpSpacing.m,
              XpSpacing.l,
              XpSpacing.m,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '星期',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: XpSpacing.s),
                Wrap(
                  spacing: XpSpacing.s,
                  runSpacing: XpSpacing.s,
                  children: [
                    for (var i = 1; i <= 7; i++)
                      FilterChip(
                        label: Text(weekdayLabel(i)),
                        selected: _weekdays.contains(i),
                        showCheckmark: false,
                        onSelected: (selected) => setState(() {
                          if (selected) {
                            _weekdays.add(i);
                          } else {
                            _weekdays.remove(i);
                          }
                        }),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ];
      case RecurrenceFreq.monthly:
        return [
          _StepperRow(
            label: '日期',
            value: _dayOfMonth,
            min: 1,
            max: 31,
            suffix: '日',
            prefix: '每月',
            hint: _dayOfMonth >= 29 ? '短月自动落在当月最后一天' : null,
            onChanged: (v) => setState(() => _dayOfMonth = v),
          ),
        ];
      case RecurrenceFreq.quarterly:
        return [
          _StepperRow(
            label: '日期',
            value: _dayOfMonth,
            min: 1,
            max: 31,
            suffix: '日',
            prefix: '每季度',
            hint: _dayOfMonth >= 29 ? '短月自动落在当月最后一天' : null,
            onChanged: (v) => setState(() => _dayOfMonth = v),
          ),
        ];
      case RecurrenceFreq.yearly:
        return [
          _StepperRow(
            label: '月份',
            value: _monthOfYear,
            min: 1,
            max: 12,
            suffix: '月',
            prefix: '每年',
            onChanged: (v) => setState(() => _monthOfYear = v),
          ),
          _divider(),
          _StepperRow(
            label: '日期',
            value: _dayOfMonth,
            min: 1,
            max: 31,
            suffix: '日',
            hint: _dayOfMonth >= 29 ? '短月自动落在当月最后一天' : null,
            onChanged: (v) => setState(() => _dayOfMonth = v),
          ),
        ];
    }
  }

  Widget _divider() => const XpRowDivider();
}

// ---------- 局部组件 ----------

class _AmountRow extends StatelessWidget {
  const _AmountRow({
    required this.controller,
    required this.currency,
    required this.onChanged,
  });

  final TextEditingController controller;
  final String currency;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        XpSpacing.l,
        XpSpacing.m,
        XpSpacing.l,
        XpSpacing.m,
      ),
      child: Row(
        children: [
          Text('金额', style: textTheme.bodyLarge),
          const Spacer(),
          Text(
            currencyPrefix(currency),
            style: textTheme.titleMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: XpSpacing.xs),
          SizedBox(
            width: 150,
            child: TextField(
              controller: controller,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
              ],
              textAlign: TextAlign.right,
              onChanged: onChanged,
              style: textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w600)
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
    );
  }
}

class _ValueRow extends StatelessWidget {
  const _ValueRow({
    required this.label,
    required this.value,
    this.onTap,
    this.trailing,
    this.leading,
    this.muted = false,
  });

  final String label;
  final String value;
  final VoidCallback? onTap;
  final Widget? trailing;
  final Widget? leading;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: XpSpacing.l,
          vertical: XpSpacing.m + 2,
        ),
        child: Row(
          children: [
            Text(label, style: textTheme.bodyLarge),
            const SizedBox(width: XpSpacing.m),
            if (leading != null) ...[leading!, const SizedBox(width: 6)],
            const Spacer(),
            Flexible(
              child: Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodyMedium?.copyWith(
                  color: muted ? scheme.onSurfaceVariant : scheme.onSurface,
                ),
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: XpSpacing.xs),
              trailing!,
            ],
          ],
        ),
      ),
    );
  }
}

class _StepperRow extends StatelessWidget {
  const _StepperRow({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.suffix,
    required this.onChanged,
    this.prefix,
    this.hint,
  });

  final String label;
  final int value;
  final int min;
  final int max;
  final String suffix;
  final ValueChanged<int> onChanged;
  final String? prefix;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: XpSpacing.l,
        vertical: XpSpacing.s,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(label, style: textTheme.bodyLarge),
              const SizedBox(width: XpSpacing.m),
              const Spacer(),
              IconButton(
                tooltip: '减少',
                onPressed: value > min ? () => onChanged(value - 1) : null,
                icon: const Icon(Icons.remove_circle_outline, size: 22),
              ),
              Text(
                '${prefix ?? ''}$value$suffix',
                style: textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              IconButton(
                tooltip: '增加',
                onPressed: value < max ? () => onChanged(value + 1) : null,
                icon: const Icon(Icons.add_circle_outline, size: 22),
              ),
            ],
          ),
          if (hint != null)
            Padding(
              padding: const EdgeInsets.only(bottom: XpSpacing.xs),
              child: Text(
                hint!,
                style: textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _PreviewCard extends StatelessWidget {
  const _PreviewCard({
    required this.dates,
    required this.time,
    required this.converted,
    required this.accountCurrency,
    required this.ruleCurrency,
  });

  final List<DateTime> dates;
  final TimeOfDay time;
  final int? converted;
  final String accountCurrency;
  final String ruleCurrency;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final timeText =
        '${time.hour.toString().padLeft(2, '0')}:'
        '${time.minute.toString().padLeft(2, '0')}';
    return XpCard(
      padding: const EdgeInsets.all(XpSpacing.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            dates.isEmpty ? '接下来' : '接下来 ${dates.length} 次',
            style: textTheme.labelMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: XpSpacing.s),
          if (dates.isEmpty)
            Text(
              '当前配置没有可执行的日期',
              style: textTheme.bodySmall?.copyWith(color: scheme.error),
            )
          else
            for (final d in dates)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  children: [
                    Text(recurringDayLabel(d), style: textTheme.bodyMedium),
                    const SizedBox(width: XpSpacing.s),
                    Text(
                      weekdayLabel(d.weekday),
                      style: textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      timeText,
                      style: textTheme.bodySmall
                          ?.copyWith(color: scheme.onSurfaceVariant)
                          .tabular,
                    ),
                  ],
                ),
              ),
          if (converted != null &&
              converted! > 0 &&
              ruleCurrency != accountCurrency) ...[
            const SizedBox(height: XpSpacing.s),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: XpSpacing.m,
                vertical: XpSpacing.s,
              ),
              decoration: ShapeDecoration(
                color: scheme.primary.withValues(alpha: 0.08),
                shape: XpShape.smooth(
                  borderRadius: BorderRadius.circular(XpRadius.s),
                ),
              ),
              child: Text(
                '按当前汇率约扣 ${formatMoney(converted!, accountCurrency)}'
                '（汇率变化时以生成时为准）',
                style: textTheme.bodySmall?.copyWith(color: scheme.primary),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
