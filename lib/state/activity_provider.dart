/// 动态中心状态层：已读/已办标记、会话事件、聚合列表、状态栏推送控制。
///
/// 存储只用 SharedPreferences（三个 StringList），**不建消息表**：
/// - `activity_read_ids` 已读的消息指纹（上限 100）
/// - `activity_done_ids` 已处理的消息指纹（上限 50）
/// - `activity_push_sent` 已推送过状态栏的指纹（上限 100，防重复打扰）
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/notifications/local_notification_platform.dart';
import '../data/notifications/notification_permission.dart';
import '../data/database/app_database.dart';
import '../domain/activity/activity_aggregator.dart';
import '../domain/activity/activity_message.dart';
import '../domain/auto_capture/auto_capture_activity.dart';
import '../domain/auto_capture/auto_capture_models.dart';
import '../domain/backup/backup_reminder.dart';
import '../domain/budget/budget_activity.dart';
import '../domain/recurring/recurring_activity.dart';
import 'auto_backup_provider.dart';
import 'auto_capture_provider.dart';
import 'backup_reminder_provider.dart';
import 'budget_providers.dart';
import 'recurring_streams.dart';
import 'root_capture_provider.dart';
import 'screen_capture_provider.dart';
import 'update_provider.dart';
import 'voice_ai_submitter.dart';

// ---------- SharedPreferences 预热 ----------

abstract final class ActivityKeys {
  static const readIds = 'activity_read_ids';
  static const doneIds = 'activity_done_ids';
  static const clearedIds = 'activity_cleared_ids';
  static const pushSent = 'activity_push_sent';
  static const pushEnabled = 'activity_push_enabled';

  /// 允许推状态栏的分类名（pending / notice / record）。
  static const pushCategories = 'activity_push_categories';

  /// 周期记账扣款即时提醒（默认开；受总开关约束）。
  static const recurringPush = 'activity_push_recurring';

  static const readCap = 100;
  static const doneCap = 50;
  static const clearedCap = 120;
  static const pushCap = 100;
}

/// main 启动时预热（各 Notifier 的 build 需要同步读取）。
abstract final class ActivityPrefs {
  static SharedPreferences? _prefs;

  static Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  static SharedPreferences? get instance => _prefs;

  /// 取（必要时刷新）prefs 实例。
  static Future<SharedPreferences> resolve() async {
    final cached = _prefs;
    if (cached != null) return cached;
    final prefs = await SharedPreferences.getInstance();
    _prefs = prefs;
    return prefs;
  }
}

/// 追加到字符串列表并裁剪到 [cap] 条（保留最近的）。
List<String> _appendCapped(
  List<String> current,
  Iterable<String> add,
  int cap,
) {
  final merged = <String>{...add.toList().reversed, ...current}.toList();
  if (merged.length > cap) merged.removeRange(cap, merged.length);
  return merged;
}

// ---------- 已读 / 已办 / 已推送 ----------

class ActivityFlags {
  const ActivityFlags({
    this.readIds = const {},
    this.doneIds = const {},
    this.clearedIds = const {},
    this.pushSent = const [],
  });

  final Set<String> readIds;
  final Set<String> doneIds;

  /// 用户「一键清除」掉的动态：彻底不再出现（即使源状态还在）。
  final Set<String> clearedIds;

  final List<String> pushSent;

  ActivityFlags copyWith({
    Set<String>? readIds,
    Set<String>? doneIds,
    Set<String>? clearedIds,
    List<String>? pushSent,
  }) {
    return ActivityFlags(
      readIds: readIds ?? this.readIds,
      doneIds: doneIds ?? this.doneIds,
      clearedIds: clearedIds ?? this.clearedIds,
      pushSent: pushSent ?? this.pushSent,
    );
  }
}

final activityFlagsProvider =
    NotifierProvider<ActivityFlagsNotifier, ActivityFlags>(
      ActivityFlagsNotifier.new,
    );

