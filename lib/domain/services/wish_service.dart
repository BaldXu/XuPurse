import 'dart:convert';
import 'dart:math' as math;

import 'package:drift/drift.dart';

import '../../core/errors.dart';
import '../../core/utils/ids.dart';
import '../../data/database/app_database.dart';
import '../../data/database/database_manager.dart';
import '../../data/wish/wish_image_service.dart';
import '../../data/wish/wish_repository.dart';
import '../wish/wish_models.dart';

/// 愿望单业务：预算/价格/实现/归档的事务边界与派生数据同步。
///
/// 关键规则：
/// - 储蓄、价格、愿望之间不写冗余金额；已攒金额、当前价、史低全部实时聚合；
/// - 储蓄与账单/账户余额完全隔离，不自动生成账单，也不改任何余额；
/// - 标记实现由用户主动触发，生成不可变报告快照；
/// - 图片文件先写后改库，旧文件只在数据库成功后删除，避免误删仍被引用的图片。
class WishService {
  WishService(
    this._db, {
    WishRepository? repo,
    WishImageService images = const WishImageService(),
    DatabaseManager? manager,
  }) : _repo = repo ?? WishRepository(_db),
       _images = images,
       _manager = manager;

  final AppDatabase _db;
  final WishRepository _repo;
  final WishImageService _images;

  /// 用于检查其他账本是否仍引用同一张图片（追加恢复可能产生跨账本共享引用）。
  final DatabaseManager? _manager;

  static const _milestones = [25, 50, 75];

  // ── 基础校验 ──────────────────────────────────────────────────────────

  String _title(String value) {
    final text = value.trim();
    if (text.isEmpty) throw const ValidationException('愿望名称不能为空');
    if (text.length > 80) {
      throw const ValidationException('愿望名称不要超过 80 个字');
    }
    return text;
  }

  int _price(int value) {
    if (value <= 0) throw const ValidationException('价格必须大于 0');
    return value;
  }

  int _amount(int value) {
    if (value <= 0) throw const ValidationException('储蓄金额必须大于 0');
    return value;
  }

  String? _clean(String? value) {
    final text = value?.trim();
    return text == null || text.isEmpty ? null : text;
  }

  Future<Wish> _wish(String id) async {
    final wish = await _repo.getWish(id);
    if (wish == null) throw const NotFoundException('愿望已不存在');
    return wish;
  }

  void _requireActive(Wish wish) {
    if (wish.status != WishStatus.active) {
      throw const ValidationException('这个愿望已经归档或实现，不能再修改记录');
    }
  }

  Future<void> _validateLink(String? billId, {String? excludeSavingId}) async {
    if (billId == null) return;
    final bill = await (_db.select(
      _db.bills,
    )..where((t) => t.id.equals(billId))).getSingleOrNull();
    if (bill == null) throw const NotFoundException('关联的交易已不存在');
    final rows = await (_db.select(
      _db.wishSavings,
    )..where((t) => t.linkedBillId.equals(billId))).get();
    if (rows.any((r) => r.id != excludeSavingId)) {
      throw const ValidationException('这笔交易已经关联过一条储蓄记录，不能重复计入');
    }
  }

  // ── 聚合与进度 ────────────────────────────────────────────────────────

  Future<({int saved, int? price})> _stateOf(String wishId) async {
    final savings = await _repo.listSavings(wishId);
    final prices = await _repo.listPrices(wishId);
    var saved = 0;
    for (final s in savings) {
      saved += s.amount;
    }
    return (saved: saved, price: prices.isEmpty ? null : prices.first.price);
  }

  double _progress(int saved, int? price) {
    if (price == null || price <= 0) return 0;
    return (saved / price).clamp(0.0, 1.0);
  }

  bool _reached(int saved, int? price, int threshold) =>
      price != null && price > 0 && saved * 100 >= price * threshold;

