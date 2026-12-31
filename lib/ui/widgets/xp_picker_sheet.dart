import 'package:flutter/material.dart';

import '../../core/utils/amount.dart';
import '../../core/utils/app_colors.dart';
import '../../data/database/app_database.dart';
import '../../domain/services/currency_service.dart';
import '../tokens/currency_meta.dart';
import '../tokens/design_tokens.dart';
import 'app_icon.dart';
import 'currency_flag.dart';
import 'tag_avatar.dart';
import 'xp_hidden_amount.dart';
import 'xp_param_row.dart';
import 'xp_sheet.dart';

/// 单个选择项高度（上下 12 内边距 + 36 头像 / 两行文字取高）。
const double _optionHeight = 64;

/// 面板标题区高度（标题 + 上下内边距 + 分隔线）。
const double _headerHeight = 46;

/// 面板底部留白。
const double _bottomPad = XpSpacing.l;

/// 底部主操作（如「完成」）区域高度。
const double _actionAreaHeight = 72;

/// 选择面板结果；[value] 为 null 表示「自动」（账户）或「跟随账户」（币种）。
///
/// 用包装类而非裸 null，是为了与「关闭面板 = 未更改」区分开。
class PickerChoice {
  const PickerChoice(this.value);

  final String? value;
}

/// 面板高度：按内容行数估算，避免固定比例下出现大片空白。
double _pickerHeightFactor(
  BuildContext context, {
  required int rows,
  double extra = 0,
}) {
  final screenHeight = MediaQuery.sizeOf(context).height;
  final content = _headerHeight + rows * _optionHeight + _bottomPad + extra;
  return (content / screenHeight).clamp(0.24, 0.85);
}

/// 账户选择面板（二级选择）：点选项即收起并回传所选账户。
///
/// [autoLabel] 非空时首项为「自动」，回传 [PickerChoice] 的 value 为 null。
/// 关闭（点遮罩 / 下拉）返回 null，调用方应视为「未更改」。
Future<PickerChoice?> showAccountPickerSheet({
  required BuildContext context,
  required List<Account> accounts,
  required String? selectedId,
  String title = '选择账户',
  String? autoLabel,
}) {
  return showXpSheet<PickerChoice>(
    context: context,
    heightFactor: _pickerHeightFactor(
      context,
      rows: accounts.length + (autoLabel == null ? 0 : 1),
    ),
    builder: (sheetContext) => _PickerShell(
      title: title,
      children: [
        if (autoLabel != null) ...[
          XpPickerOption(
            leading: const XpAutoAvatar(),
            title: autoLabel,
            subtitle: '记账时自动选择一个账户',
            selected: selectedId == null,
            onTap: () => Navigator.pop(sheetContext, const PickerChoice(null)),
          ),
          const XpParamDivider(),
        ],
        for (var i = 0; i < accounts.length; i++) ...[
          if (i > 0) const XpParamDivider(),
          XpPickerOption(
            leading: XpAccountAvatar(account: accounts[i]),
            title: accounts[i].name,
            subtitle: accounts[i].remark,
            trailing: XpAccountBalance(account: accounts[i]),
            selected: accounts[i].id == selectedId,
            onTap: () =>
                Navigator.pop(sheetContext, PickerChoice(accounts[i].id)),
          ),
        ],
      ],
    ),
  );
}

/// 记账币种选择面板：首项为「跟随账户」，其余为受支持币种。
///
/// 关闭返回 null，调用方应视为「未更改」。
Future<PickerChoice?> showCurrencyPickerSheet({
  required BuildContext context,
  required String accountCurrency,
  required String? currentCode,
}) {
  final codes = CurrencyService.supportedCodes;
  final effective = currentCode ?? accountCurrency;
  return showXpSheet<PickerChoice>(
    context: context,
    heightFactor: _pickerHeightFactor(context, rows: codes.length + 1),
    builder: (sheetContext) => _PickerShell(
      title: '记账币种',
      children: [
        XpPickerOption(
          leading: XpFlagAvatar(code: accountCurrency),
          title: '跟随账户',
          subtitle: accountCurrency,
          selected: currentCode == null,
          onTap: () => Navigator.pop(sheetContext, const PickerChoice(null)),
        ),
        for (final code in codes) ...[
          const XpParamDivider(),
          XpPickerOption(
            leading: XpFlagAvatar(code: code),
            title: code,
            subtitle: code == accountCurrency ? '账户币种' : null,
            selected: effective == code,
            onTap: () => Navigator.pop(sheetContext, PickerChoice(code)),
          ),
        ],
      ],
    ),
  );
}

