/// 自动记账：候选账单 → 正式账单字段的默认值解析。
///
/// 同一条规则被两处共用，避免「动态中心确认」与「结果页确认」入出来的
/// 账户/分类不一致：
/// - `AutoCaptureResultPage`（只读态「确认入账」）
/// - `AutoCaptureController.confirmDraft`（编辑态保存并入账的兜底）
///
/// 只做纯函数式的「从当前账本里挑一个合理默认值」，不写库、不读 prefs
/// （用户偏好由调用方传入），方便单测与复用。
library;

import '../../core/constants/enums.dart';
import '../../data/database/app_database.dart';
import 'auto_capture_models.dart';
import 'auto_capture_payment_method.dart';

abstract final class AutoCaptureDefaults {
  /// 候选类型（expense / income / refund / unknown）→ 账单类型。
  ///
  /// 退款与未知类型不入账（退款需关联原账单），调用方应先拦住。
  static BillType billTypeOf(String type) =>
      type == BillType.income.dbName ? BillType.income : BillType.expense;

  /// 选账户：
  /// 支出：识别出的付款方式 → 用户默认付款账户 → 来源应用平台 → 第一个可用账户；
  /// 收入：用户默认收入账户 → 识别出的收款方式 → 来源应用平台 → 第一个可用账户。
  ///
  /// 「识别出的付款方式」来自页面上的支付方式字段或来源应用本身（见
  /// [AutoCapturePaymentMethod]）。识别到了但当前账本没有同名/同类型账户，
  /// 仍回落到默认账户，不会硬套一个不相关的账户。
  static String? accountId({
    required List<Account> accounts,
    String? sourceApp,
    String? preferredAccountId,
    String? paymentHint,
    bool prioritizePaymentHint = true,
  }) {
    final preferred = _enabledById(accounts, preferredAccountId);
    final hinted = _hintedAccount(accounts, paymentHint);

    if (prioritizePaymentHint && hinted != null) return hinted;
    if (preferred != null) return preferred;
    if (hinted != null) return hinted;

    final targetType = targetOfPackage(sourceApp)?.accountType;
    if (targetType != null) {
      for (final a in accounts) {
        if (a.enabled && a.type == targetType) return a.id;
      }
    }
    for (final a in accounts) {
      if (a.enabled) return a.id;
    }
    return accounts.isEmpty ? null : accounts.first.id;
  }

  /// 按付款方式匹配账户：先匹配账户名（银行/花呗等），再匹配账户类型（支付宝/微信）。
  static String? _hintedAccount(List<Account> accounts, String? hint) {
    if (hint == null || hint.isEmpty) return null;
    for (final a in accounts) {
      if (!a.enabled) continue;
      if (AutoCapturePaymentMethod.matchesAccountName(hint, a.name)) {
        return a.id;
      }
    }
    final type = AutoCapturePaymentMethod.accountTypeOf(hint);
    if (type == null) return null;
    for (final a in accounts) {
      if (a.enabled && a.type == type) return a.id;
    }
    return null;
  }

  /// 选分类：解析器建议分类（按名称精确 → 包含）→ 种子「其他」→ 同类第一个。
  static String? categoryId({
    required List<Category> categories,
    required BillType type,
    String? suggestedName,
  }) {
    final scoped = categories.where((c) => c.type == type.dbName).toList();
    final name = suggestedName?.trim();
    if (name != null && name.isNotEmpty) {
      for (final c in scoped) {
        if (c.name == name) return c.id;
      }
      for (final c in scoped) {
        if (c.name.contains(name) || name.contains(c.name)) return c.id;
      }
    }

    final wanted = type == BillType.income ? 'other-income' : 'other-expenses';
    for (final c in categories) {
      if (c.seedKey == wanted) return c.id;
    }
    for (final c in scoped) {
      return c.id;
    }
    return null;
  }

  static String? _enabledById(List<Account> accounts, String? id) {
    if (id == null) return null;
    for (final a in accounts) {
      if (a.id == id && a.enabled) return id;
    }
    return null;
  }
}
