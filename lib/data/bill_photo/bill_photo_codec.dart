import 'dart:typed_data';

import 'package:flutter/foundation.dart' show compute;
import 'package:image/image.dart' as img;

/// 保存前把照片压到最长边 1600、JPEG 质量 86，控制本地文件与解码内存。
///
/// 已满足尺寸与体积要求的原图直接保留，避免二次有损编码。编码在独立
/// isolate（Web 端由 compute 退化为同线程执行）里完成，不阻塞界面。
/// 解码/编码失败返回 null，由调用方决定是否退回原始字节保存。
const int kBillPhotoMaxEdge = 1600;
const int kBillPhotoJpegQuality = 86;
const int kBillPhotoSkipBytes = 2 * 1024 * 1024;

Future<Uint8List?> encodeBillPhoto(Uint8List raw) {
  if (raw.isEmpty) return Future.value(null);
  return compute(_encodeBillPhotoSync, raw);
}

Uint8List? _encodeBillPhotoSync(Uint8List raw) {
  try {
    final decoded = img.decodeImage(raw);
    if (decoded == null) return null;
    // 手机照片常带 EXIF 旋转信息：先按方向摆正，再缩放/编码，避免保存后
    // 浏览方向与拍摄时不一致。
    final oriented = img.bakeOrientation(decoded);
    final longest = oriented.width > oriented.height
        ? oriented.width
        : oriented.height;
    if (longest <= kBillPhotoMaxEdge && raw.length <= kBillPhotoSkipBytes) {
      return raw;
    }
    final resized = longest <= kBillPhotoMaxEdge
        ? oriented
        : (oriented.width >= oriented.height
              ? img.copyResize(
                  oriented,
                  width: kBillPhotoMaxEdge,
                  interpolation: img.Interpolation.linear,
                )
              : img.copyResize(
                  oriented,
                  height: kBillPhotoMaxEdge,
                  interpolation: img.Interpolation.linear,
                ));
    final encoded = img.encodeJpg(resized, quality: kBillPhotoJpegQuality);
    return Uint8List.fromList(encoded);
  } catch (_) {
    return null;
  }
}
