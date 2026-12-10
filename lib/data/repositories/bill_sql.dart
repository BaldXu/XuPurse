/// 账单相关 SQL 片段（多仓储共用，避免各处手抄口径）。
///
/// 净额口径：**退款只冲减原支出，绝不计入收入**——支出净额 =
/// `amount − (该账单退款合计)`；收入/转账账单不参与扣减。
/// 退款按**原账单的时间/分类**归集（统计上仍算在原支出的那个月与分类里）。
library;

/// 账单净额 SQL（无表别名版，`FROM bills` 时用）。
const String kBillNetSql =
    "(CASE WHEN type = 'expense' THEN amount - COALESCE("
    '(SELECT SUM(r.amount) FROM refunds r WHERE r.bill_id = bills.id), 0) '
    'ELSE amount END)';

/// 账单净额 SQL（`b` 表别名版，JOIN 查询用）。
const String kBillNetSqlB =
    "(CASE WHEN b.type = 'expense' THEN b.amount - COALESCE("
    '(SELECT SUM(r.amount) FROM refunds r WHERE r.bill_id = b.id), 0) '
    'ELSE b.amount END)';

// ---------------------------------------------------------------------------
// 「不计入收支」判定（唯一来源）
//
// extra 里 `excludeFromStats`（新字段）或 `notInTotal`（旧一木导入数据）为
// true 的账单不进任何统计口径。**任何统计 SQL 都必须带这条条件**，否则
// 会把「不计入收支」的账单算进收支、预算与报告。
//
// 为什么用 LIKE 而不是 json_extract：历史数据里的 extra 可能是 `{}`、非严格
// JSON 的 import 产物，`json_extract` 会直接报错；LIKE 对脏数据是安全的
// （宁可漏排除也不让整条 SQL 失败）。代价是对空格/键序敏感——写入端统一由
// `BillExtra.encode()` 产出紧凑 JSON，键名固定，因此实际可控。
// ---------------------------------------------------------------------------

/// 「不计入收支」判定条件（无表别名版，直接用于 `FROM bills`）。
const String kNotExcludedCond =
    "(extra IS NULL OR (extra NOT LIKE '%\"excludeFromStats\":true%'"
    " AND extra NOT LIKE '%\"notInTotal\":true%'))";

/// 带前置 ` AND ` 的版本，便于直接拼在 WHERE 子句尾部。
const String kNotExcludedSql = ' AND $kNotExcludedCond';

/// 「不计入收支」判定条件（`b` 表别名版，JOIN 查询用）。
const String kNotExcludedCondB =
    "(b.extra IS NULL OR (b.extra NOT LIKE '%\"excludeFromStats\":true%'"
    " AND b.extra NOT LIKE '%\"notInTotal\":true%'))";

/// 带前置 ` AND ` 的 `b` 表别名版本。
const String kNotExcludedSqlB = ' AND $kNotExcludedCondB';

// ---------------------------------------------------------------------------
// 预算执行口径
//
// 预算「已用」= 区间内该分类的**支出净额**（扣退款）且排除「不计入收支」。
// 三处展示（预算管理页 / 统计页预算分区 / AI 摘要）必须完全同口径，否则同
// 一个预算在不同页面显示不同进度：`SUM($kBillNetSql) ... AND type = 'expense'
// $kNotExcludedSql`。
// ---------------------------------------------------------------------------
