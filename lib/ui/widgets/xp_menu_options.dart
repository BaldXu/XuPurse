import 'package:flutter/material.dart';

import '../../core/utils/amount.dart';
import '../../core/utils/app_colors.dart';
import '../../data/database/app_database.dart';
import '../../domain/services/currency_service.dart';
import '../tokens/currency_meta.dart';
import '../tokens/design_tokens.dart';
import 'app_icon.dart';
import 'xp_glass_menu.dart';
import 'xp_hidden_amount.dart';

/// 账户选择菜单项（值 = 账户 id；可选首项 [autoLabel] 的值为 null）。
///
/// 文案/头像/余额沿用原账户选择面板的规格，仅改成 GlassMenu 选项。
List<XpMenuOption<String?>> xpAccountMenuOptions({
  required List<Account> accounts,
  String? autoLabel,
  String? autoSubtitle,
  bool showBalance = true,
}) {
  return [
    if (autoLabel != null)
      XpMenuOption<String?>(
        value: null,
        title: autoLabel,
        subtitle: autoSubtitle,
        leading: const _AutoMenuAvatar(),
      ),
    for (final account in accounts)
      XpMenuOption<String?>(
        value: account.id,
        title: account.name,
        subtitle: _nonEmpty(account.remark),
        leading: _MenuAvatar(
          color: hexToColor(account.color),
          child: AppIcon(name: account.icon, size: 14),
        ),
        trailing: showBalance ? _AccountBalance(account: account) : null,
      ),
  ];
}

/// 币种选择菜单项（值 = 币种代码；null = 跟随账户）。
List<XpMenuOption<String?>> xpCurrencyMenuOptions({
  required String accountCurrency,
  String followLabel = '跟随账户',
}) {
  return [
    XpMenuOption<String?>(
      value: null,
      title: followLabel,
      subtitle: accountCurrency,
      leading: _FlagMenuIcon(code: accountCurrency),
    ),
    for (final code in CurrencyService.supportedCodes)
      XpMenuOption<String?>(
        value: code,
        title: code,
        subtitle: code == accountCurrency ? '账户币种' : null,
        leading: _FlagMenuIcon(code: code),
      ),
  ];
}

String? _nonEmpty(String? text) {
  final trimmed = text?.trim();
  return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
}

/// 24×24 圆形头像（与 GlassMenu 高度测算用的 24 尺寸一致）。
class _MenuAvatar extends StatelessWidget {
  const _MenuAvatar({required this.color, required this.child});

  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 24,
      height: 24,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.15),
          shape: BoxShape.circle,
        ),
        child: Center(
          child: IconTheme(
            data: IconThemeData(color: color),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// 「自动 / 全部」项的中性色头像。
class _AutoMenuAvatar extends StatelessWidget {
  const _AutoMenuAvatar();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return _MenuAvatar(
      color: scheme.onSurfaceVariant,
      child: Icon(Icons.auto_awesome, size: 13, color: scheme.onSurfaceVariant),
    );
  }
}

/// 币种旗帜（24×24 控件，内部居中渲染 emoji 旗帜）。
class _FlagMenuIcon extends StatelessWidget {
  const _FlagMenuIcon({required this.code});

  final String code;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 24,
      height: 24,
      child: Center(
        child: Text(
          XpCurrencyMetaConfig.flagOf(code),
          style: const TextStyle(fontSize: 16, height: 1.1),
        ),
      ),
    );
  }
}

/// 账户尾部余额（旗帜 + 按币种着色的等宽数字，支持金额隐藏）。
class _AccountBalance extends StatelessWidget {
  const _AccountBalance({required this.account});

  final Account account;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final amountStyle = (textTheme.labelMedium ?? const TextStyle(fontSize: 12))
        .copyWith(
          fontWeight: FontWeight.w600,
          color: XpCurrencyMetaConfig.colorOf(account.currency),
        )
        .tabular;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          XpCurrencyMetaConfig.flagOf(account.currency),
          style: textTheme.labelMedium,
        ),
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
