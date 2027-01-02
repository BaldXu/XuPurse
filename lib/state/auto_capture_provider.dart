/// 自动记账状态层：设置（prefs + 下发原生）、待确认列表、能力状态、同步控制器。
library;

import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants/enums.dart';
import '../data/auto_capture/auto_capture_platform.dart';
import '../data/auto_capture/auto_capture_template_store.dart';
import '../data/database/app_database.dart';
import '../data/repositories/auto_capture_repository.dart';
import '../domain/ai_bookkeeping/ai_source.dart';
import '../domain/auto_capture/auto_capture_defaults.dart';
import '../domain/auto_capture/auto_capture_models.dart';
import '../domain/services/auto_capture_service.dart';
import 'default_account_provider.dart';
import 'providers.dart';

/// 自动记账设置（全局偏好，跨账本共享）。
///
/// 自动监听范围覆盖支付与主流电商应用，不再提供逐应用开关。
class AutoCaptureSettings {
  const AutoCaptureSettings({required this.enabled});

  /// 总开关（默认关：用户必须主动开启）。
  final bool enabled;

  AutoCaptureSettings copyWith({bool? enabled}) {
    return AutoCaptureSettings(enabled: enabled ?? this.enabled);
  }
}

class AutoCaptureNotifier extends Notifier<AutoCaptureSettings> {
  static const _keyEnabled = 'auto_capture_enabled';

  static SharedPreferences? _prefsCache;

  /// main 启动时预热（build 需要同步读取）。
  static Future<void> init() async {
    _prefsCache = await SharedPreferences.getInstance();
  }

  @override
  AutoCaptureSettings build() {
    final prefs = _prefsCache;
    return AutoCaptureSettings(enabled: prefs?.getBool(_keyEnabled) ?? false);
  }

  /// 总开关：只管无障碍节点采集。
  ///
  /// 状态栏「截图识别」已独立为「截图记账」功能（见 screen_capture_provider），
  /// 这里不再申请通知权限、也不再启停常驻通知服务。
  Future<void> setEnabled(bool value) async {
    if (state.enabled == value) return;
    state = state.copyWith(enabled: value);
    final prefs = await SharedPreferences.getInstance();
    _prefsCache = prefs;
    await prefs.setBool(_keyEnabled, value);
    await pushConfig();
    ref.invalidate(autoCaptureStatusProvider);
  }

  /// 把总开关下发给原生（监听名单由原生与 Dart 常量同步维护，不下发白名单）。
  Future<void> pushConfig() async {
    await AutoCapturePlatform.setConfig(enabled: state.enabled);
  }
}

final autoCaptureSettingsProvider =
    NotifierProvider<AutoCaptureNotifier, AutoCaptureSettings>(
      AutoCaptureNotifier.new,
    );

final autoCaptureRepoProvider = Provider<AutoCaptureRepository>(
  (ref) => AutoCaptureRepository(ref.watch(dbProvider)),
);

final autoCaptureServiceProvider = Provider<AutoCaptureService>(
  (ref) => AutoCaptureService(ref.watch(autoCaptureRepoProvider)),
);

/// 待确认候选（新抓取在前）。push 进出的页面级流，用 autoDispose。
final autoCaptureDraftsProvider =
    StreamProvider.autoDispose<List<AutoCaptureDraft>>(
      (ref) => ref.watch(autoCaptureRepoProvider).watchPending(),
    );

/// 待确认候选的全局投影：动态中心待办与底部红点都要用，所以**不** autoDispose。
final autoCapturePendingProvider = StreamProvider<List<AutoCaptureDraft>>(
  (ref) => ref.watch(autoCaptureRepoProvider).watchPending(),
);

/// 原生能力/权限/连接状态。刷新时机：进入页面、切回前台、每次同步后。
final autoCaptureStatusProvider = FutureProvider<AutoCaptureStatus>(
  (ref) => AutoCapturePlatform.status(),
);

final autoCaptureControllerProvider = Provider<AutoCaptureController>(
  (ref) => AutoCaptureController(ref),
);

/// 自动记账控制器：同步原生队列 + 调试用的模拟采集。
class AutoCaptureController {
  AutoCaptureController(this._ref);

  final Ref _ref;

  /// 同一时刻只跑一次同步：启动、回前台、动态中心都可能同时触发；
  /// peek/ack 下并发处理同一批事件虽可由指纹幂等兜底，但没必要重复查库。
  Future<AutoCaptureSyncResult>? _syncInFlight;

