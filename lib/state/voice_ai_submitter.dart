/// 语音记账后台 AI 队列：串行处理、持久化、30 秒超时与结果跳转。
///
/// 设计：
/// - 用户点「提交给 AI」只是把识别文本入队（立即返回，Toast + 进度通知）；
/// - 队列一次只处理一条（互斥）：上一条 AI 没返回时，新提交的文本先保存，
///   等上一条完成后自动接着发送；
/// - 每次 AI 请求 30 秒超时，超时/失败不再继续，往动态中心写一条「通知」类消息；
/// - 队列持久化到 SharedPreferences：App 被完全退出时未处理完的文本不会丢，
///   下次启动会投影成动态中心里一条「待处理」事项，用户可选择「继续」或「取消」；
/// - AI 返回时若距提交 ≤5 秒：单条明细 → 自动打开识屏记账结果页；多条 → 打开动态中心。
library;

import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/database/app_database.dart';
import '../data/notifications/local_notification_platform.dart';
import '../domain/activity/activity_message.dart';
import '../domain/ai/ai_capability.dart';
import '../domain/ai/ai_config.dart';
import '../domain/ai/ai_types.dart';
import '../domain/ai_bookkeeping/ai_bill_draft.dart';
import '../domain/ai_bookkeeping/ai_bill_parser.dart';
import '../domain/ai_bookkeeping/ai_bookkeeping_engine.dart';
import '../domain/ai_bookkeeping/ai_draft_saver.dart';
import '../domain/ai_bookkeeping/ai_source.dart';
import 'activity_provider.dart';
import 'auto_capture_provider.dart';
import 'providers.dart';
import 'voice_ai_gate.dart';

/// 一条待 AI 处理的语音识别文本。
class VoiceAiJob {
  const VoiceAiJob({
    required this.id,
    required this.text,
    required this.submittedAt,
  });

  final String id;
  final String text;

  /// 用户点击提交的时间（毫秒），用于「5 秒内返回」的自动跳转判断。
  final int submittedAt;

  Map<String, Object?> toJson() => {
    'id': id,
    'text': text,
    'submittedAt': submittedAt,
  };

  static VoiceAiJob? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final id = raw['id']?.toString() ?? '';
    final text = raw['text']?.toString() ?? '';
    final at = (raw['submittedAt'] as num?)?.toInt() ?? 0;
    if (id.isEmpty || text.trim().isEmpty) return null;
    return VoiceAiJob(
      id: id,
      text: text,
      submittedAt: at > 0 ? at : DateTime.now().millisecondsSinceEpoch,
    );
  }
}

/// 队列状态：interrupted = 上次进程遗留（等用户继续/取消）；jobs = 本次会话排队。
class VoiceAiQueueState {
  const VoiceAiQueueState({
    this.interrupted = const [],
    this.jobs = const [],
    this.processing = false,
  });

  final List<VoiceAiJob> interrupted;
  final List<VoiceAiJob> jobs;
  final bool processing;

  bool get hasInterrupted => interrupted.isNotEmpty;

  VoiceAiQueueState copyWith({
    List<VoiceAiJob>? interrupted,
    List<VoiceAiJob>? jobs,
    bool? processing,
  }) => VoiceAiQueueState(
    interrupted: interrupted ?? this.interrupted,
    jobs: jobs ?? this.jobs,
    processing: processing ?? this.processing,
  );
}

/// 语音记账结果自动跳转：非空时由 App 外壳（main.dart）打开对应待确认草稿的
/// 识屏记账结果页（仅当 AI 在提交后 5 秒内返回且只有一条明细时写入）。
final voiceAiResultOpenProvider = StateProvider<String?>((ref) => null);

final voiceAiQueueProvider =
    NotifierProvider<VoiceAiQueueNotifier, VoiceAiQueueState>(
      VoiceAiQueueNotifier.new,
    );

