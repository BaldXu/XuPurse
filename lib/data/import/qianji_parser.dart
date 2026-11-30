import 'package:sqlite3/common.dart';

import 'db_reader.dart';

/// 钱迹 .db 解析结果。
///
/// 行内 key 统一小写并去掉下划线（_ID/CATEGORY_ID/assetId → id/categoryid/
/// assetid），mapper 一律用小写 key 读取；account.extra 含 {ftime, initmoney}，
/// bill.extra 为结构化 JSON。
class QianjiParsedData {
  QianjiParsedData({
    required this.accountBooks,
    required this.accounts,
    required this.categories,
    required this.bills,
  });

  final List<Map<String, Object?>> accountBooks;
  final List<Map<String, Object?>> accounts;
  final List<Map<String, Object?>> categories;
  final List<Map<String, Object?>> bills;
}

/// 钱迹列名归一化：小写 + 去掉下划线（参考实现语义：assetId/ASSETID/asset_id
/// → assetid，因此 mapper 一律用小写 key 读取）。
///
/// 钱迹真实库是 `CATEGORY_ID` / `LAST_PAY_TIME` / `_ID` 这类大写带下划线列名，
/// 归一化后与 mapper 的 `categoryid` / `lastpaytime` / `id` 对齐；测试里的小写
/// 无下划线列名同样适用。
String _normalizeKey(String key) => key.toLowerCase().replaceAll('_', '');

List<Map<String, Object?>> _queryAndMap(CommonDatabase db, String sql) {
  return [
    for (final row in queryRows(db, sql))
      row.map((k, v) => MapEntry(_normalizeKey(k), v)),
  ];
}

/// 读取钱迹导出的 .db 文件。
QianjiParsedData parseQianjiDB(CommonDatabase db) {
  return QianjiParsedData(
    accountBooks: _queryAndMap(db, 'SELECT * FROM user_book'),
    accounts: _queryAndMap(db, 'SELECT * FROM user_asset'),
    categories: _queryAndMap(db, 'SELECT * FROM category'),
    bills: _queryAndMap(db, 'SELECT * FROM user_bill'),
  );
}