  /// 把原生队列搬进数据库；顺带把当前配置下发给原生（开关可能已变）。
  Future<AutoCaptureSyncResult> sync() {
    final running = _syncInFlight;
    if (running != null) return running;
    final future = _syncNow();
    _syncInFlight = future;
    future.whenComplete(() {
      if (identical(_syncInFlight, future)) _syncInFlight = null;
    }).ignore();
    return future;
  }

  Future<AutoCaptureSyncResult> _syncNow() async {
    final settings = _ref.read(autoCaptureSettingsProvider);
    try {
      await AutoCapturePlatform.setConfig(enabled: settings.enabled);
      final templates = await const AutoCaptureTemplateStore().load();
      await AutoCapturePlatform.setTemplateAnchors(templates);
    } catch (_) {
      // 非 Android 平台（Web/桌面）没有通道，静默跳过。
    }
    if (!settings.enabled) {
      _ref.invalidate(autoCaptureStatusProvider);
      return AutoCaptureSyncResult.empty;
    }
    final result = await _ref.read(autoCaptureServiceProvider).sync();
    _ref.invalidate(autoCaptureStatusProvider);
    return result;
  }

  /// 把候选入账。
  ///
  /// - 只传 [draft]：按识别结果 + 默认分类/账户入账（结果页「确认」）；
  /// - 传 override：用用户改过的字段入账（结果页「保存并入账」）。
  ///
  /// 默认值规则与结果页共用 [AutoCaptureDefaults]，保证各入口口径一致。
  Future<String> confirmDraft(
    AutoCaptureDraft draft, {
    int? amount,
    BillType? type,
    String? categoryId,
    String? accountId,
    int? time,
    String? merchant,
    String? note,
  }) async {
    final finalAmount = amount ?? draft.amount;
    if (finalAmount == null || finalAmount <= 0) {
      throw StateError('金额没识别出来，请点「编辑」补齐');
    }
    // 退款候选必须显式改成支出/收入才允许入账（退款要关联原账单）。
    if (draft.type == 'refund' && type == null) {
      throw StateError('退款需要关联原账单，请点「编辑」改类型后入账');
    }
    // 转账 / 还款要选转出 + 转入账户，不能在结果页一键入账。
    if (draft.type == 'transfer' && type == null) {
      throw StateError('转账 / 还款需要选择转出与转入账户，请点「编辑」改一下再保存');
    }

    final billType = type ?? AutoCaptureDefaults.billTypeOf(draft.type);
    final categories = await _ref.read(categoriesProvider.future);
    final accounts = await _ref.read(accountsProvider.future);
    if (categories.isEmpty) throw StateError('当前账本还没有分类');
    if (accounts.isEmpty) throw StateError('当前账本还没有账户');

    final prefs = _ref.read(defaultAccountProvider);
    final aiDraft = isAiBookkeepingSource(draft.sourceType);

    // 分类：优先用草稿里严格匹配到的分类 id（AI 草稿与合并草稿都适用），
    // 避免结果页显示的分类和实际入账分类不一致；AI 草稿不回落「其他」。
    String? finalCategoryId =
        categoryId ?? _validCategoryId(categories, billType, draft.categoryId);
    if (finalCategoryId == null) {
      if (aiDraft) {
        throw StateError('分类还没确认，请点「编辑」选择分类');
      }
      finalCategoryId = AutoCaptureDefaults.categoryId(
        categories: categories,
        type: billType,
        suggestedName: draft.suggestedCategoryName,
      );
    }
    if (finalCategoryId == null) {
      throw StateError('缺少可用分类，请点「编辑」手动选择');
    }

    // 外币交易：金额口径/换算需要手动核对，直接确认入账会写错数。
    if (aiDraft && type == null) {
      final baseCurrency = (await _ref.read(
        baseCurrencyProvider.future,
      )).trim().toUpperCase();
      final draftCurrency = (draft.currencyCode ?? '').trim().toUpperCase();
      if (draftCurrency.isNotEmpty &&
          baseCurrency.isNotEmpty &&
          draftCurrency != baseCurrency) {
        throw StateError(
          '这笔是 $draftCurrency，与账本本位币 $baseCurrency 不同，'
          '请点「编辑」确认币种后保存',
        );
      }
    }

    String? resolvedAccountId = accountId;
    if (resolvedAccountId == null && draft.accountId != null) {
      for (final a in accounts) {
        if (a.id == draft.accountId && a.enabled) {
          resolvedAccountId = a.id;
          break;
        }
      }
    }
    final finalAccountId =
        resolvedAccountId ??
        AutoCaptureDefaults.accountId(
          accounts: accounts,
          sourceApp: draft.sourceApp,
          paymentHint: draft.paymentHint,
          prioritizePaymentHint: billType != BillType.income,
          preferredAccountId: billType == BillType.income
              ? prefs.incomeAccountId
              : prefs.expenseAccountId,
        );
    if (finalAccountId == null) {
      throw StateError('缺少可用账户，请点「编辑」手动选择');
    }

    final tagIds = await _resolveTagIds(draft.tagIds);

    // 商户与备注都进账单备注（与确认弹层同口径）。
    final comment = [merchant ?? draft.merchant, note ?? draft.note]
        .where((e) => (e ?? '').trim().isNotEmpty)
        .map((e) => e!.trim())
        .join(' · ');

    // 建账单与候选状态回写放同一个事务：回调在 BillService 事务提交前执行，
    // 任何一步失败都会整体回滚，不会留下「账单已入、待确认还在」的重复入账窗口。
    final billId = await _ref
        .read(billServiceProvider)
        .addBill(
          type: billType,
          categoryId: finalCategoryId,
          amount: finalAmount,
          accountId: finalAccountId,
          time: time ?? draft.time ?? DateTime.now().millisecondsSinceEpoch,
          comment: comment.isEmpty ? null : comment,
          tagIds: tagIds,
          onBillInserted: (billId) =>
              _markDraftConfirmedInTransaction(draft.id, billId),
        );
    return billId;
  }

