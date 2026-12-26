import 'package:drift/drift.dart';

import '../../core/constants/enums.dart';
import '../../core/utils/ids.dart';
import '../database/app_database.dart';

/// 分类数据访问（两级树；查询结果按 sort, name 排序）。
class CategoryRepository {
  CategoryRepository(this._db);

  final AppDatabase _db;

  /// 监听全部分类（跨类型，用于账单列表展示分类名/图标）
  Stream<List<Category>> watchAll() =>
      (_db.select(_db.categories)..orderBy([
            (t) => OrderingTerm.asc(t.sort),
            (t) => OrderingTerm.asc(t.name),
          ]))
          .watch();

  /// 监听指定类型的全部分类（含父子，UI 自行组树）
  Stream<List<Category>> watchByType(BillType type) =>
      (_db.select(_db.categories)
            ..where((t) => t.type.equals(type.name))
            ..orderBy([
              (t) => OrderingTerm.asc(t.sort),
              (t) => OrderingTerm.asc(t.name),
            ]))
          .watch();

  Future<List<Category>> getByType(BillType type) =>
      (_db.select(_db.categories)
            ..where((t) => t.type.equals(type.name))
            ..orderBy([
              (t) => OrderingTerm.asc(t.sort),
              (t) => OrderingTerm.asc(t.name),
            ]))
          .get();

  Future<List<Category>> getAll() =>
      (_db.select(_db.categories)..orderBy([
            (t) => OrderingTerm.asc(t.sort),
            (t) => OrderingTerm.asc(t.name),
          ]))
          .get();

  Future<Category?> getById(String id) => (_db.select(
    _db.categories,
  )..where((t) => t.id.equals(id))).getSingleOrNull();

  /// 按种子 key 查找（幂等初始化）。limit(1) 兜住历史脏数据里的重复 seedKey。
  Future<Category?> findBySeedKey(String seedKey) =>
      (_db.select(_db.categories)
            ..where((t) => t.seedKey.equals(seedKey))
            ..limit(1))
          .getSingleOrNull();

  /// 按名称查找指定类型的分类（导入映射）。limit(1)：同名分类可能存在
  /// （用户手动建过 + 导入建过），多行时 getSingleOrNull 会抛 StateError。
  Future<Category?> findByName(BillType type, String name) =>
      (_db.select(_db.categories)
            ..where((t) => t.type.equals(type.name) & t.name.equals(name))
            ..limit(1))
          .getSingleOrNull();

  /// 某类型的默认选中分类（defaultSelect 标记）
  Future<Category?> findDefault(BillType type) =>
      (_db.select(_db.categories)
            ..where(
              (t) => t.type.equals(type.name) & t.defaultSelect.equals(true),
            )
            ..limit(1))
          .getSingleOrNull();

  /// 子分类数量（删除父分类前的校验）
  Future<int> countChildren(String parentId) async {
    final row = await _db
        .customSelect(
          'SELECT COUNT(*) AS c FROM categories WHERE parent_id = ?',
          variables: [Variable(parentId)],
        )
        .getSingle();
    return row.data['c'] as int;
  }

  Future<void> insert(CategoriesCompanion entry) =>
      _db.into(_db.categories).insert(entry);

  Future<void> update(String id, CategoriesCompanion entry) =>
      (_db.update(_db.categories)..where((t) => t.id.equals(id))).write(entry);

  /// 批量改写排序值（列表长按拖动排序用）。单事务，任一条失败整体回滚。
  ///
  /// [sortById] = 分类 id → 新 sort；调用方负责给出同层级内互不重复的序号。
  /// **只写 sort/updated_at，绝不碰 parent_id**——拖动排序不会改变分类层级。
  Future<void> updateSortOrders(Map<String, int> sortById) async {
    if (sortById.isEmpty) return;
    await _db.transaction(() async {
      for (final entry in sortById.entries) {
        await (_db.update(
          _db.categories,
        )..where((t) => t.id.equals(entry.key))).write(
          CategoriesCompanion(
            sort: Value(entry.value),
            updatedAt: Value(nowMs()),
          ),
        );
      }
    });
  }

  Future<void> delete(String id) async {
    await deleteMany([id]);
  }

  /// 批量删除分类（一级分类连同其子分类）并清理月度预算分配。
  Future<void> deleteMany(Iterable<String> ids) async {
    final idList = ids.toSet().toList();
    if (idList.isEmpty) return;
    await _db.transaction(() async {
      // 分类删除后清理月度预算里的分类分配，避免留下悬空引用。
      await (_db.delete(
        _db.budgetAllocations,
      )..where((t) => t.categoryId.isIn(idList))).go();
      await (_db.delete(
        _db.categories,
      )..where((t) => t.id.isIn(idList))).go();
    });
  }
}
