import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/enums.dart';
import '../data/database/app_database.dart';
import '../data/database/database_manager.dart';
import '../data/database/global_database.dart' show Book;
import '../data/import/import_service.dart';
import '../data/bill_photo/bill_photo_service.dart';
import '../data/repositories/account_repository.dart';
import '../data/repositories/bill_repository.dart';
import '../data/repositories/bill_location_repository.dart';
import '../data/repositories/bill_list_repository.dart';
import '../data/repositories/book_stats_repository.dart';
import '../data/repositories/ledger_repository.dart';
import '../data/repositories/category_repository.dart';
import '../data/repositories/report_repository.dart';
import '../data/repositories/refund_repository.dart';
import '../data/repositories/snapshot_repository.dart';
import '../data/repositories/tag_repository.dart';
import '../domain/services/account_service.dart';
import '../domain/services/bill_service.dart';
import '../domain/services/category_service.dart';
import '../domain/services/currency_service.dart';
import '../data/wish/wish_image_service.dart';
import '../data/wish/wish_repository.dart';
import '../domain/services/refund_service.dart';
import '../domain/services/wish_service.dart';
import '../domain/wish/wish_models.dart';

/// 数据库管理器（main 中完成账本初始化后 override 注入）。
final databaseManagerProvider = Provider<DatabaseManager>(
  (ref) =>
      throw UnimplementedError('databaseManagerProvider 必须在 main 中 override'),
);

/// 当前账本数据库（同步获取，main 已保证 openBook 完成）。
final dbProvider = Provider<AppDatabase>(
  (ref) => ref.watch(databaseManagerProvider).current,
);

// ---------- Repository ----------

final billRepoProvider = Provider(
  (ref) => BillRepository(ref.watch(dbProvider)),
);

/// 明细照片服务：当前账本内有效，文件按账本隔离。
final billPhotoServiceProvider = Provider<BillPhotoService>((ref) {
  final manager = ref.watch(databaseManagerProvider);
  return BillPhotoService(
    ref.watch(dbProvider),
    bookId: manager.currentBookId ?? '',
  );
});

/// 照片字节；文件缺失 / 读取失败返回 null，由 UI 显示占位。
final billPhotoBytesProvider = FutureProvider.autoDispose
    .family<Uint8List?, String>(
      (ref, path) => ref.watch(billPhotoServiceProvider).read(path),
    );
final accountRepoProvider = Provider(
  (ref) => AccountRepository(ref.watch(dbProvider)),
);
final categoryRepoProvider = Provider(
  (ref) => CategoryRepository(ref.watch(dbProvider)),
);
final snapshotRepoProvider = Provider(
  (ref) => SnapshotRepository(ref.watch(dbProvider)),
);
final tagRepoProvider = Provider((ref) => TagRepository(ref.watch(dbProvider)));
final billLocationRepoProvider = Provider(
  (ref) => BillLocationRepository(ref.watch(dbProvider)),
);
final billListRepoProvider = Provider(
  (ref) => BillListRepository(ref.watch(dbProvider)),
);
final ledgerRepoProvider = Provider(
  (ref) => LedgerRepository(ref.watch(dbProvider)),
);
final reportRepoProvider = Provider(
  (ref) => ReportRepository(ref.watch(dbProvider)),
);
final refundRepoProvider = Provider(
  (ref) => RefundRepository(ref.watch(dbProvider)),
);

// ── 愿望单 ──────────────────────────────────────────────────────────────

final wishRepoProvider = Provider(
  (ref) => WishRepository(ref.watch(dbProvider)),
);

final wishImageServiceProvider = Provider((ref) => const WishImageService());

final wishServiceProvider = Provider(
  (ref) => WishService(
    ref.watch(dbProvider),
    repo: ref.watch(wishRepoProvider),
    images: ref.watch(wishImageServiceProvider),
    manager: ref.watch(databaseManagerProvider),
  ),
);

final wishListProvider = StreamProvider.autoDispose<List<Wish>>(
  (ref) => ref.watch(wishRepoProvider).watchWishes(),
);

final wishAllSavingsProvider =
    StreamProvider.autoDispose<List<WishSavingRecord>>(
      (ref) => ref.watch(wishRepoProvider).watchAllSavings(),
    );

final wishAllPricesProvider = StreamProvider.autoDispose<List<WishPriceRecord>>(
  (ref) => ref.watch(wishRepoProvider).watchAllPrices(),
);

