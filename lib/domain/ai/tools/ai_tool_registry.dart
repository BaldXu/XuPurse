import 'ai_tool.dart';
import 'ai_tool_policy.dart';
import 'builtin/asset_tool.dart';
import 'builtin/bill_tools.dart';
import 'builtin/budget_tool.dart';
import 'builtin/meta_tool.dart';

/// 内置只读工具注册表：按当前授权策略筛选对外暴露的工具。
///
/// 数据总开关关闭时一个工具都不暴露；逐笔账单工具只在详细模式出现；
/// 统计/预算/资产/基础资料按 AiScope 的对应开关决定。
class AiToolRegistry {
  static List<AiTool> toolsFor(AiToolPolicy policy) {
    if (!policy.dataEnabled) return const [];
    final out = <AiTool>[];
    if (policy.allowDetailBills) out.add(queryBillsTool);
    if (policy.allowAggregates) out.add(statsBillsTool);
    if (policy.allowBudget) out.add(budgetTool);
    if (policy.allowAssets) out.add(assetsTool);
    out.add(metaTool);
    return out;
  }
}
