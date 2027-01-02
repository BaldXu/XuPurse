import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../database/book_selection_store.dart';
import '../database/database_manager.dart';
import 'backup_secrets.dart';
import 'encryption_service.dart';

/// 备份导出 v2：全量备份 = 应用设置 + 全部账本业务数据，可选加密。
///
/// 格式对齐 docs/deployment.md 的 JSON 导出约定，并扩展为多账本 + 设置：
/// ```json
/// {
///   "format": "xupurse-backup",
///   "version": 2,
///   "exportedAt": "...",
///   "settings": { ... SharedPreferences 全量键值 ... },
///   "books": [ { ...Book 行..., "data": { 表名: [行...] } } ]
/// }
/// ```
/// 加密时整体走 [BackupEncryption.encryptJson] 变为自描述信封。
class BackupService {
  BackupService(this._mgr);

  final DatabaseManager _mgr;

  /// 导出全量备份。返回待写入文件的 JSON 字符串；
  /// [password] 非空时加密为信封格式。
  /// [includeSettings] 为 false 时省略应用设置段（备份内容选择场景）。
  Future<String> exportAll({
    String? password,
    bool includeSettings = true,
  }) async {
    final books = await _mgr.listBooks();
    final payload = <String, Object?>{
      'format': BackupEncryption.formatName,
      'version': BackupEncryption.formatVersion,
      'exportedAt': DateTime.now().toIso8601String(),
      if (includeSettings) 'settings': await _exportSettings(),
      'books': [
        for (final book in books)
          {...book.toJson(), 'data': await _exportBookTables(book.id)},
      ],
    };
    final json = jsonEncode(payload);
    if (password != null && password.isNotEmpty) {
      return BackupEncryption.encryptJson(json, password);
    }
    return json;
  }

  /// 应用设置快照：SharedPreferences 全量键值（主题/磨砂/图标包/默认账户/
  /// 汇率覆盖等全部偏好；值均为 JSON 可编码类型）。
  ///
  /// 排除定时备份相关键（`auto_backup_` 前缀）：其中含加密密码明文，
  /// 绝不能随备份文件外泄；还有旧版本遗留的大体积定时备份 JSON、目录
  /// 配置等，一并保持本地隔离，避免随备份导出或恢复后状态错乱。
  ///
  /// 另外排除「新版本已提醒」标记（`update_notified_version`）：它属于本机
  /// 提醒状态，跟着备份跑到别的设备会让人错过那一次更新提醒。
  ///
  /// 还有「当前账本 ID」（`current_book_id`）：本机 UI 状态，恢复到另一台设备
  /// 时账本 ID 未必对得上，启动时的存在性校验会兜底，但没必要随备份外泄。
  ///
  /// 备份提醒状态（`backup_reminder_` 前缀）同理：开关、上次备份时间、基线
  /// 都是本机提醒状态，随备份恢复会让「7 天没备份」的计时错乱。
  ///
  /// AI 配置类键（含 API Key）也不导出，与 V3 备份和帮助页口径一致。
  static bool _isExcludedSettingKey(String key) =>
      key.startsWith('auto_backup_') ||
      key.startsWith('backup_reminder_') ||
      key == 'update_notified_version' ||
      key == BookSelectionStore.key ||
      kAiConfigPrefKeys.contains(key);

  static Future<Map<String, Object?>> _exportSettings() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      for (final key in prefs.getKeys())
        if (!_isExcludedSettingKey(key)) key: prefs.get(key),
    };
  }

  /// 单账本全量业务数据（snake_case 表名）。
  ///
  /// **新增表必须同步这里 + restore_service._restoreBookData**，否则备份会
  /// 悄悄丢数据（自动记账草稿 auto_capture_drafts 就曾漏过）。
  /// 愿望图片文件不随备份导出：这里只导出引用路径，恢复后文件不存在时由
  /// UI 退化为占位图。
  Future<Map<String, List<Map<String, Object?>>>> _exportBookTables(
    String bookId,
  ) async {
    final db = await _mgr.openBookReadOnly(bookId);
    return {
      'accounts': await _rows(db.select(db.accounts)),
      'categories': await _rows(db.select(db.categories)),
      'tags': await _rows(db.select(db.tags)),
      'tag_groups': await _rows(db.select(db.tagGroups)),
      'bills': await _rows(db.select(db.bills)),
      'bill_locations': await _rows(db.select(db.billLocations)),
      'bill_lists': await _rows(db.select(db.billLists)),
      'bill_list_sections': await _rows(db.select(db.billListSections)),
      'bill_list_items': await _rows(db.select(db.billListItems)),
      'bill_tags': await _rows(db.select(db.billTags)),
      'balance_snapshots': await _rows(db.select(db.balanceSnapshots)),
      'transfers': await _rows(db.select(db.transfers)),
      'lends': await _rows(db.select(db.lends)),
      'refunds': await _rows(db.select(db.refunds)),
      'reimbursements': await _rows(db.select(db.reimbursements)),
      'instalments': await _rows(db.select(db.instalments)),
      'budgets': await _rows(db.select(db.budgets)),
      'import_mappings': await _rows(db.select(db.importMappings)),
      'year_reports': await _rows(db.select(db.yearReports)),
      // 自动记账待确认草稿：不导出的话，换机恢复后待确认列表直接清空。
      'auto_capture_drafts': await _rows(db.select(db.autoCaptureDrafts)),
      // 周期记账：规则与执行记录必须一起备份。只恢复规则不恢复执行记录时，
      // 游标可能落在过去，下次启动会对同一天重复生成账单。
      'recurring_rules': await _rows(db.select(db.recurringRules)),
      'recurring_executions': await _rows(db.select(db.recurringExecutions)),
      // 愿望单：只导出数据与图片相对路径，图片文件本体不进入备份。
      'wishes': await _rows(db.select(db.wishes)),
      'wish_savings': await _rows(db.select(db.wishSavings)),
      'wish_prices': await _rows(db.select(db.wishPrices)),
      'wish_milestones': await _rows(db.select(db.wishMilestones)),
      // 月度预算 2.0：方案/版本/特殊月份/分类分配/提醒去重/临时免打扰。
      'budget_plans': await _rows(db.select(db.budgetPlans)),
      'budget_configs': await _rows(db.select(db.budgetConfigs)),
      'budget_months': await _rows(db.select(db.budgetMonths)),
      'budget_allocations': await _rows(db.select(db.budgetAllocations)),
      'budget_reminder_events': await _rows(db.select(db.budgetReminderEvents)),
      'budget_mutes': await _rows(db.select(db.budgetMutes)),
      // 快捷记账：项目与推荐忽略记录（按账本存，必须一起备份）。
      'quick_entries': await _rows(db.select(db.quickEntries)),
      'recommendation_ignores': await _rows(
        db.select(db.recommendationIgnores),
      ),
      'quick_recommendation_states': await _rows(
        db.select(db.quickRecommendationStates),
      ),
      // bill_photos 本轮不导出：照片备份按需求留到后续阶段，届时需连同
      // 文件本体、关联关系与顺序一起处理和恢复。
    };
  }

  Future<List<Map<String, Object?>>> _rows<T extends DataClass>(
    Selectable<T> query,
  ) async {
    final rows = await query.get();
    return [
      for (final r in rows) (r as dynamic).toJson() as Map<String, Object?>,
    ];
  }
}
