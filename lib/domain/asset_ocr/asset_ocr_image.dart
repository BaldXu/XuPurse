/// 识图调账：一次 OCR 的结果（原图尺寸 + 行文本/坐标）。
///
/// 宽高用于把 OCR 像素框归一化成模板区域；原图尺寸取解码后位图的尺寸
/// （与坐标同一套尺度），不是手机屏幕尺寸。
library;

import '../auto_capture/auto_capture_models.dart';

class AssetOcrImage {
  const AssetOcrImage({
    required this.width,
    required this.height,
    required this.lines,
  });

  final int width;
  final int height;
  final List<CaptureNode> lines;

  static const AssetOcrImage empty = AssetOcrImage(
    width: 0,
    height: 0,
    lines: [],
  );

  bool get isEmpty => lines.isEmpty;

  factory AssetOcrImage.fromJson(Map<String, dynamic> json) {
    final nodes = <CaptureNode>[];
    final rawLines = json['lines'];
    if (rawLines is List) {
      for (final item in rawLines) {
        if (item is Map) {
          nodes.add(CaptureNode.fromJson(Map<String, dynamic>.from(item)));
        }
      }
    }
    return AssetOcrImage(
      width: (json['w'] as num?)?.toInt() ?? 0,
      height: (json['h'] as num?)?.toInt() ?? 0,
      lines: nodes,
    );
  }
}
