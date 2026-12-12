import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/icon_pack_provider.dart';
import '../../state/theme_provider.dart';
import '../tokens/design_tokens.dart';
import '../tokens/xp_accents.dart';
import 'app_icon.dart';

/// 带低饱和彩色的功能图标色块（宫格 / 列表行 / 设置入口统一规格）。
///
/// 两种图标包两套规则：
/// - 简约 + [IconAccentMode.colorful]：按 [accent] 取「彩色前景 + 同色极淡底」；
/// - 简约 + [IconAccentMode.mono]（默认）：跟随主题主色单色渲染；
/// - Twitter 表情：图标本身是彩色的，**不叠加主题色**，底色退回品牌主色
///   淡底（与改造前的统一观感一致）。
///
/// [enabled] 为 false 时统一灰化（未解锁入口）。
class XpAccentIcon extends ConsumerWidget {
  const XpAccentIcon({
    super.key,
    required this.accent,
    this.icon,
    this.name,
    this.tileSize = 36,
    this.iconSize = 20,
    this.borderRadius = XpRadius.s,
    this.enabled = true,
  });

  /// 配色身份（同一功能在任何页面引用同一个枚举值即保证同色）。
  final XpAccent accent;

  /// Material 图标（如 `Icons.event_repeat`）；与 [name] 二选一。
  final IconData? icon;

  /// 语义图标名（分类/账户等数据图标）；优先于 [icon]。
  final String? name;

  /// 色块边长。
  final double tileSize;

  /// 图标边长。
  final double iconSize;

  /// 色块圆角。
  final double borderRadius;

  /// 未解锁入口置灰。
  final bool enabled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final pack = ref.watch(iconPackProvider);
    final accentMode = ref.watch(iconAccentModeProvider);
    final colorful =
        pack == IconPack.minimal && accentMode == IconAccentMode.colorful;

    final Color fg;
    final Color bg;
    if (!enabled) {
      fg = scheme.onSurfaceVariant.withValues(alpha: 0.38);
      bg = fg.withValues(alpha: 0.08);
    } else if (colorful) {
      fg = accent.foreground(scheme.brightness);
      bg = accent.background(scheme.brightness);
    } else {
      fg = scheme.primary;
      bg = scheme.primary.withValues(alpha: 0.12);
    }

    return Container(
      width: tileSize,
      height: tileSize,
      decoration: ShapeDecoration(
        color: bg,
        shape: XpShape.smooth(
          borderRadius: BorderRadius.circular(borderRadius),
        ),
      ),
      child: AppIcon(name: name, icon: icon, size: iconSize, color: fg),
    );
  }
}