/// 愿望列表聚合：名称/价格/已攒金额/进度全部由记录实时算出。
final wishSummariesProvider =
    Provider.autoDispose<AsyncValue<List<WishSummary>>>((ref) {
      final wishes = ref.watch(wishListProvider);
      final savings = ref.watch(wishAllSavingsProvider);
      final prices = ref.watch(wishAllPricesProvider);
      if (wishes.hasError) {
        return AsyncError(
          wishes.error!,
          wishes.stackTrace ?? StackTrace.current,
        );
      }
      if (savings.hasError) {
        return AsyncError(
          savings.error!,
          savings.stackTrace ?? StackTrace.current,
        );
      }
      if (prices.hasError) {
        return AsyncError(
          prices.error!,
          prices.stackTrace ?? StackTrace.current,
        );
      }
      if (!wishes.hasValue || !savings.hasValue || !prices.hasValue) {
        return const AsyncLoading();
      }
      final savingByWish = <String, List<WishSavingRecord>>{};
      for (final s in savings.requireValue) {
        (savingByWish[s.wishId] ??= []).add(s);
      }
      final priceByWish = <String, List<WishPriceRecord>>{};
      for (final p in prices.requireValue) {
        (priceByWish[p.wishId] ??= []).add(p);
      }
      return AsyncData([
        for (final wish in wishes.requireValue)
          buildWishSummary(
            wish,
            savingByWish[wish.id] ?? const [],
            priceByWish[wish.id] ?? const [],
          ),
      ]);
    });

final wishProvider = StreamProvider.autoDispose.family<Wish?, String>(
  (ref, id) => ref.watch(wishRepoProvider).watchWish(id),
);

final wishSavingsProvider = StreamProvider.autoDispose
    .family<List<WishSavingRecord>, String>(
      (ref, id) => ref.watch(wishRepoProvider).watchSavings(id),
    );

final wishPricesProvider = StreamProvider.autoDispose
    .family<List<WishPriceRecord>, String>(
      (ref, id) => ref.watch(wishRepoProvider).watchPrices(id),
    );

final wishMilestonesProvider = StreamProvider.autoDispose
    .family<List<WishMilestone>, String>(
      (ref, id) => ref.watch(wishRepoProvider).watchMilestones(id),
    );

/// 本地图片字节；文件缺失（例如换机恢复后）返回 null，不抛异常。
final wishImageBytesProvider = FutureProvider.autoDispose
    .family<Uint8List?, String>(
      (ref, path) => ref.watch(wishImageServiceProvider).read(path),
    );

/// 储蓄记录「关联已有交易」选择器用：最近 100 条账单（只读引用）。
final wishRecentBillsProvider = StreamProvider.autoDispose<List<Bill>>(
  (ref) => ref.watch(billRepoProvider).watchPage(limit: 100),
);

/// 每账本账单统计仓库（全局库 book_stats）。
final bookStatsRepoProvider = Provider(
  (ref) => BookStatsRepository(ref.watch(databaseManagerProvider)),
);

/// 我的页用户卡统计：跨账本账单总条数 + 首条账单时间。
///
/// 首次构建时回填「已登记但没有统计行」的账本（全局库 v1→v2 升级一次性），
/// 之后读的全是 O(1) 的聚合缓存，与账单量无关。
final userStatsProvider = StreamProvider<UserStats>((ref) {
  final repo = ref.watch(bookStatsRepoProvider);
  return _watchUserStats(repo);
});

Stream<UserStats> _watchUserStats(BookStatsRepository repo) async* {
  await repo.ensureReady();
  yield* repo.watchUserStats();
}

// ---------- Service ----------

final billServiceProvider = Provider((ref) {
  final db = ref.watch(dbProvider);
  final bookId = ref.watch(databaseManagerProvider).currentBookId;
  final statsRepo = ref.watch(bookStatsRepoProvider);
  return BillService(
    db,
    stats: bookId == null ? null : BookStatsSink(statsRepo, db, bookId),
    photos: ref.watch(billPhotoServiceProvider),
  );
});
final accountServiceProvider = Provider((ref) {
  final db = ref.watch(dbProvider);
  final bookId = ref.watch(databaseManagerProvider).currentBookId;
  final statsRepo = ref.watch(bookStatsRepoProvider);
  return AccountService(
    db,
    stats: bookId == null ? null : BookStatsSink(statsRepo, db, bookId),
  );
});
final categoryServiceProvider = Provider(
  (ref) => CategoryService(ref.watch(dbProvider)),
);