class ActivityFlagsNotifier extends Notifier<ActivityFlags> {
  @override
  ActivityFlags build() {
    final prefs = ActivityPrefs.instance;
    return ActivityFlags(
      readIds: (prefs?.getStringList(ActivityKeys.readIds) ?? const []).toSet(),
      doneIds: (prefs?.getStringList(ActivityKeys.doneIds) ?? const []).toSet(),
      clearedIds: (prefs?.getStringList(ActivityKeys.clearedIds) ?? const [])
          .toSet(),
      pushSent: prefs?.getStringList(ActivityKeys.pushSent) ?? const <String>[],
    );
  }

  /// 一键清除：这些动态以后不再出现（源状态仍在也不显示），直到产生新事件。
  Future<void> clearAll(Iterable<String> ids) async {
    if (ids.isEmpty) return;
    final cleared = _appendCapped(
      state.clearedIds.toList(),
      ids,
      ActivityKeys.clearedCap,
    );
    final read = _appendCapped(
      state.readIds.toList(),
      ids,
      ActivityKeys.readCap,
    );
    state = state.copyWith(clearedIds: cleared.toSet(), readIds: read.toSet());
    final prefs = await ActivityPrefs.resolve();
    await prefs.setStringList(ActivityKeys.clearedIds, cleared);
    await prefs.setStringList(ActivityKeys.readIds, read);
  }

  /// 标记已读（打开消息 / 进入详情时调用）。已处理过的同样视为已读。
  Future<void> markRead(String id) async {
    if (state.readIds.contains(id)) return;
    final next = _appendCapped(state.readIds.toList(), [
      id,
    ], ActivityKeys.readCap);
    state = state.copyWith(readIds: next.toSet());
    final prefs = await ActivityPrefs.resolve();
    await prefs.setStringList(ActivityKeys.readIds, next);
  }

  /// 标记已处理：从列表移除（业务事项已完成）。
  Future<void> markDone(String id) async {
    final next = _appendCapped(state.doneIds.toList(), [
      id,
    ], ActivityKeys.doneCap);
    state = state.copyWith(
      readIds: {...state.readIds, id},
      doneIds: next.toSet(),
    );
    final prefs = await ActivityPrefs.resolve();
    await prefs.setStringList(ActivityKeys.doneIds, next);
    await prefs.setStringList(ActivityKeys.readIds, state.readIds.toList());
  }

  /// 清掉某条动态的「已处理 / 已推送」标记（状态源恢复后调用）。
  ///
  /// 用途：像「无障碍权限被关」这种固定 id 的待办，用户点过「不处理」后
  /// 标记会永久留着；权限恢复时清一次，下次再被关掉才能重新提醒。
  Future<void> resetFlags(String id) async {
    final done = [
      for (final e in state.doneIds)
        if (e != id) e,
    ];
    final pushed = [
      for (final e in state.pushSent)
        if (e != id) e,
    ];
    final doneChanged = done.length != state.doneIds.length;
    final pushedChanged = pushed.length != state.pushSent.length;
    if (!doneChanged && !pushedChanged) return;
    state = state.copyWith(doneIds: done.toSet(), pushSent: pushed);
    final prefs = await ActivityPrefs.resolve();
    if (doneChanged) await prefs.setStringList(ActivityKeys.doneIds, done);
    if (pushedChanged) await prefs.setStringList(ActivityKeys.pushSent, pushed);
  }

  /// 一键全部已读。
  Future<void> markAllRead(Iterable<String> ids) async {
    final next = _appendCapped(
      state.readIds.toList(),
      ids,
      ActivityKeys.readCap,
    );
    state = state.copyWith(readIds: next.toSet());
    final prefs = await ActivityPrefs.resolve();
    await prefs.setStringList(ActivityKeys.readIds, next);
  }

  /// 记录已推送的状态栏消息（防同一条反复打扰）。
  Future<void> markPushed(Iterable<String> ids) async {
    if (ids.isEmpty) return;
    final next = _appendCapped(state.pushSent, ids, ActivityKeys.pushCap);
    state = state.copyWith(pushSent: next);
    final prefs = await ActivityPrefs.resolve();
    await prefs.setStringList(ActivityKeys.pushSent, next);
  }
}

