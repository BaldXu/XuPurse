import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/backup/backup_failure.dart';
import '../database/database_manager.dart';
import 'auto_backup_store.dart';
import 'backup_reminder_store.dart';
import 'backup_service.dart';

/// 一次定时备份的结果（成功时返回，供动态中心写「定时备份成功」记录）。
class AutoBackupResult {
  const AutoBackupResult({
    required this.saved,
    required this.at,
    required this.billCount,
    required this.newBills,
  });

  /// 展示用保存位置（文件名或「目录/文件名」）。
  final String saved;

  /// 完成时间（毫秒）。
  final int at;

  /// 备份内的明细总数（所有账本合计）。
  final int billCount;

  /// 相比上一次定时备份新增的明细条数；null = 首次备份（没有可比的上次）。
  final int? newBills;

  /// 动态中心记录用的简短描述：时间 · 共 N 条明细（新增 M 条）。
  String get summary {
    final base = '${_fmtTime(at)} · 共 $billCount 条明细';
    final added = newBills;
    return added == null ? base : '$base（新增 $added 条）';
  }

  static String _fmtTime(int ms) {
    final dt = DateTime.fromMillisecondsSinceEpoch(ms);
    String two(int v) => v.toString().padLeft(2, '0');
    final md =
        '${two(dt.month)}-${two(dt.day)} ${two(dt.hour)}:${two(dt.minute)}';
    return DateTime.now().year == dt.year ? md : '${dt.year}-$md';
  }
}

/// 定时备份：开关开启时，每次启动距上次备份 ≥24h 自动备份一次。
///
/// - 保存位置固定：Android 写公共目录 `Download/XuPurse/`（应用私有目录会随
///   卸载被删，放那里等于没有备份），桌面写应用文档目录，Web 写浏览器私有
///   文件系统；只保留最近若干份，与手动备份（用户另存）互不干扰。
/// - 加密：开启「加密定时备份」时密码保存在本机 SharedPreferences，
///   每次自动备份都用它加密；密码不会随备份文件导出。
/// - 启动检查失败静默（不打扰启动，不更新时间戳，下次启动重试）。
class AutoBackupService {
  AutoBackupService(this._mgr);

  final DatabaseManager _mgr;

  /// 定时备份开关。
  static const String kEnabled = 'auto_backup_enabled';

  /// 上次定时备份时间（毫秒时间戳）。
  static const String kLastAt = 'auto_backup_last_at';

  /// 定时备份加密密码（应用内记忆，明文仅存本机）。
  static const String kPassword = 'auto_backup_password';

  /// 定时备份保存目录（IO：路径；Web：目录名；空 = 默认位置）。
  static const String kDir = 'auto_backup_dir';

  /// 定时备份备份内容（是否包含应用设置）。
  static const String kIncludeSettings = 'auto_backup_include_settings';

  /// 上次自动备份的失败原因（成功时清空；备份页展示，避免静默失败没人知道）。
  static const String kLastError = 'auto_backup_last_error';

  /// 上次失败的分类（[BackupFailureKind.code]）：动态中心按它生成建议、去重。
  static const String kLastErrorCode = 'auto_backup_last_error_code';

  /// 上次失败发生时间（毫秒）。动态中心用它给「备份失败」待办排序/显示时间。
  static const String kLastErrorAt = 'auto_backup_last_error_at';

  /// 上次「提示」（备份成功但有话说，如自选目录写入失败已退回默认位置）。
  /// 与 [kLastError] 分开：提示不该变成一条「备份失败」待办去吓人。
  static const String kLastWarning = 'auto_backup_last_warning';

  /// 「定时备份消息」开关（默认开）：关掉后动态中心不再提示备份成功/失败。
  static const String kMessages = 'auto_backup_messages';

  /// 上一次成功备份时的明细条数（算「本次新增多少条」用）。
  static const String kLastBillCount = 'auto_backup_last_bill_count';

  /// 自动备份间隔：超过 24 小时才触发下一次。
  static const Duration interval = Duration(hours: 24);