/// 退款业务（登记退款 + 余额回补 + 快照）
final refundServiceProvider = Provider(
  (ref) => RefundService(ref.watch(dbProvider)),
);

/// 各账单退款合计流（账单 id → 退款金额）。
///
/// 列表 / 统计在 Dart 侧做净额换算（[netAmountOf]）时的唯一数据源；
/// 退款表任一变化自动推送，因此退款保存后列表与统计立刻按净额刷新。
final refundTotalsProvider = StreamProvider<Map<String, int>>(
  (ref) => ref.watch(refundRepoProvider).watchTotals(),
);

/// 第三方导入引擎
final importServiceProvider = Provider((ref) {
  final db = ref.watch(dbProvider);
  final bookId = ref.watch(databaseManagerProvider).currentBookId;
  final statsRepo = ref.watch(bookStatsRepoProvider);
  return ImportService(
    db,
    stats: bookId == null ? null : BookStatsSink(statsRepo, db, bookId),
  );
});

/// 多币种服务（状态 = 当前生效汇率表）
final currencyServiceProvider =
    NotifierProvider<CurrencyService, Map<String, double>>(CurrencyService.new);

/// 当前账本本位币（Books.baseCurrency，默认 CNY）
final baseCurrencyProvider = FutureProvider<String>((ref) async {
  final mgr = ref.watch(databaseManagerProvider);
  final global = await mgr.global();
  final id = mgr.currentBookId;
  if (id == null) return 'CNY';
  final book = await (global.select(
    global.books,
  )..where((t) => t.id.equals(id))).getSingleOrNull();
  return book?.baseCurrency ?? 'CNY';
});

/// 当前账本信息（名称/本位币等；我的页用户卡用）。切换账本后经
/// databaseManagerProvider 的 override/invalidate 联动刷新。
final currentBookProvider = FutureProvider<Book?>((ref) async {
  final mgr = ref.watch(databaseManagerProvider);
  final id = mgr.currentBookId;
  if (id == null) return null;
  final global = await mgr.global();
  return (global.select(
    global.books,
  )..where((t) => t.id.equals(id))).getSingleOrNull();
});

// ---------- 数据流 ----------

/// 首页明细类型过滤
enum HomeTypeFilter { all, expense, income }

/// 首页明细类型过滤（全部 / 支出 / 收入）
final homeTypeFilterProvider = StateProvider<HomeTypeFilter>(
  (ref) => HomeTypeFilter.all,
);

/// 首页默认模式下已加载的月份数（1 = 本月；上拉每次 +1 个月）
final homeMonthsProvider = StateProvider<int>((ref) => 1);

/// 首页自定义日期范围（毫秒，end 为排他上界）；null = 默认「本月 + 上拉逐月加载」
final homeCustomRangeProvider = StateProvider<({int start, int end})?>(
  (ref) => null,
);

/// 最早账单时间（毫秒，无账单为 null；首页日期选择器的下界）
final minBillTimeProvider = FutureProvider<int?>(
  (ref) => ref.watch(billRepoProvider).minBillTime(),
);

/// 全库最早数据时间（账单与快照取更早者；趋势页自定义范围下界用）。
final minDataTimeProvider = FutureProvider<int?>((ref) async {
  final minBill = await ref.watch(minBillTimeProvider.future);
  final snaps = ref.watch(snapshotsProvider).value;
  int? minSnap;
  if (snaps != null && snaps.isNotEmpty) {
    minSnap = snaps.fold<int?>(
      null,
      (m, s) => m == null || s.timestamp < m ? s.timestamp : m,
    );
  }
  if (minBill == null) return minSnap;
  if (minSnap == null) return minBill;
  return minBill < minSnap ? minBill : minSnap;
});

/// 首页明细范围（自定义范围优先，否则「本月往前 months 个月 ~ 明天零点」）。
({int start, int end}) _homeRange(int months, ({int start, int end})? custom) {
  if (custom != null) return custom;
  final now = DateTime.now();
  return (
    start: DateTime(now.year, now.month - (months - 1)).millisecondsSinceEpoch,
    end: DateTime(now.year, now.month, now.day + 1).millisecondsSinceEpoch,
  );
}

