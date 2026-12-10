/// 状态栏通知的 Web 空实现。
///
/// Web 没有系统通知通道（也拿不到 flutter_local_notifications 的实现），
/// 这里全部 no-op：动态中心与红点照常工作，只是不会弹状态栏。
/// **本文件绝不 import 插件包**，否则 web 构建失败。
library;

import '../../domain/activity/activity_message.dart';

abstract final class LocalNotificationPlatform {
  static String? lastError = '当前平台不支持状态栏通知';

  static Future<void> init({
    required void Function(String payload) onTap,
  }) async {}

  static Future<String?> launchPayload() async => null;

  static Future<bool> isSystemEnabled() async => false;

  static Future<bool> show({
    required int id,
    required String title,
    required String body,
    required ActivityCategory category,
    String? payload,
  }) async => false;

  static Future<void> cancel(int id) async {}
}
