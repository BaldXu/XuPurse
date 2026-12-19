import 'dart:convert';

import '../../data/database/app_database.dart';

/// 愿望状态（库里存字符串，避免 enum 迁移成本）。
abstract final class WishStatus {
  static const active = 'active';
  static const completed = 'completed';
  static const archived = 'archived';
}

/// 愿望 + 由储蓄/价格记录实时聚合出的展示数据。
class WishSummary {
  const WishSummary({
    required this.wish,
    required this.savedTotal,
    required this.latestPrice,
    required this.lowPrice,
    required this.savingCount,
    required this.priceCount,
    int? lastActivityAt,
  }) : lastActivityAt = lastActivityAt ?? 0;

  final Wish wish;
  final int savedTotal;
  final int? latestPrice;
  final int? lowPrice;
  final int savingCount;
  final int priceCount;

  /// 最近一次有记录变化的时间（愿望编辑 / 储蓄 / 价格），用于「正在期待」
  /// 选择最近仍在被想起的愿望；不是催促用的停滞天数。
  final int lastActivityAt;

  double get progress {
    final price = latestPrice;
    if (price == null || price <= 0) return 0;
    return (savedTotal / price).clamp(0.0, 1.0);
  }

  bool get reachedTarget {
    final price = latestPrice;
    return price != null && price > 0 && savedTotal >= price;
  }

  /// 展示用百分比：未达成最高显示 99，避免 99.9% 四舍五入成 100 误导。
  int get percent {
    if (reachedTarget) return 100;
    return (progress * 100).floor().clamp(0, 99);
  }

  bool get isActive => wish.status == WishStatus.active;

  bool get isCompleted => wish.status == WishStatus.completed;

  bool get isArchived => wish.status == WishStatus.archived;
}

/// 把愿望与全部储蓄/价格记录聚合为展示数据（列表与详情共用同一口径）。
WishSummary buildWishSummary(
  Wish wish,
  Iterable<WishSavingRecord> savingRows,
  Iterable<WishPriceRecord> priceRows,
) {
  var saved = 0;
  var savingCount = 0;
  var lastActivityAt = wish.updatedAt;
  for (final s in savingRows) {
    saved += s.amount;
    savingCount++;
    if (s.createdAt > lastActivityAt) lastActivityAt = s.createdAt;
    if (s.updatedAt > lastActivityAt) lastActivityAt = s.updatedAt;
  }
  WishPriceRecord? latest;
  WishPriceRecord? low;
  var priceCount = 0;
  for (final p in priceRows) {
    priceCount++;
    if (p.createdAt > lastActivityAt) lastActivityAt = p.createdAt;
    if (latest == null ||
        p.createdAt > latest.createdAt ||
        (p.createdAt == latest.createdAt && p.id.compareTo(latest.id) > 0)) {
      latest = p;
    }
    if (low == null ||
        p.price < low.price ||
        (p.price == low.price && p.createdAt < low.createdAt)) {
      low = p;
    }
  }
  return WishSummary(
    wish: wish,
    savedTotal: saved,
    latestPrice: latest?.price,
    lowPrice: low?.price,
    savingCount: savingCount,
    priceCount: priceCount,
    lastActivityAt: lastActivityAt,
  );
}

/// 一次储蓄/价格/完成操作前后的进度变化，供 UI 做温和反馈。
class WishProgressChange {
  const WishProgressChange({
    required this.previousProgress,
    required this.currentProgress,
    required this.newlyReached,
    required this.crossedTarget,
  });

  final double previousProgress;
  final double currentProgress;

  /// 本次新达到的阶段（25 / 50 / 75）。
  final List<int> newlyReached;

  /// 是否从「未攒够」变为「已攒够」。
  final bool crossedTarget;
}

/// 价格走势点（价格历史按时间升序展示用）。
class WishPricePoint {
  const WishPricePoint({required this.record, required this.isLow});

  final WishPriceRecord record;
  final bool isLow;
}

/// 完成报告时间线事件。
class WishTimelineEvent {
  const WishTimelineEvent({
    required this.type,
    required this.title,
    required this.time,
  });

  final String type;
  final String title;
  final int time;

  Map<String, Object?> toJson() => {'type': type, 'title': title, 'time': time};

  factory WishTimelineEvent.fromJson(Map<String, Object?> json) =>
      WishTimelineEvent(
        type: json['type'] as String? ?? 'event',
        title: json['title'] as String? ?? '',
        time: json['time'] as int? ?? 0,
      );
}

/// 愿望实现报告快照。
///
/// 标记实现时一次性写入 `wishes.report_json`，之后不再随储蓄/价格记录变化。
class WishReport {
  const WishReport({
    required this.title,
    required this.imagePath,
    required this.createdAt,
    required this.completedAt,
    required this.durationDays,
    required this.savedTotal,
    required this.savingCount,
    required this.priceUpdateCount,
    this.currencyCode = 'CNY',
    required this.recordLow,
    required this.recordLowAt,
    required this.lastViewedAt,
    required this.viewCount,
    required this.timeline,
  });

  final String title;
  final String? imagePath;
  final int createdAt;
  final int completedAt;
  final int durationDays;
  final int savedTotal;
  final int savingCount;
  final int priceUpdateCount;
  final String currencyCode;
  final int? recordLow;
  final int? recordLowAt;
  final int? lastViewedAt;
  final int viewCount;
  final List<WishTimelineEvent> timeline;

  Map<String, Object?> toJson() => {
    'v': 1,
    'title': title,
    'imagePath': imagePath,
    'createdAt': createdAt,
    'completedAt': completedAt,
    'durationDays': durationDays,
    'savedTotal': savedTotal,
    'savingCount': savingCount,
    'priceUpdateCount': priceUpdateCount,
    'currencyCode': currencyCode,
    'recordLow': recordLow,
    'recordLowAt': recordLowAt,
    'lastViewedAt': lastViewedAt,
    'viewCount': viewCount,
    'timeline': [for (final e in timeline) e.toJson()],
  };

  factory WishReport.fromJson(Map<String, Object?> json) {
    final events = <WishTimelineEvent>[];
    final rawEvents = json['timeline'];
    if (rawEvents is List) {
      for (final raw in rawEvents) {
        if (raw is Map) {
          events.add(
            WishTimelineEvent.fromJson(Map<String, Object?>.from(raw)),
          );
        }
      }
    }
    return WishReport(
      title: json['title'] as String? ?? '我的愿望',
      imagePath: json['imagePath'] as String?,
      createdAt: json['createdAt'] as int? ?? 0,
      completedAt: json['completedAt'] as int? ?? 0,
      durationDays: json['durationDays'] as int? ?? 0,
      savedTotal: json['savedTotal'] as int? ?? 0,
      savingCount: json['savingCount'] as int? ?? 0,
      priceUpdateCount: json['priceUpdateCount'] as int? ?? 0,
      currencyCode: json['currencyCode'] as String? ?? 'CNY',
      recordLow: json['recordLow'] as int?,
      recordLowAt: json['recordLowAt'] as int?,
      lastViewedAt: json['lastViewedAt'] as int?,
      viewCount: json['viewCount'] as int? ?? 0,
      timeline: events,
    );
  }
}

/// 从愿望表里的 report_json 解析报告；损坏或缺失返回 null，页面降级展示。
WishReport? parseWishReport(String? json) {
  if (json == null || json.isEmpty) return null;
  try {
    final decoded = jsonDecode(json);
    if (decoded is! Map) return null;
    return WishReport.fromJson(Map<String, Object?>.from(decoded));
  } catch (_) {
    return null;
  }
}
