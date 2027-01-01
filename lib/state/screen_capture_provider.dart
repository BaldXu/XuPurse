/// 识屏记账状态层：手动识别开关（状态栏常驻通知）、AI 识别开关、截图 → AI → 待确认草稿。
///
/// 识屏记账 = 自动监测 + 手动识别 两个入口，共用无障碍权限与同一张待确认表：
/// - `auto_capture_enabled`：自动监测（无障碍节点监听，见 auto_capture_provider）；
/// - `screen_capture_enabled`：手动识别（状态栏常驻「识别」入口）；
/// - `screen_capture_ai_enabled`：截图识别是否走 AI（仅 AI 已配置且图片能力
///   已验证时生效；关闭时和以前一样走本机 OCR，不消耗 Token）。
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/auto_capture/auto_capture_platform.dart';
import '../data/database/app_database.dart';
import '../data/notifications/notification_permission.dart';
import '../domain/ai/ai_capability.dart';
import '../domain/ai/ai_config.dart';
import '../domain/ai/ai_types.dart';
import '../domain/ai_bookkeeping/ai_bill_draft.dart';
import '../domain/ai_bookkeeping/ai_bill_parser.dart';
import '../domain/ai_bookkeeping/ai_bookkeeping_engine.dart';
import '../domain/auto_capture/auto_capture_models.dart';
import '../domain/screen_capture/screen_capture_models.dart';
import '../domain/services/auto_capture_service.dart';
import 'auto_capture_provider.dart';
import 'providers.dart';

/// 识屏记账设置（全局偏好，跨账本共享）。
class ScreenCaptureSettings {
  const ScreenCaptureSettings({required this.enabled, this.aiEnabled = false});

  /// 手动识别（状态栏常驻入口）开关（默认关；旧版本沿用自动监测开关的初始值）。
  final bool enabled;

  /// AI 识别开关：截图识别是否交给 AI（会消耗 Token）；默认关 = 本机 OCR。
  final bool aiEnabled;

  ScreenCaptureSettings copyWith({bool? enabled, bool? aiEnabled}) =>
      ScreenCaptureSettings(
        enabled: enabled ?? this.enabled,
        aiEnabled: aiEnabled ?? this.aiEnabled,
      );
}

class ScreenCaptureNotifier extends Notifier<ScreenCaptureSettings> {
  static const _keyEnabled = 'screen_capture_enabled';
  static const _keyAiEnabled = 'screen_capture_ai_enabled';

  /// 旧版本：状态栏「一键识别」依附自动记账总开关；迁移时沿用它作为初始值。
  static const _legacyKey = 'auto_capture_enabled';

  static SharedPreferences? _prefsCache;

  static Future<void> init() async {
    _prefsCache = await SharedPreferences.getInstance();
  }

  @override
  ScreenCaptureSettings build() {
    final prefs = _prefsCache;
    var enabled = false;
    var aiEnabled = false;
    if (prefs != null) {
      if (prefs.containsKey(_keyEnabled)) {
        enabled = prefs.getBool(_keyEnabled) ?? false;
      } else {
        enabled = prefs.getBool(_legacyKey) ?? false;
      }
      aiEnabled = prefs.getBool(_keyAiEnabled) ?? false;
    }
    return ScreenCaptureSettings(enabled: enabled, aiEnabled: aiEnabled);
  }

  /// 手动识别开关写入本地并下发原生；随后按权限状态启停常驻通知服务。
  Future<void> setEnabled(bool value) async {
    if (state.enabled != value) {
      state = state.copyWith(enabled: value);
      final prefs = await SharedPreferences.getInstance();
      _prefsCache = prefs;
      await prefs.setBool(_keyEnabled, value);
      try {
        await AutoCapturePlatform.setScreenCaptureConfig(enabled: value);
      } catch (_) {
        // 非 Android 平台没有原生通道；开关状态仍保留在本地。
      }
      ref.invalidate(autoCaptureStatusProvider);
    }
    await ensureTrigger();
  }

