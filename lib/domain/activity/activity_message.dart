/// 动态中心：消息值对象与枚举（纯 Dart，无 IO）。
///
/// 设计取舍（2026-12-09 定案）：**不建消息表**。动态中心是「当前 App 状态的
/// 投影」，不是消息仓库——消息在读取时由各事件源（prefs / 各 provider /
/// 第二期的周期执行记录）组装，重启后只保留「此刻仍然成立」的事件：
///
/// - 备份失败修好 → 待办自动消失；
/// - 新版本装上 → 通知自动消失；
/// - 本次会话里发生的「备份成功 / 导入完成」属记录类，重启即清空（符合语义）。
///
/// 因此这里只定义不可变值对象，不带任何存储职责。
library;

/// 一级分类（与「未读 / 已读 / 已处理」是不同维度，不可混用）。
enum ActivityCategory {
  /// 需要用户采取行动（备份失败、导入异常、余额预警…）
  pending,

  /// 需要知晓但不一定操作（新版本、周期记账已生成…）
  notice,

  /// 系统过去执行过的操作，便于追溯（备份成功、导入完成…）
  record,
}

extension ActivityCategoryX on ActivityCategory {
  String get label => switch (this) {
    ActivityCategory.pending => '待处理',
    ActivityCategory.notice => '通知',
    ActivityCategory.record => '记录',
  };

  String get dbName => name;

  static ActivityCategory parse(String? raw) {
    for (final c in ActivityCategory.values) {
      if (c.name == raw) return c;
    }
    return ActivityCategory.notice;
  }
}

/// 业务处理状态。与「读没读」完全独立：打开消息只置已读，不置已处理。
enum ActivityStatus { open, done, dismissed }

/// 「自动记账的无障碍权限被系统关掉」这条待办的稳定指纹。
///
/// 固定 id（不随时间变化）才能让「不处理」的已办标记在重启后继续生效；
/// 而权限恢复时会把这条的已办/已推送标记清掉，所以下次再被关掉仍会提醒。
const String kAutoCapturePermissionTodoId =
    'autoCapturePermission:accessibility';

/// 关联的业务对象（可空；对象已删除时 UI 降级展示，不崩不跳）。
class ActivityRelated {
  const ActivityRelated(this.type, [this.id]);

  /// backup | import | update | bill | account | rule | execution
  final String type;
  final String? id;
}

/// 一条动态消息（不可变）。
class ActivityMessage {
  const ActivityMessage({
    required this.id,
    required this.type,
    required this.category,
    required this.title,
    required this.time,
    this.body,
    this.status = ActivityStatus.open,
    this.related,
    this.searchParts = const [],
  });

  /// 幂等指纹 `<type>:<relatedId>`，同指纹只存在一条。
  final String id;

  /// 类型键：backupFailed / updateAvailable / backupSucceeded / importFailed …
  final String type;

  final ActivityCategory category;
  final String title;
  final String? body;

  /// 事件发生时间（毫秒）。已读水位线按此比较。
  final int time;

  final ActivityStatus status;
  final ActivityRelated? related;

  /// 参与本地模糊搜索的额外文本（备注/分类名/账户名/金额/日期等）。
  final List<String> searchParts;

  bool get isPending =>
      category == ActivityCategory.pending && status == ActivityStatus.open;

  /// 搜索用归一化文本（小写、空白压缩）。
  String get searchText {
    final raw = [title, body ?? '', ...searchParts].join(' ');
    return raw.toLowerCase().replaceAll(RegExp(r'\s+'), ' ').trim();
  }
}

/// 消息指纹 → 状态栏通知 id（32 位正整数，供推送/取消配对使用）。
int activityPushIdOf(String messageId) => messageId.hashCode & 0x7fffffff;

/// 附加「读没读 / 办没办」之后的条目（列表直接消费的形态）。
class ActivityEntry {
  const ActivityEntry(this.message, {required this.read, required this.done});

  final ActivityMessage message;
  final bool read;

  /// 用户是否已把这条标记为处理完成。
  final bool done;

  ActivityCategory get category => message.category;

  /// 业务状态：已处理优先于消息自带状态。
  ActivityStatus get status => done ? ActivityStatus.done : message.status;

  int get time => message.time;
  String get id => message.id;

  /// 仍需用户处理（待处理 tab / 橙胶囊 / 待办计数）。
  bool get isPending =>
      category == ActivityCategory.pending && status == ActivityStatus.open;
}