// ---------- 会话事件（备份成功 / 导入完成等） ----------

final activitySessionProvider =
    NotifierProvider<ActivitySessionNotifier, List<ActivityMessage>>(
      ActivitySessionNotifier.new,
    );

class ActivitySessionNotifier extends Notifier<List<ActivityMessage>> {
  @override
  List<ActivityMessage> build() => const [];

  /// 清空本次会话记录（一键清除时调用）。
  void removeAll() {
    if (state.isEmpty) return;
    state = const [];
  }

  /// 记录一条本次会话内发生的事件（重启即清空，属预期语义）。
  void add(ActivityMessage message) {
    if (state.any((m) => m.id == message.id)) return;
    state = [message, ...state];
  }

  /// 便捷入口：记录类（备份成功 / 导入完成…）。
  void addRecord({
    required String type,
    required String title,
    String? body,
    ActivityRelated? related,
    List<String> searchParts = const [],
  }) {
    final now = DateTime.now().millisecondsSinceEpoch;
    add(
      ActivityMessage(
        id: '$type:$now',
        type: type,
        category: ActivityCategory.record,
        title: title,
        body: body,
        time: now,
        status: ActivityStatus.done,
        related: related,
        searchParts: searchParts,
      ),
    );
  }

  /// 便捷入口：待处理（需要用户采取行动，如导入异常）。
  void addPending({
    required String type,
    required String title,
    String? body,
    ActivityRelated? related,
    List<String> searchParts = const [],
  }) {
    final now = DateTime.now().millisecondsSinceEpoch;
    add(
      ActivityMessage(
        id: '$type:$now',
        type: type,
        category: ActivityCategory.pending,
        title: title,
        body: body,
        time: now,
        related: related,
        searchParts: searchParts,
      ),
    );
  }
}

// ---------- 自动记账：无障碍权限被关的待办 ----------

/// 「无障碍权限被系统关掉」的状态：null = 正常；非 null = 丢失时刻（毫秒）。
///
/// 成不成立的判定条件（**都要满足**）：
/// 1. 用户在 App 内**开着**自动记账（`auto_capture_enabled`）；
/// 2. 系统里的无障碍权限确实是关的（原生 `status.permissionEnabled == false`）。
///
/// 用户自己在 App 里关掉自动记账不算权限丢失，不该再冒待办/通知。
final autoCapturePermissionLossProvider =
    NotifierProvider<AutoCapturePermissionLossNotifier, int?>(
      AutoCapturePermissionLossNotifier.new,
    );

class AutoCapturePermissionLossNotifier extends Notifier<int?> {
  @override
  int? build() {
    // 状态源 = 原生状态（启动 / 回前台 / 进自动记账页 / 从系统设置返回时刷新）。
    ref.listen(autoCaptureStatusProvider, (previous, next) {
      final status = next.valueOrNull;
      if (status == null) return;
      unawaited(_apply(status));
    });
    // 监听建立前状态可能已经就绪（provider 被缓存），补一次判定。
    final cached = ref.read(autoCaptureStatusProvider).valueOrNull;
    if (cached != null) {
      unawaited(Future<void>.microtask(() => _apply(cached)));
    }
    // 两个入口开关变化时也重新判定（开关关掉就不该再冒待办）。
    ref.listen(autoCaptureSettingsProvider, (_, __) {
      final status = ref.read(autoCaptureStatusProvider).valueOrNull;
      if (status != null) unawaited(_apply(status));
    });
    ref.listen(screenCaptureSettingsProvider, (_, __) {
      final status = ref.read(autoCaptureStatusProvider).valueOrNull;
      if (status != null) unawaited(_apply(status));
    });
    ref.listen(rootCaptureSettingsProvider, (_, __) {
      final status = ref.read(autoCaptureStatusProvider).valueOrNull;
      if (status != null) unawaited(_apply(status));
    });
    return null;
  }

