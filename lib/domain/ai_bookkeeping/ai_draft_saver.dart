/// AI 记账理解结果 → 统一待确认草稿（截图 / 语音 / 文字入口共用）。
///
/// 只写 auto_capture_drafts 待确认表，不写正式账单；同指纹已存在时只补空缺
/// 字段、不覆盖已有值；疑似与已入账交易重复时默认不新建（交由用户决定）。
library;

import 'dart:convert';

import '../../data/repositories/auto_capture_repository.dart';
import '../auto_capture/auto_capture_models.dart';
import '../services/auto_capture_service.dart';
import 'ai_bill_draft.dart';

class AiSaveOutcome {
  const AiSaveOutcome({required this.draftIds, required this.duplicateBlocked});

  final List<String> draftIds;

  /// 至少有一笔疑似与已入账交易重复、且未新建草稿。
  final bool duplicateBlocked;
}

class AiDraftSaver {
  AiDraftSaver(this._repo);

  final AutoCaptureRepository _repo;

  /// [sourceType]：screen_ai（识屏）/ voice_ai（语音）/ text_ai（文字）。
  Future<AiSaveOutcome> save({
    required List<AiBillDraft> bills,
    required String sourceType,
    required String sourceApp,
    required String appLabel,
    required int capturedAt,
    required String model,
    required String configName,
    required String baseCurrency,
    String reason = '',
    bool forceNew = false,
    int? nowMs,
  }) async {
    final stamp = nowMs ?? DateTime.now().millisecondsSinceEpoch;
    final ids = <String>[];
    var duplicateBlocked = false;
    for (final bill in bills) {
      final candidate = _candidateOf(
        bill: bill,
        sourceApp: sourceApp,
        appLabel: appLabel,
        capturedAt: capturedAt,
      );
      final fingerprint = AutoCaptureService.fingerprintOf(candidate);
      final existing = await _repo.findByFingerprint(fingerprint);
      final aiResult = jsonEncode({
        'engine': 'ai_bookkeeping',
        'model': model,
        'configName': configName,
        'confidence': bill.confidence,
        'needsConfirm': bill.needsConfirm,
        'evidence': bill.evidence,
        'currencyCode': bill.currencyCode,
        'baseCurrency': baseCurrency,
        'reason': reason,
      });
      if (existing != null && existing.status == 'confirmed' && !forceNew) {
        // 疑似与已入账交易重复：不覆盖、不直接新建，交给用户决定。
        duplicateBlocked = true;
        continue;
      }
      final useFingerprint = forceNew && existing != null
          ? '$fingerprint|again${stamp + ids.length}'
          : fingerprint;
      final id = await _repo.upsertAiDraft(
        fingerprint: useFingerprint,
        candidate: candidate,
        categoryId: bill.categoryId,
        categoryName: bill.categoryName,
        accountId: bill.accountId,
        currencyCode: bill.currencyCode,
        tagIds: bill.tagIds,
        aiResult: aiResult,
        sourceType: sourceType,
      );
      if (!ids.contains(id)) ids.add(id);
    }
    return AiSaveOutcome(
      draftIds: List.unmodifiable(ids),
      duplicateBlocked: duplicateBlocked,
    );
  }

  static TransactionCandidate _candidateOf({
    required AiBillDraft bill,
    required String sourceApp,
    required String appLabel,
    required int capturedAt,
  }) {
    final missing = <String>[
      if (bill.amount == null) 'amount',
      if (bill.merchant == null) 'merchant',
      if (bill.time == null) 'time',
      if (bill.txId == null) 'txId',
    ];
    final now = capturedAt > 0
        ? capturedAt
        : DateTime.now().millisecondsSinceEpoch;
    return TransactionCandidate(
      sourceApp: sourceApp,
      appLabel: appLabel,
      amount: bill.amount,
      merchant: bill.merchant,
      time: bill.time ?? now,
      type: bill.type,
      txId: bill.txId,
      rawText: bill.evidence ?? '',
      confidence: bill.confidence,
      missingFields: missing,
      captureStatus: CaptureStatus.ok,
      capturedAt: now,
      note: bill.note,
      categoryName: bill.categoryName,
      categoryMatchScore: bill.categoryId == null ? 0 : 100,
      paymentHint: null,
    );
  }
}
