/// 自动记账原生通道（Web / 桌面空实现）。
///
/// 自动记账依赖 Android 无障碍服务，Web 端没有对应能力：所有方法返回空结果，
/// 页面据此展示「当前平台不支持」而不是报错。
library;

import '../../domain/asset_ocr/asset_ocr_image.dart';
import '../../domain/asset_ocr/asset_ocr_template.dart';
import '../../domain/auto_capture/auto_capture_models.dart';
import '../../domain/auto_capture/auto_capture_template.dart';
import '../../domain/screen_capture/screen_capture_models.dart';

class AutoCapturePlatform {
  const AutoCapturePlatform._();

  static Future<AutoCaptureStatus> status() async =>
      AutoCaptureStatus.unsupported;

  static Future<AutoCaptureStatus> setConfig({required bool enabled}) async =>
      AutoCaptureStatus.unsupported;

  static Future<String> peekRaw() async => '';

  static Future<void> ack(String consumed) async {}

  static Future<void> clearQueue() async {}

  /// 识图调账：Web / 桌面没有本机 ML Kit OCR，返回空结果。
  static Future<AssetOcrImage> ocrImage(String path) async =>
      AssetOcrImage.empty;

  static Future<List<AssetOcrImage>> ocrRegions(
    String path,
    List<AssetOcrRegion> regions,
  ) async => const [];

  static Future<void> setTemplateAnchors(
    List<AutoCaptureTemplate> templates,
  ) async {}

  static Future<Map<String, dynamic>?> latestLearnSample() async => null;

  static Future<void> clearLearnSample() async {}

  /// 截图记账依赖 Android 无障碍服务，Web / 桌面没有对应能力。
  static Future<void> setScreenCaptureConfig({required bool enabled}) async {}

  static Future<void> setScreenCaptureAiConfig({required bool enabled}) async {}

  static Future<ScreenCaptureShot?> takePendingScreenCapture() async => null;

  static Future<void> clearPendingScreenCapture() async {}

  static Future<List<int>?> readScreenCaptureBytes(String path) async => null;

  static Future<void> deleteScreenCaptureFile(String path) async {}

  static Future<void> startTrigger() async {}

  static Future<void> stopTrigger() async {}

  static Future<bool> openAccessibilitySettings() async => false;

  static Future<bool> openAppDetails() async => false;

  static Future<bool> openBatterySettings() async => false;

  // ---- ROOT 通道（实验性）：Web / 桌面无 root 概念，全部按未授权处理。 ----
  static Future<bool> rootStatus() async => false;

  static Future<bool> requestRoot() async => false;

  static Future<void> setRootMode({required bool enabled}) async {}
}