  Future<void> _apply(AutoCaptureStatus status) async {
    // 识屏记账 = 自动监测 + 手动识别，任一开着且无障碍权限被关掉都要提醒。
    final enabled =
        ref.read(autoCaptureSettingsProvider).enabled ||
        ref.read(screenCaptureSettingsProvider).enabled;
    if (!status.supported || !enabled) {
      state = null;
      return;
    }
    final root = ref.read(rootCaptureSettingsProvider);
    final permissionOk =
        (root.enabled && root.granted) || status.permissionEnabled;
    if (permissionOk) {
      final wasLost = state != null;
      state = null;
      // 权限恢复正常：清掉「不处理 / 已提醒」标记，否则下次再被系统关掉时
      // 会被旧的已办标记永久压住、永远不提醒（App 没运行时恢复也一样要清）。
      await ref
          .read(activityFlagsProvider.notifier)
          .resetFlags(kAutoCapturePermissionTodoId);
      if (wasLost) {
        // 待办已经随状态消失，状态栏那条提醒也一起撤掉。
        await ref
            .read(activityPushControllerProvider)
            .dismissSystemNotification(kAutoCapturePermissionTodoId);
      }
      return;
    }
    // ROOT 模式下权限是 root 授权：不沿用「无障碍被关」的待办文案，
    // 由 ROOT 权限页 / 识屏记账页提示用户重新授权。
    if (root.enabled) {
      state = null;
      return;
    }
    if (state != null) return;
    state = DateTime.now().millisecondsSinceEpoch;
    // 没有无障碍权限就不启动前台服务（见 AutoCaptureNotifier.ensureTrigger），
    // 改由状态栏通知 + App 内待办告诉用户。
    await ref
        .read(activityPushControllerProvider)
        .notifyCapturePermissionLost();
  }
}

// ---------- 聚合列表与计数 ----------

/// 当前应展示的动态（已读状态已合并；已处理的不出现）。
final activityMessagesProvider = Provider<List<ActivityEntry>>((ref) {
  final flags = ref.watch(activityFlagsProvider);
  final session = ref.watch(activitySessionProvider);
  final voiceQueue = ref.watch(voiceAiQueueProvider);
  final backup = ref.watch(autoBackupProvider);
  final update = ref.watch(updateProvider);
  final recurring =
      ref.watch(recurringExecutionsProvider).value ??
      const <RecurringExecution>[];
  // 自动记账：候选表就是事实来源，pending 行投影成待办，确认/取消后自动消失。
  final captureDrafts =
      ref.watch(autoCapturePendingProvider).value ?? const <AutoCaptureDraft>[];
  // 无障碍权限被关：只在「用户开着自动记账、权限确实没了」时才投影成待办。
  final captureEnabled =
      ref.watch(autoCaptureSettingsProvider).enabled ||
      ref.watch(screenCaptureSettingsProvider).enabled;
  final permissionLostAt = ref.watch(autoCapturePermissionLossProvider);
  // 备份提醒：超过 7 天没有成功备份（手动/定时任意一种）就投影成一条通知。
  // 开关关掉时整条消息不生成；从未备份过时用「首次启用提醒」的时间做基线。
  final reminder = ref.watch(backupReminderProvider);
  final overdue = reminder.enabled
      ? backupOverdueStatus(lastBackupAt: reminder.baseline)
      : null;
  // 预算提醒：由提醒事件（即将耗尽阈值 / 100% 去重）投影而来，临时免打扰按周期过滤。
  final budgetCenter = ref.watch(budgetReminderCenterProvider).valueOrNull;
  final budgetMessages = budgetCenter == null
      ? const <ActivityMessage>[]
      : buildBudgetReminderMessages(
          events: budgetCenter.events,
          mutes: budgetCenter.mutes,
        );

  final messages = aggregateActivity(
    ActivitySources(
      backupError: backup.lastError,
      backupErrorAt: backup.lastErrorAt,
      backupErrorCode: backup.lastErrorCode,
      autoBackupMessages: backup.messagesEnabled,
      backupOverdue: overdue,
      backupOverdueEpoch: reminder.epoch,
      backupNever: reminder.lastBackupAt <= 0,
      // 同一个版本只提醒一次：只有「本次启动首次检测到」才生成这条消息。
      // 之后每次启动 update.firstNotice 为 false，动态中心里不会再冒出来，
      // 也就不会再有红点 / 状态栏通知反复打扰（详见 UpdateNotifier）。
      updateVersion: update.hasUpdate && update.firstNotice
          ? update.release?.version
          : null,
      updatePublishedAt: update.release?.publishedAt?.millisecondsSinceEpoch,
      sessionEvents: session,
      recurringEvents: buildRecurringMessages(recurring),
      captureEvents: buildAutoCaptureMessages(captureDrafts),
      capturePermissionLostAt: captureEnabled ? permissionLostAt : null,
      budgetEvents: budgetMessages,
    ),
  );

  // 上次退出 App 时没处理完的语音记账文本：投影成一条待办（用户选继续/取消）。
  final interrupted = voiceQueue.interrupted;
  final all = <ActivityMessage>[...messages];
  if (interrupted.isNotEmpty) {
    all.add(
      ActivityMessage(
        id: 'voiceAiInterrupted:${interrupted.first.id}',
        type: 'voiceAiInterrupted',
        category: ActivityCategory.pending,
        title: '上次语音记账的 AI 处理没完成',
        body:
            '退出 App 时还有 ${interrupted.length} 条语音记账文本没交给 AI 处理。'
            '点开选择「继续」或「取消」。',
        time: interrupted.first.submittedAt,
        related: const ActivityRelated('voiceAiQueue'),
        searchParts: const ['语音记账', '语音', 'AI', '未处理', '继续', '取消'],
      ),
    );
    all.sort((a, b) => b.time.compareTo(a.time));
  }

  return [
    for (final m in all)
      if (!flags.clearedIds.contains(m.id))
        ActivityEntry(
          m,
          read: flags.readIds.contains(m.id),
          done: flags.doneIds.contains(m.id),
        ),
  ];
});

