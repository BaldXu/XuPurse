import '../ai_tool.dart';

final AiTool metaTool = AiTool(
  label: '读取基础资料',
  spec: AiToolSpec(
    name: 'list_meta',
    description:
        '列出账本的基础资料名称（只读，不含金额）：分类、标签、标签分组、账户、'
        '消费清单。用于确认分类/账户/标签的准确名称，便于发起其他查询。',
    parameters: {
      'type': 'object',
      'properties': {
        'kind': {
          'type': 'string',
          'description': '要列出的资料类型，默认 categories',
          'enum': [
            'categories',
            'tags',
            'tag_groups',
            'accounts',
            'bill_lists',
          ],
        },
        'type': {
          'type': 'string',
          'description': '仅 kind=categories 时使用：只列支出或收入分类',
          'enum': ['expense', 'income'],
        },
      },
      'additionalProperties': false,
    },
  ),
  handler: _metaHandler,
);

Future<AiToolResult> _metaHandler(
  Map<String, dynamic> args,
  AiToolContext ctx,
) async {
  if (!ctx.policy.dataEnabled) {
    return const AiToolResult.error('用户未授权读取本机账本数据。');
  }
  final kind = (args['kind'] as String?) ?? 'categories';
  final items = <Map<String, Object?>>[];
  switch (kind) {
    case 'categories':
      final cats = await ctx.ledger.categories();
      final type = args['type'] as String?;
      final byId = {for (final c in cats) c.id: c};
      for (final c in cats) {
        if (type != null && c.type != type) continue;
        final parent = c.parentId == null ? null : byId[c.parentId];
        items.add({
          'name': c.name,
          'type': c.type,
          if (parent != null) 'parent': parent.name,
        });
      }
    case 'tags':
      if (!ctx.policy.allowTags) {
        return const AiToolResult.error(
          '用户未授权读取标签（需在「数据范围设置」开启标签）。',
        );
      }
      final tags = await ctx.ledger.tags();
      final groups = await ctx.ledger.tagGroups();
      final groupName = {for (final g in groups) g.id: g.name};
      for (final t in tags) {
        items.add({
          'name': t.name,
          if (t.groupId != null && groupName.containsKey(t.groupId))
            'group': groupName[t.groupId],
        });
      }
    case 'tag_groups':
      if (!ctx.policy.allowTags) {
        return const AiToolResult.error(
          '用户未授权读取标签（需在「数据范围设置」开启标签）。',
        );
      }
      final groups = await ctx.ledger.tagGroups();
      for (final g in groups) {
        items.add({'name': g.name});
      }
    case 'accounts':
      final accounts = await ctx.ledger.accounts();
      for (final a in accounts) {
        if (!a.enabled) continue;
        items.add({'name': a.name, 'category': a.category});
      }
    case 'bill_lists':
      final lists = await ctx.ledger.billLists();
      for (final s in lists) {
        items.add({'name': s.list.name, 'count': s.count});
      }
    default:
      return const AiToolResult.error(
        'kind 只能是 categories / tags / tag_groups / accounts / bill_lists。',
      );
  }
  return AiToolResult.ok(
    {'kind': kind, 'items': items},
    summary: '共 ${items.length} 项',
  );
}
