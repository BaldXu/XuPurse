/// 动态中心：消息聚合器（纯函数，无 IO、无 Riverpod 依赖）。
///
/// 输入 = 各事件源当前状态；输出 = 当前这一刻应展示的消息列表。
/// 这样「消息」永远是状态的投影，不需要写库、不需要 TTL、不需要迁移：
/// 备份失败被修复后源状态清空，消息自然消失。
library;

import 'activity_message.dart';

/// 事件源快照（由 state 层从各 provider / prefs 收集后传入）。
class ActivitySources {
  const ActivitySources({
    this.backupError,
    this.backupErrorAt,
    this.updateVersion,
    this.updatePublishedAt,
    this.sessionEvents = const [],
    this.recurringEvents = const [],
    this.captureEvents = const [],
    this.capturePermissionLostAt,
  });

  /// 上次自动/手动定时备份的失败原因（null/空 = 当前没有失败）。
  final String? backupError;

  /// 失败发生时间（毫秒；0/未知时消息时间取 0，UI 显示「较早」）。
  final int? backupErrorAt;

  /// 当前可用的新版本号（null = 已是最新）。
  final String? updateVersion;

  /// 新版本发布时间（毫秒）：作为消息时间，保证多次重建时稳定不变。
  final int? updatePublishedAt;

  /// 本次会话内发生的记录类事件（备份成功 / 导入完成等，重启即清空）。
  final List<ActivityMessage> sessionEvents;

  /// 周期记账执行记录投影出的消息（来自账本库，重启后仍在）。
  final List<ActivityMessage> recurringEvents;

  /// 自动记账待确认候选投影出的消息（来自账本库，确认/取消后自动消失）。
  final List<ActivityMessage> captureEvents;

  /// 「无障碍权限被关」的发生时间（毫秒）。null = 权限正常（或自动记账没开）。
  ///
  /// 只有「用户开着自动记账、但系统里的无障碍权限被关掉」才成立：用户自己
  /// 在 App 内关掉自动记账不算，那种情况不该再打扰他。
  final int? capturePermissionLostAt;
}

/// 聚合出当前应展示的消息：同 id 去重（先到先得）、时间倒序。
///
/// **不做区域过滤**：哪些属于「待处理事项」、哪些属于「最近动态」是展示层
/// 的互斥规则（见 ActivityEntry.isPending），聚合器只负责把当前状态摊平成
/// 一份消息清单。
List<ActivityMessage> aggregateActivity(ActivitySources sources) {
  final byId = <String, ActivityMessage>{};

  final error = sources.backupError?.trim();
  if (error != null && error.isNotEmpty) {
    final at = sources.backupErrorAt ?? 0;
    final message = ActivityMessage(
      id: 'backupFailed:$at',
      type: 'backupFailed',
      category: ActivityCategory.pending,
      title: '备份失败',
      body: error,
      time: at,
      related: const ActivityRelated('backup'),
      searchParts: const ['备份', '定时备份', '自动备份', '失败'],
    );
    byId[message.id] = message;
  }

  final version = sources.updateVersion;
  if (version != null && version.isNotEmpty) {
    final message = ActivityMessage(
      id: 'updateAvailable:$version',
      type: 'updateAvailable',
      category: ActivityCategory.notice,
      title: '发现新版本 $version',
      body: '可在「应用信息」查看更新说明并安装。',
      time: sources.updatePublishedAt ?? 0,
      // 只需知晓：创建即视为业务上已完成，但仍保持未读，直到用户查看。
      status: ActivityStatus.done,
      related: const ActivityRelated('update'),
      searchParts: ['版本', '更新', version],
    );
    byId[message.id] = message;
  }

  for (final message in sources.sessionEvents) {
    byId.putIfAbsent(message.id, () => message);
  }

  for (final message in sources.recurringEvents) {
    byId.putIfAbsent(message.id, () => message);
  }

  for (final message in sources.captureEvents) {
    byId.putIfAbsent(message.id, () => message);
  }

  final permissionLostAt = sources.capturePermissionLostAt;
  if (permissionLostAt != null && permissionLostAt > 0) {
    final message = ActivityMessage(
      id: kAutoCapturePermissionTodoId,
      type: 'autoCapturePermissionLost',
      category: ActivityCategory.pending,
      title: '自动记账已暂停：无障碍权限被关闭',
      body:
          '系统里的无障碍权限被关掉了，自动记账不会再识别支付页面。'
          '点「去处理」重新开启；开启后这条待办会自动消失。',
      time: permissionLostAt,
      related: const ActivityRelated('autoCapturePermission'),
      searchParts: const ['自动记账', '无障碍', '辅助权限', '权限', '暂停', '关闭'],
    );
    byId[message.id] = message;
  }

  final list = byId.values.toList()..sort((a, b) => b.time.compareTo(a.time));
  return list;
}

/// 相对时间文案（列表右侧）。[now] 可注入，便于测试。
String activityRelativeTime(int ms, {DateTime? now}) {
  if (ms <= 0) return '较早';
  final current = now ?? DateTime.now();
  final time = DateTime.fromMillisecondsSinceEpoch(ms);
  final diff = current.difference(time);
  if (diff.inMinutes < 1) return '刚刚';
  if (diff.inMinutes < 60) return '${diff.inMinutes} 分钟前';
  if (diff.inHours < 24) return '${diff.inHours} 小时前';
  if (diff.inDays < 7) return '${diff.inDays} 天前';
  final sameYear = current.year == time.year;
  final mm = time.month.toString().padLeft(2, '0');
  final dd = time.day.toString().padLeft(2, '0');
  return sameYear ? '$mm-$dd' : '${time.year}-$mm-$dd';
}