/// 未读消息数（底栏红点 / 「我的」页胶囊）。
final activityUnreadCountProvider = Provider<int>((ref) {
  final entries = ref.watch(activityMessagesProvider);
  return entries.where((e) => !e.read).length;
});

/// 待处理事项数（橙胶囊）。
final activityPendingCountProvider = Provider<int>((ref) {
  final entries = ref.watch(activityMessagesProvider);
  return entries.where((e) => e.isPending).length;
});

// ---------- 状态栏通知偏好 ----------

class ActivityPushSettings {
  const ActivityPushSettings({
    required this.enabled,
    required this.categories,
    this.recurring = true,
  });

  /// 状态栏通知总开关。**默认关闭**：用户主动打开时才申请系统通知权限。
  final bool enabled;

  /// 允许弹状态栏的分类。
  final Set<ActivityCategory> categories;

  /// 周期记账扣款时即时提醒（前台也弹，不等到切后台）。
  final bool recurring;

  bool allows(ActivityCategory category) =>
      enabled && categories.contains(category);

  bool get allowsRecurring => enabled && recurring;

  static const Set<ActivityCategory> defaults = {
    ActivityCategory.pending,
    ActivityCategory.notice,
  };

  ActivityPushSettings copyWith({
    bool? enabled,
    Set<ActivityCategory>? categories,
    bool? recurring,
  }) {
    return ActivityPushSettings(
      enabled: enabled ?? this.enabled,
      categories: categories ?? this.categories,
      recurring: recurring ?? this.recurring,
    );
  }
}

final activityPushSettingsProvider =
    NotifierProvider<ActivityPushSettingsNotifier, ActivityPushSettings>(
      ActivityPushSettingsNotifier.new,
    );