/// 分类单选面板（快捷记账 / 识图学习默认分类等）。
///
/// 传入的分类含父子关系时按层级展示：只列出**一级分类**，点带子分类的
/// 一级分类是展开/收起二级分类（不直接选中），点无子分类的一级分类或
/// 二级分类才选中并回传。传入的本来就是扁平列表（没有可挂回的父分类）
/// 时退化为平铺单选，行为与旧版一致。
///
/// [allLabel] 非空时首项为「全部」，回传 [PickerChoice] 的 value 为 null；
/// 关闭（点遮罩 / 下拉）返回 null，调用方应视为「未更改」。
Future<PickerChoice?> showCategoryPickerSheet({
  required BuildContext context,
  required List<Category> categories,
  required String? selectedId,
  String title = '选择分类',
  String? allLabel,
}) {
  final byId = {for (final c in categories) c.id: c};
  final hasTree = categories.any(
    (c) => c.parentId != null && byId.containsKey(c.parentId),
  );
  if (!hasTree) {
    final rows = categories.length + (allLabel == null ? 0 : 1);
    return showXpSheet<PickerChoice>(
      context: context,
      heightFactor: _pickerHeightFactor(context, rows: rows),
      builder: (sheetContext) => _PickerShell(
        title: title,
        children: [
          if (allLabel != null) ...[
            XpPickerOption(
              leading: const XpCategoryAvatar(icon: Icons.all_inclusive),
              title: allLabel,
              selected: selectedId == null,
              onTap: () =>
                  Navigator.pop(sheetContext, const PickerChoice(null)),
            ),
            if (categories.isNotEmpty) const XpParamDivider(),
          ],
          for (var i = 0; i < categories.length; i++) ...[
            if (i > 0) const XpParamDivider(),
            XpPickerOption(
              leading: XpCategoryAvatar(category: categories[i]),
              title: categories[i].name,
              subtitle: categories[i].parentId == null
                  ? null
                  : byId[categories[i].parentId]?.name,
              selected: selectedId == categories[i].id,
              onTap: () =>
                  Navigator.pop(sheetContext, PickerChoice(categories[i].id)),
            ),
          ],
        ],
      ),
    );
  }

  // 一级分类：parentId 为空，或父分类不在本次传入范围内（孤立子项也当根）。
  final primaries = categories
      .where((c) => c.parentId == null || !byId.containsKey(c.parentId))
      .toList();
  final childrenOf = <String, List<Category>>{};
  for (final c in categories) {
    final pid = c.parentId;
    if (pid == null || !byId.containsKey(pid)) continue;
    (childrenOf[pid] ??= []).add(c);
  }
  // 初始高度：一级分类行 + 当前选中值所在的一组二级分类（会默认展开）。
  final selected = selectedId == null ? null : byId[selectedId];
  final expandedRows = selected?.parentId == null
      ? 0
      : (childrenOf[selected!.parentId]?.length ?? 0);
  final rows = primaries.length + (allLabel == null ? 0 : 1) + expandedRows;
  return showXpSheet<PickerChoice>(
    context: context,
    heightFactor: _pickerHeightFactor(context, rows: rows),
    builder: (sheetContext) => _PickerShell(
      title: title,
      children: [
        CategoryTreePickerList(
          categories: categories,
          selectedId: selectedId,
          allLabel: allLabel,
          onSelected: (id) => Navigator.pop(sheetContext, PickerChoice(id)),
        ),
      ],
    ),
  );
}

/// 分类两级展开选择列表（不含滚动容器，可放进底部弹窗或液态弹窗）。
///
/// 传入分类含父子关系时：只列一级分类，点带子分类的一级分类展开/收起，
/// 点无子分类的一级分类或二级分类即选中；传入扁平列表时逐项平铺。
class CategoryTreePickerList extends StatefulWidget {
  const CategoryTreePickerList({
    super.key,
    required this.categories,
    required this.selectedId,
    required this.onSelected,
    this.allLabel,
  });

  /// 完整分类列表（只在含父子关系时按树展示）。
  final List<Category> categories;

  /// 当前选中分类 id。
  final String? selectedId;

  /// 选中回调；null 只会来自 [allLabel] 项。
  final ValueChanged<String?> onSelected;

  /// 非空时首项为「全部」，回传 null。
  final String? allLabel;

  @override
  State<CategoryTreePickerList> createState() => _CategoryTreePickerListState();
}

class _CategoryTreePickerListState extends State<CategoryTreePickerList> {
  /// 默认展开当前选中值所属的一级分类，其余折叠。
  late final Set<String> _expanded = _initialExpanded();

