/// 自动记账待确认账单仓库。
///
/// 只操作 `auto_capture_drafts`：候选永不直接进 `bills`，用户确认后才由
/// `BillService.addBill()` 正式入账并回写 billId。
library;

import 'dart:convert';

import 'package:drift/drift.dart';

import '../../core/utils/ids.dart';
import '../../domain/auto_capture/auto_capture_models.dart';
import '../database/app_database.dart';

/// 待确认账单状态。
abstract final class DraftStatus {
  static const String pending = 'pending';
  static const String confirmed = 'confirmed';
  static const String ignored = 'ignored';
  static const String duplicate = 'duplicate';
}

class AutoCaptureRepository {
  AutoCaptureRepository(this._db);

  final AppDatabase _db;

  /// 待确认列表（新抓取的在前）。
  Stream<List<AutoCaptureDraft>> watchPending() {
    return (_db.select(_db.autoCaptureDrafts)
          ..where((t) => t.status.equals(DraftStatus.pending))
          ..orderBy([(t) => OrderingTerm.desc(t.capturedAt)]))
        .watch();
  }

  Future<List<AutoCaptureDraft>> pending() {
    return (_db.select(_db.autoCaptureDrafts)
          ..where((t) => t.status.equals(DraftStatus.pending))
          ..orderBy([(t) => OrderingTerm.desc(t.capturedAt)]))
        .get();
  }

  Future<AutoCaptureDraft?> findByFingerprint(String fingerprint) {
    return (_db.select(_db.autoCaptureDrafts)
          ..where((t) => t.fingerprint.equals(fingerprint))
          ..limit(1))
        .getSingleOrNull();
  }

  Future<AutoCaptureDraft?> byId(String id) {
    return (_db.select(_db.autoCaptureDrafts)
          ..where((t) => t.id.equals(id))
          ..limit(1))
        .getSingleOrNull();
  }

  /// 写入一条候选（fingerprint 唯一，冲突由调用方先查）。
  Future<void> insert(
    TransactionCandidate candidate, {
    required String fingerprint,
    String? pageSnapshot,
  }) {
    final now = nowMs();
    return _db
        .into(_db.autoCaptureDrafts)
        .insert(
          AutoCaptureDraftsCompanion.insert(
            id: genId(),
            fingerprint: fingerprint,
            sourceType: 'accessibility',
            sourceApp: Value(candidate.sourceApp),
            appLabel: Value(candidate.appLabel),
            amount: Value(candidate.amount),
            merchant: Value(candidate.merchant),
            time: Value(candidate.time),
            type: Value(candidate.type),
            txId: Value(candidate.txId),
            note: Value(candidate.note),
            suggestedCategoryName: Value(candidate.categoryName),
            suggestedCategoryScore: Value(candidate.categoryMatchScore),
            paymentHint: Value(candidate.paymentHint),
            rawText: Value(candidate.rawText),
            confidence: Value(candidate.confidence),
            missingFields: Value(candidate.missingFields.join(',')),
            captureStatus: Value(candidate.captureStatus),
            capturedAt: candidate.capturedAt == 0 ? now : candidate.capturedAt,
            mergedFrom: Value('["accessibility"]'),
            pageSnapshot: Value(pageSnapshot),
          ),
        );
  }

