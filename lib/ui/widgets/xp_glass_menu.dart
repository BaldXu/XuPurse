import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../../state/liquid_glass_provider.dart';
import '../tokens/design_tokens.dart';

/// 菜单 / 弹层的形变速度：恢复为包默认档（1.0×）。
///
/// 所有 [XpGlassMenu] / [XpGlassPopover] 共用；不再做展开/收起差异化调速，
/// 系统关闭动画时强制走 `instant`。
const MorphSpeed kXpMenuMorphSpeed = MorphSpeed.normal;

/// 菜单 / 弹层的玻璃档位。
///
/// `premium` 是整屏纹理捕获 + 多 pass 真折射，实测 120Hz 真机展开单帧光栅
/// ~21ms（掉到 ~25fps）；`standard` 是包内推荐的轻量 shader 档。
const GlassQuality kXpMenuGlassQuality = GlassQuality.standard;

/// 菜单 / 弹层的玻璃材质：比包默认菜单更明显的白雾 + 更高模糊，
/// 解决 `standard` 轻量管线在亮底上显得太透的问题。
LiquidGlassSettings xpMenuGlassSettings(BuildContext context) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  return LiquidGlassSettings(
    blur: 16,
    thickness: 12,
    glassColor: isDark
        ? const Color.fromRGBO(255, 255, 255, 0.20)
        : const Color.fromRGBO(255, 255, 255, 0.32),
    lightIntensity: 0.75,
    ambientStrength: 0.45,
    saturation: 1.2,
    refractiveIndex: 0.7,
    chromaticAberration: 0.0,
    whitenStrength: isDark ? 0.10 : 0.16,
  );
}

/// 下拉菜单的单个选项：泛型值 + 文案 + 可选图标/辅助文字/尾部组件。
class XpMenuOption<T> {
  const XpMenuOption({
    required this.value,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.enabled = true,
    this.isDestructive = false,
  });

  /// 业务值（回传给 [XpGlassMenu.onSelected]）。可空泛型用于「自动 / 全部」。
  final T value;

  /// 主文案。
  final String title;

  /// 副文案（单行省略，如账户备注、父分类名、余额）。
  final String? subtitle;

  /// 前置内容（图标或 24×24 头像；无则留空）。
  final Widget? leading;

  /// 尾部内容；为空且该项选中时自动显示主题色对勾。
  final Widget? trailing;

  /// false 时置灰且不可点击。
  final bool enabled;

  /// 危险操作项（红字）。
  final bool isDestructive;
}

/// 全局统一的液态玻璃下拉选择器。
///
/// - 触发区 [trigger] 只放视觉内容（不要再套 InkWell/onTap），点按由 [GlassMenu]
///   接管，菜单从触发位置液态形变展开。
/// - 选项是 [XpMenuOption] 列表；选中值通过 [selected] 比较，选中项尾部显示对勾。
/// - 展开 / 收起统一使用包默认速度。
/// - 玻璃开关跟随 `GlassConfig.menuGlass`：关 = 不透明纯色面板（保留形变动画）。
/// - 系统/应用关闭动画时用 `MorphSpeed.instant` 瞬时展开。
/// - 默认 `autoAdjustToScreen` + 12dp 安全边距，并自动限制长列表高度滚动。
class XpGlassMenu<T> extends ConsumerStatefulWidget {
  const XpGlassMenu({
    super.key,
    required this.trigger,
    required this.options,
    required this.selected,
    required this.onSelected,
    this.enabled = true,
    this.menuWidth,
    this.menuHeight,
    this.menuAlignment,
    this.useRootOverlay = false,
    this.semanticLabel,
    this.menuSemanticLabel = '选择菜单',
    this.selectionColor,
    this.onClose,
  });

  /// 触发区（纯视觉；宽度/位置沿用页面原布局）。
  final Widget trigger;

  /// 菜单选项（空列表或 [enabled] 为 false 时只渲染触发区，不展开）。
  final List<XpMenuOption<T>> options;

  /// 当前选中值。
  final T? selected;

  /// 选中回调；业务更新照旧写在调用方。
  final ValueChanged<T> onSelected;

