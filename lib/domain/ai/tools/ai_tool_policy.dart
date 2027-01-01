import '../ai_scope.dart';

/// 工具权限策略：全部从用户现有的 AiScope 派生，不新设第二套授权。
///
/// - 标准模式：只允许聚合类工具，且受原各节开关约束（资产/收支/分类/标签/备注）。
/// - 详细模式：允许逐笔账单查询；备注仅在 detailIncludeNotes 开启时可用；
///   时间窗口为详细模式配置的 range。
class AiToolPolicy {
  const AiToolPolicy(this.scope);

  final AiScope scope;

  /// 是否允许任何账本数据工具（标准模式看总开关，详细模式恒为 true）。
  bool get dataEnabled => scope.isDetail || scope.enabled;

  /// 是否允许逐笔账单查询（仅详细模式）。
  bool get allowDetailBills => scope.isDetail;

  /// 是否允许收支类统计（标准模式看 includeIncomeExpense）。
  bool get allowIncomeExpenseStats =>
      scope.isDetail || scope.includeIncomeExpense;

  /// 是否允许分类统计（标准模式看 includeCategories）。
  bool get allowCategoryStats => scope.isDetail || scope.includeCategories;

  /// 是否允许任何聚合统计工具。
  bool get allowAggregates =>
      allowIncomeExpenseStats || allowCategoryStats;

  /// 是否允许预算查询（详细模式允许；标准模式看 includeIncomeExpense）。
  bool get allowBudget => scope.isDetail || scope.includeIncomeExpense;

  /// 是否允许资产查询（两种模式都看 includeAssets）。
  bool get allowAssets => scope.includeAssets;

  /// 是否允许标签相关查询/筛选（默认关闭）。
  bool get allowTags => scope.includeTags;

  /// 是否允许看到备注文本 / 用关键词搜索备注。
  bool get allowNotes =>
      scope.isDetail ? scope.detailIncludeNotes : scope.includeRemarks;

  bool get allowKeywordFilter => allowNotes;

  String get modeLabel => scope.isDetail ? '详细' : '标准';
}
