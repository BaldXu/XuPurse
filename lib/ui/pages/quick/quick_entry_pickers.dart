import 'package:flutter/material.dart';

import '../../../data/database/app_database.dart';
import '../../tokens/design_tokens.dart';
import '../../widgets/tag_avatar.dart';
import '../../widgets/xp_param_row.dart';
import '../../widgets/xp_picker_sheet.dart';

/// 快捷记账表单液态展开面板的宽度：占屏宽减 32，限制在 280~360。
double quickPickerWidth(BuildContext context) =>
    (MediaQuery.sizeOf(context).width - 32).clamp(280.0, 360.0);

/// 液态展开选择面板骨架：标题 + 可滚动内容 + 可选底部操作。
///
/// 打开时收起键盘：表单里名称/备注可能处于输入态，键盘占屏会把
/// 液态弹窗顶到屏幕外，先收起更稳。
class QuickPickerShell extends StatefulWidget {
  const QuickPickerShell({
    super.key,
    required this.title,
    required this.child,
    this.footer,
  });

  final String title;
  final Widget child;
  final Widget? footer;

  @override
  State<QuickPickerShell> createState() => _QuickPickerShellState();
}

class _QuickPickerShellState extends State<QuickPickerShell> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      FocusManager.instance.primaryFocus?.unfocus();
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            XpSpacing.l,
            XpSpacing.m,
            XpSpacing.l,
            XpSpacing.s,
          ),
          child: Text(
            widget.title,
            style: Theme.of(
              context,
            ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
        Divider(height: 1, color: scheme.outlineVariant.withValues(alpha: 0.6)),
        Expanded(child: widget.child),
        if (widget.footer != null) widget.footer!,
      ],
    );
  }
}

/// 分类选择内容：一级分类点开展开二级分类，无子分类的一级分类 /
/// 二级分类点击即选中。
class QuickCategoryPopoverContent extends StatelessWidget {
  const QuickCategoryPopoverContent({
    super.key,
    required this.categories,
    required this.selectedId,
    required this.onSelected,
  });

  final List<Category> categories;
  final String? selectedId;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return QuickPickerShell(
      title: '选择分类',
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: XpSpacing.s),
        child: CategoryTreePickerList(
          categories: categories,
          selectedId: selectedId,
          onSelected: (id) {
            if (id != null) onSelected(id);
          },
        ),
      ),
    );
  }
}

/// 账户选择内容。
class QuickAccountPopoverContent extends StatelessWidget {
  const QuickAccountPopoverContent({
    super.key,
    required this.accounts,
    required this.selectedId,
    required this.onSelected,
    this.autoLabel = '默认账户（跟随默认设置）',
  });

  final List<Account> accounts;
  final String? selectedId;
  final ValueChanged<String?> onSelected;
  final String autoLabel;

  @override
  Widget build(BuildContext context) {
    return QuickPickerShell(
      title: '选择账户',
      child: ListView(
        padding: const EdgeInsets.only(bottom: XpSpacing.s),
        children: [
          XpPickerOption(
            leading: const XpAutoAvatar(),
            title: autoLabel,
            subtitle: '记账时自动选择一个账户',
            selected: selectedId == null,
            onTap: () => onSelected(null),
          ),
          const XpParamDivider(),
          for (var i = 0; i < accounts.length; i++) ...[
            if (i > 0) const XpParamDivider(),
            XpPickerOption(
              leading: XpAccountAvatar(account: accounts[i]),
              title: accounts[i].name,
              subtitle: accounts[i].remark,
              trailing: XpAccountBalance(account: accounts[i]),
              selected: accounts[i].id == selectedId,
              onTap: () => onSelected(accounts[i].id),
            ),
          ],
        ],
      ),
    );
  }
}

/// 货币类型选择内容：首项跟随账户币种，其余为受支持币种。
class QuickCurrencyPopoverContent extends StatelessWidget {
  const QuickCurrencyPopoverContent({
    super.key,
    required this.codes,
    required this.accountCurrency,
    required this.selectedCode,
    required this.onSelected,
  });

  final List<String> codes;

  /// 当前账户币种（「跟随账户」意味着这个币种）。
  final String accountCurrency;

  /// 当前项目指定的币种；null = 跟随账户。
  final String? selectedCode;

  /// 回调：null = 跟随账户。
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context) {
    return QuickPickerShell(
      title: '货币类型',
      child: ListView(
        padding: const EdgeInsets.only(bottom: XpSpacing.s),
        children: [
          XpPickerOption(
            leading: XpFlagAvatar(code: accountCurrency),
            title: '跟随账户',
            subtitle: accountCurrency,
            selected: selectedCode == null,
            onTap: () => onSelected(null),
          ),
          for (final code in codes) ...[
            const XpParamDivider(),
            XpPickerOption(
              leading: XpFlagAvatar(code: code),
              title: code,
              subtitle: code == accountCurrency ? '账户币种' : null,
              selected: selectedCode == code,
              onTap: () => onSelected(code),
            ),
          ],
        ],
      ),
    );
  }
}

/// 标签多选内容：本地暂存选中集，点「完成」回传。
class QuickTagPopoverContent extends StatefulWidget {
  const QuickTagPopoverContent({
    super.key,
    required this.tags,
    required this.initialIds,
    required this.onConfirm,
  });

  final List<Tag> tags;
  final Set<String> initialIds;
  final ValueChanged<Set<String>> onConfirm;

  @override
  State<QuickTagPopoverContent> createState() => _QuickTagPopoverContentState();
}

class _QuickTagPopoverContentState extends State<QuickTagPopoverContent> {
  late final Set<String> _selected = {...widget.initialIds};

  @override
  Widget build(BuildContext context) {
    return QuickPickerShell(
      title: '选择标签',
      footer: Padding(
        padding: const EdgeInsets.fromLTRB(
          XpSpacing.l,
          XpSpacing.s,
          XpSpacing.l,
          XpSpacing.m,
        ),
        child: FilledButton(
          onPressed: () => widget.onConfirm({..._selected}),
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(44)),
          child: const Text('完成'),
        ),
      ),
      child: ListView(
        padding: const EdgeInsets.only(bottom: XpSpacing.xs),
        children: [
          for (var i = 0; i < widget.tags.length; i++) ...[
            if (i > 0) const XpParamDivider(),
            XpPickerOption(
              leading: TagAvatar(
                icon: widget.tags[i].icon,
                color: widget.tags[i].color,
                size: 36,
              ),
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
      ),
    );
  }
}
