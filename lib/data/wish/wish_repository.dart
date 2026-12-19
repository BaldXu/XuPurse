import 'package:drift/drift.dart';

import '../database/app_database.dart';

/// 愿望单数据读取（响应式流）。写入在 [WishService] 的事务里完成。
class WishRepository {
  WishRepository(this._db);

  final AppDatabase _db;

  Stream<List<Wish>> watchWishes() => (_db.select(
    _db.wishes,
  )..orderBy([(t) => OrderingTerm.desc(t.createdAt)])).watch();

  Stream<Wish?> watchWish(String id) => (_db.select(
    _db.wishes,
  )..where((t) => t.id.equals(id))).watchSingleOrNull();

  Future<Wish?> getWish(String id) =>
      (_db.select(_db.wishes)..where((t) => t.id.equals(id))).getSingleOrNull();

  Stream<List<WishSavingRecord>> watchSavings(String wishId) =>
      (_db.select(_db.wishSavings)
            ..where((t) => t.wishId.equals(wishId))
            ..orderBy([
              (t) => OrderingTerm.desc(t.createdAt),
              (t) => OrderingTerm.desc(t.id),
            ]))
          .watch();

  Stream<List<WishPriceRecord>> watchPrices(String wishId) =>
      (_db.select(_db.wishPrices)
            ..where((t) => t.wishId.equals(wishId))
            ..orderBy([
              (t) => OrderingTerm.desc(t.createdAt),
              (t) => OrderingTerm.desc(t.id),
            ]))
          .watch();

  Stream<List<WishMilestone>> watchMilestones(String wishId) => (_db.select(
    _db.wishMilestones,
  )..where((t) => t.wishId.equals(wishId))).watch();

  Stream<List<WishSavingRecord>> watchAllSavings() =>
      _db.select(_db.wishSavings).watch();

  Stream<List<WishPriceRecord>> watchAllPrices() =>
      _db.select(_db.wishPrices).watch();

  Future<List<WishSavingRecord>> listSavings(String wishId) =>
      (_db.select(_db.wishSavings)
            ..where((t) => t.wishId.equals(wishId))
            ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
          .get();

  Future<List<WishPriceRecord>> listPrices(String wishId) =>
      (_db.select(_db.wishPrices)
            ..where((t) => t.wishId.equals(wishId))
            ..orderBy([
              (t) => OrderingTerm.desc(t.createdAt),
              (t) => OrderingTerm.desc(t.id),
            ]))
          .get();

  Future<List<WishMilestone>> listMilestones(String wishId) =>
      (_db.select(_db.wishMilestones)
            ..where((t) => t.wishId.equals(wishId))
            ..orderBy([(t) => OrderingTerm.asc(t.threshold)]))
          .get();

  Future<WishSavingRecord?> getSaving(String id) => (_db.select(
    _db.wishSavings,
  )..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<WishPriceRecord?> getPrice(String id) => (_db.select(
    _db.wishPrices,
  )..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<WishPriceRecord?> latestPriceOf(String wishId) =>
      (_db.select(_db.wishPrices)
            ..where((t) => t.wishId.equals(wishId))
            ..orderBy([
              (t) => OrderingTerm.desc(t.createdAt),
              (t) => OrderingTerm.desc(t.id),
            ])
            ..limit(1))
          .getSingleOrNull();
}