/// 首页账单流（时间倒序；范围 = 自定义范围，或「本月往前 months 个月 ~ 今天」）
final billsProvider = StreamProvider<List<Bill>>((ref) {
  final type = switch (ref.watch(homeTypeFilterProvider)) {
    HomeTypeFilter.all => null,
    HomeTypeFilter.expense => BillType.expense,
    HomeTypeFilter.income => BillType.income,
  };
  final range = _homeRange(
    ref.watch(homeMonthsProvider),
    ref.watch(homeCustomRangeProvider),
  );
  return ref
      .watch(billRepoProvider)
      .watchPage(
        limit: 1000000,
        type: type,
        start: range.start,
        end: range.end,
      );
});

/// 首页范围内逐月收支柱（分组头储蓄率条数据源；key = '年-月'）。
/// 口径与明细列表一致：不含转账、含「不计入收支」账单；刻意不随类型
/// 筛选变化（条需要收/支双方，筛选只影响明细列表本身）。
final monthlySummariesProvider =
    StreamProvider<Map<String, ({int expense, int income})>>((ref) {
      final range = _homeRange(
        ref.watch(homeMonthsProvider),
        ref.watch(homeCustomRangeProvider),
      );
      return ref
          .watch(billRepoProvider)
          .watchMonthlySummaryInRange(range.start, range.end)
          .map(
            (rows) => {
              for (final r in rows)
                '${r.year}-${r.month}': (expense: r.expense, income: r.income),
            },
          );
    });

/// 全部分类（账单列表展示分类名/图标用）
final categoriesProvider = StreamProvider<List<Category>>((ref) {
  return ref.watch(categoryRepoProvider).watchAll();
});

/// 账户流
final accountsProvider = StreamProvider<List<Account>>((ref) {
  return ref.watch(accountRepoProvider).watchAll();
});

/// 总资产流（口径对齐 cent-xyx：fund 恒计入；debt/record 仅 includeInAssets
/// 时计入；外币账户按汇率折算到本位币）
final totalAssetsProvider = StreamProvider<int>((ref) {
  final base = ref.watch(baseCurrencyProvider).value ?? 'CNY';
  final rates = ref.watch(currencyServiceProvider);
  return ref.watch(accountRepoProvider).watchAll().map((accounts) {
    var total = 0;
    for (final a in accounts) {
      if (!a.enabled) continue;
      final included =
          a.category == 'fund' ||
          ((a.category == 'debt' || a.category == 'record') &&
              a.includeInAssets);
      if (!included) continue;
      total += convertAmount(a.currentBalance, a.currency, base, rates);
    }
    return total;
  });
});

/// 本月收支柱出
final monthSummaryProvider = StreamProvider<({int expense, int income})>((ref) {
  final now = DateTime.now();
  final start = DateTime(now.year, now.month).millisecondsSinceEpoch;
  final end = DateTime(now.year, now.month + 1).millisecondsSinceEpoch;
  return ref.watch(billRepoProvider).watchSummaryInRange(start, end);
});

/// 全部标签流
final tagsProvider = StreamProvider<List<Tag>>((ref) {
  return ref.watch(tagRepoProvider).watchAll();
});

/// 标签分类流（tag_groups）
final tagGroupsProvider = StreamProvider<List<TagGroup>>((ref) {
  return ref.watch(tagRepoProvider).watchGroups();
});

/// 全部标签的汇总统计（使用次数 / 累计收入 / 累计支出，全历史）
final tagStatsProvider = StreamProvider<Map<String, TagStat>>((ref) {
  return ref.watch(tagRepoProvider).watchStats();
});

/// 单个标签关联的账单点（标签详情页用，push 页面级 autoDispose）
final tagBillPointsProvider = StreamProvider.autoDispose
    .family<List<TagBillPoint>, String>((ref, tagId) {
      return ref.watch(tagRepoProvider).watchBillPoints(tagId);
    });

/// 总资产历史趋势（全部有效快照，时间升序，响应式）
final snapshotsProvider = StreamProvider<List<BalanceSnapshot>>((ref) {
  return ref.watch(snapshotRepoProvider).watchAll();
});

/// 单账户流水流（时间倒序；含转账双账户侧；账户详情页用）。
/// autoDispose：push 进出的详情页级 provider，离开页面即释放。
final accountBillsProvider = StreamProvider.autoDispose
    .family<List<Bill>, String>((ref, accountId) {
      return ref
          .watch(billRepoProvider)
          .watchPage(limit: 1000000, accountId: accountId);
    });