  /// 写入 AI 记账理解引擎生成的草稿（截图 / 后续语音 / 文字共用）。
  ///
  /// 指纹与自动记账同口径（[AutoCaptureService.fingerprintOf]）：同指纹已存在
  /// 时只补空缺字段、不覆盖已有值，返回已存在的草稿 id —— 由用户判断是否同一笔。
  Future<String> upsertAiDraft({
    required String fingerprint,
    required TransactionCandidate candidate,
    String? categoryId,
    String? categoryName,
    String? accountId,
    String? currencyCode,
    List<String> tagIds = const [],
    String? aiResult,
    String sourceType = 'screen_ai',
  }) async {
    final existing = await findByFingerprint(fingerprint);
    if (existing == null) {
      final id = genId();
      final now = nowMs();
      await _db
          .into(_db.autoCaptureDrafts)
          .insert(
            AutoCaptureDraftsCompanion.insert(
              id: id,
              fingerprint: fingerprint,
              sourceType: sourceType,
              sourceApp: Value(candidate.sourceApp),
              appLabel: Value(candidate.appLabel),
              amount: Value(candidate.amount),
              merchant: Value(candidate.merchant),
              time: Value(candidate.time),
              type: Value(candidate.type),
              txId: Value(candidate.txId),
              note: Value(candidate.note),
              currencyCode: Value(currencyCode),
              categoryId: Value(categoryId),
              accountId: Value(accountId),
              tagIds: Value(tagIds.isEmpty ? null : jsonEncode(tagIds)),
              aiResult: Value(aiResult),
              suggestedCategoryName: Value(
                categoryName ?? candidate.categoryName,
              ),
              suggestedCategoryScore: Value(candidate.categoryMatchScore),
              paymentHint: Value(candidate.paymentHint),
              rawText: Value(candidate.rawText),
              confidence: Value(candidate.confidence),
              missingFields: Value(candidate.missingFields.join(',')),
              captureStatus: Value(candidate.captureStatus),
              capturedAt: candidate.capturedAt == 0
                  ? now
                  : candidate.capturedAt,
              mergedFrom: Value(jsonEncode([sourceType])),
            ),
          );
      return id;
    }

    // 同一笔交易（多来源 / 重复截图）：只补空缺字段，不覆盖已有值。
    final merged = <String>{..._splitMerged(existing.mergedFrom), sourceType};
    await (_db.update(
      _db.autoCaptureDrafts,
    )..where((t) => t.id.equals(existing.id))).write(
      AutoCaptureDraftsCompanion(
        amount: existing.amount == null
            ? Value(candidate.amount)
            : const Value.absent(),
        merchant: existing.merchant == null
            ? Value(candidate.merchant)
            : const Value.absent(),
        time: existing.time == null
            ? Value(candidate.time)
            : const Value.absent(),
        type: existing.type == 'unknown' && candidate.type != 'unknown'
            ? Value(candidate.type)
            : const Value.absent(),
        txId: existing.txId == null
            ? Value(candidate.txId)
            : const Value.absent(),
        note: existing.note == null
            ? Value(candidate.note)
            : const Value.absent(),
        currencyCode: existing.currencyCode == null
            ? Value(currencyCode)
            : const Value.absent(),
        categoryId: existing.categoryId == null
            ? Value(categoryId)
            : const Value.absent(),
        accountId: existing.accountId == null
            ? Value(accountId)
            : const Value.absent(),
        tagIds: existing.tagIds == null && tagIds.isNotEmpty
            ? Value(jsonEncode(tagIds))
            : const Value.absent(),
        aiResult: existing.aiResult == null
            ? Value(aiResult)
            : const Value.absent(),
        suggestedCategoryName: existing.suggestedCategoryName == null
            ? Value(categoryName ?? candidate.categoryName)
            : const Value.absent(),
        suggestedCategoryScore: Value(
          candidate.categoryMatchScore > existing.suggestedCategoryScore
              ? candidate.categoryMatchScore
              : existing.suggestedCategoryScore,
        ),
        paymentHint: existing.paymentHint == null
            ? Value(candidate.paymentHint)
            : const Value.absent(),
        confidence: Value(
          candidate.confidence > existing.confidence
              ? candidate.confidence
              : existing.confidence,
        ),
        missingFields: Value(_missingOf(existing, candidate)),
        mergedFrom: Value(jsonEncode(merged.toList())),
      ),
    );
    return existing.id;
  }

  /// 多源合并：只补空缺字段，不覆盖已有值（节点文本 > OCR > 通知）。
  Future<void> mergeMissing(
    AutoCaptureDraft existing,
    TransactionCandidate candidate, {
    String? pageSnapshot,
  }) async {
    final merged = <String>{
      ..._splitMerged(existing.mergedFrom),
      'accessibility',
    };
    await (_db.update(
      _db.autoCaptureDrafts,
    )..where((t) => t.id.equals(existing.id))).write(
      AutoCaptureDraftsCompanion(
        amount: existing.amount == null
            ? Value(candidate.amount)
            : const Value.absent(),
        merchant: existing.merchant == null
            ? Value(candidate.merchant)
            : const Value.absent(),
        time: existing.time == null
            ? Value(candidate.time)
            : const Value.absent(),
        txId: existing.txId == null
            ? Value(candidate.txId)
            : const Value.absent(),
        note: existing.note == null
            ? Value(candidate.note)
            : const Value.absent(),
        suggestedCategoryName: existing.suggestedCategoryName == null
            ? Value(candidate.categoryName)
            : const Value.absent(),
        suggestedCategoryScore: Value(
          candidate.categoryMatchScore > existing.suggestedCategoryScore
              ? candidate.categoryMatchScore
              : existing.suggestedCategoryScore,
        ),
        paymentHint: existing.paymentHint == null
            ? Value(candidate.paymentHint)
            : const Value.absent(),
        confidence: Value(
          candidate.confidence > existing.confidence
              ? candidate.confidence
              : existing.confidence,
        ),
        missingFields: Value(_missingOf(existing, candidate)),
        mergedFrom: Value('[${merged.map((e) => '"$e"').join(',')}]'),
        pageSnapshot: existing.pageSnapshot == null && pageSnapshot != null
            ? Value(pageSnapshot)
            : const Value.absent(),
      ),
    );
  }

