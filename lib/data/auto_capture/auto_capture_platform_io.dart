/// 自动记账原生通道（Android 实现）。
///
/// 通道 `xupurse/auto_capture`，见 `AutoCaptureBridge.kt`：
/// - status：权限/连接/队列/最近抓取与最近一次被丢弃原因
/// - setConfig：总开关（自动监听固定微信 / 支付宝）
/// - drain：取出采集事件（JSON 行）并清空原生队列
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';

import '../../domain/asset_ocr/asset_ocr_image.dart';
import '../../domain/asset_ocr/asset_ocr_template.dart';
import '../../domain/auto_capture/auto_capture_models.dart';
import '../../domain/auto_capture/auto_capture_template.dart';
import '../../domain/screen_capture/screen_capture_models.dart';

const MethodChannel _channel = MethodChannel('xupurse/auto_capture');

class AutoCapturePlatform {
  const AutoCapturePlatform._();

  static Future<AutoCaptureStatus> status() async {
    final map = await _channel.invokeMapMethod<Object?, Object?>('status');
    return map == null
        ? AutoCaptureStatus.unsupported
        : AutoCaptureStatus.fromMap(map);
  }

  static Future<AutoCaptureStatus> setConfig({required bool enabled}) async {
    final map = await _channel.invokeMapMethod<Object?, Object?>('setConfig', {
      'enabled': enabled,
    });
    return map == null
        ? AutoCaptureStatus.unsupported
        : AutoCaptureStatus.fromMap(map);
  }

  /// 取出并清空原生队列（一行一个 JSON 事件）。
  static Future<List<NativeCaptureEvent>> drain() async {
    final raw = await _channel.invokeMethod<String>('drain') ?? '';
    final events = <NativeCaptureEvent>[];
    for (final line in const LineSplitter().convert(raw)) {
      final text = line.trim();
      if (text.isEmpty) continue;
      try {
        final json = jsonDecode(text);
        if (json is Map) {
          events.add(
            NativeCaptureEvent.fromJson(Map<String, dynamic>.from(json)),
          );
        }
      } catch (_) {
        // 单行坏了不影响其它事件（原生写文件可能被中途截断）。
      }
    }
    return events;
  }

  static Future<void> clearQueue() => _channel.invokeMethod<void>('clearQueue');