  /// AI 识别开关（只有 AI 配置 + 图片能力已验证时才允许打开，由页面把关）。
  Future<void> setAiEnabled(bool value) async {
    if (state.aiEnabled == value) {
      await syncAiConfig();
      return;
    }
    state = state.copyWith(aiEnabled: value);
    final prefs = await SharedPreferences.getInstance();
    _prefsCache = prefs;
    await prefs.setBool(_keyAiEnabled, value);
    await syncAiConfig();
  }

  /// 把「当前是否实际走 AI」下发给原生：
  /// AI 识别开关开着，且当前模型已配置、图片理解能力已验证 → true。
  /// 否则（没配 AI / 能力未知 / 不支持图片 / 开关关闭）→ false，原生走本机 OCR。
  Future<void> syncAiConfig() async {
    final config = ref.read(aiConfigProvider).current;
    final configured =
        config != null &&
        config.apiKey.trim().isNotEmpty &&
        config.model.trim().isNotEmpty;
    final vision = config == null
        ? AiCapabilityState.unknown
        : ref
              .read(aiCapabilitiesProvider.notifier)
              .stateOf(config, AiCapability.vision);
    final effective =
        state.aiEnabled && configured && vision == AiCapabilityState.verified;
    try {
      await AutoCapturePlatform.setScreenCaptureAiConfig(enabled: effective);
    } catch (_) {
      // 非 Android 平台没有原生通道 / 通道异常：忽略。
    }
  }

  Future<void> _startTrigger() async {
    try {
      await AutoCapturePlatform.startTrigger();
    } catch (_) {
      // 通道不存在（桌面 / Web）或后台启动受限：回前台时再试。
    }
  }

  Future<void> _stopTrigger() async {
    try {
      await AutoCapturePlatform.stopTrigger();
    } catch (_) {
      // 忽略。
    }
  }

  /// 按权限状态启停常驻通知（需要通知权限 + 无障碍权限），并同步 AI 识别开关。
  Future<void> ensureTrigger() async {
    // AI 识别也作用于自动监测的截图兜底，与手动识别开关无关，始终同步一次。
    await syncAiConfig();
    if (!state.enabled) {
      await _stopTrigger();
      return;
    }
    if (!NotificationPermission.supported) return;
    try {
      // 先把开关同步给原生：旧版本升级来的用户本地 prefs 有值、原生还没有。
      await AutoCapturePlatform.setScreenCaptureConfig(enabled: true);
      if (!await NotificationPermission.isGranted()) {
        await _stopTrigger();
        return;
      }
      final status = await AutoCapturePlatform.status();
      if (status.supported && status.permissionEnabled) {
        await _startTrigger();
      } else {
        await _stopTrigger();
      }
    } catch (_) {
      // 忽略：页面会按状态展示权限引导。
    }
  }
}

final screenCaptureSettingsProvider =
    NotifierProvider<ScreenCaptureNotifier, ScreenCaptureSettings>(
      ScreenCaptureNotifier.new,
    );

/// 截图理解结果（成功返回草稿 id 列表；失败带提示文案）。
class ScreenCaptureOutcome {
  const ScreenCaptureOutcome({
    this.draftIds = const [],
    this.error,
    this.duplicate = false,
  });

  final List<String> draftIds;
  final String? error;

  /// 疑似与已入账交易重复，未生成新草稿（界面给「仍然新建」入口）。
  final bool duplicate;

  bool get ok => error == null && draftIds.isNotEmpty;
}

final screenCaptureControllerProvider = Provider<ScreenCaptureController>(
  (ref) => ScreenCaptureController(ref),
);

/// 截图记账控制器：取走原生临时截图 → AI 理解 → 待确认草稿。
class ScreenCaptureController {
  ScreenCaptureController(this._ref);

  final Ref _ref;
  bool _taking = false;

