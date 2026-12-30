/// 自动记账原生通道（Android 实现）。
///
/// 通道 `xupurse/auto_capture`，见 `AutoCaptureBridge.kt`：
/// - status：权限/连接/队列/最近抓取与最近一次被丢弃原因
/// - setConfig：总开关（自动监听固定微信 / 支付宝）
/// - drain：取出采集事件（JSON 行）并清空原生队列
library;

import 'dart:convert';

import 'package:flutter/services.dart';

import '../../domain/auto_capture/auto_capture_models.dart';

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

  /// 识图调账：对指定图片做一次本机 OCR，返回行文本 + 坐标。
  ///
  /// 与状态栏截图识别无关（不经过「像不像账单」的分类），失败返回空列表。
  static Future<List<CaptureNode>> ocrImage(String path) async {
    final raw =
        await _channel.invokeMethod<String>('ocrImage', {'path': path}) ?? '';
    if (raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      final nodes = <CaptureNode>[];
      for (final item in decoded) {
        if (item is Map) {
          nodes.add(CaptureNode.fromJson(Map<String, dynamic>.from(item)));
        }
      }
      return nodes;
    } catch (_) {
      return const [];
    }
  }

  /// 启动状态栏「一键识别」前台服务（常驻通知，点一下截图 + OCR）。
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
}
