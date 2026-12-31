import 'package:drift/drift.dart';

import '../../core/constants/enums.dart';
import '../../core/utils/bill_extra.dart';
import '../../core/utils/ids.dart';
import '../../data/database/app_database.dart';
import '../../data/repositories/account_repository.dart';
import '../../data/repositories/category_repository.dart';
import '../../data/repositories/quick_entry_repository.dart';
import '../../data/repositories/tag_repository.dart';
import '../quick/quick_types.dart';
import 'bill_service.dart';
import 'currency_service.dart';

/// 快捷记账的业务异常（面向用户的中文原因）。
class QuickEntryException implements Exception {
  const QuickEntryException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// 快捷项目的新建 / 编辑入参。
class QuickEntryInput {
  const QuickEntryInput({
    required this.name,
    this.icon,
    this.type = BillType.expense,
    required this.amountMode,
    this.amount = 0,
    this.categoryId,
    this.accountId,
    this.currency,
    this.tagIds = const [],
    this.comment,
  });

  final String name;
  final String? icon;
  final BillType type;
  final QuickAmountMode amountMode;

  /// 固定金额模式 = 固定额；其余模式 = 最近一次金额（0 = 暂无）。
  final int amount;
  final String? categoryId;
  final String? accountId;

  /// 记账币种（null = 跟随账户币种）。
  final String? currency;
  final List<String> tagIds;
  final String? comment;
}

/// 一次快捷记账解析后的账单参数。
class QuickResolution {
  const QuickResolution({
    required this.type,
    required this.categoryId,
    required this.accountId,
    required this.amount,
    required this.tagIds,
    required this.comment,
    required this.currency,
    required this.accountCurrency,
  });

  final BillType type;
  final String categoryId;
  final String accountId;
  final int amount;
  final List<String> tagIds;
  final String? comment;

  /// 记账币种：项目指定了币种用它，否则跟随账户币种。
  final String currency;

  /// 落账账户的币种（账单实际存入账户的金额口径）。
  final String accountCurrency;
}

/// 快捷记账业务：项目 CRUD + 一键生成账单（含删除引用后的兜底解析）。
///
/// 配置只存 id 引用；分类/账户/标签被删后，在生成账单前做兜底解析，
/// 不会生成引用已删除实体的错误账单。
class QuickEntryService {
  QuickEntryService(
    this._repo,
    this._bills, {
    required AccountRepository accounts,
    required CategoryRepository categories,
    required TagRepository tags,
    Map<String, double>? currencyRates,
    String baseCurrency = 'CNY',
  }) : _accounts = accounts,
       _categories = categories,
       _tags = tags,
       _currencyRates = currencyRates ?? const {'CNY': 1.0},
       _baseCurrency = baseCurrency;

  final QuickEntryRepository _repo;
  final BillService _bills;
  final AccountRepository _accounts;
  final CategoryRepository _categories;
  final TagRepository _tags;

  /// 当前生效汇率表（1 单位币种 = N 本位币）；由 provider 注入。
  final Map<String, double> _currencyRates;

  /// 当前账本本位币。
  final String _baseCurrency;

  // ---------- 项目 CRUD ----------

  Future<String> create(QuickEntryInput input) async {
    _validate(input);
    final id = genId();
    final now = nowMs();
    final sort = await _repo.nextSort();
    await _repo.insert(
      QuickEntriesCompanion.insert(
        id: id,
        name: input.name.trim(),
        type: input.type.name,
        amountMode: input.amountMode.value,
        icon: Value(input.icon),
        amount: Value(input.amount < 0 ? 0 : input.amount),
        categoryId: Value(input.categoryId),
        accountId: Value(input.accountId),
        currency: Value(_cleanCurrency(input.currency)),
        tagIds: Value(encodeQuickTagIds(input.tagIds)),
        comment: Value(_cleanComment(input.comment)),
        sort: Value(sort),
        createdAt: now,
        updatedAt: now,
      ),
    );
    return id;
  }

  Future<void> update(String id, QuickEntryInput input) async {
    _validate(input);
    await _repo.update(
      id,
      QuickEntriesCompanion(
        name: Value(input.name.trim()),
        icon: Value(input.icon),
        type: Value(input.type.name),
        amountMode: Value(input.amountMode.value),
        amount: Value(input.amount < 0 ? 0 : input.amount),
        categoryId: Value(input.categoryId),
        accountId: Value(input.accountId),
        currency: Value(_cleanCurrency(input.currency)),
        tagIds: Value(encodeQuickTagIds(input.tagIds)),
        comment: Value(_cleanComment(input.comment)),
        updatedAt: Value(nowMs()),
      ),
    );
  }

  /// 删除快捷项目：只删项目本身，历史账单不受影响。
  Future<void> delete(String id) => _repo.delete(id);

  Future<void> reorder(List<String> orderedIds) => _repo.reorder(orderedIds);

  // ---------- 一键记账 ----------

