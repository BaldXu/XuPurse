/// 明细照片路径约定。
///
/// 数据库只保存账本内的相对路径 `<billId>/<photoId>.jpg`；文件本体位于
/// `ApplicationSupport/bill_photos/<bookId>/...`（Web 为 OPFS 同构目录）。
/// 每个账本独立一层目录：追加恢复 / 复制账本可能产生相同账单 ID，按账本
/// 隔离后不会互相覆盖照片文件，也为将来「照片 + 关联关系 + 顺序」一起
/// 纳入备份预留清晰边界。
const String kBillPhotoRootDir = 'bill_photos';

/// 单条明细最多关联照片数。
const int kBillPhotoMaxCount = 10;

final RegExp _safeSegment = RegExp(r'^[A-Za-z0-9._-]+$');

/// 文件名 / 账本 ID / 账单 ID 等单段路径是否安全（禁止空段、`.`、`..` 与分隔符）。
bool isSafeBillPhotoSegment(String? value) {
  if (value == null || value.isEmpty || value == '.' || value == '..') {
    return false;
  }
  return _safeSegment.hasMatch(value);
}

/// 数据库相对路径限定为 `<billId>/<name>` 两层，防止脏数据越界操作其他文件。
bool isSafeBillPhotoPath(String? path) {
  if (path == null) return false;
  final parts = path.split('/');
  if (parts.length != 2) return false;
  if (!isSafeBillPhotoSegment(parts[0]) || !isSafeBillPhotoSegment(parts[1])) {
    return false;
  }
  return parts[1].endsWith('.jpg') || parts[1].endsWith('.png');
}

String newBillPhotoPath(String billId, String photoId) =>
    '$billId/$photoId.jpg';
