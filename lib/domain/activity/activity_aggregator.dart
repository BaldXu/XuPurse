/// 动态中心：消息聚合器（纯函数，无 IO、无 Riverpod 依赖）。
///
/// 输入 = 各事件源当前状态；输出 = 当前这一刻应展示的消息列表。
/// 这样「消息」永远是状态的投影，不需要写库、不需要 TTL、不需要迁移：
/// 备份失败被修复后源状态清空，消息自然消失。
library;

import 'activity_message.dart';
import '../backup/backup_failure.dart';
import '../backup/backup_reminder.dart';

/// 事件源快照（由 state 层从各 provider / prefs 收集后传入）。
class ActivitySources {
  const ActivitySources({
    this.backupError,
    this.backupErrorAt,
    this.backupErrorCode,
    this.autoBackupMessages = true,
    this.backupOverdue,
    this.backupOverdueEpoch = 0,
    this.backupNever = false,
    this.updateVersion,
    this.updatePublishedAt,
    this.sessionEvents = const [],
    this.recurringEvents = const [],
    this.captureEvents = const [],
    this.capturePermissionLostAt,
    this.budgetEvents = const [],
  });

  /// 上次自动/手动定时备份的失败原因（null/空 = 当前没有失败）。
  final String? backupError;

  /// 失败发生时间（毫秒；0/未知时消息时间取 0，UI 显示「较早」）。
  final int? backupErrorAt;

  /// 失败分类（见 [BackupFailureKind]）：决定「该怎么办」的建议与消息指纹。
  final String? backupErrorCode;

  /// 用户在定时备份页是否开着「定时备份消息」。
  /// 关掉后既不投影失败待办，也不记成功记录（成功记录由调用方判断）。
  final bool autoBackupMessages;

  /// 超过 7 天没备份时的提醒状态（null = 不需要提醒 / 提醒开关已关）。
  final BackupOverdueStatus? backupOverdue;

  /// 备份提醒开关的重开代号：参与消息指纹，重开后重新变成未读。
  final int backupOverdueEpoch;

  /// 用户从未成功备份过（提醒基线是「首次启用提醒」的时间，不是真实备份）。
  final bool backupNever;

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

  /// 预算提醒投影出的消息（来自账本库预算提醒事件 / 免打扰）。
  final List<ActivityMessage> budgetEvents;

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
  if (sources.autoBackupMessages && error != null && error.isNotEmpty) {
    final at = sources.backupErrorAt ?? 0;
    final kind = BackupFailureKindX.parse(sources.backupErrorCode);
    final message = ActivityMessage(
      // 指纹按「失败原因」而不是时间：同样的原因反复失败只留一条待办，
      // 不会每次启动自动备份失败都堆一条新的。
      id: 'backupFailed:${kind.code}',
      type: 'backupFailed',
      category: ActivityCategory.pending,
      title: '定时备份失败',
      body: kind.summaryOf(error),
      time: at,
      related: const ActivityRelated('backup'),
      searchParts: const ['备份', '定时备份', '自动备份', '失败', '没备份上'],
    );
    byId[message.id] = message;
  }

  final overdue = sources.backupOverdue;
  if (overdue != null) {
    final when = _backupDayLabel(overdue.lastBackupAt);
    final message = ActivityMessage(
      // 指纹带开关代号：用户重开备份提醒后，这条会重新变未读、重新推送。
      id: '${overdue.id}:${sources.backupOverdueEpoch}',
      type: 'backupOverdue',
      category: ActivityCategory.notice,
      title: '已 ${overdue.daysSince} 天没有备份',
      // 正文只留最关键的两句：卡片最多两行，长按提示放在展开区里（见
      // BackupReminderActions），否则会被省略号截断。
      body: sources.backupNever
          ? '还没有成功备份过。点开可立即去备份——换机或手机丢失时数据找不回来。'
          : '上次备份在 $when。点开可立即去备份。',
      // 时间取「本期提醒应出现的时间」：同一周期内稳定，相对时间才正常。
      time: overdue.dueAt,
      related: const ActivityRelated('backup'),
      searchParts: const ['备份', '提醒', '定时备份', '未备份'],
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

  for (final message in sources.budgetEvents) {
    byId.putIfAbsent(message.id, () => message);
  }

  final permissionLostAt = sources.capturePermissionLostAt;
  if (permissionLostAt != null && permissionLostAt > 0) {
    final message = ActivityMessage(
      id: kAutoCapturePermissionTodoId,
      type: 'autoCapturePermissionLost',
      category: ActivityCategory.pending,
      title: '识屏记账已暂停：无障碍权限被关闭',
      body:
          '系统里的无障碍权限被关掉了，识屏记账不会再识别支付页面。'
          '点「去处理」重新开启；开启后这条待办会自动消失。',
      time: permissionLostAt,
      related: const ActivityRelated('autoCapturePermission'),
      searchParts: const ['识屏记账', '自动记账', '无障碍', '辅助权限', '权限', '暂停', '关闭'],
    );
    byId[message.id] = message;
  }

  final list = byId.values.toList()..sort((a, b) => b.time.compareTo(a.time));
  return list;
}

/// 备份提醒文案里的日期：同年只显示「MM-dd」，跨年带年份。
String _backupDayLabel(int ms) {
  final time = DateTime.fromMillisecondsSinceEpoch(ms);
  String two(int v) => v.toString().padLeft(2, '0');
  final sameYear = DateTime.now().year == time.year;
  final md = '${two(time.month)}-${two(time.day)}';
  return sameYear ? md : '${time.year}-$md';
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
