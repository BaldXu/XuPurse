import 'package:drift/drift.dart';

import '../../core/constants/enums.dart';
import '../../core/utils/amount.dart';
import '../../core/utils/bill_extra.dart';
import '../../core/utils/ids.dart';
import '../database/app_database.dart';
import 'db_reader.dart';
import 'id_mapping.dart';
import 'category_fuzzy_matcher.dart';
import 'import_models.dart';
import 'qianji_parser.dart';

/// 钱迹 → XuPurse 映射（对齐 cent-xyx qianji/mapper.ts，转账改单条模型）。
///
/// - 金额「元」→ 万分之元；时间为**秒** → ×1000 转毫秒。
/// - 账单幂等 key 用 `billid`（非行 id）。
/// - 分类优先复用 XuPurse 种子分类（[qianjiExpenseCategoryNameToDefaultId] 等），
///   未命中才新建；二级分类按父子身份处理，不能按名称跨父去重。
/// - type=7 债权债务：按资金流向生成借出/收回账单（extra 标记方向），不写 Lends 表。
/// - type=20 退款：转为 refunds 子表记录（原账单金额不变），不生成普通账单。
MappedImport mapQianjiToXuPurse(
  QianjiParsedData data,
  IdMapper idMapper,
  MapperContext ctx,
) {
  final stats = ImportStats();
  final warnings = <String>[];

  // 每个账户最新账单时间（Account.updatedAt 来源；秒→毫秒）
  final latestBillTimeByAccount = <int, int>{};
  for (final bill in data.bills) {
    final accountId =
        asInt(bill['assetid']) ??
        asInt(bill['fromid']) ??
        asInt(bill['targetid']);
    if (accountId == null) continue;
    final t = (asInt(bill['time']) ?? 0) * 1000;
    final cur = latestBillTimeByAccount[accountId] ?? 0;
    if (t > cur) latestBillTimeByAccount[accountId] = t;
  }

  // ---------- 账户 ----------
  final accounts = <AccountsCompanion>[];
  for (final acc in data.accounts) {
    final idNum = asInt(acc['id']);
    if (idNum == null) continue;
    final sourceId = '$idNum';
    final id = idMapper.getOrCreateSync('account', sourceId, genId);
    final isNew = idMapper.wasCreated('account', sourceId);
    final name = asString(acc['name']);
    final type = asInt(acc['type']) ?? 1;
    final category = type == 5 ? AccountCategory.debt : AccountCategory.fund;
    final extra = safeParseJson(acc['extra']);
    final initmoney = asDouble(extra['initmoney']);
    final money = asDouble(acc['money']) ?? 0;
    final now = ctx.now;
    final createTime = _toMillis(asInt(acc['createtime']) ?? 0);
    final lastPayTime = _toMillis(asInt(acc['lastpaytime']) ?? 0);
    final updatedAt = lastPayTime > 0
        ? lastPayTime
        : latestBillTimeByAccount[idNum] ?? now;
    final color = asString(acc['color']);

    accounts.add(
      AccountsCompanion(
        id: Value(id),
        name: Value(name.isEmpty ? '未命名账户' : name),
        category: Value(category.name),
        type: Value(_mapAccountType(acc).name),
        icon: const Value(null),
        color: Value(color.isEmpty ? null : '#$color'),
        initialBalance: Value(yuanToAmount(initmoney ?? money)),
        currentBalance: Value(yuanToAmount(money)),
        currency: Value(
          asString(acc['currency']).isEmpty ? 'CNY' : asString(acc['currency']),
        ),
        // 钱迹 INCOUNT=0 表示该账户不计入总资产（字段缺失时按计入处理）
        includeInAssets: Value((asInt(acc['incount']) ?? 1) != 0),
        creditLimit: const Value(null),
        cardCode: const Value(null),
        statementDate: const Value(null),
        repaymentDate: const Value(null),
        remark: Value(
          asString(acc['remark']).isEmpty ? null : asString(acc['remark']),
        ),
        enabled: Value(true),
        qianjiAssetId: Value(idNum),
        createdAt: Value(createTime > 0 ? createTime : now),
        updatedAt: Value(updatedAt),
      ),
    );
    if (isNew) {
      stats.addCreated('account');
    } else {
      stats.addUpdated('account');
    }
  }

  // ---------- 分类 ----------
  // 钱迹分类是「根 + 二级」两层，且**名称会跨父重复**（例如根「三餐」与
  // 「旅行」下的「三餐」同名；「交通」「购物」也各有一个根和一个二级）。
  // 因此：
  // - 根分类仍按名称挂靠种子分类（沿用既定的一木体系策略）；
  // - 二级分类只在本层顶父分类下找同名种子/已有子分类，找不到就按钱迹
  //   父子关系新建，不能按名称跨父挂接；
  // - 应用界面只认两层，子分类新建时一律挂到父分类的顶层分类（父分类
  //   若映射到种子二级如「工资/外快」，其子分类挂到「收入」根下）。
  final categories = <CategoriesCompanion>[];
  final existingCategoryById = {for (final c in ctx.categories) c.id: c};
  // 钱迹分类 id → XuPurse 分类 id（含复用种子分类），账单归类唯一来源
  final targetCategoryIdByQianjiId = <int, String>{};
  // XuPurse 分类 id → 所属一级分类 id
  final topLevelIdByTargetId = <String, String>{};

  String topLevelOfTarget(String targetId) {
    final cached = topLevelIdByTargetId[targetId];
    if (cached != null) return cached;
    var current = existingCategoryById[targetId];
    if (current == null) {
      topLevelIdByTargetId[targetId] = targetId;
      return targetId;
    }
    final seen = <String>{targetId};
    while (current!.parentId != null && seen.add(current.parentId!)) {
      final parent = existingCategoryById[current.parentId];
      if (parent == null) break;
      current = parent;
    }
    final top = current.id;
    topLevelIdByTargetId[targetId] = top;
    return top;
  }

  String addNewCategory({
    required int idNum,
    required String name,
    required bool isIncome,
    required int sort,
    required String? parentId,
  }) {
    final id = idMapper.getOrCreateSync('category', '$idNum', genId);
    categories.add(
      CategoriesCompanion(
        id: Value(id),
        type: Value(isIncome ? BillType.income.name : BillType.expense.name),
        name: Value(name.isEmpty ? '未命名分类' : name),
        icon: const Value(null),
        color: Value(_mapCategoryColor(name)),
        parentId: Value(parentId),
        customName: Value(true),
        defaultSelect: const Value(false),
        sort: Value(sort),
        seedKey: const Value(null),
        createdAt: Value(ctx.now),
        updatedAt: Value(ctx.now),
      ),
    );
    if (idMapper.wasCreated('category', '$idNum')) {
      stats.addCreated('category');
    } else {
      stats.addUpdated('category');
    }
    return id;
  }

  // 父分类必须先于子分类处理（按 LEVEL/父子关系排序）。
  final orderedCategories = [...data.categories]
    ..sort((a, b) {
      int rank(Map<String, Object?> c) {
        final parent = asInt(c['parentid']) ?? -1;
        if (parent <= 0) return 0;
        final level = asInt(c['level']) ?? 0;
        return level > 0 ? level : 1;
      }

      return rank(a).compareTo(rank(b));
    });

  for (final cat in orderedCategories) {
    final idNum = asInt(cat['id']);
    if (idNum == null) continue;
    final catType = asInt(cat['type']) ?? 0;
    final isIncome = catType == 1;
    final name = asString(cat['name']);
    final matchName = name.trim();
    final parentNum = asInt(cat['parentid']) ?? -1;
    final parentTargetId = parentNum > 0
        ? targetCategoryIdByQianjiId[parentNum]
        : null;
    final topParentId = parentTargetId == null
        ? null
        : topLevelOfTarget(parentTargetId);

    String id;
    if (topParentId == null) {
      // 根分类（或父分类缺失的孤儿）：按名称挂靠种子分类，否则新建顶级。
      final seedKey = _resolveDefaultCategoryKey(matchName, isIncome);
      final seedCategory = seedKey == null
          ? null
          : ctx.categoryBySeedKey(seedKey);
      if (seedCategory != null) {
        idMapper.register('category', '$idNum', seedCategory.id);
        stats.addUpdated('category');
        id = seedCategory.id;
        topLevelIdByTargetId[seedCategory.id] = topLevelOfTarget(
          seedCategory.id,
        );
      } else {
        id = addNewCategory(
          idNum: idNum,
          name: name,
          isIncome: isIncome,
          sort: asInt(cat['sort']) ?? 0,
          parentId: null,
        );
        topLevelIdByTargetId[id] = id;
      }
    } else {
      // 二级分类：只在同一顶层父分类下按名称找种子/现有子分类。
      Category? match;
      final wantType = isIncome ? BillType.income.name : BillType.expense.name;
      for (final c in ctx.categories) {
        if (c.parentId == topParentId &&
            c.type == wantType &&
            c.name.trim() == matchName) {
          match = c;
          break;
        }
      }
      if (match != null) {
        idMapper.register('category', '$idNum', match.id);
        stats.addUpdated('category');
        id = match.id;
        topLevelIdByTargetId[match.id] = topParentId;
      } else {
        id = addNewCategory(
          idNum: idNum,
          name: name,
          isIncome: isIncome,
          sort: asInt(cat['sort']) ?? 0,
          parentId: topParentId,
        );
        topLevelIdByTargetId[id] = topParentId;
      }
    }
    targetCategoryIdByQianjiId[idNum] = id;
  }

  // ---------- 账单 ----------
  final bills = <BillsCompanion>[];
  final billTagIds = <String, List<String>>{};
  // 钱迹 TYPE=20 是退款侧独立账单，映射到 refunds 子表而不是 bills
  final refunds = <RefundsCompanion>[];
  final refundBills = <Map<String, Object?>>[];
  final transferCatId =
      ctx.fallbackCategoryId(BillType.transfer, ['transfer']) ?? '';
  final lendCatId =
      ctx.fallbackCategoryId(BillType.expense, ['loan-out']) ?? '';
  final collectCatId =
      ctx.fallbackCategoryId(BillType.income, ['other-income', 'yimu-901']) ??
      '';

  String resolveCategoryId(Map<String, Object?> qianjiBill, BillType type) {
    final categoryId = asInt(qianjiBill['categoryid']) ?? 0;
    if (categoryId <= 0) return _fallbackCategory(ctx, type);
    // 直接取分类映射阶段的最终 id（唯一来源），不再按名称二次挂种子，
    // 否则「旅行→交通」这类同名二级分类会被重新解析到根「交通」。
    return targetCategoryIdByQianjiId[categoryId] ??
        idMapper.find('category', '$categoryId') ??
        _fallbackCategory(ctx, type);
  }

  // 钱迹允许不选账户记账（ASSETID=-1）；这些账单账户为空但不应丢失
  var billsWithoutAccount = 0;

  for (final qianjiBill in data.bills) {
    // billid 是 19 位毫秒级 ID（epochMs*1e6+随机），超过 JS 安全整数；
    // Web 端 sqlite3 WASM 以 BigInt 返回，必须按原始文本做幂等 key，
    // 不能走 asInt 再拼字符串（会丢低位，极端情况下撞 key）。
    final billId = asIdString(qianjiBill['billid']);
    if (billId.isEmpty || billId == '0') continue;
    final type = asInt(qianjiBill['type']) ?? 0;
    if (type == 20) {
      // 退款侧记录要在所有原单映射建立之后再处理（见下方退款段）。
      refundBills.add(qianjiBill);
      continue;
    }
    final sourceId = billId;
    final billExists = idMapper.find('bill', sourceId) != null;
    final id = idMapper.getOrCreateSync('bill', sourceId, genId);
    final isNew = !billExists;
    // 原生端保持历史 extra 形状（int）；Web 端超大整数转 int 会变形，
    // 此时落字符串，避免 jsonEncode 拿到 BigInt 直接抛错。
    final billIdValue = int.tryParse(billId);
    final sharedExtra = <String, Object?>{
      'qianjiBillId': billIdValue != null && '$billIdValue' == billId
          ? billIdValue
          : billId,
    };

    switch (type) {
      case 0: // 支出
        final accountId = idMapper.find(
          'account',
          '${asInt(qianjiBill['assetid']) ?? -1}',
        );
        if (accountId == null) billsWithoutAccount++;
        bills.add(
          _buildBill(
            id: id,
            type: BillType.expense,
            categoryId: resolveCategoryId(qianjiBill, BillType.expense),
            amount: _billBaseAmount(qianjiBill),
            accountId: accountId,
            time: _billTimeMs(qianjiBill, ctx.now),
            comment: _billComment(qianjiBill),
            currency: _parseBillCurrency(qianjiBill),
            extra: BillExtra(isQianji: true, other: sharedExtra).encode(),
          ),
        );
        break;
      case 1: // 收入
        final accountId = idMapper.find(
          'account',
          '${asInt(qianjiBill['assetid']) ?? -1}',
        );
        if (accountId == null) billsWithoutAccount++;
        bills.add(
          _buildBill(
            id: id,
            type: BillType.income,
            categoryId: resolveCategoryId(qianjiBill, BillType.income),
            amount: _billBaseAmount(qianjiBill),
            accountId: accountId,
            time: _billTimeMs(qianjiBill, ctx.now),
            comment: _billComment(qianjiBill),
            currency: _parseBillCurrency(qianjiBill),
            extra: BillExtra(isQianji: true, other: sharedExtra).encode(),
          ),
        );
        break;
      case 2: // 转账（单条模型）
        final fromAccountId = idMapper.find(
          'account',
          '${asInt(qianjiBill['fromid']) ?? -1}',
        );
        final toAccountId = idMapper.find(
          'account',
          '${asInt(qianjiBill['targetid']) ?? -1}',
        );
        if (fromAccountId == null || toAccountId == null) {
          warnings.add('转账账单 $billId 账户缺失，已跳过');
          stats.addCreated('skipped');
          continue;
        }
        bills.add(
          _buildBill(
            id: id,
            type: BillType.transfer,
            categoryId: transferCatId,
            amount: _billBaseAmount(qianjiBill),
            accountId: fromAccountId,
            incomeAccountId: toAccountId,
            time: _billTimeMs(qianjiBill, ctx.now),
            comment: _billComment(qianjiBill),
            currency: _parseBillCurrency(qianjiBill),
            extra: BillExtra(
              isQianji: true,
              other: {...sharedExtra, 'qianjiTransferDirection': 'out'},
            ).encode(),
          ),
        );
        break;
      case 7: // 债权债务：借出=支出，收回=收入
        final fromAccountId = idMapper.find(
          'account',
          '${asInt(qianjiBill['fromid']) ?? -1}',
        );
        final toAccountId = idMapper.find(
          'account',
          '${asInt(qianjiBill['targetid']) ?? -1}',
        );
        final debtAssetId = asInt(qianjiBill['assetid']);
        if (fromAccountId != null && debtAssetId != null) {
          bills.add(
            _buildBill(
              id: id,
              type: BillType.expense,
              categoryId: lendCatId,
              amount: _billBaseAmount(qianjiBill),
              accountId: fromAccountId,
              time: _billTimeMs(qianjiBill, ctx.now),
              comment: _billComment(qianjiBill),
              currency: _parseBillCurrency(qianjiBill),
              extra: BillExtra(
                isQianji: true,
                other: {
                  ...sharedExtra,
                  'qianjiDebtAccountId': debtAssetId,
                  'qianjiDebtDirection': 'lend',
                },
              ).encode(),
            ),
          );
        } else if (toAccountId != null && debtAssetId != null) {
          bills.add(
            _buildBill(
              id: id,
              type: BillType.income,
              categoryId: collectCatId,
              amount: _billBaseAmount(qianjiBill),
              accountId: toAccountId,
              time: _billTimeMs(qianjiBill, ctx.now),
              comment: _billComment(qianjiBill),
              currency: _parseBillCurrency(qianjiBill),
              extra: BillExtra(
                isQianji: true,
                other: {
                  ...sharedExtra,
                  'qianjiDebtAccountId': debtAssetId,
                  'qianjiDebtDirection': 'collect',
                },
              ).encode(),
            ),
          );
        } else {
          warnings.add('债权债务账单 $billId 账户缺失，已跳过');
          stats.addCreated('skipped');
          continue;
        }
        break;
      default:
        warnings.add('未知账单类型 $type，账单 $billId 已跳过');
        stats.addCreated('skipped');
        continue;
    }

    if (isNew) {
      stats.addCreated('bill');
    } else {
      stats.addUpdated('bill');
    }
  }

  if (billsWithoutAccount > 0) {
    warnings.add('$billsWithoutAccount 条支出/收入账单在钱迹中未指定账户，已按无账户账单导入');
  }

  // ---------- 退款（TYPE=20） ----------
  // 钱迹的退款是独立 TYPE=20 账单：本行 EXTRA.refundsid 是原单 billid
  // （19 位大整数），原单 EXTRA.rfds 反向记录 {退款 billid: 金额}。
  // XuPurse 的模型是 refunds 子表（独立记录、绝不改写原账单 amount，读取时
  // 按净额冲抵），所以这里只落 refunds 表，不把 TYPE=20 当普通账单导入。
  for (final refundBill in refundBills) {
    final refundBillId = asIdString(refundBill['billid']);
    final originalBillSourceId = _rawRefundSourceId(refundBill['extra']);
    final originalBillId = originalBillSourceId == null
        ? null
        : idMapper.find('bill', originalBillSourceId);
    if (originalBillId == null) {
      warnings.add('退款账单 $refundBillId 找不到原账单，已跳过');
      stats.addCreated('skipped');
      continue;
    }
    final id = idMapper.getOrCreateSync('refund', refundBillId, genId);
    final isNew = idMapper.wasCreated('refund', refundBillId);
    final refundTime = _billTimeMs(refundBill, ctx.now);
    final comment = _billComment(refundBill);
    refunds.add(
      RefundsCompanion(
        id: Value(id),
        billId: Value(originalBillId),
        amount: Value(_billBaseAmount(refundBill)),
        time: Value(refundTime),
        comment: Value(comment.isEmpty ? null : comment),
        yimuRefundId: const Value(null),
        createdAt: Value(refundTime),
        updatedAt: Value(ctx.now),
      ),
    );
    if (isNew) {
      stats.addCreated('refund');
    } else {
      stats.addUpdated('refund');
    }
  }

  return MappedImport(
    stats: stats,
    warnings: warnings,
    accounts: accounts,
    categories: categories,
    bills: bills,
    refunds: refunds,
    billTagIds: billTagIds,
  );
}