  /// 记录第一次达到 25/50/75 的时间，返回本次新增的阶段。
  Future<List<int>> _syncMilestones(String wishId) async {
    final state = await _stateOf(wishId);
    final existing = {
      for (final m in await _repo.listMilestones(wishId)) m.threshold,
    };
    final added = <int>[];
    for (final threshold in _milestones) {
      if (existing.contains(threshold)) continue;
      if (!_reached(state.saved, state.price, threshold)) continue;
      await _db
          .into(_db.wishMilestones)
          .insert(
            WishMilestonesCompanion.insert(
              wishId: wishId,
              threshold: threshold,
              reachedAt: nowMs(),
            ),
            mode: InsertMode.insertOrIgnore,
          );
      added.add(threshold);
    }
    return added;
  }

  WishProgressChange _change({
    required int previousSaved,
    required int? previousPrice,
    required int currentSaved,
    required int? currentPrice,
    required List<int> newlyReached,
  }) {
    final before = _progress(previousSaved, previousPrice);
    final after = _progress(currentSaved, currentPrice);
    return WishProgressChange(
      previousProgress: before,
      currentProgress: after,
      newlyReached: newlyReached,
      crossedTarget: before < 1 && after >= 1,
    );
  }

  Future<void> _touchWish(String wishId, int at) async {
    await (_db.update(_db.wishes)..where((t) => t.id.equals(wishId))).write(
      WishesCompanion(updatedAt: Value(at)),
    );
  }

  // ── 愿望本身 ──────────────────────────────────────────────────────────

  Future<String> createWish({
    required String title,
    required int price,
    String? note,
    String currencyCode = 'CNY',
    Uint8List? imageBytes,
  }) async {
    final cleanTitle = _title(title);
    final cleanPrice = _price(price);
    final cleanNote = _clean(note);
    final code = currencyCode.trim().toUpperCase();
    final cleanCurrency = code.isEmpty ? 'CNY' : code;
    String? imagePath;
    if (imageBytes != null && imageBytes.isNotEmpty) {
      imagePath = await _images.savePicked(imageBytes);
      if (imagePath == null) {
        throw const ValidationException('图片保存失败，请检查存储空间后重试');
      }
    }
    final id = genId();
    final now = nowMs();
    try {
      await _db.transaction(() async {
        await _db
            .into(_db.wishes)
            .insert(
              WishesCompanion.insert(
                id: id,
                title: cleanTitle,
                imagePath: Value(imagePath),
                note: Value(cleanNote),
                currencyCode: Value(cleanCurrency),
                createdAt: now,
                updatedAt: now,
              ),
            );
        await _db
            .into(_db.wishPrices)
            .insert(
              WishPricesCompanion.insert(
                id: genId(),
                wishId: id,
                price: cleanPrice,
                createdAt: now,
              ),
            );
      });
      return id;
    } catch (_) {
      // 库没写成功：清掉刚保存的图片，数据库里不会留下孤儿引用。
      await _images.delete(imagePath);
      rethrow;
    }
  }

  /// 编辑愿望标题/备注/图片。价格变更必须走 [addPrice]，保证历史不被覆盖。
  Future<void> updateWish(
    String id, {
    required String title,
    String? note,
    Uint8List? imageBytes,
    bool removeImage = false,
  }) async {
    final wish = await _wish(id);
    if (wish.status == WishStatus.completed) {
      throw const ValidationException('已实现的愿望保留为纪念，不再编辑');
    }
    final cleanTitle = _title(title);
    final cleanNote = _clean(note);
    final replacing = imageBytes != null && imageBytes.isNotEmpty;
    String? newPath;
    if (replacing) {
      newPath = await _images.savePicked(imageBytes);
      if (newPath == null) {
        throw const ValidationException('图片保存失败，请检查存储空间后重试');
      }
    }
    final targetImage = replacing
        ? newPath
        : (removeImage ? null : wish.imagePath);
    try {
      await (_db.update(_db.wishes)..where((t) => t.id.equals(id))).write(
        WishesCompanion(
          title: Value(cleanTitle),
          note: Value(cleanNote),
          imagePath: Value(targetImage),
          updatedAt: Value(nowMs()),
        ),
      );
    } catch (_) {
      await _images.delete(newPath);
      rethrow;
    }
    // 数据库已提交到新引用，再清理不再被任何账本/愿望引用的旧图片。
    if (wish.imagePath != null && wish.imagePath != targetImage) {
      await _deleteImageIfUnused(wish.imagePath);
    }
  }

