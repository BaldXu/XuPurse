import 'package:flutter/material.dart';

import '../../core/utils/app_colors.dart';
import '../tokens/design_tokens.dart';

/// 分类可选色板（新建 / 编辑 / 合并分类共用，顺序即展示顺序）。
const List<String> kCategoryPalette = [
  '#5470C6',
  '#91CC75',
  '#FAC858',
  '#EE6666',
  '#73C0DE',
  '#3BA272',
  '#EA7CCC',
  '#9A60B4',
  '#FC8452',
  '#F472B6',
  '#4D3C77',
  '#FF0000',
];

/// 分类默认颜色（旧数据没填颜色时的回退值）。
const String kCategoryDefaultColor = '#4D3C77';

/// 分类颜色选择器：圆点色板，点选即回调；选中项带对勾与主色描边。
class CategoryColorPicker extends StatelessWidget {
  const CategoryColorPicker({
    super.key,
    required this.selected,
    required this.onChanged,
    this.enabled = true,
  });

  /// 当前选中的色值（`#RRGGBB`）。
  final String selected;

  /// 选中某个色值（`#RRGGBB`）。
  final ValueChanged<String> onChanged;

  /// 是否可交互；false 时置灰并忽略点击。
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: XpSpacing.s,
      runSpacing: XpSpacing.s,
      children: [
        for (final hex in kCategoryPalette)
          _ColorDot(
            hex: hex,
            selected: selected == hex,
            onTap: enabled ? () => onChanged(hex) : null,
          ),
      ],
    );
  }
}

class _ColorDot extends StatelessWidget {
  const _ColorDot({
    required this.hex,
    required this.selected,
    required this.onTap,
  });

  final String hex;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = hexToColor(hex, fallback: scheme.primary);
    final checkColor =
        ThemeData.estimateBrightnessForColor(color) == Brightness.dark
        ? Colors.white
        : Colors.black;
    return Opacity(
      opacity: onTap == null ? 0.5 : 1,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: XpMotion.micro,
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(
              color: selected ? scheme.primary : Colors.transparent,
              width: 2,
            ),
          ),
          alignment: Alignment.center,
          child: selected
              ? Icon(Icons.check, size: 16, color: checkColor)
              : null,
        ),
      ),
    );
  }
}