/// 从钱迹账单 EXTRA 原文精确取 `refundsid`（原单 billid，JSON 大整数）。
///
/// 不能走 `jsonDecode`：Web 端 JSON 数字是 JS double，超过 2^53 会舍入，
/// 导致退款对不上原单。这里直接截取十进制原文（兼容数字与带引号形式）；
/// 缺失或哨兵值（-1/0）返回 null。
String? _rawRefundSourceId(Object? extra) {
  final raw = asString(extra);
  if (raw.isEmpty) return null;
  final match = RegExp(r'"refundsid"\s*:\s*"?(-?\d+)"?').firstMatch(raw);
  if (match == null) return null;
  final value = match.group(1)!;
  if (value == '-1' || value == '0') return null;
  return value;
}

/// 钱迹支出分类名 → XuPurse 种子 key
const qianjiExpenseCategoryNameToDefaultId = <String, String>{
  '三餐': 'food',
  '零食': 'snack',
  '衣服': 'clothing',
  '交通': 'transport',
  '旅行': 'travel',
  '孩子': 'baby-toys',
  '宠物': 'pet-supplies',
  '话费网费': 'phone-broadband',
  '烟酒': 'drinks',
  '学习': 'education',
  '日用品': 'daily-necessities',
  '住房': 'rent-mortgage',
  '美妆': 'beauty-care',
  '医疗': 'medical',
  '发红包': 'hongbao',
  '汽车/加油': 'gas-up',
  '娱乐': 'entertainment',
  '请客送礼': 'relationship',
  '电器数码': 'electronics',
  '运动': 'fitness',
  '水电煤': 'housing',
  '其它': 'other-expenses',
};

