/// 自动记账状态层：设置（prefs + 下发原生）、待确认列表、能力状态、同步控制器。
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants/enums.dart';
import '../data/auto_capture/auto_capture_platform.dart';
import '../data/database/app_database.dart';
import '../data/notifications/notification_permission.dart';
import '../data/repositories/auto_capture_repository.dart';
import '../domain/auto_capture/auto_capture_defaults.dart';
import '../domain/auto_capture/auto_capture_models.dart';
import '../domain/services/auto_capture_service.dart';
import 'default_account_provider.dart';
import 'providers.dart';

/// 自动记账设置（全局偏好，跨账本共享）。
class AutoCaptureSettings {
  const AutoCaptureSettings({required this.enabled, required this.targets});

  /// 总开关（默认关：用户必须主动开启）。
  final bool enabled;

  /// 监听的目标应用包名集合。
  final Set<String> targets;

  AutoCaptureSettings copyWith({bool? enabled, Set<String>? targets}) {
    return AutoCaptureSettings(
      enabled: enabled ?? this.enabled,
      targets: targets ?? this.targets,
    );
  }

  /// 内置目标应用的默认值（只含当前真正支持采集的应用）。
  static Set<String> get defaultTargets => kSupportedTargetPackages;
}

class AutoCaptureNotifier extends Notifier<AutoCaptureSettings> {
  static const _keyEnabled = 'auto_capture_enabled';
  static const _keyTargets = 'auto_capture_targets';

  static SharedPreferences? _prefsCache;

  /// main 启动时预热（build 需要同步读取）。
  static Future<void> init() async {
    _prefsCache = await SharedPreferences.getInstance();
  }

  @override
  AutoCaptureSettings build() {
    final prefs = _prefsCache;
    final rawTargets = prefs?.getStringList(_keyTargets);
    return AutoCaptureSettings(
      enabled: prefs?.getBool(_keyEnabled) ?? false,
      targets: rawTargets == null
          ? AutoCaptureSettings.defaultTargets
          : rawTargets.toSet(),
    );
  }

  /// 总开关。
  ///
  /// 打开时申请通知权限：同意后启动状态栏「一键识别」前台服务（常驻通知），
  /// 点通知即可截图 OCR；拒绝则只保留节点采集（自动识别仍可用）。
  /// 返回通知权限是否拿到，UI 据此提示。
  Future<bool> setEnabled(bool value) async {
    if (state.enabled == value) return true;
    state = state.copyWith(enabled: value);
    final prefs = await SharedPreferences.getInstance();
    _prefsCache = prefs;
    await prefs.setBool(_keyEnabled, value);
    await pushConfig();
    if (!value) {
      await _stopTrigger();
      ref.invalidate(autoCaptureStatusProvider);
      return true;
    }
    if (!NotificationPermission.supported) return false;
    final granted = await NotificationPermission.request();
    // 前台服务要同时满足「通知权限 + 无障碍权限」，由 ensureTrigger 统一判定。
    if (granted) await ensureTrigger();
    ref.invalidate(autoCaptureStatusProvider);
    return granted;
  }

  /// 无障碍权限是否真的开着（决定能不能启动前台服务）。
  Future<bool> _accessibilityGranted() async {
    try {
      final status = await AutoCapturePlatform.status();
      return status.supported && status.permissionEnabled;
    } catch (_) {
      return false;
    }
  }

  Future<void> _startTrigger() async {
    try {
      await AutoCapturePlatform.startTrigger();
    } catch (_) {
      // 通道不存在（桌面/Web）或后台启动受限：下次回前台再试。
    }
  }

  Future<void> _stopTrigger() async {
    try {
      await AutoCapturePlatform.stopTrigger();
    } catch (_) {
      // 忽略
    }
  }

