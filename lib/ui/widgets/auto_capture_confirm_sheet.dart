/// 自动记账：待确认账单的核对/入账弹层。
///
/// 用户在这里核对金额、商户、类型、分类与账户，确认后走
/// `BillService.addBill()` 正式入账（余额、快照、标签联动都在那里），
/// 并把候选标记为 confirmed 回写 billId。
///
/// 退款候选不在这里入账：退款必须关联原账单（RefundService），
/// 弹层只提示去业务记录处理，避免把退款当普通收入记进去。
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/enums.dart';
import '../../core/utils/amount.dart';
import '../../data/database/app_database.dart';
import '../../data/repositories/auto_capture_repository.dart';
import '../../domain/auto_capture/auto_capture_models.dart';
import '../../state/auto_capture_provider.dart';
import '../../state/default_account_provider.dart';
import '../../state/providers.dart';
import '../tokens/design_tokens.dart';
import '../widgets/xp_button.dart';
import '../widgets/xp_card.dart';
import '../widgets/xp_param_row.dart';
import '../widgets/xp_sheet.dart';
import '../widgets/xp_snack.dart';
import '../widgets/xp_sliding_segmented.dart';

class AutoCaptureConfirmSheet extends ConsumerStatefulWidget {
  const AutoCaptureConfirmSheet({super.key, required this.draft});

  final AutoCaptureDraft draft;

  static Future<bool?> show(BuildContext context, AutoCaptureDraft draft) {
    return showXpSheet<bool>(
      context: context,
      heightFactor: 0.82,
      builder: (_) => AutoCaptureConfirmSheet(draft: draft),
    );
  }

  @override
  ConsumerState<AutoCaptureConfirmSheet> createState() =>
      _AutoCaptureConfirmSheetState();
}