  /// 启动时检查：开关开且距上次 ≥24h → 自动备份。
  ///
  /// 返回本次结果；没到时间 / 没开启 / 失败都返回 null（失败原因已记在
  /// prefs 里，动态中心会投影成待办）。失败不打断启动，下次启动重试。
  Future<AutoBackupResult?> maybeRun() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(kEnabled) != true) return null;
    final lastAt = prefs.getInt(kLastAt) ?? 0;
    final elapsed = DateTime.now().millisecondsSinceEpoch - lastAt;
    if (elapsed < interval.inMilliseconds) return null;
    try {
      return await run();
    } catch (_) {
      // run() 已把失败原因/分类写进 prefs；启动流程不因备份失败中断。
      return null;
    }
  }

  /// 把异常归类（决定「为什么失败 + 该怎么办」的文案，也做消息去重指纹）。
  static BackupFailureKind classifyError(Object e) {
    final text = e.toString();
    if (text.contains('ENOSPC') || text.contains('No space left')) {
      return BackupFailureKind.noSpace;
    }
    if (text.contains('ENOENT') || text.contains('No such file')) {
      return BackupFailureKind.dirMissing;
    }
    // 权限类要放在目录类之后判：有的 ROM 两层异常一起抛。
    if (text.contains('permission_denied') ||
        text.contains('Permission denied')) {
      return BackupFailureKind.dirWrite;
    }
    if (text.contains('readonly') || text.contains('Operation not permitted')) {
      return BackupFailureKind.dirWrite;
    }
    if (text.contains('localStorage') || text.contains('OPFS')) {
      return BackupFailureKind.webStorage;
    }
    if (text.contains('database') ||
        text.contains('SqliteException') ||
        text.contains('drift')) {
      return BackupFailureKind.export;
    }
    return BackupFailureKind.unknown;
  }

  /// 把异常翻译成一句能看懂的原因（备份页 snack / 记录用）。
  static String describeError(Object e) {
    final kind = classifyError(e);
    if (kind != BackupFailureKind.unknown) return kind.reason;
    final text = e.toString();
    return text.length > 120 ? '${text.substring(0, 120)}…' : text;
  }

  /// 立即执行一次定时备份（加密按记忆密码）。
  ///
  /// 备份内容/加密/保存位置均取任务保存时的配置。
  /// [manual] = true 表示用户点的「立即备份」：**不更新**上次自动备份时间，
  /// 因此 24 小时节奏不变（原定明天 14:00 仍是明天 14:00）。
  ///
  /// 失败时先把原因/分类记进 prefs 再抛出（调用方只管提示，不用重复记）。
  Future<AutoBackupResult> run({bool manual = false}) async {
    final prefs = await SharedPreferences.getInstance();
    final password = prefs.getString(kPassword);
    final dir = prefs.getString(kDir);
    final includeSettings = prefs.getBool(kIncludeSettings) ?? true;
    final now = DateTime.now().millisecondsSinceEpoch;
    try {
      final json = await BackupService(_mgr).exportAll(
        password: (password == null || password.isEmpty) ? null : password,
        includeSettings: includeSettings,
      );
      final info = await saveAutoBackup(json, dir: dir);
      // 备份提醒按「最近一次成功备份」计时：定时备份（含立即备份）也算备份过。
      await BackupReminderStore.writeLastSuccessAt();
      // 自选目录写失败时 store 会退回默认位置：这次备份没丢，但要告诉用户
      // 目录没生效。这是「提示」不是「失败」——不要生成备份失败待办。
      final fellBack = isTreeUri(dir) && !info.startsWith(treeDirLabel(dir!));
      if (fellBack) {
        await prefs.setString(kLastWarning, '自选目录写入失败，本次已保存到 $info，请重新选一次目录');
      } else {
        await prefs.remove(kLastWarning);
      }
      await prefs.remove(kLastError);
      await prefs.remove(kLastErrorCode);
      await prefs.remove(kLastErrorAt);
      final counts = await _recordBillCount(prefs);
      if (!manual) {
        await prefs.setInt(kLastAt, now);
      }
      return AutoBackupResult(
        saved: info,
        at: now,
        billCount: counts.$1,
        newBills: counts.$2,
      );
    } catch (e) {
      final kind = classifyError(e);
      await prefs.setString(kLastError, describeError(e));
      await prefs.setString(kLastErrorCode, kind.code);
      await prefs.setInt(kLastErrorAt, now);
      rethrow;
    }
  }

  /// 统计全部账本的明细条数，并算出「本次新增」；返回 (总数, 新增数)。
  /// 首次备份（没有上次记录）新增数为 null：文案只报总数。
  Future<(int, int?)> _recordBillCount(SharedPreferences prefs) async {
    var total = 0;
    try {
      for (final book in await _mgr.listBooks()) {
        try {
          final db = await _mgr.openBookReadOnly(book.id);
          final row = await db
              .customSelect('SELECT COUNT(*) AS c FROM bills')
              .getSingle();
          total += (row.data['c'] as int?) ?? 0;
        } catch (_) {
          // 单个账本打不开不影响备份已完成的事实，计数略过。
        }
      }
    } catch (_) {
      // 统计失败不影响备份结果，按 0 处理。
    }
    final prev = prefs.getInt(kLastBillCount);
    await prefs.setInt(kLastBillCount, total);
    if (prev == null) return (total, null);
    return (total, total > prev ? total - prev : 0);
  }

  /// 读取上次定时备份内容（恢复入口用）；不存在返回 null。
  Future<String?> readLast() async {
    final prefs = await SharedPreferences.getInstance();
    return readAutoBackup(dir: prefs.getString(kDir));
  }

  /// 选择定时备份保存目录（一次性配置，之后自动备份都写该目录）。
  /// 返回展示名（目录名/路径）；取消返回 null；不支持抛 [UnsupportedError]。
  Future<String?> configureDir() => configureAutoBackupDir();

  /// 清除自定义保存目录（恢复默认位置）。
  Future<void> clearDir() => clearAutoBackupDir();
}
