import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/ai/ai_service.dart';
import '../layout/xp_page_scaffold_mixin.dart';
import '../tokens/design_tokens.dart';
import '../widgets/app_icon.dart';
import '../widgets/xp_card.dart';
import '../widgets/xp_empty_state.dart';
import '../widgets/xp_filter_button.dart';
import '../widgets/xp_search_field.dart';
import '../widgets/xp_sheet.dart';
import '../widgets/xp_swipe_action.dart';

/// 聊天历史页的作用域：统计助手与消费清单分析各自独立的历史。
enum AiHistoryScope { assistant, list }

/// 聊天历史页：按日期分组、左滑删除、按标题模糊搜索、日期范围筛选。
class AiHistoryPage extends ConsumerStatefulWidget {
  const AiHistoryPage({
    super.key,
    required this.scope,
    this.currentId,
  });

  final AiHistoryScope scope;
  final String? currentId;

  @override
  ConsumerState<AiHistoryPage> createState() => _AiHistoryPageState();
}

class _AiHistoryPageState extends ConsumerState<AiHistoryPage>
    with XpPageScaffold<AiHistoryPage> {
  final _searchCtrl = TextEditingController();
  String _query = '';
  DateTimeRange? _range;

  NotifierProvider<AiChatNotifier, List<AiConversation>> get _provider =>
      widget.scope == AiHistoryScope.list ? aiListChatProvider : aiChatProvider;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDateRange(List<AiConversation> conversations) async {
    final now = DateTime.now();
    var earliest = DateTime(now.year - 5, now.month, now.day);
    for (final c in conversations) {
      final day = _dayOf(c);
      if (day.isBefore(earliest)) earliest = day;
    }
    final picked = await showXpDateRangePicker(
      context: context,
      firstDate: earliest,
      lastDate: DateTime(now.year, now.month, now.day),
      initialDateRangeStart: _range?.start,
      initialDateRangeEnd: _range?.end,
      helpText: '选择聊天日期范围',
      saveText: '确定',
    );
    if (picked == null || !mounted) return;
    setState(() {
      _range = DateTimeRange(
        start: DateTime(
          picked.start.year,
          picked.start.month,
          picked.start.day,
        ),
        end: DateTime(picked.end.year, picked.end.month, picked.end.day),
      );
    });
  }

  Future<void> _confirmDelete(AiConversation conv) async {
    final ok = await confirmXpDialog(
      context,
      title: '删除聊天记录',
      content: '确定删除「${conv.title}」？删除后无法恢复。',
      confirmLabel: '删除',
      danger: true,
    );
    if (ok != true) return;
    await ref.read(_provider.notifier).deleteConversation(conv.id);
  }

  DateTime _dayOf(AiConversation c) {
    final d = DateTime.fromMillisecondsSinceEpoch(c.updatedAt);
    return DateTime(d.year, d.month, d.day);
  }

  bool _inRange(AiConversation c) {
    final r = _range;
    if (r == null) return true;
    final day = _dayOf(c);
    final start = DateTime(r.start.year, r.start.month, r.start.day);
    final end = DateTime(r.end.year, r.end.month, r.end.day);
    return !day.isBefore(start) && !day.isAfter(end);
  }

  String _dateLabel(DateTime day) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final diff = today.difference(day).inDays;
    if (diff == 0) return '今天';
    if (diff == 1) return '昨天';
    if (day.year == now.year) return '${day.month}月${day.day}日';
    return '${day.year}年${day.month}月${day.day}日';
  }

  String _timeLabel(AiConversation c) {
    final d = DateTime.fromMillisecondsSinceEpoch(c.updatedAt);
    final hh = d.hour.toString().padLeft(2, '0');
    final mm = d.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  String _rangeLabel() {
    final r = _range;
    if (r == null) return '日期筛选';
    return '${r.start.month}/${r.start.day} - ${r.end.month}/${r.end.day}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final conversations = ref.watch(_provider);
    final query = _query.trim().toLowerCase();
    final filtered = [
      for (final c in conversations)
        if ((query.isEmpty || c.title.toLowerCase().contains(query)) &&
            _inRange(c))
          c,
    ];
    final groups = <DateTime, List<AiConversation>>{};
    for (final c in filtered) {
      groups.putIfAbsent(_dayOf(c), () => []).add(c);
    }
    final days = groups.keys.toList()..sort((a, b) => b.compareTo(a));
    final filtersActive = query.isNotEmpty || _range != null;

    return buildXpScaffold(
      appBar: AppBar(title: const Text('聊天历史')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              XpSpacing.l,
              XpSpacing.s,
              XpSpacing.l,
              0,
            ),
            child: Column(
              children: [
                XpSearchField(
                  controller: _searchCtrl,
                  hintText: '搜索聊天标题',
                  onChanged: (v) => setState(() => _query = v),
                ),
                const SizedBox(height: XpSpacing.s),
                Row(
                  children: [
                    Flexible(
                      child: XpFilterButton(
                        icon: Icons.date_range_outlined,
                        label: _rangeLabel(),
                        selected: _range != null,
                        onPressed: () => _pickDateRange(conversations),
                      ),
                    ),
                    if (_range != null) ...[
                      const SizedBox(width: XpSpacing.s),
                      TextButton(
                        onPressed: () => setState(() => _range = null),
                        child: const Text('清除日期'),
                      ),
                    ],
                    const Spacer(),
                    Text(
                      '${filtered.length} 个对话',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? XpEmptyState(
                    icon: filtersActive
                        ? Icons.search_off_outlined
                        : Icons.chat_bubble_outline,
                    title: filtersActive ? '没有匹配的聊天' : '还没有聊天记录',
                    message: filtersActive
                        ? '只按聊天标题搜索，可调整关键词或日期范围'
                        : '在 AI 助手里开始一次对话后会出现在这里',
                    actionLabel: filtersActive ? '清除筛选' : null,
                    onAction: filtersActive
                        ? () {
                            _searchCtrl.clear();
                            setState(() {
                              _query = '';
                              _range = null;
                            });
                          }
                        : null,
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(
                      XpSpacing.l,
                      XpSpacing.s,
                      XpSpacing.l,
                      32,
                    ),
                    children: [
                      for (final day in days) ...[
                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                            XpSpacing.xs,
                            XpSpacing.m,
                            XpSpacing.xs,
                            XpSpacing.s,
                          ),
                          child: Text(
                            _dateLabel(day),
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        for (final c in groups[day]!)
                          Padding(
                            padding: const EdgeInsets.only(bottom: XpSpacing.s),
                            child: XpSwipeAction(
                              actionLabel: '删除',
                              onAction: () => _confirmDelete(c),
                              child: XpCard(
                                padding: EdgeInsets.zero,
                                clipBehavior: Clip.antiAlias,
                                onTap: () => Navigator.of(context).pop(c.id),
                                child: ListTile(
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: XpSpacing.l,
                                    vertical: XpSpacing.xs,
                                  ),
                                  leading: const AppIcon(
                                    icon: Icons.chat_bubble_outline,
                                    size: 22,
                                  ),
                                  title: Text(
                                    c.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  subtitle: Text(
                                    '${c.messages.length} 条消息 · ${_timeLabel(c)}',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                  trailing: c.id == widget.currentId
                                      ? Icon(
                                          Icons.check_circle,
                                          size: 20,
                                          color: scheme.primary,
                                        )
                                      : null,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
