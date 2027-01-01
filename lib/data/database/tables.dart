import 'package:drift/drift.dart';

/// XuPurse 全部表定义（对齐 docs/data-model.md，金额一律万分之元整数）。

/// 账本（全局库）
class Books extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get baseCurrency => text().withDefault(const Constant('CNY'))();
  TextColumn get remark => text().nullable()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

/// 每账本账单统计缓存（全局库，我的页用户卡用）。
///
/// 只存「每账本一行」的聚合，跨账本 SUM / MIN 即得用户总条数与首条账单时间；
/// 记账时 O(1) 增量更新，避免每次打开 App 全表遍历。派生数据，可随时重算。
class BookStats extends Table {
  TextColumn get bookId => text()();
  IntColumn get billCount => integer().withDefault(const Constant(0))();
  IntColumn get firstBillTime => integer().nullable()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {bookId};
}

/// 用户自定义分类图标（全局库，图片只保存在本机，不随备份导出）。
///
/// 分类表只存 `custom:<id>` 引用；图标图片放全局库，覆盖/追加恢复或恢复
/// 旧备份时账本库被清空也不会把本机图片一起带走。换机后若没有图片，
/// `AppIcon` 会回退到占位图标，分类上的引用仍保留。
class CustomIcons extends Table {
  TextColumn get id => text()();
  TextColumn get imageBase64 => text()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

/// 账户（三类：fund/record/debt）
@TableIndex(name: 'idx_accounts_category', columns: {#category, #enabled})
class Accounts extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get category => text()();
  TextColumn get type => text()();
  TextColumn get icon => text().nullable()();
  TextColumn get color => text().nullable()();
  IntColumn get initialBalance => integer().withDefault(const Constant(0))();
  IntColumn get currentBalance => integer().withDefault(const Constant(0))();
  TextColumn get currency => text().withDefault(const Constant('CNY'))();
  BoolColumn get includeInAssets =>
      boolean().withDefault(const Constant(true))();
  IntColumn get creditLimit => integer().nullable()();
  TextColumn get cardCode => text().nullable()();
  IntColumn get statementDate => integer().nullable()();
  IntColumn get repaymentDate => integer().nullable()();
  TextColumn get remark => text().nullable()();
  BoolColumn get enabled => boolean().withDefault(const Constant(true))();

  /// 金额隐藏：开启后该账户余额在「离开 App 再回来」时打码为 ****，
  /// 单击恢复显示；任一账户开启时总资产同样打码。
  BoolColumn get hideAmount => boolean().withDefault(const Constant(false))();

  // 第三方原始 ID（导入映射与追溯）
  IntColumn get yimuAssetId => integer().nullable()();
  IntColumn get zhouhuAccountId => integer().nullable()();
  IntColumn get qianjiAssetId => integer().nullable()();

  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

/// 分类（两级；type = income|expense|transfer）
@TableIndex(name: 'idx_categories_parent', columns: {#parentId})
class Categories extends Table {
  TextColumn get id => text()();
  TextColumn get type => text()();
  TextColumn get name => text()();
  TextColumn get icon => text().nullable()();
  TextColumn get color => text().nullable()();
  TextColumn get parentId => text().nullable()();
  BoolColumn get customName => boolean().withDefault(const Constant(false))();
  BoolColumn get defaultSelect =>
      boolean().withDefault(const Constant(false))();
  IntColumn get sort => integer().withDefault(const Constant(0))();
  TextColumn get seedKey => text().nullable()(); // 种子分类固定键（幂等）
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

/// 标签
class Tags extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get color => text().nullable()();
  TextColumn get groupId => text().nullable()();

  /// 自定义图片引用（`custom:<id>`，图片存全局库、不随备份导出）。
  TextColumn get icon => text().nullable()();
  TextColumn get preferCurrency => text().nullable()();
  IntColumn get sort => integer().withDefault(const Constant(0))();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

/// 标签分组
class TagGroups extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  IntColumn get sort => integer().withDefault(const Constant(0))();
  IntColumn get createdAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

/// 账单（核心表；type = income|expense|transfer，amount 恒为正）
@TableIndex(name: 'idx_bills_time', columns: {#time})
@TableIndex(name: 'idx_bills_account', columns: {#accountId})
@TableIndex(name: 'idx_bills_category', columns: {#categoryId})
class Bills extends Table {
  TextColumn get id => text()();
  TextColumn get type => text()();
  TextColumn get categoryId => text()();
  IntColumn get amount => integer()();
  TextColumn get accountId => text().nullable()();
  TextColumn get incomeAccountId => text().nullable()(); // 存在即视为转账
  IntColumn get time => integer()();
  TextColumn get comment => text().nullable()();
  RealColumn get locationLat => real().nullable()();
  RealColumn get locationLng => real().nullable()();
  TextColumn get images => text().nullable()(); // JSON 数组
  // 多币种：记账当时的币种与金额
  TextColumn get currencyCode => text().nullable()();
  IntColumn get currencyAmount => integer().nullable()();
  TextColumn get baseCurrency => text().nullable()();
  // 扩展 JSON：isAdjustment / isYimu / isZhouhu / isQianji / 关联业务 ID 等
  TextColumn get extra => text().nullable()();
  TextColumn get creatorId => text().nullable()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

/// 账单-标签关联
@TableIndex(name: 'idx_bill_tags_tag', columns: {#tagId})
class BillTags extends Table {
  TextColumn get billId => text()();
  TextColumn get tagId => text()();

  @override
  Set<Column> get primaryKey => {billId, tagId};
}

/// 明细照片（只存相对路径，文件本体在应用私有目录，本轮不进入备份）。
///
/// path 相对账本照片根目录：`<billId>/<photoId>.jpg`，文件实际位于
/// `ApplicationSupport/bill_photos/<bookId>/<billId>/<photoId>.jpg`
/// （Web 为 OPFS 中的同构目录）。sort 按添加顺序递增，0 为封面。
@TableIndex(name: 'idx_bill_photos_bill', columns: {#billId, #sort})
class BillPhotos extends Table {
  TextColumn get id => text()();
  TextColumn get billId =>
      text().references(Bills, #id, onDelete: KeyAction.cascade)();
  TextColumn get path => text()();
  IntColumn get sort => integer().withDefault(const Constant(0))();
  IntColumn get createdAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

/// 账单位置（1:1，与 bills 分离：便于按城市/区县聚合做消费地图）
///
/// 坐标存原始值 + [coordSystem] 说明坐标系（WGS-84 / GCJ-02），
/// 接地图底图时再按需转换，避免入库时不可逆地改写。
@TableIndex(name: 'idx_bill_locations_city', columns: {#city})
@TableIndex(name: 'idx_bill_locations_district', columns: {#district})
class BillLocations extends Table {
  TextColumn get billId =>
      text().references(Bills, #id, onDelete: KeyAction.cascade)();
  RealColumn get lat => real().nullable()();
  RealColumn get lng => real().nullable()();

  /// 坐标系：wgs84（GPS / IP 原始）或 gcj02（国内地图底图）。
  TextColumn get coordSystem => text().withDefault(const Constant('wgs84'))();

  /// 定位精度（米）；IP 级定位为空。
  RealColumn get accuracy => real().nullable()();

  /// 用户可见地点名（如「深圳」「公司楼下」）。
  TextColumn get name => text().nullable()();

  /// 详细地址（逆地理服务接入后才会有值）。
  TextColumn get address => text().nullable()();

  TextColumn get province => text().nullable()();
  TextColumn get city => text().nullable()();
  TextColumn get district => text().nullable()();

  /// 行政区划码（未来地图边界匹配用）。
  TextColumn get adcode => text().nullable()();

  /// 地图 POI id（未来接入地图选点时写入）。
  TextColumn get poiId => text().nullable()();

  /// 来源：ip / gps / manual / import。
  TextColumn get source => text().withDefault(const Constant('manual'))();

  /// 采集时间（位置具有时效性）。
  IntColumn get capturedAt => integer()();

  @override
  Set<Column> get primaryKey => {billId};
}

/// 消费清单（事件账本：一次旅游 / 一次装修的消费集合）
@TableIndex(name: 'idx_bill_lists_updated', columns: {#updatedAt})
class BillLists extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get icon => text().nullable()();
  TextColumn get color => text().nullable()();
  TextColumn get note => text().nullable()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

/// 清单内分类（只属于某个消费清单，与全局记账分类无关）
///
/// 例如一次旅行的「前期准备 / 交通 / 住宿 / 餐饮」。
@TableIndex(name: 'idx_bill_list_sections_list', columns: {#listId})
class BillListSections extends Table {
  TextColumn get id => text()();
  TextColumn get listId =>
      text().references(BillLists, #id, onDelete: KeyAction.cascade)();
  TextColumn get name => text()();
  IntColumn get sort => integer().withDefault(const Constant(0))();
  IntColumn get createdAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

/// 清单 ↔ 明细关联（多对多；删清单或删账单都级联清理关联行）
@TableIndex(name: 'idx_bill_list_items_bill', columns: {#billId})
class BillListItems extends Table {
  TextColumn get listId =>
      text().references(BillLists, #id, onDelete: KeyAction.cascade)();
  TextColumn get billId =>
      text().references(Bills, #id, onDelete: KeyAction.cascade)();
  IntColumn get addedAt => integer()();

  /// 清单内分类 id；null = 未分类。
  TextColumn get sectionId => text().nullable()();

  @override
  Set<Column> get primaryKey => {listId, billId};
}

/// 余额快照（趋势图数据源；isValid=false 表示关联账单已失效）
@TableIndex(name: 'idx_snapshots_account', columns: {#accountId, #timestamp})
class BalanceSnapshots extends Table {
  TextColumn get id => text()();
  TextColumn get accountId => text()();
  IntColumn get balance => integer()();
  IntColumn get timestamp => integer()();
  TextColumn get note => text().nullable()();
  BoolColumn get isValid => boolean().withDefault(const Constant(true))();
  TextColumn get billId => text().nullable()();
  IntColumn get type => integer()(); // SnapshotType 常量
  IntColumn get yimuAssetHistoryId => integer().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// 转账扩展（主流水在 bills；本表保留手续费/到账金额）
@TableIndex(name: 'idx_transfers_bill', columns: {#billId})
class Transfers extends Table {
  TextColumn get id => text()();
  TextColumn get billId => text()();
  TextColumn get fromAccountId => text()();
  TextColumn get toAccountId => text()();
  IntColumn get amount => integer()();
  IntColumn get toAmount => integer().nullable()();
  IntColumn get fee => integer().withDefault(const Constant(0))();
  IntColumn get time => integer()();
  TextColumn get comment => text().nullable()();
  IntColumn get yimuTransferId => integer().nullable()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

/// 借贷
class Lends extends Table {
  TextColumn get id => text()();
  TextColumn get type => text()(); // lend|collect
  TextColumn get accountId => text()();
  TextColumn get repaymentAccountId => text().nullable()();
  IntColumn get amount => integer()();
  IntColumn get interest => integer().withDefault(const Constant(0))();
  IntColumn get originalAmount => integer().nullable()();
  TextColumn get billId => text().nullable()();
  IntColumn get time => integer()();
  TextColumn get comment => text().nullable()();
  IntColumn get yimuLendId => integer().nullable()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

/// 退款
class Refunds extends Table {
  TextColumn get id => text()();
  TextColumn get billId => text()();
  IntColumn get amount => integer()();
  IntColumn get time => integer()();
  TextColumn get comment => text().nullable()();
  IntColumn get yimuRefundId => integer().nullable()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

/// 报销
class Reimbursements extends Table {
  TextColumn get id => text()();
  TextColumn get billId => text()();
  IntColumn get amount => integer()();
  TextColumn get accountId => text().nullable()();
  TextColumn get reimbursementAccountId => text().nullable()();
  BoolColumn get ended => boolean().withDefault(const Constant(false))();
  IntColumn get time => integer()();
  TextColumn get comment => text().nullable()();
  IntColumn get yimuReimbursementId => integer().nullable()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

/// 分期
class Instalments extends Table {
  TextColumn get id => text()();
  TextColumn get billId => text()();
  TextColumn get accountId => text()();
  IntColumn get totalAmount => integer()();
  IntColumn get serviceFee => integer().withDefault(const Constant(0))();
  IntColumn get periods => integer()();
  TextColumn get accountMonth => text().nullable()(); // 如 "2026-09"
  IntColumn get time => integer()();
  IntColumn get yimuInstalmentId => integer().nullable()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

/// 预算
class Budgets extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get categoryId => text().nullable()();
  TextColumn get type => text()(); // expense|income
  TextColumn get periodType => text()(); // month|year|custom
  IntColumn get amount => integer()();
  IntColumn get startTime => integer().nullable()();
  IntColumn get endTime => integer().nullable()();
  BoolColumn get enabled => boolean().withDefault(const Constant(true))();
  IntColumn get yimuBudgetId => integer().nullable()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

/// 导入 ID 映射（幂等核心；三家共用，provider 区分）
@TableIndex(name: 'idx_mappings_provider', columns: {#provider, #entityType})
class ImportMappings extends Table {
  TextColumn get id => text()();
  TextColumn get provider => text()(); // yimu|zhouhu|qianji
  TextColumn get entityType => text()(); // book|account|category|tag|bill|...
  TextColumn get sourceId => text()(); // 第三方业务 ID（原样字符串）
  TextColumn get targetId => text()(); // XuPurse UUID
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<Set<Column>> get uniqueKeys => [
    {provider, entityType, sourceId},
  ];
}

/// 自动记账待确认账单（账本库）。
///
/// 自动采集（无障碍 / 通知 / OCR）只往这张表写「候选」，**绝不直接写 bills**：
/// 统计 SQL 全部依赖 `BillRepository._excludedSql` 排除特定账单，一旦 bills 里
/// 出现「未确认」行，余额、快照、首页、统计、报告的口径全线要改，风险极高。
/// 用户确认后才经 `BillService.addBill()` 正式入账，并回写 [billId]。
///
/// 金额一律万分之元；识别失败的字段留 null，由 UI 标红提示补全。
class AutoCaptureDrafts extends Table {
  TextColumn get id => text()();

  /// 去重指纹：有单号 `tx:<app>:<单号>`，否则 `fp:<app>:<金额>:<商户>:<分钟>:<类型>`。
  TextColumn get fingerprint => text()();

  /// 采集来源：accessibility / notification / ocr / manual。
  TextColumn get sourceType => text()();

  /// 来源应用包名（如 com.tencent.mm）。
  TextColumn get sourceApp => text().nullable()();

  /// 来源应用展示名（微信 / 支付宝）。
  TextColumn get appLabel => text().nullable()();

  IntColumn get amount => integer().nullable()();

  TextColumn get merchant => text().nullable()();

  IntColumn get time => integer().nullable()();

  /// expense / income / refund / unknown
  TextColumn get type => text().withDefault(const Constant('unknown'))();

  /// 交易单号（有则去重优先级最高）。
  TextColumn get txId => text().nullable()();

  /// 页面备注/转账附言（如「转账」或用户识别的订单备注）。
  TextColumn get note => text().nullable()();

  /// AI 识别出的币种（ISO 4217，如 CNY）；null = 按账本本位币理解。
  TextColumn get currencyCode => text().nullable()();

  /// AI 严格匹配到的分类 id（不确定时为空，确认页不得回落「其他」）。
  TextColumn get categoryId => text().nullable()();

  /// AI 严格匹配到的账户 id（不确定时为空，入账时回落用户默认账户）。
  TextColumn get accountId => text().nullable()();

  /// AI 匹配到的标签 id（JSON 数组字符串）。
  TextColumn get tagIds => text().nullable()();

  /// AI 识别附加信息 JSON：needsConfirm / evidence / model / isTransaction。
  TextColumn get aiResult => text().nullable()();

  /// 规则近似匹配的建议分类名（只是建议，不自动入账）。
  TextColumn get suggestedCategoryName => text().nullable()();

  /// 建议分数 0-100，低置信度则不写入建议名。
  IntColumn get suggestedCategoryScore =>
      integer().withDefault(const Constant(0))();

  /// 推断出的付款方式（支付宝 / 微信 / 花呗 / 余额宝 / XX银行）。
  /// null = 没识别出来，确认入账时回落到用户默认付款账户。
  TextColumn get paymentHint => text().nullable()();

  /// 原始识别文本（用于人工核对；截断存储，可关）。
  TextColumn get rawText => text().nullable()();

  /// 识别置信度 0-100。
  IntColumn get confidence => integer().withDefault(const Constant(0))();

  /// 缺失字段 JSON 数组，如 ["merchant","time"]。
  TextColumn get missingFields => text().nullable()();

  /// 采集状态（见 AutoCaptureStatus）：ok / nodes_unreadable / secure_window /
  /// ocr_skipped 等，用于状态页与命中率统计。
  TextColumn get captureStatus => text().withDefault(const Constant('ok'))();

  /// pending / confirmed / ignored / duplicate
  TextColumn get status => text().withDefault(const Constant('pending'))();

  /// 确认入账后的账单 id。
  TextColumn get billId => text().nullable()();

  IntColumn get capturedAt => integer()();

  /// 参与合并的来源 JSON（如 ["accessibility","notification"]）。
  TextColumn get mergedFrom => text().nullable()();

  /// 采集页面文字快照 JSON（节点 + 坐标 + 画面尺寸），用于「教它识别」。
  TextColumn get pageSnapshot => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<Set<Column>> get uniqueKeys => [
    {fingerprint},
  ];
}

/// 年度报告汇总缓存（账本库内，一年一行）。
///
/// 纯派生数据：全部字段都可由 bills + balance_snapshots 重算，因此不做增量
/// 维护，只在读路径按 [sourceSig] 指纹判断陈旧后**整年覆盖重算**（幂等）。
/// 金额一律万分之元。
class YearReports extends Table {
  /// 公历年（本地时区）
  IntColumn get year => integer()();

  /// 记录收入（不含调账、不含「不计入收支」账单）
  IntColumn get income => integer()();

  /// 记录支出（同上口径）
  IntColumn get expense => integer()();

  /// 调账净额（收入调账 − 支出调账；负值表示手动调低）
  IntColumn get adjustNet => integer()();

  /// 年初资产（上年 12/31 24:00 = 本年 1/1 00:00 时点；无基准时为 0）
  IntColumn get startAssets => integer()();

  /// 年末资产
  IntColumn get endAssets => integer()();

  /// 该年常规记账条数
  IntColumn get billCount => integer()();

  /// 该年调账次数
  IntColumn get adjustCount => integer()();

  /// 期初/期末是否都有可用快照基准；false 时资产变动分区降级展示
  BoolColumn get hasAssetBaseline =>
      boolean().withDefault(const Constant(false))();

  /// 重算时的全库账单指纹 `"count:maxUpdatedAt"`，与当前不一致则整年重算
  TextColumn get sourceSig => text()();

  IntColumn get computedAt => integer()();

  @override
  Set<Column> get primaryKey => {year};
}

/// 愿望。金额不直接存在本表：价格看 wish_prices 最新一条，已攒金额由
/// wish_savings 汇总（均为万分之元整数），避免冗余字段与记录不一致。
///
/// 图片只保存本地相对路径，文件本体在应用私有目录，不进入备份。
@DataClassName('Wish')
class Wishes extends Table {
  TextColumn get id => text()();
  TextColumn get title => text()();
  TextColumn get imagePath => text().nullable()();
  TextColumn get note => text().nullable()();

  /// 愿望金额使用的币种（创建时取当前账本本位币；金额仍存万分之元整数）。
  TextColumn get currencyCode => text().withDefault(const Constant('CNY'))();

  /// active / completed / archived
  TextColumn get status => text().withDefault(const Constant('active'))();

  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();
  IntColumn get completedAt => integer().nullable()();

  /// 主动打开详情页的次数与最近一次时间（不记录后台/重建等技术行为）。
  IntColumn get viewCount => integer().withDefault(const Constant(0))();
  IntColumn get lastViewedAt => integer().nullable()();

  /// 标记已实现时生成的报告快照 JSON；完成后不随历史记录修改而变化。
  TextColumn get reportJson => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// 愿望储蓄记录。与 bills 完全分离：储蓄不是消费，不改账户余额、不进收支
/// 统计；linkedBillId 只是可选的已有交易引用，不产生新的账单。
@DataClassName('WishSavingRecord')
@TableIndex(name: 'idx_wish_savings_wish', columns: {#wishId, #createdAt})
class WishSavings extends Table {
  TextColumn get id => text()();
  TextColumn get wishId =>
      text().references(Wishes, #id, onDelete: KeyAction.cascade)();
  IntColumn get amount => integer()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();
  TextColumn get note => text().nullable()();
  TextColumn get linkedBillId => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// 商品价格记录。每次记录都新增一条，不覆盖历史；当前价 = createdAt 最新
/// 一条，我的记录史低 = 全部有效记录最小值。
@DataClassName('WishPriceRecord')
@TableIndex(name: 'idx_wish_prices_wish', columns: {#wishId, #createdAt})
class WishPrices extends Table {
  TextColumn get id => text()();
  TextColumn get wishId =>
      text().references(Wishes, #id, onDelete: KeyAction.cascade)();
  IntColumn get price => integer()();
  IntColumn get createdAt => integer()();
  TextColumn get note => text().nullable()();
  TextColumn get source => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// 愿望阶段达成时间（25/50/75），用于完成报告时间线。每个愿望每个阶段
/// 只记录第一次达到的时间；之后进度回落也不撤销（历史确实到达过）。
@DataClassName('WishMilestone')
class WishMilestones extends Table {
  TextColumn get wishId =>
      text().references(Wishes, #id, onDelete: KeyAction.cascade)();
  IntColumn get threshold => integer()();
  IntColumn get reachedAt => integer()();

  @override
  Set<Column> get primaryKey => {wishId, threshold};
}

/// 周期记账规则（账本库）。
///
/// 规则只描述「未来怎么生成」；已经生成的普通账单与执行记录不随规则编辑/删除
/// 变化（用户决策：编辑不能反向改历史）。
///
/// 金额 [amount] 是**规则币种** [currencyCode] 的金额（万分之元），执行时按当时
/// 汇率换算到账户币种；[currencyCode] 默认等于创建时账户币种。
@TableIndex(name: 'idx_recurring_rules_next', columns: {#status, #nextRunAt})
class RecurringRules extends Table {
  TextColumn get id => text()();

  /// expense / income / transfer
  TextColumn get type => text()();

  /// 规则币种金额（万分之元）
  IntColumn get amount => integer()();

  /// 规则币种（ISO 代码）
  TextColumn get currencyCode => text()();

  /// 支出/收入分类；转账为空（执行时取转账一级分类）
  TextColumn get categoryId => text().nullable()();

  /// 支出/收入账户；转账 = 转出账户
  TextColumn get accountId => text()();

  /// 转账转入账户
  TextColumn get toAccountId => text().nullable()();

  /// 备注（写进生成的账单）
  TextColumn get comment => text().nullable()();

  /// daily / weekly / monthly / yearly
  TextColumn get freq => text()();

  /// daily：每 N 天
  IntColumn get intervalDays => integer().withDefault(const Constant(1))();

  /// weekly：`1,3,5`（1=周一…7=周日）
  TextColumn get weekdays => text().nullable()();

  /// monthly / yearly：1..31（短月自动取月末）
  IntColumn get dayOfMonth => integer().nullable()();

  /// yearly：1..12
  IntColumn get monthOfYear => integer().nullable()();

  /// 执行时刻（分钟数，0..1439；默认 09:00）
  IntColumn get timeOfDay => integer().withDefault(const Constant(540))();

  /// 开始日期（本地 00:00）
  IntColumn get startAt => integer()();

  /// 结束日期（本地 00:00，含当天；空 = 不结束）
  IntColumn get endAt => integer().nullable()();

  /// 下次计划执行时刻（毫秒，游标）
  IntColumn get nextRunAt => integer().nullable()();

  /// 上次成功执行时刻（计划时刻，不是实际生成时刻）
  IntColumn get lastRunAt => integer().nullable()();

  /// active / paused / ended
  TextColumn get status => text().withDefault(const Constant('active'))();

  /// 连续失败次数（3 次后跳过该日期并进待处理）
  IntColumn get failCount => integer().withDefault(const Constant(0))();

  TextColumn get lastError => text().nullable()();

  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

/// 周期执行记录（账本库）。每一行 = 一次计划执行，是幂等与历史追溯的唯一来源。
///
/// `unique(ruleId, scheduledDay)` 是防重复记账的核心约束：重复启动、重复补记、
/// 恢复备份后都不会对同一天生成第二笔。
class RecurringExecutions extends Table {
  TextColumn get id => text()();

  /// 规则 ID（规则删除后保留，历史仍可追溯）
  TextColumn get ruleId => text()();

  /// 生成时的快照字段：账单被删/规则被改后仍能如实展示当时发生了什么
  TextColumn get title => text()();
  TextColumn get type => text()();

  /// 规则币种金额（来源口径）
  IntColumn get amount => integer()();
  TextColumn get currencyCode => text()();

  /// 实际扣款金额（账户币种口径；跨币种时与 [amount] 不同）
  IntColumn get settledAmount => integer().withDefault(const Constant(0))();
  TextColumn get settledCurrencyCode => text().nullable()();

  TextColumn get accountName => text().nullable()();

  /// 本地日期 `yyyyMMdd`（幂等键之一）
  IntColumn get scheduledDay => integer()();

  /// 计划执行时刻（生成的账单 time）
  IntColumn get scheduledAt => integer()();

  /// 实际生成时间
  IntColumn get generatedAt => integer()();

  /// 生成的账单 id
  TextColumn get billId => text().nullable()();

  /// ok / reverted / failed
  TextColumn get status => text().withDefault(const Constant('ok'))();

  /// 是否历史补记
  BoolColumn get isBackfill => boolean().withDefault(const Constant(false))();

  TextColumn get error => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<Set<Column>> get uniqueKeys => [
    {ruleId, scheduledDay},
  ];
}

// ---------------------------------------------------------------------------
// 月度预算（2.0）：全局唯一月度方案 + 默认配置版本留档 + 特殊月份 + 分类分配
// + 提醒事件（去重）与临时免打扰。
//
// 与旧 `budgets` 表的关系：旧表继续保留用于导入/备份兼容，不再作为预算页面
// 的数据源；新功能只读写下面这些表。
// ---------------------------------------------------------------------------

/// 月度预算方案（第一版全局只允许一个）。
class BudgetPlans extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();

  /// 默认月预算（万分之元），作用于未单独配置的月份。
  IntColumn get defaultAmount => integer()();

  /// 「即将耗尽」提醒开关（默认开）
  BoolColumn get remindNear => boolean().withDefault(const Constant(true))();

  /// 「即将耗尽」提醒阈值（百分比，50-95，默认 90）
  IntColumn get nearThreshold => integer().withDefault(const Constant(90))();

  /// 使用率首次达到 100% 时的「已经超支」提醒（默认开）
  BoolColumn get remindOver => boolean().withDefault(const Constant(true))();

  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

/// 默认月预算的生效版本。
///
/// 修改默认预算时不回溯历史：若当前月已有版本就更新它，否则从当前月新开一版，
/// 过往月份继续使用当时的版本，年度/历史报告可以还原当时的预算额度和分配。
class BudgetConfigs extends Table {
  TextColumn get id => text()();
  TextColumn get planId => text()();
  IntColumn get effectiveYear => integer()();
  IntColumn get effectiveMonth => integer()();
  IntColumn get amount => integer()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<Set<Column>> get uniqueKeys => [
    {planId, effectiveYear, effectiveMonth},
  ];
}

/// 特殊月份预算：只影响指定年份的指定月份；未配置时跟随默认月预算。
class BudgetMonths extends Table {
  TextColumn get id => text()();
  TextColumn get planId => text()();
  IntColumn get year => integer()();
  IntColumn get month => integer()();
  IntColumn get amount => integer()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<Set<Column>> get uniqueKeys => [
    {planId, year, month},
  ];
}

/// 分类预算分配。
///
/// ownerType: config = 默认配置版本（ownerId = budget_configs.id）
///            month  = 特殊月份（ownerId = budget_months.id）
/// 未分配预算 = 月度总额 − 各分类分配之和，不单独存行。
class BudgetAllocations extends Table {
  TextColumn get id => text()();
  TextColumn get planId => text()();
  TextColumn get ownerType => text()();
  TextColumn get ownerId => text()();
  TextColumn get categoryId => text()();
  IntColumn get amount => integer()();
  IntColumn get sort => integer().withDefault(const Constant(0))();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<Set<Column>> get uniqueKeys => [
    {ownerId, categoryId},
  ];
}

/// 预算提醒触发记录。
///
/// 一行 = 某个预算对象（总预算 / 某个分类）在某个周期（周/月/年）的某个级别
/// （90 / 100）首次达到阈值。id 是幂等指纹，同一周期内重复消费不会重复入库；
/// 因此即使之后使用率回落再涨回，也不会再次提醒。周期切换产生新的指纹。
class BudgetReminderEvents extends Table {
  TextColumn get id => text()();
  TextColumn get planId => text()();
  TextColumn get scope => text()(); // week | month | year
  TextColumn get periodKey => text()();

  /// total = 总预算；category = 分类预算
  TextColumn get targetType => text()();

  /// 空串表示总预算；否则为分类 id
  TextColumn get targetId => text()();

  /// 触发时的名称快照（分类改名后仍能如实展示当时那条提醒）
  TextColumn get targetName => text()();

  /// 90 = 即将耗尽；100 = 已超支
  IntColumn get level => integer()();

  IntColumn get budgetAmount => integer()();
  IntColumn get spent => integer()();

  /// 使用率 × 10000（10000 = 100%）
  IntColumn get ratioBp => integer()();

  /// 同一次评估触发的提醒共用 batchId，展示层据此合并成一条动态
  TextColumn get batchId => text()();

  IntColumn get triggeredAt => integer()();
  IntColumn get createdAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

/// 过级快捷记账的忽略记录（按账本库；随备份走）。
///
/// 指纹 = 推荐类别 + 归一化名称（如 `quick:地铁`）。忽略后 90 天内不再出现。
class RecommendationIgnores extends Table {
  TextColumn get fingerprint => text()();
  TextColumn get kind => text()();
  IntColumn get ignoredAt => integer()();

  @override
  Set<Column> get primaryKey => {fingerprint};
}

/// 快捷记账项目（账本库；切账本跟着切）。
///
/// [amount]：固定金额模式 = 固定额；其余模式 = 最近一次记账金额（0 表示还没有）。
@TableIndex(name: 'idx_quick_entries_sort', columns: {#sort})
class QuickEntries extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get icon => text().nullable()();
  TextColumn get type => text()();
  IntColumn get amount => integer().withDefault(const Constant(0))();
  TextColumn get amountMode => text()();
  TextColumn get categoryId => text().nullable()();
  TextColumn get accountId => text().nullable()();

  /// 记账币种（null = 跟随账户币种）；与账户币种不同时入账按当时汇率折算。
  TextColumn get currency => text().nullable()();
  TextColumn get tagIds => text().nullable()();
  TextColumn get comment => text().nullable()();
  IntColumn get sort => integer().withDefault(const Constant(0))();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

/// 快捷记账推荐的上次分析标记（账本库；随备份走）。
///
/// 只存一行（id = 'last'）：上次分析时间与当时账单总数。
/// 用途：手动刷新推荐时判断「自上次分析后新增的明细」是否超过 3 条。
class QuickRecommendationStates extends Table {
  TextColumn get id => text()();
  IntColumn get analyzedAt => integer()();
  IntColumn get billCount => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

/// 预算提醒临时免打扰（按周期生效，到该周期结束自动失效）。
class BudgetMutes extends Table {
  TextColumn get id => text()();
  TextColumn get planId => text()();
  TextColumn get scope => text()();
  TextColumn get periodKey => text()();

  /// 免打扰截止时间（毫秒，等于对应自然周期结束时刻）
  IntColumn get until => integer()();
  IntColumn get createdAt => integer()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<Set<Column>> get uniqueKeys => [
    {planId, scope, periodKey},
  ];
}