  /// 解析快捷项目 → 账单参数；分类/账户/标签被删时自动兜底或给出明确原因。
  Future<QuickResolution> resolve(
    QuickEntry entry, {
    int? amountOverride,
    String? defaultAccountId,
  }) async {
    final type = BillType.values.firstWhere(
      (t) => t.name == entry.type,
      orElse: () => BillType.expense,
    );
    if (type == BillType.transfer) {
      throw const QuickEntryException('快捷记账暂不支持转账');
    }
    final mode = QuickAmountMode.parse(entry.amountMode);
    final amount = mode == QuickAmountMode.fixed
        ? entry.amount
        : (amountOverride ?? entry.amount);
    if (amount <= 0) {
      throw const QuickEntryException('金额无效，请先编辑快捷项目设置金额');
    }

    final categories = await _categories.getAll();
    Category? category;
    for (final c in categories) {
      if (c.id == entry.categoryId && c.type == type.name) {
        category = c;
        break;
      }
    }
    category ??= _fallbackCategory(categories, type);
    if (category == null) {
      throw const QuickEntryException('没有可用分类，请先添加分类');
    }

    final accounts = await _accounts.getAll(enabledOnly: true);
    Account? account;
    for (final a in accounts) {
      if (a.id == entry.accountId) {
        account = a;
        break;
      }
    }
    if (account == null && defaultAccountId != null) {
      for (final a in accounts) {
        if (a.id == defaultAccountId) {
          account = a;
          break;
        }
      }
    }
    account ??= accounts.isEmpty ? null : accounts.first;
    if (account == null) {
      throw const QuickEntryException('还没有可用账户，请先添加账户');
    }

    final tagRows = await _tags.getAll();
    final validTagIds = {for (final t in tagRows) t.id};
    final tagIds = [
      for (final id in decodeQuickTagIds(entry.tagIds))
        if (validTagIds.contains(id)) id,
    ];

    return QuickResolution(
      type: type,
      categoryId: category.id,
      accountId: account.id,
      amount: amount,
      tagIds: tagIds,
      // 备注留空时用项目名称兜底（与编辑页提示一致）。
      comment: _cleanComment(entry.comment) ?? _cleanComment(entry.name),
      currency: _cleanCurrency(entry.currency) ?? account.currency,
      accountCurrency: account.currency,
    );
  }

  /// 生成账单；可变金额模式顺带记住本次金额，供下次默认带入。
  Future<QuickBookResult> book(
    QuickEntry entry, {
    int? amountOverride,
    String? defaultAccountId,
  }) async {
    final resolution = await resolve(
      entry,
      amountOverride: amountOverride,
      defaultAccountId: defaultAccountId,
    );
    // 记账币种与账户币种不同：金额按当时汇率折算进账户币种，
    // 同时把原始币种与原始金额记到账单上（与记账页同一口径）。
    var settledAmount = resolution.amount;
    String? currencyCode;
    int? currencyAmount;
    if (resolution.currency != resolution.accountCurrency) {
      currencyCode = resolution.currency;
      currencyAmount = resolution.amount;
      settledAmount = convertAmount(
        resolution.amount,
        resolution.currency,
        resolution.accountCurrency,
        _currencyRates,
      );
    }
    final billId = await _bills.addBill(
      type: resolution.type,
      categoryId: resolution.categoryId,
      amount: settledAmount,
      accountId: resolution.accountId,
      time: DateTime.now().millisecondsSinceEpoch,
      comment: resolution.comment,
      tagIds: resolution.tagIds,
      extra: BillExtra(other: {'quickEntryId': entry.id}),
      currencyCode: currencyCode,
      currencyAmount: currencyAmount,
      baseCurrency: currencyCode == null ? null : _baseCurrency,
    );
    if (QuickAmountMode.parse(entry.amountMode) != QuickAmountMode.fixed &&
        entry.amount != resolution.amount) {
      try {
        await _repo.update(
          entry.id,
          QuickEntriesCompanion(
            amount: Value(resolution.amount),
            updatedAt: Value(nowMs()),
          ),
        );
      } catch (_) {
        // 记住上次金额只是锦上添花：失败不影响已经落库的账单。
      }
    }
    return QuickBookResult(
      billId: billId,
      amount: settledAmount,
      entryName: entry.name,
    );
  }

  // ---------- 私有 ----------

  void _validate(QuickEntryInput input) {
    if (input.name.trim().isEmpty) {
      throw const QuickEntryException('请输入项目名称');
    }
    if (input.type == BillType.transfer) {
      throw const QuickEntryException('快捷记账暂不支持转账');
    }
    if (input.amountMode == QuickAmountMode.fixed && input.amount <= 0) {
      throw const QuickEntryException('请输入固定金额');
    }
    if (input.categoryId == null || input.categoryId!.isEmpty) {
      throw const QuickEntryException('请选择分类');
    }
    if (input.amount < 0) {
      throw const QuickEntryException('金额不能为负');
    }
  }

  Category? _fallbackCategory(List<Category> categories, BillType type) {
    final sameType = categories.where((c) => c.type == type.name).toList()
      ..sort((a, b) => a.sort.compareTo(b.sort));
    if (sameType.isEmpty) return null;
    for (final c in sameType) {
      if (c.name.contains('其他')) return c;
    }
    return sameType.first;
  }

  String? _cleanComment(String? raw) {
    final text = raw?.trim();
    return (text == null || text.isEmpty) ? null : text;
  }

  String? _cleanCurrency(String? raw) {
    final text = raw?.trim().toUpperCase();
    return (text == null || text.isEmpty) ? null : text;
  }
}

/// 快捷记账结果（用于轻量反馈 + 撤销）。
class QuickBookResult {
  const QuickBookResult({
    required this.billId,
    required this.amount,
    required this.entryName,
  });

  final String billId;
  final int amount;
  final String entryName;
}
