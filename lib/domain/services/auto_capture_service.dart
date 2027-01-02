/// 自动记账：采集事件的统一处理（解析 → 合并 → 去重 → 落候选表）。
///
/// 这是整条链路上唯一会写业务数据的地方，原生侧只负责把页面文字 dump 出来。
/// 去重优先级：交易单号 > 组合指纹（来源应用 + 金额 + 商户 + 分钟级时间 + 类型）。
library;

import 'dart:convert';

import '../../data/auto_capture/auto_capture_platform.dart';
import '../../data/auto_capture/auto_capture_template_store.dart';
import '../../data/repositories/auto_capture_repository.dart';
import '../../domain/auto_capture/auto_capture_models.dart';
import '../../domain/auto_capture/auto_capture_parser.dart';
import '../../domain/auto_capture/auto_capture_snapshot.dart';
import '../../domain/auto_capture/auto_capture_template_matcher.dart';

/// 一次同步的结果（用于页面提示与调试）。
class AutoCaptureSyncResult {
  const AutoCaptureSyncResult({
    this.drained = 0,
    this.inserted = 0,
    this.merged = 0,
    this.skipped = 0,
  });

  /// 原生队列里取到的事件数。
  final int drained;

  /// 新增候选数。
  final int inserted;

  /// 与已有候选合并（同一笔多源/重复触发）的数量。
  final int merged;

  /// 噪声丢弃数（无金额无商户、过旧等）。
  final int skipped;

  static const AutoCaptureSyncResult empty = AutoCaptureSyncResult();

  bool get isEmpty => drained == 0;
}

class AutoCaptureService {
  AutoCaptureService(
    this._repo, {
    this.parser = const AutoCaptureParser(),
    AutoCaptureTemplateStore? templateStore,
  }) : templateStore = templateStore ?? const AutoCaptureTemplateStore();

  final AutoCaptureRepository _repo;
  final AutoCaptureParser parser;
  final AutoCaptureTemplateStore templateStore;

  /// 超过该时长的事件视为过期（用户可能很久没开 App，旧事件补记没有意义）。
  static const int _staleMs = 7 * 24 * 60 * 60 * 1000;

  Future<AutoCaptureSyncResult> sync() async {
    // 先读取快照、不删除原生队列；全部事件处理成功后才 ack 已消费的前缀。
    // 中途异常/进程被杀会保留队列，下次重放由指纹幂等合并兜底。
    final raw = await AutoCapturePlatform.peekRaw();
    if (raw.isEmpty) return AutoCaptureSyncResult.empty;
    final events = _parseEvents(raw);
    final templates = await templateStore.load();

    final now = DateTime.now().millisecondsSinceEpoch;
    var inserted = 0;
    var merged = 0;
    var skipped = 0;

    for (final event in events) {
      final snapshot = AutoCaptureSnapshot.fromEvent(event);
      var candidate = parser.parse(event);
      if (templates.isNotEmpty && event.packageName.isNotEmpty) {
        final match = AutoCaptureTemplateMatcher.find(
          templates: templates,
          packageName: event.packageName,
          texts: event.texts,
        );
        if (match != null && snapshot.isUsable) {
          candidate = AutoCaptureTemplateMatcher.apply(
            template: match.template,
            base: candidate,
            snapshot: snapshot,
          );
        }
      }
      final snapshotJson = snapshot.isUsable ? snapshot.toJsonString() : null;
      // 噪声：金额与商户都没有，说明不是支付结果页（关键词误命中）。
      if (candidate.amount == null && candidate.merchant == null) {
        skipped++;
        continue;
      }
      if (now - event.capturedAt > _staleMs) {
        skipped++;
        continue;
      }

      final fingerprint = fingerprintOf(candidate);
      final existing = await _repo.findByFingerprint(fingerprint);
      if (existing == null) {
        await _repo.insert(
          candidate,
          fingerprint: fingerprint,
          pageSnapshot: snapshotJson,
        );
        inserted++;
      } else {
        await _repo.mergeMissing(
          existing,
          candidate,
          pageSnapshot: snapshotJson,
        );
        merged++;
      }
    }

    await AutoCapturePlatform.ack(raw);
    return AutoCaptureSyncResult(
      drained: events.length,
      inserted: inserted,
      merged: merged,
      skipped: skipped,
    );
  }

  /// 原生队列的一行一个 JSON 事件；坏行跳过，不阻塞其它事件。
  static List<NativeCaptureEvent> _parseEvents(String raw) {
    final events = <NativeCaptureEvent>[];
    for (final line in const LineSplitter().convert(raw)) {
      final text = line.trim();
      if (text.isEmpty) continue;
      try {
        final json = jsonDecode(text);
        if (json is Map) {
          events.add(
            NativeCaptureEvent.fromJson(Map<String, dynamic>.from(json)),
          );
        }
      } catch (_) {
        // 原生写文件可能被中途截断：单行坏了不影响其它事件。
      }
    }
    return events;
  }

  /// 去重指纹：单号优先，没有单号时用组合指纹（10 分钟时间桶）。
  ///
  /// 时间桶从 1 分钟放宽到 10 分钟（2026-12-11 真机取证）：支付结果页停留、
  /// 内容变化重抓会把同一笔按分钟刷成多条待确认；同一商户 + 金额在 10 分钟内
  /// 重复出现，按同一笔合并更符合直觉（真连买两杯的情况用户可在确认时改）。
  static String fingerprintOf(TransactionCandidate candidate) {
    final txId = candidate.txId?.trim();
    if (txId != null && txId.isNotEmpty) {
      return 'tx:${candidate.sourceApp}:$txId';
    }
    final merchant = _normalize(candidate.merchant);
    final bucket = candidate.time == null
        ? 'na'
        : (candidate.time! ~/ (10 * 60 * 1000)).toString();
    return 'fp:${candidate.sourceApp}:${candidate.amount ?? 'na'}:$merchant:$bucket:${candidate.type}';
  }

  static String _normalize(String? text) {
    if (text == null) return 'na';
    return text
        .replaceAll(RegExp(r'\s+'), '')
        .replaceAll(RegExp(r'[，,。.：:；;！!？?"“”‘’]'), '')
        .toLowerCase();
  }
}
