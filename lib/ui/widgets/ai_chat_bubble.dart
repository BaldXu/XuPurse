import 'dart:convert';

import 'package:flutter/material.dart';

import '../../domain/ai/ai_types.dart';
import '../tokens/design_tokens.dart';
import 'app_icon.dart';

/// AI 消息气泡（用户靠右、助手靠左）+ 可展开的工具调用轨迹。
class AiChatBubble extends StatelessWidget {
  const AiChatBubble({
    super.key,
    required this.role,
    required this.content,
    this.error,
    this.traces = const [],
  });

  final String role;
  final String content;
  final String? error;
  final List<AiToolTrace> traces;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isUser = role == 'user';
    final isError = error != null;
    final bg = isUser
        ? scheme.primary
        : (isError ? scheme.errorContainer : scheme.surfaceContainerHighest);
    final fg = isUser
        ? scheme.onPrimary
        : (isError ? scheme.onErrorContainer : scheme.onSurface);
    final bubble = Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: XpSpacing.s),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.78,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: XpSpacing.m,
          vertical: XpSpacing.s,
        ),
        decoration: ShapeDecoration(
          color: bg,
          shape: XpShape.smooth(
            borderRadius: BorderRadius.circular(XpRadius.m),
          ),
        ),
        child: content.isEmpty
            ? SizedBox(
                width: 28,
                height: 14,
                child: LinearProgressIndicator(
                  minHeight: 2,
                  backgroundColor: Colors.transparent,
                  color: scheme.onSurfaceVariant,
                ),
              )
            : SelectableText(
                content,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: fg,
                  height: 1.55,
                ),
              ),
      ),
    );
    if (traces.isEmpty) return bubble;
    return Column(
      crossAxisAlignment: isUser
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        bubble,
        Padding(
          padding: const EdgeInsets.only(bottom: XpSpacing.s),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.sizeOf(context).width * 0.86,
            ),
            child: AiTraceList(traces: traces),
          ),
        ),
      ],
    );
  }
}

/// 工具调用轨迹列表（每条可展开查看参数/结果/错误）。
class AiTraceList extends StatelessWidget {
  const AiTraceList({super.key, required this.traces});

  final List<AiToolTrace> traces;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < traces.length; i++)
          Padding(
            padding: EdgeInsets.only(top: i == 0 ? 0 : XpSpacing.xs),
            child: AiTraceTile(trace: traces[i]),
          ),
      ],
    );
  }
}

class AiTraceTile extends StatefulWidget {
  const AiTraceTile({super.key, required this.trace});

  final AiToolTrace trace;

  @override
  State<AiTraceTile> createState() => _AiTraceTileState();
}

class _AiTraceTileState extends State<AiTraceTile> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final t = widget.trace;
    final color = t.running
        ? scheme.onSurfaceVariant
        : (t.ok ? scheme.primary : scheme.error);
    return Container(
      decoration: ShapeDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.55),
        shape: XpShape.smooth(
          borderRadius: BorderRadius.circular(XpRadius.s),
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(XpRadius.s),
        onTap: () => setState(() => _open = !_open),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: XpSpacing.s,
            vertical: XpSpacing.xs,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (t.running)
                    SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: color,
                      ),
                    )
                  else
                    AppIcon(
                      icon: t.ok
                          ? Icons.check_circle_outline
                          : Icons.error_outline,
                      size: 16,
                      color: color,
                    ),
                  const SizedBox(width: XpSpacing.xs),
                  Expanded(
                    child: Text(
                      t.summary,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Icon(
                    _open ? Icons.expand_less : Icons.expand_more,
                    size: 16,
                    color: scheme.onSurfaceVariant,
                  ),
                ],
              ),
              if (_open) ...[
                const SizedBox(height: XpSpacing.xs),
                Text(
                  '工具：${t.name}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                if (t.arguments.isNotEmpty) ...[
                  const SizedBox(height: XpSpacing.xs),
                  _codeBlock(context, '参数', jsonEncode(t.arguments)),
                ],
                if (t.error != null) ...[
                  const SizedBox(height: XpSpacing.xs),
                  _codeBlock(context, '错误', t.error!),
                ],
                if (t.resultPreview != null &&
                    t.resultPreview!.isNotEmpty) ...[
                  const SizedBox(height: XpSpacing.xs),
                  _codeBlock(context, '结果', t.resultPreview!),
                ],
                if (t.durationMs != null)
                  Padding(
                    padding: const EdgeInsets.only(top: XpSpacing.xs),
                    child: Text(
                      '耗时 ${t.durationMs} ms',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _codeBlock(BuildContext context, String label, String text) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 2),
        ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 160),
          child: SingleChildScrollView(
            child: SelectableText(
              text,
              style: theme.textTheme.bodySmall?.copyWith(
                fontFamily: 'monospace',
                height: 1.4,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
