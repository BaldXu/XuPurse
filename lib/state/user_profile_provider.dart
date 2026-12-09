import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 用户资料（我的页用户卡 + 用户设置页）。
///
/// 用户名与头像都存 SharedPreferences：头像存 128~256px PNG 的 base64，
/// 桌面 / Web 行为一致（Web 没有可写的用户目录），并随备份的 settings 段
/// 一起导出恢复。
class UserProfile {
  const UserProfile({required this.name, this.avatarBase64});

  final String name;

  /// 头像 PNG base64；null 表示用用户名首字色块。
  final String? avatarBase64;

  static const defaultName = '默认用户';

  String get displayName => name.trim().isEmpty ? defaultName : name;
}

final userProfileProvider = NotifierProvider<UserProfileNotifier, UserProfile>(
  UserProfileNotifier.new,
);

class UserProfileNotifier extends Notifier<UserProfile> {
  static const nameKey = 'user_name';
  static const avatarKey = 'user_avatar';

  static SharedPreferences? _prefsCache;

  /// main 启动时调用，预热 SharedPreferences 缓存（build 需要同步读取）。
  static Future<void> init() async {
    _prefsCache = await SharedPreferences.getInstance();
  }

  @override
  UserProfile build() => UserProfile(
    name: _prefsCache?.getString(nameKey) ?? UserProfile.defaultName,
    avatarBase64: _prefsCache?.getString(avatarKey),
  );

  Future<void> setName(String name) async {
    final trimmed = name.trim();
    state = UserProfile(name: trimmed, avatarBase64: state.avatarBase64);
    final prefs = await SharedPreferences.getInstance();
    _prefsCache = prefs;
    await prefs.setString(nameKey, trimmed);
  }

  Future<void> setAvatar(String? base64) async {
    state = UserProfile(name: state.name, avatarBase64: base64);
    final prefs = await SharedPreferences.getInstance();
    _prefsCache = prefs;
    if (base64 == null) {
      await prefs.remove(avatarKey);
    } else {
      await prefs.setString(avatarKey, base64);
    }
  }
}