  /// 只有在全库都确认没有愿望引用时才删除图片文件。
  ///
  /// 追加恢复/复制账本可能让多条愿望共享同一相对路径；直接删除会让另一条
  /// 愿望的图片消失。检查失败时保守保留文件（宁可留孤儿文件也不误删）。
  Future<void> _deleteImageIfUnused(String? path) async {
    if (path == null || path.isEmpty) return;
    if (await _isImageReferenced(path)) return;
    await _images.delete(path);
  }

  Future<bool> _isImageReferenced(String path) async {
    try {
      final manager = _manager;
      if (manager == null) {
        final rows =
            await (_db.select(_db.wishes)
                  ..where((t) => t.imagePath.equals(path))
                  ..limit(1))
                .get();
        return rows.isNotEmpty;
      }
      for (final book in await manager.listBooks()) {
        final db = book.id == manager.currentBookId
            ? _db
            : await manager.openBookReadOnly(book.id);
        final rows =
            await (db.select(db.wishes)
                  ..where((t) => t.imagePath.equals(path))
                  ..limit(1))
                .get();
        if (rows.isNotEmpty) return true;
      }
      return false;
    } catch (_) {
      return true;
    }
  }

  Future<void> deleteWish(String id) async {
    final wish = await _wish(id);
    await _db.transaction(() async {
      await (_db.delete(
        _db.wishMilestones,
      )..where((t) => t.wishId.equals(id))).go();
      await (_db.delete(
        _db.wishSavings,
      )..where((t) => t.wishId.equals(id))).go();
      await (_db.delete(
        _db.wishPrices,
      )..where((t) => t.wishId.equals(id))).go();
      await (_db.delete(_db.wishes)..where((t) => t.id.equals(id))).go();
    });
    // 只在库删除成功后清图片；库失败时图片仍被愿望引用，绝不能先删。
    await _deleteImageIfUnused(wish.imagePath);
  }

  Future<void> archiveWish(String id) async {
    final wish = await _wish(id);
    _requireActive(wish);
    await (_db.update(_db.wishes)..where((t) => t.id.equals(id))).write(
      WishesCompanion(
        status: const Value(WishStatus.archived),
        updatedAt: Value(nowMs()),
      ),
    );
  }

  Future<void> restoreWish(String id) async {
    final wish = await _wish(id);
    if (wish.status != WishStatus.archived) {
      throw const ValidationException('只有已归档的愿望可以恢复');
    }
    await (_db.update(_db.wishes)..where((t) => t.id.equals(id))).write(
      WishesCompanion(
        status: const Value(WishStatus.active),
        updatedAt: Value(nowMs()),
      ),
    );
  }

  /// 只记录用户主动打开详情页：不因页面重建、后台活动而调用。
  Future<void> markViewed(String wishId) async {
    await _db.customUpdate(
      'UPDATE wishes SET view_count = view_count + 1, last_viewed_at = ? '
      'WHERE id = ?',
      variables: [Variable(nowMs()), Variable(wishId)],
      updates: {_db.wishes},
      updateKind: UpdateKind.update,
    );
  }

  // ── 储蓄记录 ──────────────────────────────────────────────────────────

  Future<WishProgressChange> addSaving(
    String wishId, {
    required int amount,
    String? note,
    String? linkedBillId,
  }) async {
    final wish = await _wish(wishId);
    _requireActive(wish);
    final cleanAmount = _amount(amount);
    final cleanNote = _clean(note);
    final cleanLink = _clean(linkedBillId);
    await _validateLink(cleanLink);
    final before = await _stateOf(wishId);
    final now = nowMs();
    late List<int> newlyReached;
    late ({int saved, int? price}) after;
    await _db.transaction(() async {
      await _db
          .into(_db.wishSavings)
          .insert(
            WishSavingsCompanion.insert(
              id: genId(),
              wishId: wishId,
              amount: cleanAmount,
              createdAt: now,
              updatedAt: now,
              note: Value(cleanNote),
              linkedBillId: Value(cleanLink),
            ),
          );
      newlyReached = await _syncMilestones(wishId);
      await _touchWish(wishId, now);
      after = await _stateOf(wishId);
    });
    return _change(
      previousSaved: before.saved,
      previousPrice: before.price,
      currentSaved: after.saved,
      currentPrice: after.price,
      newlyReached: newlyReached,
    );
  }