  Set<String> _initialExpanded() {
    final selected = widget.selectedId;
    if (selected == null) return <String>{};
    for (final c in widget.categories) {
      if (c.id == selected && c.parentId != null) return {c.parentId!};
    }
    return <String>{};
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final categories = widget.categories;
    final byId = {for (final c in categories) c.id: c};
    final hasTree = categories.any(
      (c) => c.parentId != null && byId.containsKey(c.parentId),
    );
    final roots = hasTree
        ? categories
              .where((c) => c.parentId == null || !byId.containsKey(c.parentId))
              .toList()
        : categories;
    final childrenOf = <String, List<Category>>{};
    if (hasTree) {
      for (final c in categories) {
        final pid = c.parentId;
        if (pid == null || !byId.containsKey(pid)) continue;
        (childrenOf[pid] ??= []).add(c);
      }
    }

    final rows = <Widget>[];
    if (widget.allLabel != null) {
      rows.add(
        XpPickerOption(
          leading: const XpCategoryAvatar(icon: Icons.all_inclusive),
          title: widget.allLabel!,
          selected: widget.selectedId == null,
          onTap: () => widget.onSelected(null),
        ),
      );
      if (roots.isNotEmpty) rows.add(const XpParamDivider());
    }
    for (var i = 0; i < roots.length; i++) {
      final parent = roots[i];
      final subs = childrenOf[parent.id] ?? const <Category>[];
      final expanded = _expanded.contains(parent.id);
      if (i > 0) rows.add(const XpParamDivider());
      rows.add(
        XpPickerOption(
          leading: XpCategoryAvatar(category: parent),
          title: parent.name,
          subtitle: subs.isEmpty ? null : '${subs.length} 个子分类',
          trailing: subs.isEmpty
              ? null
              : AnimatedRotation(
                  turns: expanded ? 0.25 : 0,
                  duration: XpMotion.micro,
                  child: Icon(
                    Icons.chevron_right,
                    size: 22,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
          selected: widget.selectedId == parent.id,
          onTap: () {
            if (subs.isEmpty) {
              widget.onSelected(parent.id);
            } else {
              setState(() {
                if (!_expanded.remove(parent.id)) _expanded.add(parent.id);
              });
            }
          },
        ),
      );
      if (!expanded) continue;
      for (final sub in subs) {
        // 与分类管理页同一套缩进：二级分类在一级分类文字列下再缩进。
        rows.add(
          const Padding(
            padding: EdgeInsets.only(left: 28),
            child: XpParamDivider(),
          ),
        );
        rows.add(
          Padding(
            padding: const EdgeInsets.only(left: 28),
            child: XpPickerOption(
              leading: XpCategoryAvatar(category: sub, radius: 14),
              title: sub.name,
              selected: widget.selectedId == sub.id,
              onTap: () => widget.onSelected(sub.id),
            ),
          ),
        );
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: rows,
    );
  }
}

/// 标签选择面板（多选）：点「完成」回传选中的标签 id 集合。
///
/// 关闭返回 null，调用方应视为「未更改」。
Future<Set<String>?> showTagPickerSheet({
  required BuildContext context,
  required List<Tag> tags,
  required Set<String> selectedIds,
  String title = '选择标签',
}) {
  return showXpSheet<Set<String>>(
    context: context,
    heightFactor: _pickerHeightFactor(
      context,
      rows: tags.length,
      extra: _actionAreaHeight,
    ),
    builder: (_) =>
        _TagPickerBody(title: title, tags: tags, initialIds: selectedIds),
  );
}

/// 选择面板骨架：标题 + 分隔线 + 可滚动选项列表（+ 可选底部操作）。
class _PickerShell extends StatelessWidget {
  const _PickerShell({
    required this.title,
    required this.children,
    this.footer,
  });

  final String title;
  final List<Widget> children;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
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
            title,
            style: Theme.of(
              context,
            ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
        Divider(height: 1, color: xpDividerColor(colorScheme)),
        Flexible(
          child: ListView(
            padding: const EdgeInsets.only(bottom: _bottomPad),
            children: children,
          ),
        ),
        if (footer != null) footer!,
      ],
    );
  }
}

/// 通用选项行：前导 + 标题/副标题 + 尾部值 + 选中勾。
class XpPickerOption extends StatelessWidget {
  const XpPickerOption({
    super.key,
    required this.title,
    required this.selected,
    required this.onTap,
    this.leading,
    this.subtitle,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final hasSubtitle = subtitle != null && subtitle!.isNotEmpty;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: XpSpacing.l,
          vertical: XpSpacing.m,
        ),
        child: Row(
          children: [
            if (leading != null) ...[
              leading!,
              const SizedBox(width: XpSpacing.m),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: textTheme.bodyLarge),
                  if (hasSubtitle)
                    Text(
                      subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: XpSpacing.m),
              trailing!,
            ],
            const SizedBox(width: XpSpacing.s),
            SizedBox(
              width: 20,
              height: 20,
              child: selected
                  ? Icon(Icons.check, size: 20, color: colorScheme.primary)
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}

/// 「自动」项头像（中性色）。
class XpAutoAvatar extends StatelessWidget {
  const XpAutoAvatar({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return CircleAvatar(
      radius: 18,
      backgroundColor: colorScheme.onSurfaceVariant.withValues(alpha: 0.12),
      foregroundColor: colorScheme.onSurfaceVariant,
      child: const AppIcon(icon: Icons.auto_awesome, size: 20),
    );
  }
}

/// 账户头像（按账户色着色）。
class XpAccountAvatar extends StatelessWidget {
  const XpAccountAvatar({super.key, required this.account});

  final Account account;

  @override
  Widget build(BuildContext context) {
    final color = hexToColor(account.color);
    return CircleAvatar(
      radius: 18,
      backgroundColor: color.withValues(alpha: 0.15),
      foregroundColor: color,
      child: AppIcon(name: account.icon, size: 20),
    );
  }
}

/// 账户余额（旗帜 + 按币种着色的 tabular 数字）。
class XpAccountBalance extends StatelessWidget {
  const XpAccountBalance({super.key, required this.account});

  final Account account;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final amountStyle = textTheme.titleSmall
        ?.copyWith(
          fontWeight: FontWeight.w600,
          color: XpCurrencyMetaConfig.colorOf(account.currency),
        )
        .tabular;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CurrencyFlagView(code: account.currency, size: 20),
        const SizedBox(width: XpSpacing.xs),
        XpHiddenAmount(
          amountKey: account.id,
          masked: account.hideAmount,
          style: amountStyle,
          alignment: AlignmentDirectional.centerEnd,
          child: Text(formatYuan(account.currentBalance), style: amountStyle),
        ),
      ],
    );
  }
}

/// 币种旗帜。
class XpFlagAvatar extends StatelessWidget {
  const XpFlagAvatar({super.key, required this.code});

