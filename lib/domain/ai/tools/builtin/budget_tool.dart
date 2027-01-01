import '../../../../data/database/app_database.dart';
import '../../../budget/budget_period.dart';
import '../ai_date.dart';
import '../ai_tool.dart';

final AiTool budgetTool = AiTool(
  label: '查询预算',
  spec: AiToolSpec(
    name: 'get_budget',
    description:
        '查询预算执行情况（只读）：周期总预算、已用金额、剩余预算、使用率、'
        '超预算情况、分类预算与未分配支出。金额单位为元。',
    parameters: {
      'type': 'object',
      'properties': {
        'period': {
          'type': 'string',
          'description': '预算周期，默认 month',
          'enum': ['week', 'month', 'year'],
        },
        'anchor_date': {
          'type': 'string',
          'description': '周期内的任意一天，格式 YYYY-MM-DD；省略用今天',
        },
      },
      'additionalProperties': false,
    },
  ),
  handler: _budgetHandler,
);

Future<AiToolResult> _budgetHandler(
  Map<String, dynamic> args,
  AiToolContext ctx,
) async {
  if (!ctx.policy.allowBudget) {
    return const AiToolResult.error(
      '用户未授权预算查询（需在「数据范围设置」开启收支）。',
    );
  }
  final periodRaw = (args['period'] as String?) ?? 'month';
  if (!const {'week', 'month', 'year'}.contains(periodRaw)) {
    return const AiToolResult.error('period 只能是 week / month / year。');
  }
  final anchorRaw = (args['anchor_date'] as String?)?.trim();
  DateTime anchor = DateTime(ctx.now.year, ctx.now.month, ctx.now.day);
  if (anchorRaw != null && anchorRaw.isNotEmpty) {
    final parsed = parseAiDay(anchorRaw);
    if (parsed == null) {
      return const AiToolResult.error('anchor_date 格式应为 YYYY-MM-DD。');
    }
    anchor = parsed;
  }
  final scope = BudgetScopeX.parse(periodRaw);
  final bp = BudgetPeriod.of(scope, anchor);
  final window = await ctx.allowedWindow();
  if ((window.start != null && bp.startMs < window.start!) ||
      bp.startMs >= window.end) {
    return const AiToolResult.error(
      '该预算周期超出已授权的数据范围，请让用户在「数据范围设置」中调整时间范围后再试。',
    );
  }
  final view = await ctx.ledger.budgetService.buildPeriodView(scope, anchor);
  if (view == null) {
    return const AiToolResult.error('尚未设置预算，请先在预算页面创建预算。');
  }
  final cats = await ctx.ledger.categories();
  final paths = _categoryPaths(cats);
  final items = <Map<String, Object?>>[];
  for (final c in view.categories) {
    items.add({
      'category': paths[c.categoryId] ?? '已删除分类',
      'budget': _yuan(c.budget),
      'spent': _yuan(c.spent),
      'remaining': _yuan(c.remaining),
      'usage_pct': c.budget > 0 ? (c.spent * 100 / c.budget).round() : null,
      'over_budget': c.over,
    });
  }
  final pct = view.budget > 0 ? (view.spent * 100 / view.budget).round() : null;
  return AiToolResult.ok(
    {
      'period': view.period.label,
      'range':
          '${formatAiDate(view.period.startMs)} ~ '
          '${formatAiDate(view.period.endMs - 1)}',
      'budget': _yuan(view.budget),
      'spent': _yuan(view.spent),
      'remaining': _yuan(view.budget - view.spent),
      'usage_pct': pct,
      'over_budget': view.budget > 0 && view.spent > view.budget,
      'categories': items,
      'unallocated_budget': _yuan(view.unallocatedBudget),
      'unallocated_spent': _yuan(view.unallocatedSpent),
      if (view.isCurrent) 'is_current': true,
      if (view.isFuture) 'is_future': true,
      'note': '金额单位：元；已用为支出扣除退款后的净额，不含「不计入收支」账单；'
          '未分配支出为没有单独设置预算的支出',
    },
    summary:
        '${view.period.label}预算：已用 ¥${_yuanText(view.spent)} / '
        '¥${_yuanText(view.budget)}',
  );
}

Map<String, String> _categoryPaths(List<Category> cats) {
  final byId = {for (final c in cats) c.id: c};
  return {
    for (final c in cats)
      c.id:
          (c.parentId != null && byId[c.parentId] != null)
          ? '${byId[c.parentId]!.name}/${c.name}'
          : c.name,
  };
}

num _yuan(int fen4) => num.parse((fen4 / 10000).toStringAsFixed(2));

String _yuanText(int fen4) => (fen4 / 10000).toStringAsFixed(2);