class ActivityPushSettingsNotifier extends Notifier<ActivityPushSettings> {
  @override
  ActivityPushSettings build() {
    final prefs = ActivityPrefs.instance;
    final raw = prefs?.getStringList(ActivityKeys.pushCategories);
    return ActivityPushSettings(
      enabled: prefs?.getBool(ActivityKeys.pushEnabled) ?? false,
      categories: raw == null
          ? ActivityPushSettings.defaults
          : raw.map(ActivityCategoryX.parse).toSet(),
      recurring: prefs?.getBool(ActivityKeys.recurringPush) ?? true,
    );
  }

  Future<void> setEnabled(bool value) async {
    state = state.copyWith(enabled: value);
    final prefs = await ActivityPrefs.resolve();
    await prefs.setBool(ActivityKeys.pushEnabled, value);
  }

  Future<void> setCategory(ActivityCategory category, bool allowed) async {
    final next = {...state.categories};
    if (allowed) {
      next.add(category);
    } else {
      next.remove(category);
    }
    state = state.copyWith(categories: next);
    final prefs = await ActivityPrefs.resolve();
    await prefs.setStringList(
      ActivityKeys.pushCategories,
      next.map((c) => c.name).toList(),
    );
  }

  Future<void> setRecurring(bool allowed) async {
    state = state.copyWith(recurring: allowed);
    final prefs = await ActivityPrefs.resolve();
    await prefs.setBool(ActivityKeys.recurringPush, allowed);
  }
}

// ---------- 深链：通知点击后要打开的消息 ----------

/// 非空时，App 外壳会打开动态中心并定位该条消息（值 = 消息指纹，或 [kActivityCenterPayload]）。
final activityOpenProvider = StateProvider<String?>((ref) => null);

/// 合并推送的 payload：只打开动态中心列表，不定位具体某条。
const String kActivityCenterPayload = '__activity_center__';

// ---------- 状态栏推送控制 ----------

final activityPushControllerProvider = Provider<ActivityPushController>(
  (ref) => ActivityPushController(ref),
);

class ActivityPushController {
  ActivityPushController(this._ref);

  final Ref _ref;
  bool _initialized = false;

  /// 初始化平台通道（仅 Android/iOS 有实现；Web/桌面为 no-op）。
  /// 同时处理「通知点击冷启动 App」的场景。
  Future<void> bootstrap() async {
    if (_initialized) return;
    _initialized = true;
    await LocalNotificationPlatform.init(onTap: _handlePayload);
    final launchPayload = await LocalNotificationPlatform.launchPayload();
    if (launchPayload != null && launchPayload.isNotEmpty) {
      _handlePayload(launchPayload);
    }
  }

  void _handlePayload(String payload) {
    _ref.read(activityOpenProvider.notifier).state = payload;
  }

  /// 申请系统通知权限（Android / iOS）。
  ///
  /// 走 permission_handler：查状态 → 弹系统授权对话框 → 永久拒绝时跳系统
  /// 设置页。插件自带的 requestNotificationsPermission() 在 MIUI 上不弹窗，
  /// 所以不作为主路径。
  Future<bool> requestPermission() => NotificationPermission.request();

  /// 当前是否已有通知权限（设置页展示用，不弹窗）。
  Future<bool> hasPermission() => NotificationPermission.isGranted();

  /// 当前平台是否存在状态栏通知通道（Web / 桌面为 false）。
  ///
  /// 设置页据此决定「无权限时是否强制关闭总开关」：平台没有通道时
  /// [hasPermission] 恒为 false，若照样关开关会把用户设置反复清掉。
  bool get supportsStatusBar => NotificationPermission.supported;

