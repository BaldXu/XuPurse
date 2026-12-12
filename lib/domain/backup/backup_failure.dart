/// 定时备份失败的原因分类与处理建议（纯逻辑，无 IO）。
///
/// 动态中心的「备份失败」待办要用**一句话**说清「为什么失败、该怎么办」，
/// 卡片正文只有一行空间，所以把异常翻译成固定分类：
/// - 分类决定原因与建议文案；
/// - 分类同时进消息指纹，同一原因反复失败只留一条待办，不刷屏。
///
/// 翻译异常的入口在 `data/backup/auto_backup_service.dart`（那里知道平台差异）。
library;

enum BackupFailureKind {
  /// 没有存储权限（Android 9 及以下需要运行时授权）。
  permission,

  /// 保存目录不存在 / SD 卡被拔出。
  dirMissing,

  /// 手机存储空间不足。
  noSpace,

  /// 保存目录写入被拒（SAF 授权失效、目录只读等）。
  dirWrite,

  /// 读取/导出账本数据失败（数据库打不开等）。
  export,

  /// 浏览器端存储写入失败（OPFS / localStorage 容量）。
  webStorage,

  /// 其他未归类异常。
  unknown,
}

extension BackupFailureKindX on BackupFailureKind {
  /// 存进 prefs / 消息指纹用的稳定标识。
  String get code => name;

  /// 一句话原因（也直接写进 prefs，备份页「上次失败原因」展示）。
  String get reason => switch (this) {
    BackupFailureKind.permission => '没有存储权限',
    BackupFailureKind.dirMissing => '保存目录不存在或 SD 卡已拔出',
    BackupFailureKind.noSpace => '手机存储空间不足',
    BackupFailureKind.dirWrite => '保存目录写入被拒',
    BackupFailureKind.export => '读取账本数据失败',
    BackupFailureKind.webStorage => '浏览器存储写入失败',
    BackupFailureKind.unknown => '备份时出错',
  };

  /// 怎么处理：尽量给一个「用户自己能做完」的动作。
  String get advice => switch (this) {
    BackupFailureKind.permission => '到系统设置允许存储权限',
    BackupFailureKind.dirMissing => '检查 SD 卡是否插好，或重新选保存目录',
    BackupFailureKind.noSpace => '清理空间后，下次打开 App 自动重试',
    BackupFailureKind.dirWrite => '到备份页重新选一次保存目录',
    BackupFailureKind.export => '下次打开 App 自动重试，仍失败请反馈给我',
    BackupFailureKind.webStorage => '清理浏览器空间，或换桌面端备份',
    BackupFailureKind.unknown => '下次打开 App 自动重试，仍失败请反馈给我',
  };

  /// 待办卡片正文：原因 → 建议（卡片里最多两行）。
  String summaryOf(String? error) {
    final reasonText = (error == null || error.trim().isEmpty)
        ? reason
        : error.trim();
    return '$reasonText → $advice';
  }

  static BackupFailureKind parse(String? raw) {
    for (final k in BackupFailureKind.values) {
      if (k.name == raw) return k;
    }
    return BackupFailureKind.unknown;
  }
}