/// 钱迹收入分类名 → XuPurse 种子 key
const qianjiIncomeCategoryNameToDefaultId = <String, String>{
  '工资': 'wage',
  '生活费': 'other-income',
  '收红包': 'gift-money',
  '外快': 'part-time',
  '股票基金': 'invest-profit',
  '奖金': 'bonus',
  '报销': 'yimu-901',
  '理财': 'invest-profit',
  '兼职': 'part-time',
  '其它': 'other-income',
};

String? _resolveDefaultCategoryKey(String name, bool isIncome) {
  final map = isIncome
      ? qianjiIncomeCategoryNameToDefaultId
      : qianjiExpenseCategoryNameToDefaultId;
  return map[name] ??
      // 模糊匹配：种名与分类名双向包含（一木体系挂靠）
      CategoryFuzzyMatcher.seedKeyByContain(
        name,
        isIncome ? BillType.income : BillType.expense,
      );
}

String _fallbackCategory(MapperContext ctx, BillType type) =>
    ctx.fallbackCategoryId(
      type,
      type == BillType.income ? ['other-income'] : ['other-expenses'],
    ) ??
    '';

String _billComment(Map<String, Object?> bill) {
  final remark = asString(bill['remark']);
  if (remark.isNotEmpty) return remark;
  final descInfo = asString(bill['descinfo']);
  return descInfo.isEmpty ? '' : descInfo;
}

