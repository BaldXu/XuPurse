/// 愿望图片存储（按平台条件导出，接口一致）。
///
/// - IO：应用私有目录 `ApplicationSupport/wish_images/`，数据库只存相对路径。
/// - Web：浏览器 OPFS 的 `wish_images/` 目录。
///
/// 读取失败 / 文件不存在统一返回 null，由 UI 降级为占位图；删除失败返回
/// false，让调用方决定是否忽略，绝不因为清理图片而破坏数据库操作结果。
library;

export 'wish_image_store_io.dart'
    if (dart.library.js_interop) 'wish_image_store_web.dart';
