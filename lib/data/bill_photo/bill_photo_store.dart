/// 明细照片存储（按平台条件导出，接口一致）。
///
/// - IO：应用私有目录 `ApplicationSupport/bill_photos/<bookId>/<billId>/`。
/// - Web：浏览器 OPFS 的同构目录。
///
/// 读取失败 / 文件不存在统一返回 null，由 UI 降级为占位图；清理失败返回
/// false，绝不因为删文件失败而破坏数据库操作结果。
library;

export 'bill_photo_store_io.dart'
    if (dart.library.js_interop) 'bill_photo_store_web.dart';