/// 账单本位币金额。
///
/// 多币种账单的 `MONEY` 是用户输入的外币金额，本位币值在
/// `extra.curr.bv`；单币种账单没有 `curr`，直接取 `MONEY`。
int _billBaseAmount(Map<String, Object?> bill) {
  final curr = safeParseJson(bill['extra'])['curr'];
  if (curr is Map) {
    final bv = asDouble(curr['bv']);
    if (bv != null && bv > 0) return yuanToAmount(bv);
  }
  return yuanToAmount(asDouble(bill['money']) ?? 0);
}

int _billTimeMs(Map<String, Object?> bill, int fallback) {
  final t = asInt(bill['time']) ?? 0;
  return t > 0 ? _toMillis(t) : fallback;
}

/// 钱迹时间戳单位不统一：账单 TIME / 资产 CREATETIME 是秒，LAST_PAY_TIME 是
/// 毫秒（Java 时间戳）。按量级判断，避免把毫秒再 ×1000 变成公元 5 万年。
int _toMillis(int value) {
  if (value <= 0) return 0;
  return value >= 100000000000 ? value : value * 1000;
}

/// 解析钱迹 bill.extra.curr 多币种字段（bs 基础币种 / ss 目标币种 / sv 目标金额）。
({String currencyCode, int currencyAmount, String baseCurrency})?
_parseBillCurrency(Map<String, Object?> bill) {
  final extra = safeParseJson(bill['extra']);
  final curr = extra['curr'];
  if (curr is! Map) return null;
  final bs = curr['bs']?.toString() ?? '';
  final ss = curr['ss']?.toString() ?? '';
  final sv = asDouble(curr['sv']);
  if (bs.isEmpty || ss.isEmpty) return null;
  return (
    currencyCode: ss,
    currencyAmount: yuanToAmount(sv ?? asDouble(bill['money']) ?? 0),
    baseCurrency: bs,
  );
}

