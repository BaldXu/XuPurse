import 'dart:typed_data';

import '../../core/utils/ids.dart';
import 'wish_image_codec.dart';
import 'wish_image_path.dart';
import 'wish_image_store.dart';

/// 愿望图片的文件层操作：编码、写入、读取、删除。
///
/// 存储接口集中在这里，业务层只交易相对路径；失败均为可降级结果，不向
/// 上层抛异常（除调用方主动检查 null）。
class WishImageService {
  const WishImageService();

  /// 保存用户选中的图片，返回可写入数据库的相对路径。
  ///
  /// 缩放/转码失败时退回原始字节保存：预览能显示的图片就应当能保存，不能让
  /// Web 编解码差异把整个功能卡死。真正写盘失败才返回 null。
  Future<String?> savePicked(Uint8List raw) async {
    final processed = await encodeWishImage(raw);
    final bytes = processed ?? raw;
    final path = newWishImagePath(genId());
    return saveWishImage(path, bytes);
  }

  Future<Uint8List?> read(String? relativePath) async {
    if (relativePath == null || relativePath.isEmpty) return null;
    return readWishImage(relativePath);
  }

  Future<void> delete(String? relativePath) async {
    if (relativePath == null || relativePath.isEmpty) return;
    await deleteWishImage(relativePath);
  }
}