  /// 是否可展开。
  final bool enabled;

  /// 展开菜单宽度；默认按屏宽取 220~300dp。
  final double? menuWidth;

  /// 固定菜单高度；默认超过 8 项时限高 420dp 并内部滚动。
  final double? menuHeight;

  /// 相对触发器的展开方向；null = 自动按屏幕位置选择。
  final GlassMenuAlignment? menuAlignment;

  /// 在弹窗/嵌套 Navigator 里使用时设为 true，让菜单挂到根 Overlay。
  final bool useRootOverlay;

  /// 语音无障碍：触发按钮的语义标签。
  final String? semanticLabel;

  /// 语音无障碍：菜单面板的语义标签。
  final String menuSemanticLabel;

  /// 触摸/悬停高亮色；默认主题主色低透明度。
  final Color? selectionColor;

  /// 菜单开始收起时回调。
  final VoidCallback? onClose;

  @override
  ConsumerState<XpGlassMenu<T>> createState() => _XpGlassMenuState<T>();
}

class _XpGlassMenuState<T> extends ConsumerState<XpGlassMenu<T>> {
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    if (!widget.enabled || widget.options.isEmpty) {
      return Opacity(opacity: widget.enabled ? 1 : 0.55, child: widget.trigger);
    }

    final glassOn = ref.watch(
      liquidGlassProvider.select((config) => config.menuGlass),
    );
    final animationsOn = !MediaQuery.disableAnimationsOf(context);

    final screenWidth = MediaQuery.sizeOf(context).width;
    final width = widget.menuWidth ?? (screenWidth * 0.68).clamp(220.0, 300.0);
    // 短列表按内容自适应；超过 8 项给一个安全上限，菜单内部滚动。
    final height =
        widget.menuHeight ?? (widget.options.length > 8 ? 420.0 : null);

    final items = <Widget>[
      for (var i = 0; i < widget.options.length; i++)
        _buildItem(context, i, widget.options[i], textTheme, scheme),
    ];

    return GlassMenu(
      trigger: widget.trigger,
      items: items,
      menuWidth: width,
      menuHeight: height,
      menuAlignment: widget.menuAlignment,
      autoAdjustToScreen: true,
      menuPadding: const EdgeInsets.all(XpSpacing.m),
      menuBorderRadius: 28,
      itemBorderRadius: XpRadius.l,
      settings: glassOn ? xpMenuGlassSettings(context) : null,
      quality: glassOn ? kXpMenuGlassQuality : GlassQuality.minimal,
      opaqueColor: glassOn ? null : scheme.surface,
      selectionColor:
          widget.selectionColor ?? scheme.primary.withValues(alpha: 0.16),
      morphSpeed: animationsOn ? kXpMenuMorphSpeed : MorphSpeed.instant,
      useRootOverlay: widget.useRootOverlay,
      semanticLabel: widget.semanticLabel,
      menuSemanticLabel: widget.menuSemanticLabel,
      onClose: widget.onClose,
    );
  }

  Widget _buildItem(
    BuildContext context,
    int index,
    XpMenuOption<T> option,
    TextTheme textTheme,
    ColorScheme scheme,
  ) {
    final selected = option.value == widget.selected;
    final titleStyle = (textTheme.bodyLarge ?? const TextStyle(fontSize: 15))
        .copyWith(
          color: option.isDestructive ? scheme.error : scheme.onSurface,
          fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
        );
    final subtitleStyle = (textTheme.bodySmall ?? const TextStyle(fontSize: 12))
        .copyWith(color: scheme.onSurfaceVariant);

    final Widget? trailing = selected
        ? (option.trailing == null
              ? Icon(Icons.check_rounded, size: 18, color: scheme.primary)
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    option.trailing!,
                    const SizedBox(width: 6),
                    Icon(Icons.check_rounded, size: 18, color: scheme.primary),
                  ],
                ))
        : option.trailing;

    return GlassMenuItem(
      key: ValueKey<String>('menu-item-$index'),
      title: option.title,
      subtitle: option.subtitle,
      icon: option.leading,
      titleStyle: titleStyle,
      subtitleStyle: subtitleStyle,
      iconColor: scheme.onSurfaceVariant,
      iconSize: 20,
      height: 44,
      enabled: option.enabled,
      isDestructive: option.isDestructive,
      semanticsSelected: selected,
      trailing: trailing,
      onTap: () {
        if (!option.enabled) return;
        widget.onSelected(option.value);
      },
    );
  }
}

