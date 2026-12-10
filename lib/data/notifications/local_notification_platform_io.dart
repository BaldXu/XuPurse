/// 状态栏通知实现（Android / iOS / 桌面）。
///
/// 只做「弹一条 / 撤一条 / 查系统开关」三件事；业务语义（哪些消息该推、
/// 什么时候推）全部留在 state 层，方便替换平台实现。
///
/// 2026-12-10 修正：
/// - 通道改为**显式创建**（部分 ROM 未创建通道时通知不显示）；
/// - 初始化/发送改为惰性 + 记录失败原因（原来异常被静默吞掉，导致「权限
///   申请成功但通知不出现」查不出原因）；
/// - 发送前检查系统通知总开关，关着的时候直接给出可读原因。
library;

import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../domain/activity/activity_message.dart';

abstract final class LocalNotificationPlatform {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static bool _ready = false;
  static void Function(String payload)? _onTap;

  /// 最近一次失败原因（null = 上次成功）。设置页用它给出可读提示。
  static String? lastError;

  static const String _channelPending = 'xupurse_pending';
  static const String _channelNotice = 'xupurse_notice';
  static const String _channelRecord = 'xupurse_record';

  /// 初始化通道与点击回调。可重复调用（幂等）。
  static Future<void> init({
    required void Function(String payload) onTap,
  }) async {
    _onTap = onTap;
    await _ensureReady();
  }

  static Future<bool> _ensureReady() async {
    if (_ready) return true;
    try {
      const settings = InitializationSettings(
        android: AndroidInitializationSettings('ic_notification'),
        // 权限不在初始化时申请：由用户打开开关时用 permission_handler 申请。
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      );
      await _plugin.initialize(
        settings,
        onDidReceiveNotificationResponse: (response) {
          final payload = response.payload;
          if (payload != null && payload.isNotEmpty) _onTap?.call(payload);
        },
      );
      await _createChannels();
      _ready = true;
      return true;
    } catch (e) {
      _ready = false;
      lastError = '通知通道初始化失败：${_brief(e)}';
      return false;
    }
  }

  /// 显式创建三个通道（已存在则无副作用）。
  static Future<void> _createChannels() async {
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android == null) return;
    for (final channel in [_pendingChannel, _noticeChannel, _recordChannel]) {
      await android.createNotificationChannel(
        AndroidNotificationChannel(
          channel.id,
          channel.name,
          description: channel.description,
          importance: channel.importance,
        ),
      );
    }
  }

  /// 冷启动时判断是否由点击通知拉起，并取回 payload。
  static Future<String?> launchPayload() async {
    if (!await _ensureReady()) return null;
    try {
      final details = await _plugin.getNotificationAppLaunchDetails();
      if (details == null || !details.didNotificationLaunchApp) return null;
      final payload = details.notificationResponse?.payload;
      return (payload == null || payload.isEmpty) ? null : payload;
    } catch (_) {
      return null;
    }
  }

  /// 系统通知总开关是否打开（Android；其他平台返回 true）。
  static Future<bool> isSystemEnabled() async {
    if (!await _ensureReady()) return false;
    try {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (android == null) return true;
      return await android.areNotificationsEnabled() ?? true;
    } catch (_) {
      return true;
    }
  }

  /// 弹一条状态栏通知。返回是否真的发出去；失败原因写入 [lastError]。
  static Future<bool> show({
    required int id,
    required String title,
    required String body,
    required ActivityCategory category,
    String? payload,
  }) async {
    if (!await _ensureReady()) return false;
    try {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (android != null) {
        final enabled = await android.areNotificationsEnabled() ?? true;
        if (!enabled) {
          lastError = '系统通知总开关未开启（在系统「通知管理」里允许 XuPurse）';
          return false;
        }
      }
      final channel = _channelOf(category);
      await _plugin.show(
        id,
        title,
        body.isEmpty ? null : body,
        NotificationDetails(
          android: AndroidNotificationDetails(
            channel.id,
            channel.name,
            channelDescription: channel.description,
            importance: channel.importance,
            priority: channel.priority,
            icon: 'ic_notification',
            autoCancel: true,
            styleInformation: body.isEmpty
                ? null
                : BigTextStyleInformation(body),
          ),
          iOS: const DarwinNotificationDetails(),
        ),
        payload: payload,
      );
      lastError = null;
      return true;
    } catch (e) {
      lastError = '发送通知失败：${_brief(e)}';
      return false;
    }
  }

  /// 撤掉一条状态栏通知（消息被读/被处理时调用）。
  static Future<void> cancel(int id) async {
    if (!await _ensureReady()) return;
    try {
      await _plugin.cancel(id);
    } catch (_) {
      // 忽略平台差异导致的取消失败。
    }
  }

  static String _brief(Object e) {
    final text = e.toString();
    return text.length > 120 ? '${text.substring(0, 120)}…' : text;
  }

  static _Channel _channelOf(ActivityCategory category) => switch (category) {
    ActivityCategory.pending => _pendingChannel,
    ActivityCategory.notice => _noticeChannel,
    ActivityCategory.record => _recordChannel,
  };

  static const _Channel _pendingChannel = _Channel(
    _channelPending,
    '待处理事项',
    '备份失败、导入异常等需要你处理的提醒',
    Importance.high,
    Priority.high,
  );

  static const _Channel _noticeChannel = _Channel(
    _channelNotice,
    '通知',
    '新版本、记账动态等只需知晓的消息',
    Importance.defaultImportance,
    Priority.defaultPriority,
  );

  static const _Channel _recordChannel = _Channel(
    _channelRecord,
    '记录',
    '备份完成、导入完成等执行记录',
    Importance.low,
    Priority.low,
  );
}

class _Channel {
  const _Channel(
    this.id,
    this.name,
    this.description,
    this.importance,
    this.priority,
  );

  final String id;
  final String name;
  final String description;
  final Importance importance;
  final Priority priority;
}
