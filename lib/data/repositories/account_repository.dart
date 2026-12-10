import 'package:drift/drift.dart';

import '../../core/utils/ids.dart';
import '../database/app_database.dart';

/// 账户数据访问（纯查询封装，业务约束校验在 Service 层）。
class AccountRepository {
  AccountRepository(this._db);

  final AppDatabase _db;

  /// 监听全部账户（按创建时间排序）
  Stream<List<Account>> watchAll({bool enabledOnly = true}) {
    final query = _db.select(_db.accounts);
    if (enabledOnly) query.where((t) => t.enabled.equals(true));
    query.orderBy([(t) => OrderingTerm.asc(t.createdAt)]);
    return query.watch();
  }

  /// 全部账户列表
  Future<List<Account>> getAll({bool enabledOnly = false}) async {
    final query = _db.select(_db.accounts);
    if (enabledOnly) query.where((t) => t.enabled.equals(true));
    query.orderBy([(t) => OrderingTerm.asc(t.createdAt)]);
    return query.get();
  }

  /// 参与总资产统计的账户（fund 恒计入；debt/record 仅 includeInAssets）
  Future<List<Account>> getAssetAccounts() =>
      (_db.select(_db.accounts)..where(
            (t) =>
                t.enabled.equals(true) &
                (t.category.equals('fund') |
                    ((t.category.isIn(const ['debt', 'record'])) &
                        t.includeInAssets.equals(true))),
          ))
          .get();

  Future<Account?> getById(String id) => (_db.select(
    _db.accounts,
  )..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<List<Account>> getByIds(List<String> ids) =>
      (_db.select(_db.accounts)..where((t) => t.id.isIn(ids))).get();

  /// 按名称查找（导入时同名账户合并）。
  ///
  /// 限 1 行：导入可能产生同名账户，`getSingleOrNull` 在多行时会抛
  /// StateError（整条导入链路随之失败）。
  Future<Account?> findByName(String name) =>
      (_db.select(_db.accounts)
            ..where((t) => t.name.equals(name))
            ..limit(1))
          .getSingleOrNull();

  Future<void> insert(AccountsCompanion entry) =>
      _db.into(_db.accounts).insert(entry);

  Future<void> update(String id, AccountsCompanion entry) =>
      (_db.update(_db.accounts)..where((t) => t.id.equals(id))).write(entry);

  /// 物理删除（是否允许删除由 Service 层校验）
  Future<void> delete(String id) =>
      (_db.delete(_db.accounts)..where((t) => t.id.equals(id))).go();

  /// 余额增量调整：balance = balance + delta（可为负）
  Future<void> addBalance(String id, int delta) => _db.customUpdate(
    'UPDATE accounts SET current_balance = current_balance + ?, '
    'updated_at = ? WHERE id = ?',
    variables: [Variable(delta), Variable(nowMs()), Variable(id)],
    updates: {_db.accounts},
    updateKind: UpdateKind.update,
  );

  /// 余额直接设值（调账场景）
  Future<void> setBalance(String id, int balance) =>
      (_db.update(_db.accounts)..where((t) => t.id.equals(id))).write(
        AccountsCompanion(
          currentBalance: Value(balance),
          updatedAt: Value(nowMs()),
        ),
      );

  /// 总资产 = fund 恒计入 + includeInAssets 的 debt/record 账户余额之和（万分之元）。
  ///
  /// **口径提醒**：这里只做原始余额求和，**不折算汇率**，等价于「全部账户都
  /// 是本位币」。UI 总资产一律用 `totalAssetsProvider`（逐账户 convertAmount）；
  /// 本方法只在单币种场景/测试里用，多币种账本直接拿来展示会算错。
  Future<int> totalAssets() async {
    final row = await _db
        .customSelect(
          'SELECT COALESCE(SUM(current_balance), 0) AS s FROM accounts '
          "WHERE enabled = 1 AND (category = 'fund' OR "
          "(category IN ('debt', 'record') AND include_in_assets = 1))",
        )
        .getSingle();
    return row.data['s'] as int;
  }
}