  Future<WishProgressChange> updateSaving(
    String savingId, {
    required int amount,
    String? note,
    String? linkedBillId,
    bool clearLink = false,
  }) async {
    final saving = await _repo.getSaving(savingId);
    if (saving == null) throw const NotFoundException('这条储蓄记录已不存在');
    final wish = await _wish(saving.wishId);
    _requireActive(wish);
    final cleanAmount = _amount(amount);
    final cleanNote = _clean(note);
    final oldLink = saving.linkedBillId;
    final String? newLink = clearLink
        ? null
        : (_clean(linkedBillId) ?? oldLink);
    if (newLink != oldLink) {
      await _validateLink(newLink, excludeSavingId: savingId);
    }
    final before = await _stateOf(saving.wishId);
    final now = nowMs();
    late List<int> newlyReached;
    late ({int saved, int? price}) after;
    await _db.transaction(() async {
      await (_db.update(
        _db.wishSavings,
      )..where((t) => t.id.equals(savingId))).write(
        WishSavingsCompanion(
          amount: Value(cleanAmount),
          note: Value(cleanNote),
          linkedBillId: Value(newLink),
          updatedAt: Value(now),
        ),
      );
      newlyReached = await _syncMilestones(saving.wishId);
      await _touchWish(saving.wishId, now);
      after = await _stateOf(saving.wishId);
    });
    return _change(
      previousSaved: before.saved,
      previousPrice: before.price,
      currentSaved: after.saved,
      currentPrice: after.price,
      newlyReached: newlyReached,
    );
  }

  Future<WishProgressChange> deleteSaving(String savingId) async {
    final saving = await _repo.getSaving(savingId);
    if (saving == null) throw const NotFoundException('这条储蓄记录已不存在');
    final wish = await _wish(saving.wishId);
    _requireActive(wish);
    final before = await _stateOf(saving.wishId);
    final now = nowMs();
    late ({int saved, int? price}) after;
    await _db.transaction(() async {
      await (_db.delete(
        _db.wishSavings,
      )..where((t) => t.id.equals(savingId))).go();
      await _touchWish(saving.wishId, now);
      after = await _stateOf(saving.wishId);
    });
    return _change(
      previousSaved: before.saved,
      previousPrice: before.price,
      currentSaved: after.saved,
      currentPrice: after.price,
      newlyReached: const [],
    );
  }

  // ── 价格记录 ──────────────────────────────────────────────────────────

  Future<WishProgressChange> addPrice(
    String wishId, {
    required int price,
    String? note,
    String? source,
  }) async {
    final wish = await _wish(wishId);
    _requireActive(wish);
    final cleanPrice = _price(price);
    final before = await _stateOf(wishId);
    final latest = await _repo.latestPriceOf(wishId);
    final now = nowMs();
    // 同毫秒内连续记录时保证后写的一条时间更大，避免「最新价」歧义。
    final createdAt = latest == null || now > latest.createdAt
        ? now
        : latest.createdAt + 1;
    late List<int> newlyReached;
    late ({int saved, int? price}) after;
    await _db.transaction(() async {
      await _db
          .into(_db.wishPrices)
          .insert(
            WishPricesCompanion.insert(
              id: genId(),
              wishId: wishId,
              price: cleanPrice,
              createdAt: createdAt,
              note: Value(_clean(note)),
              source: Value(_clean(source)),
            ),
          );
      newlyReached = await _syncMilestones(wishId);
      await _touchWish(wishId, createdAt);
      after = await _stateOf(wishId);
    });
    return _change(
      previousSaved: before.saved,
      previousPrice: before.price,
      currentSaved: after.saved,
      currentPrice: after.price,
      newlyReached: newlyReached,
    );
  }