AccountType _mapAccountType(Map<String, Object?> account) {
  final name = asString(account['name']);
  final type = asInt(account['type']) ?? 1;
  if (type == 5) {
    if (name.contains('信用') || name.contains('花呗') || name.contains('白条')) {
      return AccountType.credit;
    }
    return AccountType.other;
  }
  switch (asInt(account['stype']) ?? 0) {
    case 13:
      return AccountType.alipay;
    case 14:
      return AccountType.wechat;
    case 12:
      return AccountType.bank;
    case 103:
    case 106:
      return AccountType.investment;
  }
  if (name.contains('支付宝')) return AccountType.alipay;
  if (name.contains('微信')) return AccountType.wechat;
  if (name.contains('现金')) return AccountType.cash;
  if (name.contains('银行')) return AccountType.bank;
  if (name.contains('余额宝') || name.contains('余利宝')) {
    return AccountType.investment;
  }
  return AccountType.other;
}

const _qianjiCategoryColorMap = <String, String>{
  '三餐': '#5470c6',
  '零食': '#91cc75',
  '衣服': '#fac858',
  '交通': '#73c0de',
  '旅行': '#ee6666',
  '孩子': '#ea7ccc',
  '宠物': '#fc8452',
  '话费网费': '#3ba272',
  '烟酒': '#ff0000',
  '学习': '#9a60b4',
  '日用品': '#91cc75',
  '住房': '#73c0de',
  '美妆': '#f472b6',
  '医疗': '#ff0000',
  '发红包': '#ee6666',
  '汽车/加油': '#fac858',
  '娱乐': '#9a60b4',
  '请客送礼': '#ea7ccc',
  '电器数码': '#5470c6',
  '运动': '#3ba272',
  '水电煤': '#fac858',
  '工资': '#fac858',
  '生活费': '#91cc75',
  '收红包': '#ee6666',
  '外快': '#73c0de',
  '股票基金': '#3ba272',
  '其它': '#4d3c77',
};

String _mapCategoryColor(String name) =>
    _qianjiCategoryColorMap[name] ?? '#4d3c77';

BillsCompanion _buildBill({
  required String id,
  required BillType type,
  required String categoryId,
  required int amount,
  required String? accountId,
  String? incomeAccountId,
  required int time,
  required String comment,
  ({String currencyCode, int currencyAmount, String baseCurrency})? currency,
  required String? extra,
}) {
  return BillsCompanion(
    id: Value(id),
    type: Value(type.name),
    categoryId: Value(categoryId),
    amount: Value(amount),
    accountId: Value(accountId),
    incomeAccountId: Value(incomeAccountId),
    time: Value(time),
    comment: Value(comment.isEmpty ? null : comment),
    locationLat: const Value(null),
    locationLng: const Value(null),
    images: const Value(null),
    currencyCode: Value(currency?.currencyCode),
    currencyAmount: Value(currency?.currencyAmount),
    baseCurrency: Value(currency?.baseCurrency),
    extra: Value(extra),
    creatorId: const Value(null),
    createdAt: Value(time),
    updatedAt: Value(time),
  );
}
