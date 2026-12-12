import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 图标包：决定分类/账户等业务图标的渲染风格。
///
/// - [minimal]：简约（Material Icons，App 默认图标）
/// - [twemoji]：Twitter 表情（colorful_iconify_flutter 的 twemoji 彩色 SVG）
enum IconPack {
  minimal('简约'),
  twemoji('Twitter 表情');

  const IconPack(this.label);

  /// 在图标选择页展示的名称。
  final String label;

  static IconPack fromName(String? name) => IconPack.values.firstWhere(
    (e) => e.name == name,
    orElse: () => IconPack.minimal,
  );
}

/// 简约图标包的配色形态（仅对 [IconPack.minimal] 有意义）。
///
/// - [mono]：跟随主题色单色渲染（**默认**，即改造前的观感）；
/// - [colorful]：每个入口用固定的低饱和身份色（见 `ui/tokens/xp_accents.dart`）。
///
/// Twitter 表情包本身是彩色的，两种形态下都不参与染色，因此本设置对它无效。
enum IconAccentMode {
  mono('主题单色'),
  colorful('多彩图标');

  const IconAccentMode(this.label);

  /// 图标风格页按钮/说明里的名称。
  final String label;

  static IconAccentMode fromName(String? name) => IconAccentMode.values
      .firstWhere((e) => e.name == name, orElse: () => IconAccentMode.mono);
}

/// 图标包全局兜底配置，持久化到 SharedPreferences。
///
/// 仅当当前主题未配置图标包(内置预设恒为 null)时生效，作为迁移/默认值兜底；
/// 用户自建主题的图标包以 [AppTheme.iconPack] 为准。
/// 当前生效图标包见 theme_provider.dart 的 [iconPackProvider]。
final legacyIconPackProvider = NotifierProvider<IconPackNotifier, IconPack>(
  IconPackNotifier.new,
);

class IconPackNotifier extends Notifier<IconPack> {
  static const _key = 'ui_icon_pack';

  static SharedPreferences? _prefsCache;

  /// main 启动时调用，预热 SharedPreferences 缓存（build 需要同步读取）。
  static Future<void> init() async {
    _prefsCache = await SharedPreferences.getInstance();
  }

  @override
  IconPack build() => IconPack.fromName(_prefsCache?.getString(_key));

  Future<void> set(IconPack pack) async {
    if (state == pack) return;
    state = pack;
    final prefs = await SharedPreferences.getInstance();
    _prefsCache = prefs;
    await prefs.setString(_key, pack.name);
  }
}

/// 简约图标包配色形态：全局单份，持久化到 SharedPreferences。
///
/// 单独放全局而非塞进 [AppTheme]：它只影响图标渲染、不改变主题颜色，
/// 放进主题会牵动主题 JSON 版本、脏检查与保存/回滚链路，收益不成比例。
/// 默认 [IconAccentMode.mono]，因此老用户升级后仍是原来的单色观感。
final iconAccentModeProvider =
    NotifierProvider<IconAccentModeNotifier, IconAccentMode>(
      IconAccentModeNotifier.new,
    );

class IconAccentModeNotifier extends Notifier<IconAccentMode> {
  static const _key = 'ui_icon_accent_mode';

  static SharedPreferences? _prefsCache;

  /// main 启动时调用，预热 SharedPreferences 缓存（build 需要同步读取）。
  static Future<void> init() async {
    _prefsCache = await SharedPreferences.getInstance();
  }

  @override
  IconAccentMode build() =>
      IconAccentMode.fromName(_prefsCache?.getString(_key));

  Future<void> set(IconAccentMode mode) async {
    if (state == mode) return;
    state = mode;
    final prefs = await SharedPreferences.getInstance();
    _prefsCache = prefs;
    await prefs.setString(_key, mode.name);
  }
}
