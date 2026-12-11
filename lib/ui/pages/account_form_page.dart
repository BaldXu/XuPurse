import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart' show Value;

import '../../core/brand/brand_icon.dart';
import '../../core/brand/brand_registry.dart';
import '../../core/constants/enums.dart';
import '../../core/utils/amount.dart';
import '../../data/database/app_database.dart';
import '../../state/providers.dart';
import '../layout/xp_page_scaffold_mixin.dart';
import '../tokens/design_tokens.dart';
import '../widgets/app_icon.dart';
import '../widgets/brand_icon_picker.dart';
import '../widgets/xp_card.dart';
import '../widgets/xp_sheet.dart';
import '../widgets/xp_sliding_segmented.dart';
import '../widgets/xp_snack.dart';

/// 账户表单页（新建 / 编辑）。
///
/// 2026-12 改版：原来是从底部弹出的 sheet，现在整页呈现——
/// 表单字段多（名称/图标/分类/类型/余额/备注），页面能给图标留出足够
/// 空间做「按名称自动匹配 + 一键换图标」。
///
/// 图标字段存的是字符串引用：品牌图标 `brand:alipay`，普通图标是
/// Material 语义名（`account_balance_wallet`），两者都由 [AppIcon] 统一渲染。
class AccountFormPage extends ConsumerStatefulWidget {
  const AccountFormPage({super.key, this.account});

  final Account? account;

  /// 全站统一转场（[XpRoute]）。
  static Future<void> push(BuildContext context, {Account? account}) {
    return Navigator.of(context).push(
      XpRoute<void>(builder: (_) => AccountFormPage(account: account)),
    );
  }

  @override
  ConsumerState<AccountFormPage> createState() => _AccountFormPageState();
}

