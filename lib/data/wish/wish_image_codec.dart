import 'dart:typed_data';
import 'dart:ui' as ui;

/// 把相册选中的图片缩到最长边 1280，避免本地图片无限增长。
///
/// 使用 Flutter 自带的 `instantiateImageCodec`（与头像处理同一条链路，
/// Web 端可用），不用新增图片压缩依赖。小图直接保留原字节，不二次编码；
/// 大图在 1280 像素内重新编码为 PNG。处理失败返回 null，由调用方决定是否
/// 退回原字节保存。
Future<Uint8List?> encodeWishImage(Uint8List raw) async {
  ui.Codec? probeCodec;
  ui.Image? probeImage;
  ui.Codec? codec;
  ui.Image? image;
  try {
    // 先读一次原始尺寸，避免把本来就小的图片放大后重新编码。
    probeCodec = await ui.instantiateImageCodec(raw);
    final probeFrame = await probeCodec.getNextFrame();
    probeImage = probeFrame.image;
    final width = probeImage.width;
    final height = probeImage.height;
    if (width <= 1280 && height <= 1280) {
      return raw;
    }
    // 只给最长边一个目标值，保持宽高比。
    final int? targetWidth = width >= height ? 1280 : null;
    final int? targetHeight = height > width ? 1280 : null;
    codec = await ui.instantiateImageCodec(
      raw,
      targetWidth: targetWidth,
      targetHeight: targetHeight,
    );
    final frame = await codec.getNextFrame();
    image = frame.image;
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    if (data == null) return raw;
    return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  } catch (_) {
    return null;
  } finally {
    probeImage?.dispose();
    probeCodec?.dispose();
    image?.dispose();
    codec?.dispose();
  }
}
