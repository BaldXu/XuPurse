import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants/enums.dart';
import '../core/utils/bill_extra.dart';
import '../data/database/app_database.dart';
import '../data/repositories/quick_entry_repository.dart';
import '../domain/quick/quick_recommendation.dart';
import '../domain/quick/quick_types.dart';
import '../domain/services/quick_entry_service.dart';
import 'default_account_provider.dart';
import 'providers.dart';
import 'recurring_streams.dart';

// ---------------------------------------------------------------------------
// 数据访问 / 业务
// ---------------------------------------------------------------------------

final quickEntryRepoProvider = Provider<QuickEntryRepository>(
  (ref) => QuickEntryRepository(ref.watch(dbProvider)),
);

final quickEntryServiceProvider = Provider<QuickEntryService>(
  (ref) => QuickEntryService(
    ref.watch(quickEntryRepoProvider),
    ref.watch(billServiceProvider),
    accounts: ref.watch(accountRepoProvider),
    categories: ref.watch(categoryRepoProvider),
    tags: ref.watch(tagRepoProvider),
    currencyRates: ref.watch(currencyServiceProvider),
    baseCurrency: ref.watch(baseCurrencyProvider).value ?? 'CNY',
  ),
);

/// 当前账本的快捷记账项目（按 sort 升序）。
final quickEntriesProvider = StreamProvider<List<QuickEntry>>(
  (ref) => ref.watch(quickEntryRepoProvider).watchAll(),
);

/// 推荐忽略记录（随账本走）。
final recommendationIgnoresProvider =
    StreamProvider<List<RecommendationIgnore>>(
      (ref) => ref.watch(quickEntryRepoProvider).watchIgnores(),
    );

/// 上次推荐分析标记（null = 还没分析过）。
final quickRecommendationStateProvider =
    StreamProvider<QuickRecommendationState?>(
      (ref) => ref.watch(quickEntryRepoProvider).watchRecommendationState(),
    );

/// 推荐分析用的全量账单流（不随首页月份/筛选变化）。
final allBillsForRecommendationProvider = StreamProvider<List<Bill>>(
  (ref) => ref.watch(billRepoProvider).watchAll(),
);

// ---------------------------------------------------------------------------
// 推荐（本地规则，无 AI）
// ---------------------------------------------------------------------------

/// 规则推荐计算结果。输入（账单/项目/忽略/分类/周期规则）任一变化即重算。
final quickRecommendationsProvider =
    Provider.autoDispose<AsyncValue<QuickRecommendationResult>>((ref) {
      final billsAsync = ref.watch(allBillsForRecommendationProvider);
      final entriesAsync = ref.watch(quickEntriesProvider);
      final ignoresAsync = ref.watch(recommendationIgnoresProvider);
      final categoriesAsync = ref.watch(categoriesProvider);
      final rulesAsync = ref.watch(recurringRulesProvider);

      for (final e in [
        billsAsync.error,
        entriesAsync.error,
        ignoresAsync.error,
        categoriesAsync.error,
        rulesAsync.error,
      ]) {
        if (e != null) return AsyncValue.error(e, StackTrace.current);
      }
      if (billsAsync.isLoading && billsAsync.value == null) {
        return const AsyncLoading();
      }
      if (entriesAsync.isLoading && entriesAsync.value == null) {
        return const AsyncLoading();
      }
      if (ignoresAsync.isLoading && ignoresAsync.value == null) {
        return const AsyncLoading();
      }
      if (categoriesAsync.isLoading && categoriesAsync.value == null) {
        return const AsyncLoading();
      }
      if (rulesAsync.isLoading && rulesAsync.value == null) {
        return const AsyncLoading();
      }
      final bills = billsAsync.value;
      final entries = entriesAsync.value;
      final ignores = ignoresAsync.value;
      final categories = categoriesAsync.value;
      final rules = rulesAsync.value;
      if (bills == null ||
          entries == null ||
          ignores == null ||
          categories == null ||
          rules == null) {
        return const AsyncLoading();
      }

      final catById = {for (final c in categories) c.id: c};
      final recBills = <RecommendationBill>[];
      for (final b in bills) {
        if (b.type != BillType.expense.name) continue;
        final extra = BillExtra.fromJson(b.extra);
        if (extra.excludeFromStats || extra.isAdjustment) continue;
        final cat = catById[b.categoryId];
        if (cat == null) continue;
        recBills.add(
          RecommendationBill(
            billId: b.id,
            type: b.type,
            amount: b.amount,
            time: b.time,
            categoryId: b.categoryId,
            categoryName: cat.name,
            categoryIcon: cat.icon,
            accountId: b.accountId,
            comment: b.comment,
          ),
        );
      }

      final now = DateTime.now();
      final retention = QuickRecommendationEngine.ignoreRetentionDays;
      final expireBefore =
          now.millisecondsSinceEpoch - retention * 24 * 60 * 60 * 1000;
      final ignored = <String>{
        for (final i in ignores)
          if (i.ignoredAt >= expireBefore) i.fingerprint,
      };

      final recurringNames = <String>[
        for (final r in rules)
          if (r.status != 'ended')
            ((r.comment ?? '').trim().isNotEmpty)
                ? r.comment!.trim()
                : (catById[r.categoryId]?.name ?? ''),
      ];

      final result = QuickRecommendationEngine.compute(
        bills: recBills,
        now: now,
        existingQuickNames: [for (final e in entries) e.name],
        existingRecurringNames: recurringNames,
        ignoredFingerprints: ignored,
      );
      return AsyncData(result);
    });