class _AccountFormPageState extends ConsumerState<AccountFormPage>
    with XpPageScaffold<AccountFormPage> {
  late AccountCategory _category;
  late AccountType _type;
  late bool _includeInAssets;
  late final TextEditingController _nameCtrl;
  late final TextEditingController _initialCtrl;
  late final TextEditingController _remarkCtrl;

  /// 当前图标引用（`brand:xxx` 或 Material 语义名）。
  String? _icon;

  /// 用户是否手工挑过图标——挑过就不再被名称自动改掉。
  bool _iconTouched = false;
  bool _saving = false;

  bool get _isEdit => widget.account != null;

  /// 名称没匹配到品牌时的通用图标候选。
  static const _genericIcons = [
    'account_balance_wallet',
    'account_balance',
    'credit_card',
    'payments',
    'savings',
    'smartphone',
    'store',
    'monetization_on',
  ];

  static const _categoryLabels = {
    AccountCategory.fund: '资金',
    AccountCategory.record: '记录',
    AccountCategory.debt: '债务',
  };

  static const _typeLabels = {
    AccountType.alipay: '支付宝',
    AccountType.wechat: '微信',
    AccountType.bank: '银行卡',
    AccountType.cash: '现金',
    AccountType.credit: '信用卡',
    AccountType.investment: '投资',
    AccountType.other: '其他',
  };

  @override
  void initState() {
    super.initState();
    final a = widget.account;
    _category = a == null
        ? AccountCategory.fund
        : AccountCategory.values.byName(a.category);
    _type = a == null ? AccountType.bank : AccountType.values.byName(a.type);
    _includeInAssets = a?.includeInAssets ?? true;
    _nameCtrl = TextEditingController(text: a?.name ?? '');
    _initialCtrl = TextEditingController(
      text: a == null ? '' : formatYuan(a.initialBalance),
    );
    _remarkCtrl = TextEditingController(text: a?.remark ?? '');
    _icon = a?.icon ?? _genericIcons.first;
    // 编辑已有账户视为「已定图标」，不跟随名称自动变。
    _iconTouched = _isEdit;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _initialCtrl.dispose();
    _remarkCtrl.dispose();
    super.dispose();
  }

  /// 推荐图标：品牌匹配结果在前，通用图标补足。
  List<String> get _suggestions {
    final out = <String>[
      for (final b in suggestBrandIcons(_nameCtrl.text)) b.ref,
    ];
    for (final g in _genericIcons) {
      if (out.length >= 9) break;
      if (!out.contains(g)) out.add(g);
    }
    return out;
  }

  /// 名称模糊匹配到的品牌（用于「已按名称匹配」提示）。
  BrandIcon? get _matchedBrand => brandIconOf(_icon);

  void _onNameChanged(String value) {
    if (_iconTouched) {
      setState(() {}); // 仅刷新推荐区
      return;
    }
    final hits = suggestBrandIcons(value);
    setState(() {
      if (hits.isNotEmpty) {
        _icon = hits.first.ref;
      } else if (value.trim().isEmpty) {
        _icon = _genericIcons.first;
      }
    });
  }

  Future<void> _pickIcon() async {
    final picked = await showBrandIconPicker(
      context,
      selected: _icon,
      initialQuery: _nameCtrl.text,
    );
    if (!mounted || picked == null) return;
    setState(() {
      _icon = picked.isEmpty ? _genericIcons.first : picked;
      _iconTouched = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final matched = _matchedBrand;

    return buildXpScaffold(
      appBar: AppBar(
        title: Text(_isEdit ? '编辑账户' : '新建账户'),
        actions: [
          TextButton(
            onPressed: _saving ? null : _save,
            child: Text(
              _saving ? '保存中…' : (_isEdit ? '保存' : '创建'),
              style: TextStyle(
                color: scheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: XpSpacing.s),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          XpSpacing.l,
          XpSpacing.l,
          XpSpacing.l,
          XpSpacing.xl,
        ),
        children: [
          // ---- 身份：图标 + 名称 ----
          XpCard(
            padding: const EdgeInsets.all(XpSpacing.l),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    _IconAvatar(
                      icon: _icon,
                      onTap: _pickIcon,
                    ),
                    const SizedBox(width: XpSpacing.l),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '账户名称',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: XpSpacing.xs),
                          TextField(
                            controller: _nameCtrl,
                            autofocus: !_isEdit,
                            onChanged: _onNameChanged,
                            textInputAction: TextInputAction.done,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                            decoration: InputDecoration(
                              isDense: true,
                              hintText: '如 支付宝、招商银行',
                              hintStyle: theme.textTheme.titleMedium?.copyWith(
                                color: scheme.onSurfaceVariant.withValues(
                                  alpha: 0.6,
                                ),
                                fontWeight: FontWeight.w400,
                              ),
                              border: InputBorder.none,
                              contentPadding: EdgeInsets.zero,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: XpSpacing.m),
                Divider(
                  height: 1,
                  color: scheme.outlineVariant.withValues(alpha: 0.5),
                ),
                const SizedBox(height: XpSpacing.m),
                Row(
                  children: [
                    Text(
                      '图标',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    if (matched != null && !_iconTouched) ...[
                      const SizedBox(width: XpSpacing.s),
                      Text(
                        '已按名称匹配「${matched.label}」',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: scheme.primary,
                        ),
                      ),
                    ],
                    const Spacer(),
                    TextButton(
                      onPressed: _pickIcon,
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: XpSpacing.s,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: const Text('全部图标'),
                    ),
                  ],
                ),
                const SizedBox(height: XpSpacing.s),
                SizedBox(
                  height: 56,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _suggestions.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(width: XpSpacing.s),
                    itemBuilder: (_, i) {
                      final ref = _suggestions[i];
                      return _SuggestionTile(
                        iconRef: ref,
                        selected: ref == _icon,
                        onTap: () => setState(() {
                          _icon = ref;
                          _iconTouched = true;
                        }),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: XpSpacing.l),

          // ---- 分类 / 类型 ----
          XpCard(
            padding: const EdgeInsets.fromLTRB(
              XpSpacing.l,
              XpSpacing.l,
              XpSpacing.l,
              XpSpacing.l,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '账户分类',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: XpSpacing.s),
                XpSlidingSegmented<AccountCategory>(
                  items: [
                    for (final c in AccountCategory.values)
                      XpSegmentedItem(value: c, label: _categoryLabels[c]!),
                  ],
                  selected: _category,
                  onChanged: (v) => setState(() => _category = v),
                ),
                const SizedBox(height: XpSpacing.l),
                Text(
                  '账户类型',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: XpSpacing.s),
                Wrap(
                  spacing: XpSpacing.s,
                  runSpacing: XpSpacing.s,
                  children: [
                    for (final t in AccountType.values)
                      _TypePill(
                        label: _typeLabels[t]!,
                        selected: _type == t,
                        onTap: () => setState(() => _type = t),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: XpSpacing.l),

          // ---- 金额 / 资产口径 ----
          XpCard(
            padding: const EdgeInsets.symmetric(
              horizontal: XpSpacing.l,
              vertical: XpSpacing.s,
            ),
            child: Column(
              children: [
                if (!_isEdit)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: XpSpacing.s,
                    ),
                    child: Row(
                      children: [
                        Text(
                          '初始余额',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(width: XpSpacing.l),
                        Expanded(
                          child: TextField(
                            controller: _initialCtrl,
                            keyboardType:
                                const TextInputType.numberWithOptions(
                                  decimal: true,
                                ),
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(
                                RegExp(r'^\d*\.?\d{0,2}'),
                              ),
                            ],
                            textAlign: TextAlign.right,
                            style: theme.textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w600)
                                .tabular,
                            decoration: const InputDecoration(
                              prefixText: '¥ ',
                              hintText: '0.00',
                              border: InputBorder.none,
                              isDense: true,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                if (!_isEdit) ...[
                  Divider(
                    height: 1,
                    color: scheme.outlineVariant.withValues(alpha: 0.5),
                  ),
                ],
                // fund 账户恒计入总资产（口径对齐 cent-xyx），开关仅对 debt/record 有意义
                if (_category != AccountCategory.fund)
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('计入总资产'),
                    subtitle: const Text('关闭后不计入资产总额，但仍可用于记账'),
                    value: _includeInAssets,
                    onChanged: (v) => setState(() => _includeInAssets = v),
                  ),
                if (_category == AccountCategory.fund)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: XpSpacing.m,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.info_outline,
                          size: 16,
                          color: scheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: XpSpacing.s),
                        Expanded(
                          child: Text(
                            '资金账户始终计入总资产',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: XpSpacing.l),

          // ---- 备注 ----
          XpCard(
            padding: const EdgeInsets.symmetric(
              horizontal: XpSpacing.l,
              vertical: XpSpacing.s,
            ),
            child: TextField(
              controller: _remarkCtrl,
              maxLines: 2,
              minLines: 1,
              decoration: const InputDecoration(
                labelText: '备注（可选）',
                border: InputBorder.none,
              ),
            ),
          ),
          const SizedBox(height: XpSpacing.xl),
        ],
      ),
    );
  }

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    // 1) 必填校验：没填就弹窗提示（不静默失败）
    if (name.isEmpty) {
      await showXpDialog<void>(
        context: context,
        title: '还差一步',
        content: '请先填写账户名称。',
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('知道了'),
          ),
        ],
      );
      return;
    }
    // 2) 填完了先确认一次，避免误触创建
    final ok = await confirmXpDialog(
      context,
      title: _isEdit ? '保存修改？' : '创建这个账户？',
      content: _summaryText(name),
      confirmLabel: _isEdit ? '保存' : '创建',
    );
    if (!ok || !mounted) return;

    final service = ref.read(accountServiceProvider);
    setState(() => _saving = true);
    try {
      if (_isEdit) {
        await service.updateAccount(
          widget.account!.id,
          AccountsCompanion(
            name: Value(name),
            category: Value(_category.name),
            type: Value(_type.name),
            icon: Value(_icon),
            includeInAssets: Value(
              _category == AccountCategory.fund ? true : _includeInAssets,
            ),
            remark: Value(
              _remarkCtrl.text.trim().isEmpty ? null : _remarkCtrl.text.trim(),
            ),
          ),
        );
      } else {
        final initial = parseYuanInput(_initialCtrl.text) ?? 0;
        await service.createAccount(
          name: name,
          category: _category,
          type: _type,
          icon: _icon,
          initialBalance: initial,
          includeInAssets: _category == AccountCategory.fund
              ? true
              : _includeInAssets,
          remark: _remarkCtrl.text.trim().isEmpty
              ? null
              : _remarkCtrl.text.trim(),
        );
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        showXpSnack(context, '保存失败：$e');
      }
    }
  }

  /// 确认弹窗里的账户摘要（名称 · 分类 · 类型 · 初始余额）。
  String _summaryText(String name) {
    final parts = <String>[
      name,
      _categoryLabels[_category]!,
      _typeLabels[_type]!,
    ];
    if (!_isEdit) {
      final initial = parseYuanInput(_initialCtrl.text) ?? 0;
      if (initial != 0) parts.add('初始余额 ¥${formatYuan(initial)}');
    }
    return parts.join(' · ');
  }
}

/// 左上角图标预览（点击换图标）。
class _IconAvatar extends StatelessWidget {
  const _IconAvatar({required this.icon, required this.onTap});

  final String? icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isBrand = brandIconOf(icon) != null;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(XpRadius.s),
      child: Container(
        width: 64,
        height: 64,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isBrand ? null : scheme.primary.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(XpRadius.s),
        ),
        child: AppIcon(
          name: icon,
          size: isBrand ? 56 : 30,
          color: scheme.primary,
        ),
      ),
    );
  }
}

/// 推荐图标格。
class _SuggestionTile extends StatelessWidget {  const _SuggestionTile({
    required this.iconRef,
    required this.selected,
    required this.onTap,
  });

  final String iconRef;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isBrand = brandIconOf(iconRef) != null;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 56,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected
              ? scheme.primary.withValues(alpha: 0.10)
              : scheme.surfaceContainerHighest.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(XpRadius.c),
          border: Border.all(
            color: selected ? scheme.primary : Colors.transparent,
            width: 2,
          ),
        ),
        child: AppIcon(
          name: iconRef,
          size: isBrand ? 40 : 26,
          color: scheme.primary,
        ),
      ),
    );
  }
}

/// 账户类型胶囊：选中态用主题色实底 + 白字，未选中是浅灰底 + 次级文字。
class _TypePill extends StatelessWidget {
  const _TypePill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: XpMotion.micro,
        curve: XpMotion.easeOut,
        padding: const EdgeInsets.symmetric(
          horizontal: XpSpacing.l,
          vertical: XpSpacing.s,
        ),
        decoration: BoxDecoration(
          color: selected ? scheme.primary : scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(XpRadius.pill),
        ),
        child: AnimatedDefaultTextStyle(
          duration: XpMotion.micro,
          curve: XpMotion.easeOut,
          style:
              (Theme.of(context).textTheme.labelLarge ??
                      const TextStyle(fontSize: 14))
                  .copyWith(
                    color: selected ? scheme.onPrimary : scheme.onSurfaceVariant,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  ),
          child: Text(label),
        ),
      ),
    );
  }
}
