import 'package:drift/drift.dart';

import '../../core/utils/ids.dart';
import '../database/app_database.dart';

/// 快捷记账数据访问：快捷项目 + 推荐忽略记录（都在账本库，随账本切换）。
class QuickEntryRepository {
  QuickEntryRepository(this._db);

  final AppDatabase _db;

  // ---------- 快捷项目 ----------

  Stream<List<QuickEntry>> watchAll() =>
      (_db.select(_db.quickEntries)..orderBy([
            (t) => OrderingTerm.asc(t.sort),
            (t) => OrderingTerm.asc(t.createdAt),
          ]))
          .watch();

  Future<List<QuickEntry>> getAll() =>
      (_db.select(_db.quickEntries)..orderBy([
            (t) => OrderingTerm.asc(t.sort),
            (t) => OrderingTerm.asc(t.createdAt),
          ]))
          .get();

  Future<QuickEntry?> getById(String id) => (_db.select(
    _db.quickEntries,
  )..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<void> insert(QuickEntriesCompanion entry) =>
      _db.into(_db.quickEntries).insert(entry);

  Future<void> update(String id, QuickEntriesCompanion entry) =>
      (_db.update(
        _db.quickEntries,
      )..where((t) => t.id.equals(id))).write(entry);

  Future<void> delete(String id) =>
      (_db.delete(_db.quickEntries)..where((t) => t.id.equals(id))).go();

  /// 按给定顺序写回 sort（0..n-1），单事务。
  Future<void> reorder(List<String> orderedIds) async {
    final now = nowMs();
    await _db.transaction(() async {
      for (var i = 0; i < orderedIds.length; i++) {
        await (_db.update(
          _db.quickEntries,
        )..where((t) => t.id.equals(orderedIds[i]))).write(
          QuickEntriesCompanion(sort: Value(i), updatedAt: Value(now)),
        );
      }
    });
  }

  Future<int> nextSort() async {
    final rows = await (_db.select(
      _db.quickEntries,
    )..orderBy([(t) => OrderingTerm.desc(t.sort)])..limit(1)).get();
    return rows.isEmpty ? 0 : rows.first.sort + 1;
  }

  // ---------- 推荐忽略记录 ----------

  Stream<List<RecommendationIgnore>> watchIgnores() =>
      _db.select(_db.recommendationIgnores).watch();

  Future<void> ignore(
    String fingerprint,
    String kind, {
    int? at,
  }) => _db
      .into(_db.recommendationIgnores)
      .insertOnConflictUpdate(
        RecommendationIgnoresCompanion.insert(
          fingerprint: fingerprint,
          kind: kind,
          ignoredAt: at ?? nowMs(),
        ),
      );

  Future<void> clearIgnore(String fingerprint) => (_db.delete(
    _db.recommendationIgnores,
  )..where((t) => t.fingerprint.equals(fingerprint))).go();

  // ---------- 推荐分析标记（手动刷新推荐） ----------

  /// 单行记录：id 恒为 'last'。
  static const String lastStateId = 'last';

  Stream<QuickRecommendationState?> watchRecommendationState() =>
      (_db.select(_db.quickRecommendationStates)
            ..where((t) => t.id.equals(lastStateId)))
          .watchSingleOrNull();

  Future<void> saveRecommendationState({
    required int analyzedAt,
    required int billCount,
  }) => _db
      .into(_db.quickRecommendationStates)
      .insertOnConflictUpdate(
        QuickRecommendationStatesCompanion.insert(
          id: lastStateId,
          analyzedAt: analyzedAt,
          billCount: billCount,
        ),
      );
}