  /// 识图调账：对指定图片做一次本机 OCR，返回图宽高 + 行文本/坐标。
  ///
  /// 与状态栏截图识别无关（不经过「像不像账单」的分类），失败返回空结果。
  static Future<AssetOcrImage> ocrImage(String path) async {
    final raw =
        await _channel.invokeMethod<String>('ocrImage', {'path': path}) ?? '';
    if (raw.isEmpty) return AssetOcrImage.empty;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return AssetOcrImage.empty;
      return AssetOcrImage.fromJson(Map<String, dynamic>.from(decoded));
    } catch (_) {
      return AssetOcrImage.empty;
    }
  }

  /// 按归一化区域裁剪 + 放大后分别 OCR（整图漏读时的模板兜底）。
  ///
  /// 返回与 [regions] 等长的结果；单块失败/无结果位置返回空结果。
  static Future<List<AssetOcrImage>> ocrRegions(
    String path,
    List<AssetOcrRegion> regions,
  ) async {
    if (regions.isEmpty) return const [];
    final raw =
        await _channel.invokeMethod<String>('ocrRegions', {
          'path': path,
          'regions': [for (final r in regions) r.toJson()],
        }) ??
        '';
    if (raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return [
        for (final item in decoded)
          if (item is Map)
            AssetOcrImage.fromJson(Map<String, dynamic>.from(item))
          else
            AssetOcrImage.empty,
      ];
    } catch (_) {
      return const [];
    }
  }

  /// 下发学习模板的「包名 + 锚点」索引给原生：原生 classify 前命中锚点即放行，
  /// 让通用关键词判不出来的页面也能进入 Dart 侧模板解析。
  static Future<void> setTemplateAnchors(
    List<AutoCaptureTemplate> templates,
  ) async {
    final rules = [
      for (final t in templates) {'p': t.packageName, 'a': t.anchors},
    ];
    await _channel.invokeMethod<void>('setTemplateAnchors', {
      'rules': jsonEncode(rules),
    });
  }

  /// 最近一次手动「一键识别」暂存的截图 + OCR 文本/坐标（学习配置用）。
  static Future<Map<String, dynamic>?> latestLearnSample() async {
    final raw = await _channel.invokeMethod<String>('latestLearnSample') ?? '';
    if (raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      return Map<String, dynamic>.from(decoded);
    } catch (_) {
      return null;
    }
  }

  static Future<void> clearLearnSample() =>
      _channel.invokeMethod<void>('clearLearnSample');

  /// 截图记账独立开关（与自动记账总开关互不影响）。
  static Future<void> setScreenCaptureConfig({required bool enabled}) =>
      _channel.invokeMethod<void>('setScreenCaptureConfig', {
        'enabled': enabled,
      });

  /// 截图是否走 AI 识别（Dart 侧算好「开关 + AI 可用 + 图片能力已验证」再下发）。
  static Future<void> setScreenCaptureAiConfig({required bool enabled}) =>
      _channel.invokeMethod<void>('setScreenCaptureAiConfig', {
        'enabled': enabled,
      });

  /// 取走原生截好、等待 AI 识别的截图（只返回一次）。
  static Future<ScreenCaptureShot?> takePendingScreenCapture() async {
    final raw =
        await _channel.invokeMethod<String>('takePendingScreenCapture') ?? '';
    if (raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      final shot = ScreenCaptureShot.fromJson(
        Map<String, dynamic>.from(decoded),
      );
      if (shot.path.isEmpty) return null;
      return shot;
    } catch (_) {
      return null;
    }
  }

  static Future<void> clearPendingScreenCapture() =>
      _channel.invokeMethod<void>('clearPendingScreenCapture');

  /// 读取临时截图字节；调用方读完应立即 [deleteScreenCaptureFile]。
  static Future<Uint8List?> readScreenCaptureBytes(String path) async {
    try {
      final file = File(path);
      if (!await file.exists()) return null;
      final bytes = await file.readAsBytes();
      return bytes.isEmpty ? null : bytes;
    } catch (_) {
      return null;
    }
  }

  static Future<void> deleteScreenCaptureFile(String path) async {
    try {
      final file = File(path);
      if (await file.exists()) await file.delete();
    } catch (_) {
      // 删除失败交给系统缓存清理兜底。
    }
  }

  /// 启动状态栏「识别」前台服务（常驻通知，点一下截图交给 AI）。
  static Future<void> startTrigger() =>
      _channel.invokeMethod<void>('startTrigger');

  static Future<void> stopTrigger() =>
      _channel.invokeMethod<void>('stopTrigger');

  static Future<bool> openAccessibilitySettings() async =>
      await _channel.invokeMethod<bool>('openSettings') ?? false;

  static Future<bool> openAppDetails() async =>
      await _channel.invokeMethod<bool>('openAppDetails') ?? false;

  static Future<bool> openBatterySettings() async =>
      await _channel.invokeMethod<bool>('openBatterySettings') ?? false;

  // ---- ROOT 通道（实验性） ----

  /// 检查 root 授权（不主动弹窗；已授权时 su 直接返回）。
  static Future<bool> rootStatus() async =>
      await _channel.invokeMethod<bool>('rootStatus') ?? false;

  /// 主动申请 root（未授权时弹出 Magisk / KernelSU 授权框）。
  static Future<bool> requestRoot() async =>
      await _channel.invokeMethod<bool>('requestRoot') ?? false;

  /// 切换 ROOT 模式（替代无障碍权限）。
  static Future<void> setRootMode({required bool enabled}) =>
      _channel.invokeMethod<void>('setRootMode', {'enabled': enabled});
}