  Future<WishProgressChange> deletePrice(String priceId) async {
    final record = await _repo.getPrice(priceId);
    if (record == null) throw const NotFoundException('这条价格记录已不存在');
    final wish = await _wish(record.wishId);
    _requireActive(wish);
    final all = await _repo.listPrices(record.wishId);
    if (all.length <= 1) {
      throw const ValidationException('至少保留一条价格记录');
    }
    final before = await _stateOf(record.wishId);
    final now = nowMs();
    late List<int> newlyReached;
    late ({int saved, int? price}) after;
    await _db.transaction(() async {
      await (_db.delete(
        _db.wishPrices,
      )..where((t) => t.id.equals(priceId))).go();
      // 删掉较新的高价后，当前价可能回退到更低的历史记录，进度会上升并
      // 跨过阶段；这里和新增价格一样补记阶段时间线。
      newlyReached = await _syncMilestones(record.wishId);
      await _touchWish(record.wishId, now);
      after = await _stateOf(record.wishId);
    });
    return _change(
      previousSaved: before.saved,
      previousPrice: before.price,
      currentSaved: after.saved,
      currentPrice: after.price,
      newlyReached: newlyReached,
    );
  }

  // ── 完成与报告 ────────────────────────────────────────────────────────

  Future<WishReport> completeWish(String wishId) async {
    final wish = await _wish(wishId);
    _requireActive(wish);
    final savings = await _repo.listSavings(wishId);
    final prices = await _repo.listPrices(wishId);
    final milestones = await _repo.listMilestones(wishId);
    final now = nowMs();
    final savedTotal = savings.fold<int>(0, (sum, s) => sum + s.amount);
    WishPriceRecord? low;
    for (final p in prices) {
      if (low == null ||
          p.price < low.price ||
          (p.price == low.price && p.createdAt < low.createdAt)) {
        low = p;
      }
    }
    final timeline =
        <WishTimelineEvent>[
          WishTimelineEvent(
            type: 'created',
            title: '第一次创建愿望',
            time: wish.createdAt,
          ),
          if (savings.isNotEmpty)
            WishTimelineEvent(
              type: 'firstSaving',
              title: '第一次为愿望存下一笔',
              time: savings
                  .map((s) => s.createdAt)
                  .reduce((a, b) => a < b ? a : b),
            ),
          if (low != null)
            WishTimelineEvent(
              type: 'priceLow',
              title: '商品价格来到我的记录史低',
              time: low.createdAt,
            ),
          for (final m in milestones)
            WishTimelineEvent(
              type: 'milestone${m.threshold}',
              title: '储蓄进度达到 ${m.threshold}%',
              time: m.reachedAt,
            ),
          WishTimelineEvent(type: 'completed', title: '愿望实现', time: now),
        ]..sort((a, b) {
          final byTime = a.time.compareTo(b.time);
          if (byTime != 0) return byTime;
          return _timelineOrder(a.type).compareTo(_timelineOrder(b.type));
        });
    final created = DateTime.fromMillisecondsSinceEpoch(wish.createdAt);
    final completed = DateTime.fromMillisecondsSinceEpoch(now);
    final durationDays = math.max(
      0,
      DateTime(
        completed.year,
        completed.month,
        completed.day,
      ).difference(DateTime(created.year, created.month, created.day)).inDays,
    );
    final report = WishReport(
      title: wish.title,
      imagePath: wish.imagePath,
      createdAt: wish.createdAt,
      completedAt: now,
      durationDays: durationDays,
      savedTotal: savedTotal,
      savingCount: savings.length,
      // 初始价格记录的 createdAt 与愿望创建时间相同；即使后来把初始记录删了，
      // 仍用时间戳而非「记录数 - 1」统计，避免少算已发生的调价。
      priceUpdateCount: prices
          .where((p) => p.createdAt > wish.createdAt)
          .length,
      currencyCode: wish.currencyCode,
      recordLow: low?.price,
      recordLowAt: low?.createdAt,
      lastViewedAt: wish.lastViewedAt,
      viewCount: wish.viewCount,
      timeline: timeline,
    );
    await _db.transaction(() async {
      await (_db.update(_db.wishes)..where((t) => t.id.equals(wishId))).write(
        WishesCompanion(
          status: const Value(WishStatus.completed),
          completedAt: Value(now),
          reportJson: Value(jsonEncode(report.toJson())),
          updatedAt: Value(now),
        ),
      );
    });
    return report;
  }

  int _timelineOrder(String type) {
    if (type == 'created') return 0;
    if (type == 'firstSaving') return 1;
    if (type == 'priceLow') return 2;
    if (type.startsWith('milestone')) return 10;
    if (type == 'completed') return 99;
    return 50;
  }
}