  /// 取走原生截好的等待识别截图（只消费一次；没有返回 null）。
  Future<ScreenCaptureShot?> takePendingShot() async {
    if (_taking) return null;
    _taking = true;
    try {
      return await AutoCapturePlatform.takePendingScreenCapture();
    } catch (_) {
      return null;
    } finally {
      _taking = false;
    }
  }

  /// 从临时文件读取截图 → 立即删除文件 → 跑 AI 识别（自动监测兜底用，不弹页面）。
  Future<ScreenCaptureOutcome> processFromFile(
    ScreenCaptureShot shot, {
    bool forceNew = false,
  }) async {
    Uint8List? bytes;
    try {
      final raw = await AutoCapturePlatform.readScreenCaptureBytes(shot.path);
      bytes = raw == null ? null : Uint8List.fromList(raw);
    } catch (_) {
      bytes = null;
    } finally {
      await AutoCapturePlatform.deleteScreenCaptureFile(shot.path);
    }
    if (bytes == null || bytes.isEmpty) {
      return const ScreenCaptureOutcome(error: '截图文件已失效，请重新截取');
    }
    return process(shot, bytes, forceNew: forceNew);
  }

  /// 对一张截图跑统一 AI 记账理解引擎并生成草稿。
  ///
  /// [imageBytes] 由调用方从临时截图读出后传入（临时文件随即删除）；
  /// AI 生成的明细只进待确认表，用户确认后才真正入账。
  Future<ScreenCaptureOutcome> process(
    ScreenCaptureShot shot,
    Uint8List imageBytes, {
    bool forceNew = false,
  }) async {
    if (imageBytes.isEmpty) {
      return const ScreenCaptureOutcome(error: '截图文件已失效，请重新截取');
    }
    final bytes = imageBytes;

    final aiState = _ref.read(aiConfigProvider);
    final config = aiState.current;
    if (config == null ||
        config.apiKey.trim().isEmpty ||
        config.model.trim().isEmpty) {
      return const ScreenCaptureOutcome(error: '还没有配置 AI 模型，请先到「AI 设置」完成配置');
    }
    final vision = _ref
        .read(aiCapabilitiesProvider.notifier)
        .stateOf(config, AiCapability.vision);
    if (vision == AiCapabilityState.unsupported) {
      return const ScreenCaptureOutcome(
        error: '当前 AI 模型不支持图片输入，请在「AI 设置」里更换或重新测试',
      );
    }

    final List<Category> categories;
    final List<Account> accounts;
    final List<Tag> tags;
    final String baseCurrency;
    try {
      categories = await _ref.read(categoriesProvider.future);
      accounts = await _ref.read(accountsProvider.future);
      tags = await _ref.read(tagsProvider.future);
      baseCurrency = (await _ref.read(baseCurrencyProvider.future)).trim();
    } catch (_) {
      return const ScreenCaptureOutcome(error: '读取当前账本失败，请稍后重试');
    }
    final nowMs = DateTime.now().millisecondsSinceEpoch;

    final context = AiBillParseContext(
      categories: categories,
      accounts: accounts,
      tags: tags,
      baseCurrency: baseCurrency.isEmpty ? 'CNY' : baseCurrency,
      nowMs: nowMs,
    );

    final engine = AiBookkeepingEngine();
    final AiBookkeepingResult result;
    try {
      result = await engine.analyzeImage(
        config: config,
        imageBytes: bytes,
        systemPrompt: engine.buildSystemPrompt(context),
        sourceLabel: shot.label,
        capturedAt: shot.capturedAt,
        context: context,
      );
    } on AiApiException catch (e) {
      return ScreenCaptureOutcome(error: _aiErrorText(e));
    } on AiBillFormatException catch (e) {
      return ScreenCaptureOutcome(error: 'AI 返回格式不符合预期：${e.message}');
    } catch (e) {
      return ScreenCaptureOutcome(error: '识别失败：$e');
    }

    if (!result.isTransaction) {
      return ScreenCaptureOutcome(
        error:
            '没有识别到交易：${result.reason.isEmpty ? '这页不像已发生的交易' : result.reason}',
      );
    }
    if (result.bills.isEmpty) {
      return const ScreenCaptureOutcome(error: '没有识别到交易明细');
    }

    final repo = _ref.read(autoCaptureRepoProvider);
    final ids = <String>[];
    var duplicateBlocked = false;
    for (final bill in result.bills) {
      final candidate = _candidateOf(shot: shot, bill: bill);
      final fingerprint = AutoCaptureService.fingerprintOf(candidate);
      final existing = await repo.findByFingerprint(fingerprint);
      final aiResult = jsonEncode({
        'engine': 'ai_bookkeeping',
        'model': config.model,
        'configName': config.name,
        'confidence': bill.confidence,
        'needsConfirm': bill.needsConfirm,
        'evidence': bill.evidence,
        'currencyCode': bill.currencyCode,
        'baseCurrency': context.baseCurrency,
        'reason': result.reason,
      });
      if (existing != null && existing.status == 'confirmed' && !forceNew) {
        // 疑似与已入账的交易重复：不覆盖、不直接新建，交给用户决定。
        duplicateBlocked = true;
        continue;
      }
      final useFingerprint = forceNew && existing != null
          ? '$fingerprint|again${nowMs + ids.length}'
          : fingerprint;
      final id = await repo.upsertAiDraft(
        fingerprint: useFingerprint,
        candidate: candidate,
        categoryId: bill.categoryId,
        categoryName: bill.categoryName,
        accountId: bill.accountId,
        currencyCode: bill.currencyCode,
        tagIds: bill.tagIds,
        aiResult: aiResult,
      );
      if (!ids.contains(id)) ids.add(id);
    }

    if (ids.isEmpty && duplicateBlocked) {
      return const ScreenCaptureOutcome(
        error: '疑似与已入账的交易重复，没有新建草稿。如确实要再记一笔，可以点「仍然新建」',
        duplicate: true,
      );
    }
    return ScreenCaptureOutcome(draftIds: List.unmodifiable(ids));
  }