  Future<void> updateStatus(
    String id, {
    required String status,
    String? billId,
  }) {
    return (_db.update(
      _db.autoCaptureDrafts,
    )..where((t) => t.id.equals(id))).write(
      AutoCaptureDraftsCompanion(
        status: Value(status),
        billId: billId == null ? const Value.absent() : Value(billId),
      ),
    );
  }

  Future<void> deleteById(String id) {
    return (_db.delete(
      _db.autoCaptureDrafts,
    )..where((t) => t.id.equals(id))).go();
  }

  /// 应用 AI 对话反馈给出的调整（只写传进来的字段，null = 保持原值）。
  ///
  /// 与 [updateFields] 分开：AI 调整还会涉及分类 / 账户 / 标签 / 备注 / 币种
  /// / ai_result 等字段，且仍然遵守「不直接入账」的约定（只改待确认候选）。
  Future<void> applyAdjustment(
    String id, {
    int? amount,
    String? type,
    String? merchant,
    int? time,
    String? note,
    String? txId,
    String? currencyCode,
    String? categoryId,
    String? suggestedCategoryName,
    String? accountId,
    List<String>? tagIds,
    int? confidence,
    String? aiResult,
  }) {
    return (_db.update(
      _db.autoCaptureDrafts,
    )..where((t) => t.id.equals(id))).write(
      AutoCaptureDraftsCompanion(
        amount: amount == null ? const Value.absent() : Value(amount),
        type: type == null ? const Value.absent() : Value(type),
        merchant: merchant == null ? const Value.absent() : Value(merchant),
        time: time == null ? const Value.absent() : Value(time),
        note: note == null ? const Value.absent() : Value(note),
        txId: txId == null ? const Value.absent() : Value(txId),
        currencyCode: currencyCode == null
            ? const Value.absent()
            : Value(currencyCode),
        categoryId: categoryId == null
            ? const Value.absent()
            : Value(categoryId),
        suggestedCategoryName: suggestedCategoryName == null
            ? const Value.absent()
            : Value(suggestedCategoryName),
        accountId: accountId == null ? const Value.absent() : Value(accountId),
        tagIds: tagIds == null
            ? const Value.absent()
            : Value(jsonEncode(tagIds)),
        confidence: confidence == null
            ? const Value.absent()
            : Value(confidence),
        aiResult: aiResult == null ? const Value.absent() : Value(aiResult),
      ),
    );
  }

  /// 用户手动编辑候选（金额/商户/时间/类型）后落库。
  ///
  /// **只写传进来的字段**：`Value(null)` 在 companion 里是「显式置空」，
  /// 以前直接 `Value(amount)` 会导致「只改金额」把商户/时间一起清空。
  Future<void> updateFields(
    String id, {
    int? amount,
    String? merchant,
    int? time,
    String? type,
    String? txId,
    String? suggestedCategoryName,
    String? paymentHint,
    String? missingFields,
    int? confidence,
    int? suggestedCategoryScore,
  }) {
    return (_db.update(
      _db.autoCaptureDrafts,
    )..where((t) => t.id.equals(id))).write(
      AutoCaptureDraftsCompanion(
        amount: amount == null ? const Value.absent() : Value(amount),
        merchant: merchant == null ? const Value.absent() : Value(merchant),
        time: time == null ? const Value.absent() : Value(time),
        type: type == null ? const Value.absent() : Value(type),
        txId: txId == null ? const Value.absent() : Value(txId),
        suggestedCategoryName: suggestedCategoryName == null
            ? const Value.absent()
            : Value(suggestedCategoryName),
        paymentHint: paymentHint == null
            ? const Value.absent()
            : Value(paymentHint),
        missingFields: missingFields == null
            ? const Value.absent()
            : Value(missingFields),
        confidence: confidence == null
            ? const Value.absent()
            : Value(confidence),
        suggestedCategoryScore: suggestedCategoryScore == null
            ? const Value.absent()
            : Value(suggestedCategoryScore),
      ),
    );
  }

  List<String> _splitMerged(String? raw) {
    if (raw == null || raw.isEmpty) return const [];
    return raw
        .replaceAll('[', '')
        .replaceAll(']', '')
        .replaceAll('"', '')
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  String _missingOf(AutoCaptureDraft existing, TransactionCandidate candidate) {
    final missing = <String>[
      if ((existing.amount ?? candidate.amount) == null) 'amount',
      if ((existing.merchant ?? candidate.merchant) == null) 'merchant',
      if ((existing.time ?? candidate.time) == null) 'time',
      if ((existing.txId ?? candidate.txId) == null) 'txId',
    ];
    return missing.join(',');
  }
}
