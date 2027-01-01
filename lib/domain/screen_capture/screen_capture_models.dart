/// 截图记账：原生截取的一张待识别截图（临时文件，处理完立即删除）。
///
/// 原生只负责「截图 + 压缩 + 写临时文件」，业务理解全部在 Dart 侧完成。
library;

import '../auto_capture/auto_capture_models.dart';

class ScreenCaptureShot {
  const ScreenCaptureShot({
    required this.path,
    required this.packageName,
    required this.appLabel,
    required this.capturedAt,
    this.mode = 'manual',
  });

  /// 临时 JPEG 路径（cacheDir 下，Dart 读完即删）。
  final String path;

  /// 截图时前台应用的包名。
  final String packageName;

  /// 截图时前台应用的展示名。
  final String appLabel;

  /// 截图时刻（毫秒）。
  final int capturedAt;

  /// manual = 用户点状态栏「识别」；auto = 自动监测读不到节点时的截图兜底。
  final String mode;

  bool get isAuto => mode == 'auto';

  /// 来源应用的展示名（包名兜底为内置名称）。
  String get label => autoCaptureAppLabel(packageName, appLabel);

  factory ScreenCaptureShot.fromJson(Map<String, dynamic> json) {
    return ScreenCaptureShot(
      path: json['path']?.toString() ?? '',
      packageName: json['package']?.toString() ?? '',
      appLabel: json['appLabel']?.toString() ?? '',
      capturedAt: (json['capturedAt'] as num?)?.toInt() ?? 0,
      mode: json['mode']?.toString() ?? 'manual',
    );
  }
}