  TransactionCandidate _candidateOf({
    required ScreenCaptureShot shot,
    required AiBillDraft bill,
  }) {
    final missing = <String>[
      if (bill.amount == null) 'amount',
      if (bill.merchant == null) 'merchant',
      if (bill.time == null) 'time',
      if (bill.txId == null) 'txId',
    ];
    return TransactionCandidate(
      sourceApp: shot.packageName,
      appLabel: shot.label,
      amount: bill.amount,
      merchant: bill.merchant,
      time: bill.time ?? shot.capturedAt,
      type: bill.type,
      txId: bill.txId,
      rawText: bill.evidence ?? '',
      confidence: bill.confidence,
      missingFields: missing,
      captureStatus: CaptureStatus.ok,
      capturedAt: shot.capturedAt,
      note: bill.note,
      categoryName: bill.categoryName,
      categoryMatchScore: bill.categoryId == null ? 0 : 100,
      paymentHint: null,
    );
  }

  static String _aiErrorText(AiApiException e) {
    final msg = e.message.trim();
    return switch (e.kind) {
      AiApiErrorKind.auth => 'AI 配置错误：$msg',
      AiApiErrorKind.rateLimit => 'AI 服务限流，请稍后再试：$msg',
      AiApiErrorKind.network || AiApiErrorKind.timeout => 'AI 服务不可用：$msg',
      AiApiErrorKind.unsupportedFeature => '当前 AI 模型不支持图片输入或该请求方式：$msg',
      AiApiErrorKind.server => 'AI 服务异常：$msg',
      AiApiErrorKind.invalidRequest => 'AI 请求失败：$msg',
      AiApiErrorKind.unknown => 'AI 识别失败：$msg',
    };
  }
}