/// 液态玻璃弹出层：与 [XpGlassMenu] 同一液态形变 + 玻璃开关，
/// 但内容可以是任意组件（用于多选标签这类需要停留操作的场景）。
class XpGlassPopover extends ConsumerWidget {
  const XpGlassPopover({
    super.key,
    required this.trigger,
    required this.contentBuilder,
    this.width = 280,
    this.height,
    this.semanticLabel,
    this.onClose,
  });

  /// 触发区（纯视觉）。
  final Widget trigger;

  /// 内容构建器；`close` 用于主动收起。
  final Widget Function(BuildContext context, VoidCallback close)
  contentBuilder;

  final double width;

  /// 固定高度；null = 按内容自适应。
  final double? height;

  final String? semanticLabel;

  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final glassOn = ref.watch(
      liquidGlassProvider.select((config) => config.menuGlass),
    );
    final animationsOn = !MediaQuery.disableAnimationsOf(context);
    return GlassPopover(
      trigger: trigger,
      contentBuilder: contentBuilder,
      popoverWidth: width,
      popoverHeight: height,
      autoAdjustToScreen: true,
      settings: glassOn ? xpMenuGlassSettings(context) : null,
      quality: glassOn ? kXpMenuGlassQuality : GlassQuality.minimal,
      morphSpeed: animationsOn ? kXpMenuMorphSpeed : MorphSpeed.instant,
      semanticLabel: semanticLabel,
      onClose: onClose,
    );
  }
}

/// 胶囊形态的下拉触发区（与 `XpCapsuleChip` 同款视觉，纯展示、不带手势）。
class XpMenuTriggerCapsule extends StatelessWidget {
  const XpMenuTriggerCapsule({
    super.key,
    required this.label,
    this.icon,
    this.selected = false,
    this.showArrow = true,
    this.maxWidth = 180,
  });

  final String label;
  final IconData? icon;
  final bool selected;
  final bool showArrow;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final fg = selected ? scheme.primary : scheme.onSurfaceVariant;
    final bg = selected
        ? Color.alphaBlend(
            scheme.primary.withValues(alpha: 0.14),
            scheme.surfaceContainerLowest,
          )
        : scheme.surfaceContainerLowest;

    return Container(
      constraints: BoxConstraints(maxWidth: maxWidth, minHeight: 38),
      padding: const EdgeInsets.symmetric(horizontal: XpSpacing.m, vertical: 7),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(XpRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 16, color: fg),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelLarge?.copyWith(
                color: fg,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                height: 1.2,
              ),
            ),
          ),
          if (showArrow) ...[
            const SizedBox(width: 2),
            Icon(Icons.arrow_drop_down, size: 18, color: fg),
          ],
        ],
      ),
    );
  }
}

/// 表单字段样式的下拉触发区（替代 `DropdownButtonFormField` 的外观）。
class XpMenuFieldTrigger extends StatelessWidget {
  const XpMenuFieldTrigger({
    super.key,
    required this.value,
    this.leading,
    this.decoration = const InputDecoration(
      border: OutlineInputBorder(),
      isDense: true,
    ),
    this.valueStyle,
  });

  final String value;

  /// 值前的可选前置内容（如币种旗帜）。
  final Widget? leading;

  final InputDecoration decoration;
  final TextStyle? valueStyle;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final theme = Theme.of(context);
    return InputDecorator(
      decoration: decoration,
      child: Row(
        children: [
          if (leading != null) ...[leading!, const SizedBox(width: 8)],
          Expanded(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style:
                  valueStyle ??
                  theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurface),
            ),
          ),
          Icon(Icons.arrow_drop_down, size: 22, color: scheme.onSurfaceVariant),
        ],
      ),
    );
  }
}