class VoiceAiQueueNotifier extends Notifier<VoiceAiQueueState> {
  static const String _prefsKey = 'voice_ai_queue_v1';
  static SharedPreferences? _prefsCache;
  static VoiceAiQueueState? _initial;
  static int _seq = 0;

  /// 在 main() 里 runApp 之前调用：加载上次未处理完的文本。
  static Future<void> init() async {
    _prefsCache = await SharedPreferences.getInstance();
    _initial = _restore(_prefsCache);
  }

  static VoiceAiQueueState _restore(SharedPreferences? prefs) {
    final raw = prefs?.getString(_prefsKey);
    if (raw == null || raw.trim().isEmpty) return const VoiceAiQueueState();
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return const VoiceAiQueueState();
      final all = <VoiceAiJob>[];
      final seen = <String>{};
      for (final key in const ['interrupted', 'jobs']) {
        final list = decoded[key];
        if (list is! List) continue;
        for (final item in list) {
          final job = VoiceAiJob.fromJson(item);
          if (job != null && seen.add(job.id)) all.add(job);
        }
      }
      if (all.isEmpty) return const VoiceAiQueueState();
      // 上次进程留下的（排队中/处理中）一律先交给用户决定继续或取消。
      return VoiceAiQueueState(interrupted: List.unmodifiable(all));
    } catch (_) {
      return const VoiceAiQueueState();
    }
  }

  @override
  VoiceAiQueueState build() {
    final initial = _initial;
    _initial = null;
    return initial ?? const VoiceAiQueueState();
  }

  /// 用户提交录音文本：入队并持久化，若当前空闲立即开始串行处理。
  Future<void> enqueue(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    _seq++;
    final job = VoiceAiJob(
      id: 'vj:$now:$_seq',
      text: trimmed,
      submittedAt: now,
    );
    state = state.copyWith(jobs: [...state.jobs, job]);
    await _persist();
    unawaited(_drain());
  }

  /// 继续处理上次遗留的任务。
  Future<void> continueInterrupted() async {
    if (state.interrupted.isEmpty) return;
    state = state.copyWith(
      jobs: [...state.interrupted, ...state.jobs],
      interrupted: const [],
    );
    await _persist();
    unawaited(_drain());
  }

  /// 取消上次遗留的任务（文本丢弃）。
  Future<void> cancelInterrupted() async {
    if (state.interrupted.isEmpty) return;
    state = state.copyWith(interrupted: const []);
    await _persist();
  }

  Future<void> _persist() async {
    try {
      final prefs = _prefsCache ??= await SharedPreferences.getInstance();
      await prefs.setString(
        _prefsKey,
        jsonEncode({
          'interrupted': [for (final j in state.interrupted) j.toJson()],
          'jobs': [for (final j in state.jobs) j.toJson()],
        }),
      );
    } catch (_) {
      // 持久化失败不影响本次处理；只是失去 App 退出后的恢复能力。
    }
  }

  /// 串行处理：一次只跑一个 AI 请求。
  Future<void> _drain() async {
    if (state.processing || state.jobs.isEmpty) return;
    state = state.copyWith(processing: true);
    try {
      while (state.jobs.isNotEmpty) {
        final job = state.jobs.first;
        try {
          await _process(job);
        } catch (_) {
          // _process 内部已有失败兜底；无论如何移除当前 job，避免队列卡死。
        }
        if (state.jobs.any((j) => j.id == job.id)) {
          final remaining = [
            for (final j in state.jobs)
              if (j.id != job.id) j,
          ];
          state = state.copyWith(jobs: remaining);
          await _persist();
        }
      }
    } finally {
      state = state.copyWith(processing: false);
    }
  }

  Future<void> _process(VoiceAiJob job) async {
    final trimmed = job.text.trim();
    final submittedAt = DateTime.fromMillisecondsSinceEpoch(job.submittedAt);
    final jobKey = 'voiceAi:${job.id}';
    final progressNotificationId = activityPushIdOf('voiceAiProgress:$jobKey');

    final aiState = ref.read(aiConfigProvider);
    final config = aiState.current;
    if (config == null ||
        config.apiKey.trim().isEmpty ||
        config.model.trim().isEmpty) {
      await _notifyFailure('还没有配置 AI 模型，请先到「AI 设置」完成配置', jobId: job.id);
      return;
    }
    final caps = ref.read(aiCapabilitiesProvider.notifier);
    final textCap = caps.stateOf(config, AiCapability.textChat);
    final jsonCap = caps.stateOf(config, AiCapability.jsonOutput);
    bool ok(AiCapabilityState s) =>
        s == AiCapabilityState.verified || s == AiCapabilityState.likely;
    if (!ok(textCap) || !ok(jsonCap)) {
      await _notifyFailure(kVoiceAiLockedMessage, jobId: job.id);
      return;
    }

    await _showNotification(
      id: progressNotificationId,
      title: 'AI 正在生成明细…',
      body: '语音记账已提交于 ${_hhmm(submittedAt)}，完成后会通知你',
      payload: kActivityCenterPayload,
    );

    try {
      final List<Category> categories;
      final List<Account> accounts;
      final List<Tag> tags;
      final String baseCurrency;
      try {
        categories = await ref.read(categoriesProvider.future);
        accounts = await ref.read(accountsProvider.future);
        tags = await ref.read(tagsProvider.future);
        baseCurrency = (await ref.read(baseCurrencyProvider.future)).trim();
      } catch (_) {
        await _cancelNotification(progressNotificationId);
        await _notifyFailure('读取当前账本失败，请稍后重试', jobId: job.id);
        return;
      }
      final nowMs = submittedAt.millisecondsSinceEpoch;
      final parseCtx = AiBillParseContext(
        categories: categories,
        accounts: accounts,
        tags: tags,
        baseCurrency: baseCurrency.isEmpty ? 'CNY' : baseCurrency,
        nowMs: nowMs,
      );
      final engine = AiBookkeepingEngine();
      final AiBookkeepingResult result;
      try {
        result = await engine
            .analyzeText(
              config: config,
              text: trimmed,
              systemPrompt: engine.buildSystemPrompt(parseCtx),
              sourceLabel: '语音记账',
              context: parseCtx,
            )
            .timeout(const Duration(seconds: 30));
      } on TimeoutException {
        await _cancelNotification(progressNotificationId);
        await _notifyFailure(
          'AI 在 30 秒内没有返回结果，已停止处理；请检查网络或模型配置后重试',
          jobId: job.id,
          title: '语音记账 AI 处理超时',
        );
        return;
      } on AiApiException catch (e) {
        await _cancelNotification(progressNotificationId);
        await _notifyFailure(_aiErrorText(e), jobId: job.id);
        return;
      } on AiBillFormatException catch (e) {
        await _cancelNotification(progressNotificationId);
        await _notifyFailure('AI 返回格式不符合预期：${e.message}', jobId: job.id);
        return;
      } catch (e) {
        await _cancelNotification(progressNotificationId);
        await _notifyFailure('AI 识别失败：$e', jobId: job.id);
        return;
      }

      // AI 返回时刻（用于 5 秒内自动跳转），在落库/通知之前先记下。
      final returnedFast =
          DateTime.now().difference(submittedAt) <= const Duration(seconds: 5);

      if (!result.isTransaction) {
        await _cancelNotification(progressNotificationId);
        await _notifyFailure(
          '没有识别到交易：${result.reason.isEmpty ? '这句话不像一笔交易' : result.reason}',
          jobId: job.id,
        );
        return;
      }
      if (result.bills.isEmpty) {
        await _cancelNotification(progressNotificationId);
        await _notifyFailure('没有识别到交易明细', jobId: job.id);
        return;
      }

      final saved = await AiDraftSaver(ref.read(autoCaptureRepoProvider)).save(
        bills: result.bills,
        sourceType: kAiSourceVoice,
        sourceApp: '',
        appLabel: '语音记账',
        capturedAt: nowMs,
        model: config.model,
        configName: config.name,
        baseCurrency: parseCtx.baseCurrency,
        reason: result.reason,
      );
      await _cancelNotification(progressNotificationId);
      if (saved.draftIds.isEmpty) {
        await _notifyFailure(
          saved.duplicateBlocked ? '疑似与已入账的交易重复，没有新建草稿' : '没有生成待确认明细',
          jobId: job.id,
        );
        return;
      }

      final single = saved.draftIds.length == 1;
      await _showNotification(
        id: activityPushIdOf('voiceAiDone:$jobKey'),
        title: single
            ? '语音记账已生成待确认明细'
            : '语音记账已生成 ${saved.draftIds.length} 笔待确认明细',
        body: single
            ? '点开查看 AI 生成的明细是否正确；确认后才会入账'
            : 'AI 已生成 ${saved.draftIds.length} 笔明细，点开动态中心逐条确认；确认前不会入账',
        payload: single
            ? 'autoCapture:${saved.draftIds.first}'
            : kActivityCenterPayload,
      );
      // 已发过通知：标记这些待确认消息已推送，避免切后台时重复提醒。
      await ref.read(activityFlagsProvider.notifier).markPushed([
        for (final id in saved.draftIds) 'autoCapture:$id',
      ]);
      if (returnedFast) {
        if (single) {
          ref.read(voiceAiResultOpenProvider.notifier).state =
              saved.draftIds.first;
        } else {
          ref.read(activityOpenProvider.notifier).state =
              kActivityCenterPayload;
        }
      }
    } catch (e) {
      await _cancelNotification(progressNotificationId);
      await _notifyFailure('生成明细失败：$e', jobId: job.id);
    }
  }

  /// 失败结果：动态中心写一条「通知」类消息，同时发一条通知类状态栏消息。
  Future<void> _notifyFailure(
    String message, {
    required String jobId,
    String title = '语音记账没有生成明细',
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final msgId = 'voiceAiFailed:$jobId';
    await _showNotification(
      id: activityPushIdOf(msgId),
      title: title,
      body: message,
      payload: kActivityCenterPayload,
      category: ActivityCategory.notice,
    );
    ref
        .read(activitySessionProvider.notifier)
        .add(
          ActivityMessage(
            id: msgId,
            type: 'voiceAiFailed',
            category: ActivityCategory.notice,
            title: title,
            body: message,
            time: now,
            status: ActivityStatus.done,
            related: ActivityRelated('voiceAi', jobId),
            searchParts: const ['语音记账', '语音', 'AI', '失败', '超时'],
          ),
        );
  }

  Future<void> _showNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
    ActivityCategory category = ActivityCategory.pending,
  }) async {
    await LocalNotificationPlatform.show(
      id: id,
      title: title,
      body: body,
      category: category,
      payload: payload,
    );
  }

  Future<void> _cancelNotification(int id) async {
    await LocalNotificationPlatform.cancel(id);
  }

  static String _hhmm(DateTime dt) {
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(dt.hour)}:${two(dt.minute)}';
  }

  static String _aiErrorText(AiApiException e) {
    final msg = e.message.trim();
    return switch (e.kind) {
      AiApiErrorKind.auth => 'AI 配置错误：$msg',
      AiApiErrorKind.rateLimit => 'AI 服务限流，请稍后再试：$msg',
      AiApiErrorKind.network || AiApiErrorKind.timeout => 'AI 服务不可用：$msg',
      AiApiErrorKind.unsupportedFeature => '当前 AI 模型不支持该请求方式：$msg',
      AiApiErrorKind.server => 'AI 服务异常：$msg',
      AiApiErrorKind.invalidRequest => 'AI 请求失败：$msg',
      AiApiErrorKind.unknown => 'AI 识别失败：$msg',
    };
  }
}