class _AutoCaptureConfirmSheetState
    extends ConsumerState<AutoCaptureConfirmSheet> {
  late final TextEditingController _amountCtrl;
  late final TextEditingController _merchantCtrl;
  late final TextEditingController _noteCtrl;
  late BillType _type;
  String? _categoryId;
  String? _accountId;
  bool _saving = false;

  AutoCaptureDraft get _draft => widget.draft;

  /// 退款候选：不在本弹层入账。
  bool get _isRefund => _draft.type == 'refund';

  int get _time => _draft.time ?? DateTime.now().millisecondsSinceEpoch;

  @override
  void initState() {
    super.initState();
    _amountCtrl = TextEditingController(
      text: _draft.amount == null ? '' : formatYuan(_draft.amount!),
    );
    _merchantCtrl = TextEditingController(text: _draft.merchant ?? '');
    _noteCtrl = TextEditingController(text: _draft.note ?? '');
    _type = _draft.type == BillType.income.dbName
        ? BillType.income
        : BillType.expense;
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _merchantCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final categories =
        ref.watch(categoriesProvider).value ?? const <Category>[];
    final accounts = ref.watch(accountsProvider).value ?? const <Account>[];

    // 首次进入时按「来源应用 → 账户类型」自动选账户与兜底分类。
    _ensureDefaults(categories, accounts);

    final category = _categoryOf(categories, _categoryId);
    final account = _accountOf(accounts, _accountId);

    return SafeArea(
      top: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          XpSpacing.l,
          0,
          XpSpacing.l,
          XpSpacing.l,
        ),
        children: [
          // 来源与可信度
          Row(
            children: [
              Icon(Icons.auto_awesome, size: 18, color: scheme.primary),
              const SizedBox(width: XpSpacing.s),
              Expanded(
                child: Text(
                  '${_draft.appLabel ?? '未知应用'} · 识别置信度 ${_draft.confidence}%',
                  style: textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
          if (_missingFields.isNotEmpty) ...[
            const SizedBox(height: XpSpacing.s),
            Text(
              '以下字段没识别出来，请核对后填写：${_missingFields.map(_fieldLabel).join('、')}',
              style: textTheme.bodySmall?.copyWith(
                color: XpSemanticColors.danger,
              ),
            ),
          ],
          const SizedBox(height: XpSpacing.l),

          TextField(
            controller: _amountCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            autofocus: _draft.amount == null,
            style: textTheme.displaySmall?.copyWith(
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
            decoration: const InputDecoration(
              labelText: '金额',
              prefixText: '¥ ',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: XpSpacing.l),

          XpSlidingSegmented<BillType>(
            items: const [
              XpSegmentedItem(value: BillType.expense, label: '支出'),
              XpSegmentedItem(value: BillType.income, label: '收入'),
            ],
            selected: _type,
            onChanged: (v) => setState(() {
              _type = v;
              // 类型变了，分类必须跟着换一套（支出/收入分类不通用）。
              _categoryId = _defaultCategoryId(_categoriesCache, v);
            }),
          ),
          const SizedBox(height: XpSpacing.l),

          TextField(
            controller: _merchantCtrl,
            decoration: const InputDecoration(
              labelText: '商户 / 对方',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: XpSpacing.m),

          TextField(
            controller: _noteCtrl,
            decoration: const InputDecoration(
              labelText: '备注',
              helperText: '识别到的转账备注可直接修改，会写入账单备注',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: XpSpacing.l),

          XpCard(
            padding: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                XpParamRow(
                  label: '分类',
                  value: category?.name ?? '未选择',
                  onTap: () => _pickCategory(categories),
                ),
                const XpParamDivider(),
                XpParamRow(
                  label: '账户',
                  value: account?.name ?? '未选择',
                  onTap: () => _pickAccount(accounts),
                ),
                const XpParamDivider(),
                XpParamRow(
                  label: '时间',
                  value: _formatTime(_time),
                  showChevron: false,
                  onTap: null,
                ),
              ],
            ),
          ),

          if (_isRefund) ...[
            const SizedBox(height: XpSpacing.l),
            Text(
              '这是一笔退款：退款需要关联原账单，请到「业务记录 → 退款」处理，避免被记成普通收入。',
              style: textTheme.bodySmall?.copyWith(
                color: XpSemanticColors.danger,
              ),
            ),
          ],

          const SizedBox(height: XpSpacing.xl),
          Row(
            children: [
              Expanded(
                child: XpButton(
                  onPressed: _saving ? null : _ignore,
                  child: const Text('忽略'),
                ),
              ),
              const SizedBox(width: XpSpacing.m),
              Expanded(
                child: XpButton(
                  onPressed: _saving || _isRefund ? null : _confirm,
                  child: _saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('确认入账'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ---------- 默认值 ----------

  bool _defaultsApplied = false;

  /// 最近一次 build 拿到的分类表：切换类型时用它重选默认分类。
  List<Category> _categoriesCache = const [];

  void _ensureDefaults(List<Category> categories, List<Account> accounts) {
    _categoriesCache = categories;
    if (_defaultsApplied || categories.isEmpty || accounts.isEmpty) return;
    _defaultsApplied = true;

    // 账户：先按来源应用匹配（微信 → wechat 类型），再退回偏好设置里的默认账户。
    final targetType = targetOfPackage(_draft.sourceApp)?.accountType;
    final prefs = ref.read(defaultAccountProvider);
    final preferredId = _type == BillType.income
        ? prefs.incomeAccountId
        : prefs.expenseAccountId;
    _accountId =
        _pickAccountId(accounts, preferredId) ??
        _firstAccountOfType(accounts, targetType) ??
        (accounts.isNotEmpty ? accounts.first.id : null);

    // 优先用解析器给的近似分类建议（按名称在当前账本里找，找不到再兜底）。
    _categoryId =
        _suggestedCategoryId(categories, _draft.suggestedCategoryName, _type) ??
        _defaultCategoryId(categories, _type);
  }

  /// 把「建议分类名」解析成当前账本里的实际分类 id。
  String? _suggestedCategoryId(
    List<Category> categories,
    String? name,
    BillType type,
  ) {
    if (name == null || name.isEmpty) return null;
    final scoped = categories.where((c) => c.type == type.dbName);
    for (final c in scoped) {
      if (c.name == name) return c.id;
    }
    for (final c in scoped) {
      if (c.name.contains(name) || name.contains(c.name)) return c.id;
    }
    return null;
  }

  String? _pickAccountId(List<Account> accounts, String? id) {
    if (id == null) return null;
    for (final a in accounts) {
      if (a.id == id && a.enabled) return id;
    }
    return null;
  }

  String? _firstAccountOfType(List<Account> accounts, String? type) {
    if (type == null) return null;
    for (final a in accounts) {
      if (a.type == type && a.enabled) return a.id;
    }
    return null;
  }

  /// 兜底分类：支出用种子「其他」，收入用「其他」收入。
  String? _defaultCategoryId(List<Category> categories, BillType type) {
    final wanted = type == BillType.income ? 'other-income' : 'other-expenses';
    for (final c in categories) {
      if (c.seedKey == wanted) return c.id;
    }
    for (final c in categories) {
      if (c.type == type.dbName) return c.id;
    }
    return null;
  }

  Category? _categoryOf(List<Category> categories, String? id) {
    if (id == null) return null;
    for (final c in categories) {
      if (c.id == id) return c;
    }
    return null;
  }

  Account? _accountOf(List<Account> accounts, String? id) {
    if (id == null) return null;
    for (final a in accounts) {
      if (a.id == id) return a;
    }
    return null;
  }

  List<String> get _missingFields => (_draft.missingFields ?? '')
      .split(',')
      .map((e) => e.trim())
      .where((e) => e.isNotEmpty)
      .toList();

  String _fieldLabel(String field) => switch (field) {
    'amount' => '金额',
    'merchant' => '商户',
    'time' => '时间',
    'txId' => '交易单号',
    _ => field,
  };

  // ---------- 选择器 ----------

  Future<void> _pickCategory(List<Category> categories) async {
    // 只列叶子分类（有 parentId 的），并按一级分类名分组展示更易找。
    final parentName = {
      for (final c in categories)
        if (c.parentId == null) c.id: c.name,
    };
    final options =
        categories
            .where((c) => c.type == _type.dbName && c.parentId != null)
            .toList()
          ..sort((a, b) => a.sort.compareTo(b.sort));
    final list = options.isEmpty
        ? categories.where((c) => c.type == _type.dbName).toList()
        : options;

    final picked = await showXpSheet<Category>(
      context: context,
      wrapContent: true,
      builder: (sheetCtx) => SizedBox(
        height: 360,
        child: ListView.builder(
          itemCount: list.length,
          itemBuilder: (_, i) {
            final c = list[i];
            final parent = c.parentId == null ? null : parentName[c.parentId];
            return ListTile(
              title: Text(parent == null ? c.name : '$parent / ${c.name}'),
              trailing: c.id == _categoryId
                  ? Icon(
                      Icons.check,
                      color: Theme.of(sheetCtx).colorScheme.primary,
                    )
                  : null,
              onTap: () => Navigator.of(sheetCtx).pop(c),
            );
          },
        ),
      ),
    );
    if (picked == null || !mounted) return;
    setState(() => _categoryId = picked.id);
  }

  Future<void> _pickAccount(List<Account> accounts) async {
    final list = accounts.where((a) => a.enabled).toList();
    final picked = await showXpSheet<Account>(
      context: context,
      wrapContent: true,
      builder: (sheetCtx) => SizedBox(
        height: 320,
        child: ListView.builder(
          itemCount: list.length,
          itemBuilder: (_, i) {
            final a = list[i];
            return ListTile(
              title: Text(a.name),
              subtitle: Text('余额 ${formatYuan(a.currentBalance)}'),
              trailing: a.id == _accountId
                  ? Icon(
                      Icons.check,
                      color: Theme.of(sheetCtx).colorScheme.primary,
                    )
                  : null,
              onTap: () => Navigator.of(sheetCtx).pop(a),
            );
          },
        ),
      ),
    );
    if (picked == null || !mounted) return;
    setState(() => _accountId = picked.id);
  }

  // ---------- 提交 ----------

  Future<void> _confirm() async {
    final amount = parseYuanInput(_amountCtrl.text);
    if (amount == null || amount <= 0) {
      showXpSnack(context, '请输入正确的金额', error: true);
      return;
    }
    if (_categoryId == null) {
      showXpSnack(context, '请选择分类', error: true);
      return;
    }
    if (_accountId == null) {
      showXpSnack(context, '请选择账户', error: true);
      return;
    }

    setState(() => _saving = true);
    try {
      final merchant = _merchantCtrl.text.trim();
      final note = _noteCtrl.text.trim();
      // 备注与商户都进账单备注：商户在前，备注在后（两者都有可能为空）。
      final comment = [merchant, note].where((e) => e.isNotEmpty).join(' · ');
      final billId = await ref
          .read(billServiceProvider)
          .addBill(
            type: _type,
            categoryId: _categoryId!,
            amount: amount,
            accountId: _accountId,
            time: _time,
            comment: comment.isEmpty ? null : comment,
          );
      await ref
          .read(autoCaptureRepoProvider)
          .updateStatus(
            _draft.id,
            status: DraftStatus.confirmed,
            billId: billId,
          );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      showXpSnack(context, '入账失败：$e', error: true);
      setState(() => _saving = false);
    }
  }

  Future<void> _ignore() async {
    await ref
        .read(autoCaptureRepoProvider)
        .updateStatus(_draft.id, status: DraftStatus.ignored);
    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  String _formatTime(int ms) {
    final dt = DateTime.fromMillisecondsSinceEpoch(ms);
    String two(int v) => v.toString().padLeft(2, '0');
    return '${dt.year}-${two(dt.month)}-${two(dt.day)} ${two(dt.hour)}:${two(dt.minute)}';
  }
}