  /// App 退到后台时补推：把「还没推送过的未读 / 待处理」合并成一条。
  ///
  /// 前台不推（用户正看着 App，红点够了），所以真正的提醒时机就是这一刻。
  Future<int> flushOnBackground() async {
    final settings = _ref.read(activityPushSettingsProvider);
    if (!settings.enabled) return 0;

    final entries = _ref.read(activityMessagesProvider);
    final flags = _ref.read(activityFlagsProvider);
    final sent = flags.pushSent.toSet();

    final candidates = [
      for (final e in entries)
        if (settings.allows(e.category) &&
            !sent.contains(e.id) &&
            (!e.read || e.isPending) &&
            // 周期记账已在扣款当下即时推送，切后台不再重复提醒。
            !(settings.recurring && e.message.type == 'recurringGenerated'))
          e,
    ];
    if (candidates.isEmpty) return 0;

    if (candidates.length == 1) {
      final only = candidates.first;
      await LocalNotificationPlatform.show(
        id: activityPushIdOf(only.id),
        title: only.message.title,
        body: only.message.body ?? '',
        category: only.category,
        payload: only.id,
      );
    } else {
      final pending = candidates.where((e) => e.isPending).length;
      final others = candidates.length - pending;
      final parts = [
        if (pending > 0) '待处理 $pending 条',
        if (others > 0) '未读 $others 条',
      ];
      await LocalNotificationPlatform.show(
        id: activityPushIdOf(kActivityCenterPayload),
        title: '有 ${candidates.length} 条动态待查看',
        body: parts.join(' · '),
        category: ActivityCategory.pending,
        payload: kActivityCenterPayload,
      );
    }

    await _ref
        .read(activityFlagsProvider.notifier)
        .markPushed(candidates.map((e) => e.id));
    return candidates.length;
  }

  /// 周期记账扣款成功后的即时状态栏通知（前台也发）。
  ///
  /// 只在用户打开了状态栏提醒总开关时发送；App 内消息始终会有。
  /// 一次补记多笔合并成一条，避免连续弹七八条。
  Future<void> notifyRecurringGenerated({
    required int count,
    int backfilled = 0,
  }) async {
    final settings = _ref.read(activityPushSettingsProvider);
    if (!settings.allowsRecurring || count <= 0) return;
    final onlyBackfill = backfilled > 0 && backfilled == count;
    final title = onlyBackfill ? '已补记 $count 笔周期账单' : '周期记账已自动生成';
    final body = count == 1 ? '可点开动态中心编辑或撤销本次记录' : '共 $count 笔，点开动态中心查看明细';
    await LocalNotificationPlatform.show(
      id: activityPushIdOf(
        'recurringGenerated:${DateTime.now().millisecondsSinceEpoch}',
      ),
      title: title,
      body: body,
      category: ActivityCategory.record,
      payload: kActivityCenterPayload,
    );
  }

  /// 「无障碍权限被系统关掉」的状态栏提醒。
  ///
  /// 与普通动态推送的区别：**不受「状态栏提醒」总开关约束**——原本常驻状态栏
  /// 的「一键识别」前台服务正是因为这个权限才存在，它被关掉等于功能静默失效；
  /// 只要用户开着自动记账且授了通知权限，就必须让他知道。同一次丢失只提醒
  /// 一次（已推送标记在权限恢复时清掉，下次再关会重新提醒）。
  Future<void> notifyCapturePermissionLost() async {
    final flags = _ref.read(activityFlagsProvider);
    if (flags.pushSent.contains(kAutoCapturePermissionTodoId)) return;
    if (!await NotificationPermission.isGranted()) return;
    await LocalNotificationPlatform.show(
      id: activityPushIdOf(kAutoCapturePermissionTodoId),
      title: '识屏记账已暂停：无障碍权限被关闭',
      body: '打开 XuPurse 点「去处理」重新开启；开了识屏记账才会提醒你这件事。',
      category: ActivityCategory.pending,
      payload: kAutoCapturePermissionTodoId,
    );
    await _ref.read(activityFlagsProvider.notifier).markPushed([
      kAutoCapturePermissionTodoId,
    ]);
  }

  /// 标记已读/已办后撤掉对应的状态栏通知，避免残留。
  ///
  /// 不判「状态栏提醒」总开关：无障碍权限提醒那条是绕过总开关发的，关闭时
  /// 同样要能撤掉（对没发过的 id 调用 cancel 无副作用）。
  Future<void> dismissSystemNotification(String messageId) async {
    await LocalNotificationPlatform.cancel(activityPushIdOf(messageId));
  }
}
