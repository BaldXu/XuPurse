import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/ai/ai_capability.dart';
import '../../domain/ai/ai_config.dart';
import '../layout/xp_page_scaffold_mixin.dart';
import '../tokens/design_tokens.dart';
import '../widgets/app_icon.dart';
import '../widgets/xp_button.dart';
import '../widgets/xp_card.dart';
import '../widgets/xp_empty_state.dart';
import '../widgets/xp_list.dart';

/// 单个模型配置的能力检测详情页（需携带配置 id，不能无参直达）。
class AiCapabilityPage extends ConsumerStatefulWidget {
  const AiCapabilityPage({super.key, required this.configId});

  final String configId;

  @override
  ConsumerState<AiCapabilityPage> createState() => _AiCapabilityPageState();
}

class _AiCapabilityPageState extends ConsumerState<AiCapabilityPage>
    with XpPageScaffold<AiCapabilityPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _autoDetectIfNeeded());
  }

  void _autoDetectIfNeeded() {
    if (!mounted) return;
    final state = ref.read(aiCapabilitiesProvider);
    if (state.detecting.contains(widget.configId)) return;
    final notifier = ref.read(aiCapabilitiesProvider.notifier);
    final aiState = ref.read(aiConfigProvider);
    AiConfig? config;
    for (final c in aiState.configs) {
      if (c.id == widget.configId) config = c;
    }
    if (config == null) return;
    if (notifier.snapshotOf(config) == null) {
      notifier.detect(config);
    }
  }

  Future<void> _detect(AiConfig config) async {
    if (ref.read(aiCapabilitiesProvider).detecting.contains(config.id)) return;
    await ref.read(aiCapabilitiesProvider.notifier).detect(config);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final aiState = ref.watch(aiConfigProvider);
    final capState = ref.watch(aiCapabilitiesProvider);
    AiConfig? config;
    for (final c in aiState.configs) {
      if (c.id == widget.configId) config = c;
    }
    if (config == null) {
      return buildXpScaffold(
        appBar: AppBar(title: const Text('模型能力')),
        body: const XpEmptyState(
          icon: Icons.smart_toy_outlined,
          title: '配置不存在',
          message: '该模型配置可能已被删除。',
        ),
      );
    }
    final current = config;
    final snapshot =
        ref.read(aiCapabilitiesProvider.notifier).snapshotOf(current);
    final detecting = capState.detecting.contains(current.id);
    return buildXpScaffold(
      appBar: AppBar(
        title: const Text('模型能力'),
        actions: [
          IconButton(
            tooltip: '重新检测',
            onPressed: detecting ? null : () => _detect(current),
            icon: const AppIcon(icon: Icons.refresh, size: 22),
          ),
          const SizedBox(width: XpSpacing.xs),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          XpSpacing.l,
          XpSpacing.s,
          XpSpacing.l,
          32,
        ),
        children: [
          XpCard(
            padding: const EdgeInsets.all(XpSpacing.l),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  current.name,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: XpSpacing.xs),
                Text(
                  '${current.protocol.label} · ${current.model}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: XpSpacing.xs),
                Text(
                  current.baseUrl,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(height: XpSpacing.m),
          XpButton(
            onPressed: detecting ? null : () => _detect(current),
            expand: true,
            leading: detecting
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const AppIcon(icon: Icons.fact_check_outlined),
            child: Text(
              detecting
                  ? '正在检测…'
                  : (snapshot == null ? '检测模型能力' : '重新检测'),
            ),
          ),
          const SizedBox(height: XpSpacing.s),
          Text(
            snapshot == null
                ? '尚未检测。检测会向该接口发送少量固定测试请求（不含任何用户数据），按实际返回判断各项能力。'
                : '最近检测：${_fmtTime(snapshot.checkedAt)}\n'
                      '检测只发送固定探针（不含用户数据）；偶发失败不会把已验证能力降级。',
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
              height: 1.5,
            ),
          ),
          const SizedBox(height: XpSpacing.m),
          XpListCard(
            children: [
              for (final cap in AiCapability.values)
                _CapabilityRow(
                  capability: cap,
                  result:
                      snapshot?.resultOf(cap) ??
                      AiCapabilityResult(
                        capability: cap,
                        state: AiCapabilityState.unknown,
                      ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CapabilityRow extends StatelessWidget {
  const _CapabilityRow({required this.capability, required this.result});

  final AiCapability capability;
  final AiCapabilityResult result;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final color = switch (result.state) {
      AiCapabilityState.verified => XpSemanticColors.income,
      AiCapabilityState.likely => XpSemanticColors.warning,
      AiCapabilityState.unsupported => scheme.error,
      AiCapabilityState.unknown => scheme.onSurfaceVariant,
    };
    final icon = switch (result.state) {
      AiCapabilityState.verified => Icons.check_circle_outline,
      AiCapabilityState.likely => Icons.help_outline,
      AiCapabilityState.unsupported => Icons.cancel_outlined,
      AiCapabilityState.unknown => Icons.circle_outlined,
    };
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(
        horizontal: XpSpacing.m,
        vertical: 2,
      ),
      leading: Icon(icon, color: color, size: 22),
      title: Text(capability.label),
      subtitle: Text(
        result.reason.isEmpty
            ? result.state.label
            : '${result.state.label} · ${result.reason}',
        style: theme.textTheme.bodySmall?.copyWith(
          color: scheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

String _fmtTime(int ms) {
  if (ms <= 0) return '—';
  final d = DateTime.fromMillisecondsSinceEpoch(ms);
  String two(int v) => v.toString().padLeft(2, '0');
  return '${d.year}-${two(d.month)}-${two(d.day)} '
      '${two(d.hour)}:${two(d.minute)}';
}