// ---------------------------------------------------------------------------
// 一键记账 / 撤销 / 忽略
// ---------------------------------------------------------------------------

final quickBookkeepingControllerProvider = Provider<QuickBookkeepingController>(
  QuickBookkeepingController.new,
);

class QuickBookkeepingController {
  QuickBookkeepingController(this._ref);

  final Ref _ref;
  bool _running = false;
  String? _lastId;
  DateTime? _lastAt;

  /// 防误触：同一项目约 1 秒内只认第一次点击；有进行中的记账时全部忽略。
  bool _shouldIgnore(QuickEntry entry) {
    final now = DateTime.now();
    if (_running) return true;
    if (_lastId == entry.id &&
        _lastAt != null &&
        now.difference(_lastAt!) < const Duration(seconds: 1)) {
      return true;
    }
    return false;
  }

  /// 生成账单。返回 null 表示被防连点拦下（静默忽略，不再弹提示）。
  Future<QuickBookResult?> book(QuickEntry entry, {int? amountOverride}) async {
    if (_shouldIgnore(entry)) return null;
    _running = true;
    _lastId = entry.id;
    _lastAt = DateTime.now();
    try {
      final prefs = _ref.read(defaultAccountProvider);
      final fallback = entry.type == BillType.income.name
          ? prefs.incomeAccountId
          : prefs.expenseAccountId;
      return await _ref
          .read(quickEntryServiceProvider)
          .book(
            entry,
            amountOverride: amountOverride,
            defaultAccountId: fallback,
          );
    } finally {
      _running = false;
    }
  }

  /// 忽略推荐：90 天内不再出现同一条推荐。
  Future<void> ignoreRecommendation(String fingerprint, String kind) =>
      _ref.read(quickEntryRepoProvider).ignore(fingerprint, kind);
}

// ---------------------------------------------------------------------------
// 首页快捷记账卡片的显示开关（偏好设置）
// ---------------------------------------------------------------------------

/// 偏好设置里的「首页显示快捷记账」开关，默认开。
///
/// 首页卡片 = 开关打开 且 当前账本已有快捷项目，两个条件都满足才显示。
final quickHomeCardEnabledProvider =
    NotifierProvider<QuickHomeCardNotifier, bool>(QuickHomeCardNotifier.new);

class QuickHomeCardNotifier extends Notifier<bool> {
  static const _key = 'ui_home_quick_card';

  static SharedPreferences? _prefsCache;

  static Future<void> init() async {
    _prefsCache = await SharedPreferences.getInstance();
  }

  @override
  bool build() => _prefsCache?.getBool(_key) ?? true;

  Future<void> set(bool enabled) async {
    if (state == enabled) return;
    state = enabled;
    final prefs = await SharedPreferences.getInstance();
    _prefsCache = prefs;
    await prefs.setBool(_key, enabled);
  }
}