  static String? _validCategoryId(
    List<Category> categories,
    BillType type,
    String? id,
  ) {
    if (id == null) return null;
    for (final c in categories) {
      if (c.id == id && c.type == type.dbName) return id;
    }
    return null;
  }

  /// 草稿里的标签 id（JSON 数组）→ 只保留当前账本仍存在的标签。
  Future<List<String>> _resolveTagIds(String? raw) async {
    if (raw == null || raw.trim().isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      final tags = await _ref.read(tagsProvider.future);
      final valid = {for (final t in tags) t.id};
      return [
        for (final e in decoded)
          if (e is String && valid.contains(e)) e,
      ];
    } catch (_) {
      return const [];
    }
  }

  /// 调试用：插入一条模拟候选，用来验证「候选 → 动态中心待办 → 入账」整条链路。
  ///
  /// 只在 debug/profile 包里有入口（release 不展示），不接触原生采集。
  Future<AutoCaptureDraft> simulateDraft() async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final candidate = TransactionCandidate(
      sourceApp: 'com.eg.android.AlipayGphone',
      appLabel: '支付宝',
      amount: 3280,
      merchant: '星巴克咖啡',
      time: now,
      type: BillType.expense.dbName,
      txId: null,
      rawText: '模拟采集：支付成功 ¥3.28 星巴克咖啡',
      confidence: 78,
      missingFields: const ['txId'],
      captureStatus: CaptureStatus.ok,
      capturedAt: now,
      note: '模拟数据',
      categoryName: '餐饮',
      categoryMatchScore: 20,
    );
    await _ref
        .read(autoCaptureRepoProvider)
        .insert(candidate, fingerprint: 'sim:$now');
    final drafts = await _ref.read(autoCaptureRepoProvider).pending();
    return drafts.first;
  }

  /// 放弃（忽略）这条候选：不入账，只把状态置 ignored，待办随之消失。
  Future<void> discardDraft(String draftId) => _ref
      .read(autoCaptureRepoProvider)
      .updateStatus(draftId, status: DraftStatus.ignored);

  /// 候选已经通过标准记账页入账：只回写状态与 billId，不再重复建账单。
  ///
  /// 调用方若在 BookkeepingPage 的 `onBillInserted` 回调里调用，会与建账单
  /// 同属一个事务；任何失败一起回滚。
  Future<void> markDraftConfirmed(String draftId, String billId) =>
      _markDraftConfirmedInTransaction(draftId, billId);

  Future<void> _markDraftConfirmedInTransaction(
    String draftId,
    String billId,
  ) async {
    final repo = _ref.read(autoCaptureRepoProvider);
    final current = await repo.byId(draftId);
    if (current == null) {
      throw StateError('这条待确认不存在，请刷新后重试');
    }
    if (current.status != DraftStatus.pending) {
      throw StateError(
        current.status == DraftStatus.confirmed && current.billId != null
            ? '这条待确认已经入账，请勿重复确认'
            : '这条待确认已处理，请刷新后重试',
      );
    }
    await repo.updateStatus(
      draftId,
      status: DraftStatus.confirmed,
      billId: billId,
    );
  }
}
