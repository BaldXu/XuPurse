import '../../../services/currency_service.dart';
import '../../../services/trend_service.dart';
import '../ai_date.dart';
import '../ai_tool.dart';

final AiTool assetsTool = AiTool(
  label: '查询资产',
  spec: AiToolSpec(
    name: 'get_assets',
    description:
        '查询当前资产总额与各账户余额分布（只读，需用户已开启资产授权）；'
        '可选查询指定时间范围内的资产变化趋势（基于余额快照）。金额单位为元，'
        '已折算到本位币。',
    parameters: {
      'type': 'object',
      'properties': {
        'include_trend': {
          'type': 'boolean',
          'description': '是否附带资产变化趋势，默认 false；为 true 时必须提供 start_date/end_date',
        },
        'start_date': {
          'type': 'string',
          'description': '趋势开始日期，格式 YYYY-MM-DD（含当天）',
        },
        'end_date': {
          'type': 'string',
          'description': '趋势结束日期，格式 YYYY-MM-DD（含当天）',
        },
        'granularity': {
          'type': 'string',
          'description': '趋势采样粒度：week（默认，按周取期末）/ month（按月取期末）',
          'enum': ['week', 'month'],
        },
      },
      'additionalProperties': false,
    },
  ),
  handler: _assetsHandler,
);

Future<AiToolResult> _assetsHandler(
  Map<String, dynamic> args,
  AiToolContext ctx,
) async {
  if (!ctx.policy.allowAssets) {
    return const AiToolResult.error(
      '用户未授权资产查询（需在「数据范围设置」开启资产）。',
    );
  }
  final granularityRaw = (args['granularity'] as String?) ?? 'week';
  if (!const {'week', 'month'}.contains(granularityRaw)) {
    return const AiToolResult.error('granularity 只能是 week 或 month。');
  }
  final accounts = await ctx.ledger.accounts();
  final base = ctx.ledger.baseCurrency;
  final rates = ctx.ledger.rates;
  final enabled = accounts.where((a) => a.enabled).toList();
  final assetIds = <String>{};
  for (final a in enabled) {
    if (a.category == 'fund' ||
        ((a.category == 'debt' || a.category == 'record') &&
            a.includeInAssets)) {
      assetIds.add(a.id);
    }
  }
  var total = 0;
  final rows = <Map<String, Object?>>[];
  for (final a in enabled) {
    final included = assetIds.contains(a.id);
    final value = convertAmount(a.currentBalance, a.currency, base, rates);
    if (included) total += value;
    rows.add({
      'name': a.name,
      'category': a.category,
      'currency': a.currency,
      'balance': _yuan(value),
      if (!included) 'excluded_from_total': true,
    });
  }

  Map<String, Object?>? trend;
  if (args['include_trend'] == true) {
    final range = parseAiDateRange(
      args['start_date'] as String?,
      args['end_date'] as String?,
    );
    if (range == null) {
      return const AiToolResult.error(
        'include_trend=true 时 start_date 与 end_date 必填，格式 YYYY-MM-DD。',
      );
    }
    final wErr = await checkAiToolWindow(ctx, range.start, range.end);
    if (wErr != null) return AiToolResult.error(wErr);
    final snaps = await ctx.ledger.snapshots();
    final series = buildAssetTrendSeries(
      snaps: snaps,
      assetIds: assetIds,
      accounts: accounts,
      start: range.start,
      end: range.end,
      baseCurrency: base,
      rates: rates,
    );
    final g = granularityRaw == 'month'
        ? TrendGranularity.month
        : TrendGranularity.week;
    final daily = [
      for (final p in series) TrendPoint(p.day, p.net),
    ];
    final agg = aggregateTrendPoints(daily, g);
    var sampled = agg;
    if (sampled.length > 60) {
      final step = (sampled.length / 60).ceil();
      sampled = [
        for (var i = 0; i < sampled.length; i += step) sampled[i],
      ];
      if (sampled.isNotEmpty && sampled.last.day != agg.last.day) {
        sampled = [...sampled, agg.last];
      }
    }
    trend = {
      'start': formatAiDate(range.start),
      'end': formatAiDate(range.end - 1),
      'points': [
        for (final p in sampled)
          {'date': formatAiDate(p.day), 'net': _yuan(p.value)},
      ],
      if (agg.isNotEmpty) 'start_value': _yuan(agg.first.value),
      if (agg.isNotEmpty) 'end_value': _yuan(agg.last.value),
      if (agg.isNotEmpty)
        'change': _yuan(agg.last.value - agg.first.value),
      if (agg.isEmpty) 'note': '该范围内没有可用的余额快照，无法还原资产趋势',
    };
  }

  return AiToolResult.ok(
    {
      'total_assets': _yuan(total),
      'accounts': rows,
      if (trend != null) 'trend': trend,
      'note': '金额单位：元，已按汇率折算到本位币 $base；仅计入启用且属于资产口径的账户；'
          '历史趋势依赖余额快照',
    },
    summary: '总资产 ¥${_yuanText(total)}（${enabled.length} 个账户）',
  );
}

num _yuan(int fen4) => num.parse((fen4 / 10000).toStringAsFixed(2));

String _yuanText(int fen4) => (fen4 / 10000).toStringAsFixed(2);