  final String code;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 36,
      child: Center(child: CurrencyFlagView(code: code, size: 24)),
    );
  }
}

/// 标签多选面板主体（本地暂存选中集，点「完成」回传）。
class _TagPickerBody extends StatefulWidget {
  const _TagPickerBody({
    required this.title,
    required this.tags,
    required this.initialIds,
  });

  final String title;
  final List<Tag> tags;
  final Set<String> initialIds;

  @override
  State<_TagPickerBody> createState() => _TagPickerBodyState();
}

class _TagPickerBodyState extends State<_TagPickerBody> {
  late final Set<String> _selected = {...widget.initialIds};

  @override
  Widget build(BuildContext context) {
    return _PickerShell(
      title: widget.title,
      footer: Padding(
        padding: const EdgeInsets.fromLTRB(
          XpSpacing.l,
          XpSpacing.s,
          XpSpacing.l,
          XpSpacing.l,
        ),
        child: FilledButton(
          onPressed: () => Navigator.pop(context, _selected),
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          child: const Text('完成'),
        ),
      ),
      children: [
        for (var i = 0; i < widget.tags.length; i++) ...[
          if (i > 0) const XpParamDivider(),
          XpPickerOption(
            leading: _TagAvatar(tag: widget.tags[i]),
            title: widget.tags[i].name,
            subtitle: widget.tags[i].preferCurrency == null
                ? null
                : '优先币种 ${widget.tags[i].preferCurrency}',
            selected: _selected.contains(widget.tags[i].id),
            onTap: () => setState(() {
              final id = widget.tags[i].id;
              if (!_selected.remove(id)) _selected.add(id);
            }),
          ),
        ],
      ],
    );
  }
}

/// 分类头像（按分类色着色；[category] 为 null 表示「全部」）。
class XpCategoryAvatar extends StatelessWidget {
  const XpCategoryAvatar({
    super.key,
    this.category,
    this.icon,
    this.radius = 18,
  });

  final Category? category;
  final IconData? icon;

  /// 头像半径：一级分类 18，缩进的二级分类 14。
  final double radius;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final color = category == null
        ? colorScheme.primary
        : hexToColor(category!.color);
    return CircleAvatar(
      radius: radius,
      backgroundColor: color.withValues(alpha: 0.15),
      foregroundColor: color,
      child: AppIcon(
        name: category?.icon,
        icon: icon,
        size: radius <= 14 ? 16 : 20,
      ),
    );
  }
}

/// 标签头像（自定义图片优先，否则标签色 + 图标）。
class _TagAvatar extends StatelessWidget {
  const _TagAvatar({required this.tag});

  final Tag tag;

  @override
  Widget build(BuildContext context) {
    return TagAvatar(icon: tag.icon, color: tag.color, size: 36);
  }
}
