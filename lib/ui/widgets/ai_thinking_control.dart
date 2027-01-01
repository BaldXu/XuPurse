import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/ai/ai_config.dart';
import '../../domain/ai/ai_types.dart';
import '../tokens/design_tokens.dart';
import 'app_icon.dart';
import 'xp_glass_menu.dart';
import 'xp_slider.dart';

/// 聊天页 AppBar 的思考强度入口：点击后从图标位置液态展开档位滑块，
/// 最左为「关闭」，向右依次「低 / 中 / 高」。
class AiThinkingControl extends ConsumerWidget {
  const AiThinkingControl({super.key, required this.configId});

  final String configId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final aiState = ref.watch(aiConfigProvider);
    AiConfig? config;
    for (final c in aiState.configs) {
      if (c.id == configId) config = c;
    }
    if (config == null) return const SizedBox.shrink();
    final level = config.thinkingLevel;
    final scheme = Theme.of(context).colorScheme;
    return XpGlassPopover(
      width: 300,
      semanticLabel: '思考强度：${level.label}',
      trigger: SizedBox(
        width: 44,
        height: 44,
        child: Center(
          child: AppIcon(
            icon: level.enabled ? Icons.psychology : Icons.psychology_outlined,
            size: 22,
            color: level.enabled ? scheme.primary : scheme.onSurfaceVariant,
          ),
        ),
      ),
      contentBuilder: (popoverCtx, close) =>
          _ThinkingSlider(configId: configId),
    );
  }
}

class _ThinkingSlider extends ConsumerWidget {
  const _ThinkingSlider({required this.configId});

  final String configId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final aiState = ref.watch(aiConfigProvider);
    AiConfig? config;
    for (final c in aiState.configs) {
      if (c.id == configId) config = c;
    }
    if (config == null) return const SizedBox.shrink();
    final id = config.id;
    final level = config.thinkingLevel;
    final levels = AiThinkingLevel.values;
    return Padding(
      padding: const EdgeInsets.all(XpSpacing.l),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                '思考强度',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              Text(
                level.label,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: level.enabled
                      ? scheme.primary
                      : scheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: XpSpacing.s),
          XpSlider(
            value: level.rank.toDouble(),
            min: 0,
            max: 3,
            divisions: 3,
            label: level.label,
            onChanged: (v) {
              final next = levels[v.round().clamp(0, 3).toInt()];
              if (next == level) return;
              ref.read(aiConfigProvider.notifier).setThinkingLevel(id, next);
            },
          ),
          Row(
            children: [
              for (final l in levels)
                Expanded(
                  child: Text(
                    l.label,
                    textAlign: l == levels.first
                        ? TextAlign.start
                        : (l == levels.last
                              ? TextAlign.end
                              : TextAlign.center),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: l == level
                          ? scheme.primary
                          : scheme.onSurfaceVariant,
                      fontWeight: l == level
                          ? FontWeight.w600
                          : FontWeight.w400,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: XpSpacing.s),
          Text(
            '关闭=不指定思考参数；档位越高越慢、消耗 token 越多。'
            '不同服务商的档位映射略有差异。',
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}
