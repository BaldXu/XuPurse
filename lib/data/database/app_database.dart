import 'package:drift/drift.dart';
import 'package:drift/native.dart'
    if (dart.library.js_interop) 'native_web_stub.dart'
    show NativeDatabase;
import 'package:drift_flutter/drift_flutter.dart';

import 'tables.dart';

part 'app_database.g.dart';

/// 账本库：一个账本 = 一个独立数据库 `book-<id>`。
/// 包含账本内全部业务数据。
@DriftDatabase(
  tables: [
    Accounts,
    Categories,
    Tags,
    TagGroups,
    Bills,
    BillTags,
    BillPhotos,
    BillLocations,
    BillLists,
    BillListItems,
    BillListSections,
    BalanceSnapshots,
    Transfers,
    Lends,
    Refunds,
    Reimbursements,
    Instalments,
    Budgets,
    ImportMappings,
    YearReports,
    AutoCaptureDrafts,
    RecurringRules,
    RecurringExecutions,
    Wishes,
    WishSavings,
    WishPrices,
    WishMilestones,
    BudgetPlans,
    BudgetConfigs,
    BudgetMonths,
    BudgetAllocations,
    BudgetReminderEvents,
    BudgetMutes,
    QuickEntries,
    RecommendationIgnores,
    QuickRecommendationStates,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  /// 生产环境：按账本 ID 建连（Web 端自动走 WASM/IndexedDB）。
  factory AppDatabase.forBook(String bookId) => AppDatabase(
    driftDatabase(
      name: 'book-$bookId',
      web: DriftWebOptions(
        sqlite3Wasm: Uri.parse('sqlite3.wasm'),
        driftWorker: Uri.parse('drift_worker.js'),
      ),
    ),
  );

  /// 测试环境：内存数据库。
  factory AppDatabase.memory() => AppDatabase(NativeDatabase.memory());

  @override
  int get schemaVersion => 22;

  /// 清空数据库：删除全部用户表并重置 schema 版本，下次打开时自动重建。
  ///
  /// 相比直接删除数据库文件，这种方式在 Native 与 Web（OPFS/IndexedDB）上
  /// 行为一致，用于「删除账本」场景。
  Future<void> wipe() async {
    final rows = await customSelect(
      "SELECT name, type FROM sqlite_master "
      "WHERE type IN ('table', 'view', 'trigger') AND name NOT LIKE 'sqlite_%'",
    ).get();
    // 先关外键再逐表 DROP：父表（如 bills）先被删掉时，后面删子表会触发
    // SQLite 重解析 schema 并因悬空 FK 报错（no such table: main.bills）。
    await customStatement('PRAGMA foreign_keys = OFF');
    for (final row in rows) {
      final name = row.data['name'] as String;
      final type = row.data['type'] as String;
      await customStatement('DROP ${type.toUpperCase()} IF EXISTS "$name"');
    }
    // 重置版本号，确保下次打开触发 onCreate 重建全部表结构。
    await customStatement('PRAGMA user_version = 0');
    await customStatement('PRAGMA foreign_keys = ON');
  }

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    // 账单删除时级联清理位置行；每个连接都要显式开启。
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
    onUpgrade: (m, from, to) async {
      // 增量迁移：结构变更一律走 migration，禁止删库重建。
      if (from < 2) {
        // v2：新增年度报告汇总缓存表（纯派生数据，可随时全量重算）。
        await m.createTable(yearReports);
      }
      if (from < 3) {
        // v3：新增账单位置表；把历史 bills.location_lat/lng 回填进来
        // （导入数据可能带坐标，不能在新功能上线后丢失）。
        await m.createTable(billLocations);
        await customStatement(
          "INSERT OR IGNORE INTO bill_locations "
          "(bill_id, lat, lng, coord_system, source, captured_at) "
          "SELECT id, location_lat, location_lng, 'wgs84', 'import', "
          "COALESCE(created_at, 0) FROM bills "
          "WHERE location_lat IS NOT NULL AND location_lng IS NOT NULL",
        );
      }
      if (from < 4) {
        // v4：消费清单（事件账本）+ 清单与明细的多对多关联。
        await m.createTable(billLists);
        await m.createTable(billListItems);
      }
      if (from < 5) {
        // v5：清单内分类（只属于清单），明细增加分类归属列。
        await m.createTable(billListSections);
        // from < 4 分支里的 createTable(billListItems) 用的是当前 schema，
        // 已经带上 section_id；从旧版本一路升上来时这里再加会报
        // duplicate column name。先查列再决定是否补。
        final columns = await customSelect(
          'PRAGMA table_info(bill_list_items)',
        ).get();
        final hasSectionId = columns.any(
          (row) => row.read<String>('name') == 'section_id',
        );
        if (!hasSectionId) {
          await m.addColumn(billListItems, billListItems.sectionId);
        }
      }
      if (from < 6) {
        // v6：给 v5 之前已存在的清单补一套默认分类
        // （新建清单在仓库层会写入默认分类，这里只处理历史数据）。
        await customStatement('''
INSERT INTO bill_list_sections (id, list_id, name, sort, created_at)
SELECT lower(hex(randomblob(16))), l.id, n.name, n.sort,
       CAST(strftime('%s','now') AS INTEGER) * 1000
FROM bill_lists l
JOIN (
  SELECT '前期准备' AS name, 0 AS sort
  UNION ALL SELECT '交通', 1
  UNION ALL SELECT '住宿', 2
  UNION ALL SELECT '餐饮', 3
  UNION ALL SELECT '购物', 4
  UNION ALL SELECT '其他', 5
) n
WHERE NOT EXISTS (
  SELECT 1 FROM bill_list_sections s WHERE s.list_id = l.id
)
''');
      }
      if (from < 7) {
        // v7：自动记账待确认账单表（候选池，确认后才进 bills）。
        await m.createTable(autoCaptureDrafts);
      }
      if (from < 8) {
        // v8：待确认候选增加页面备注与近似分类建议，均不自动确认入账。
        // 从 v6 一路升上来时，v7 的 createTable 用的是当前 schema（已含这
        // 三列），这里再 addColumn 会报 duplicate column name —— 先查列再补
        // （与 v5 的 section_id 同一个坑、同一套修法）。
        final columns = await customSelect(
          'PRAGMA table_info(auto_capture_drafts)',
        ).get();
        final existing = {for (final row in columns) row.read<String>('name')};
        if (!existing.contains('note')) {
          await m.addColumn(autoCaptureDrafts, autoCaptureDrafts.note);
        }
        if (!existing.contains('suggested_category_name')) {
          await m.addColumn(
            autoCaptureDrafts,
            autoCaptureDrafts.suggestedCategoryName,
          );
        }
        if (!existing.contains('suggested_category_score')) {
          await m.addColumn(
            autoCaptureDrafts,
            autoCaptureDrafts.suggestedCategoryScore,
          );
        }
      }
      if (from < 9) {
        // v9：周期记账规则 + 执行记录（账本库）。
        // 幂等唯一键与 next_run 索引由表的 uniqueKeys / @TableIndex 一并创建，
        // 这里不再手写 SQL（否则全新安装会漏建）。
        await m.createTable(recurringRules);
        await m.createTable(recurringExecutions);
      }
      if (from < 10) {
        // v10：账户金额隐藏开关（旧账本默认关闭，不影响既有数据）。
        // 从 v9 及更早升级时逐列补齐；先查列防重复（与 v5/v8 同一个坑）。
        final columns = await customSelect('PRAGMA table_info(accounts)').get();
        final existing = {for (final row in columns) row.read<String>('name')};
        if (!existing.contains('hide_amount')) {
          await m.addColumn(accounts, accounts.hideAmount);
        }
      }
      if (from < 11) {
        // v11：待确认候选记录推断出的付款方式（识别不到为空，入账时回落默认账户）。
        final columns = await customSelect(
          'PRAGMA table_info(auto_capture_drafts)',
        ).get();
        final existing = {for (final row in columns) row.read<String>('name')};
        if (!existing.contains('payment_hint')) {
          await m.addColumn(autoCaptureDrafts, autoCaptureDrafts.paymentHint);
        }
      }
      if (from < 12) {
        // v12：愿望单。图片文件不进入数据库和备份，表里只存相对路径。
        await m.createTable(wishes);
        await m.createTable(wishSavings);
        await m.createTable(wishPrices);
        await m.createTable(wishMilestones);
      }
      if (from < 13) {
        // v13：愿望金额币种（创建时取账本本位币）。开发期 v12 草稿库可能已
        // 建过不含 currency_code 的 wishes 表，先查列再补；从更早版本直达时
        // v12 分支已建好当前结构，这里会自然跳过。
        final columns = await customSelect('PRAGMA table_info(wishes)').get();
        final existing = {for (final row in columns) row.read<String>('name')};
        if (existing.isNotEmpty && !existing.contains('currency_code')) {
          await m.addColumn(wishes, wishes.currencyCode);
        }
      }
      if (from < 14) {
        // v14：月度预算 2.0（方案 / 默认配置版本 / 特殊月份 / 分类分配 /
        // 提醒事件去重 / 临时免打扰）。旧 budgets 表保留用于导入与备份兼容。
        await m.createTable(budgetPlans);
        await m.createTable(budgetConfigs);
        await m.createTable(budgetMonths);
        await m.createTable(budgetAllocations);
        await m.createTable(budgetReminderEvents);
        await m.createTable(budgetMutes);
      }
      if (from < 15) {
        // v15：即将耗尽提醒阈值可调（50-95%，默认 90）。
        // 从更早版本直达时 v14 已按当前 schema 建表，先查列避免重复添加。
        final columns = await customSelect(
          'PRAGMA table_info(budget_plans)',
        ).get();
        final existing = {for (final row in columns) row.read<String>('name')};
        if (existing.isNotEmpty && !existing.contains('near_threshold')) {
          await m.addColumn(budgetPlans, budgetPlans.nearThreshold);
        }
      }
      if (from < 16) {
        // v16：标签自定义图片引用（`custom:<id>`；图片本体在全局库，不随备份）。
        // 先查列防重复（与 v5/v8/v10 同一个坑）。
        final columns = await customSelect('PRAGMA table_info(tags)').get();
        final existing = {for (final row in columns) row.read<String>('name')};
        if (!existing.contains('icon')) {
          await m.addColumn(tags, tags.icon);
        }
      }
      if (from < 17) {
        // v17：快捷记账项目 + 推荐忽略记录（账本库；随账本切换与备份）。
        await m.createTable(quickEntries);
        await m.createTable(recommendationIgnores);
      }
      if (from < 18) {
        // v18：快捷推荐的上次分析标记（手动刷新推荐用）。
        await m.createTable(quickRecommendationStates);
      }
      if (from < 19) {
        // v19：自动记账候选保存页面文字快照（教它识别模板用）。
        await m.addColumn(autoCaptureDrafts, autoCaptureDrafts.pageSnapshot);
      }
      if (from < 20) {
        // v20：快捷记账支持指定记账币种（null = 跟随账户币种）。
        // 从 v17 之前升上来时 createTable 已按当前 schema 建好；从 v17–19
        // 升上来时表已存在但不含 currency，必须逐列补齐。
        final columns = await customSelect(
          'PRAGMA table_info(quick_entries)',
        ).get();
        final existing = {for (final row in columns) row.read<String>('name')};
        if (existing.isNotEmpty && !existing.contains('currency')) {
          await m.addColumn(quickEntries, quickEntries.currency);
        }
      }
      if (from < 21) {
        // v21：明细照片关联（文件本体在应用私有目录，本轮不随备份导出）。
        await m.createTable(billPhotos);
      }
      if (from < 22) {
        // v22：AI 记账（截图/语音/文字统一理解）生成的草稿字段：币种、严格匹配的
        // 分类/账户/标签，以及待确认原因等识别元信息。
        // 逐列查表存在性再补（与 v5/v8/v10 同一个坑：from 较旧时 v7 的
        // createTable 已按当前 schema 建好，直接 addColumn 会重复列报错）。
        final columns = await customSelect(
          'PRAGMA table_info(auto_capture_drafts)',
        ).get();
        final existing = {for (final row in columns) row.read<String>('name')};
        if (!existing.contains('currency_code')) {
          await m.addColumn(autoCaptureDrafts, autoCaptureDrafts.currencyCode);
        }
        if (!existing.contains('category_id')) {
          await m.addColumn(autoCaptureDrafts, autoCaptureDrafts.categoryId);
        }
        if (!existing.contains('account_id')) {
          await m.addColumn(autoCaptureDrafts, autoCaptureDrafts.accountId);
        }
        if (!existing.contains('tag_ids')) {
          await m.addColumn(autoCaptureDrafts, autoCaptureDrafts.tagIds);
        }
        if (!existing.contains('ai_result')) {
          await m.addColumn(autoCaptureDrafts, autoCaptureDrafts.aiResult);
        }
      }
    },
  );
}