  /// 按当前权限状态启停状态栏「一键识别」前台服务。
  ///
  /// 启动 / 回前台 / 从系统设置返回时都会调用：
  /// - 通知权限被拒 → 不启动（也没法显示常驻通知）；
  /// - **无障碍权限被关 → 不启动，并把已在跑的服务停掉**：服务本身没意义，
  ///   常驻通知还会让用户误以为自动记账还在工作。此时由动态中心的
  ///   「无障碍权限被关闭」待办 + 状态栏提醒接管（见 activity_provider）。
  Future<void> ensureTrigger() async {
    if (!state.enabled) {
      await _stopTrigger();
      return;
    }
    if (!NotificationPermission.supported) return;
    try {
      if (!await NotificationPermission.isGranted()) {
        await _stopTrigger();
        return;
      }
      if (await _accessibilityGranted()) {
        await _startTrigger();
      } else {
        await _stopTrigger();
      }
    } catch (_) {
      // 忽略
    }
  }

  Future<void> setTarget(String packageName, bool enabled) async {
    final targets = {...state.targets};
    if (enabled) {
      targets.add(packageName);
    } else {
      targets.remove(packageName);
    }
    state = state.copyWith(targets: targets);
    final prefs = await SharedPreferences.getInstance();
    _prefsCache = prefs;
    await prefs.setStringList(_keyTargets, targets.toList());
    await pushConfig();
  }

  /// 把开关与白名单下发给原生（原生据此设置 serviceInfo.packageNames）。
  Future<void> pushConfig() async {
    await AutoCapturePlatform.setConfig(
      enabled: state.enabled,
      // 只下发当前支持的包名：旧版存下来的「微信」不会再把白名单撑大。
      targets: state.targets.where(kSupportedTargetPackages.contains).toList(),
    );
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

  /// 把原生队列搬进数据库；顺带把当前配置下发给原生（开关可能已变）。
  Future<AutoCaptureSyncResult> sync() async {
    final settings = _ref.read(autoCaptureSettingsProvider);
    try {
      await AutoCapturePlatform.setConfig(
        enabled: settings.enabled,
        targets: settings.targets
            .where(kSupportedTargetPackages.contains)
            .toList(),
      );
    } catch (_) {
      // 非 Android 平台（Web/桌面）没有通道，静默跳过。
    }
    // 每次同步都按权限复核一次前台服务：无障碍被关 → 不启动/停掉，
    // 权限恢复（用户从系统设置回来）→ 自动恢复常驻通知。
    await _ref.read(autoCaptureSettingsProvider.notifier).ensureTrigger();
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

    final billType = type ?? AutoCaptureDefaults.billTypeOf(draft.type);
    final categories = await _ref.read(categoriesProvider.future);
    final accounts = await _ref.read(accountsProvider.future);
    if (categories.isEmpty) throw StateError('当前账本还没有分类');
    if (accounts.isEmpty) throw StateError('当前账本还没有账户');

    final prefs = _ref.read(defaultAccountProvider);
    final finalCategoryId =
        categoryId ??
        AutoCaptureDefaults.categoryId(
          categories: categories,
          type: billType,
          suggestedName: draft.suggestedCategoryName,
        );
    final finalAccountId =
        accountId ??
        AutoCaptureDefaults.accountId(
          accounts: accounts,
          sourceApp: draft.sourceApp,
          preferredAccountId: billType == BillType.income
              ? prefs.incomeAccountId
              : prefs.expenseAccountId,
        );
    if (finalCategoryId == null || finalAccountId == null) {
      throw StateError('缺少可用分类或账户，请点「编辑」手动选择');
    }

    // 商户与备注都进账单备注（与确认弹层同口径）。
    final comment = [merchant ?? draft.merchant, note ?? draft.note]
        .where((e) => (e ?? '').trim().isNotEmpty)
        .map((e) => e!.trim())
        .join(' · ');

    final billId = await _ref
        .read(billServiceProvider)
        .addBill(
          type: billType,
          categoryId: finalCategoryId,
          amount: finalAmount,
          accountId: finalAccountId,
          time: time ?? draft.time ?? DateTime.now().millisecondsSinceEpoch,
          comment: comment.isEmpty ? null : comment,
        );
    await _ref
        .read(autoCaptureRepoProvider)
        .updateStatus(draft.id, status: DraftStatus.confirmed, billId: billId);
    return billId;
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
  Future<void> markDraftConfirmed(String draftId, String billId) => _ref
      .read(autoCaptureRepoProvider)
      .updateStatus(draftId, status: DraftStatus.confirmed, billId: billId);
}
