import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/database/app_database.dart';
import '../data/repositories/recurring_repository.dart';
import 'providers.dart';

/// 周期记账数据访问。
final recurringRepoProvider = Provider<RecurringRepository>(
  (ref) => RecurringRepository(ref.watch(dbProvider)),
);

/// 全部规则（列表页 / Hero 汇总）。
final recurringRulesProvider = StreamProvider<List<RecurringRule>>(
  (ref) => ref.watch(recurringRepoProvider).watchRules(),
);

/// 最近的执行记录（动态中心投影 / 列表页统计）。
final recurringExecutionsProvider = StreamProvider<List<RecurringExecution>>(
  (ref) => ref.watch(recurringRepoProvider).watchRecentExecutions(),
);

/// 单条规则（详情页 / 编辑回填）。
final recurringRuleProvider = StreamProvider.autoDispose
    .family<RecurringRule?, String>(
      (ref, id) => ref.watch(recurringRepoProvider).watchRule(id),
    );

/// 单条规则的执行历史。
final recurringRuleExecutionsProvider = StreamProvider.autoDispose
    .family<List<RecurringExecution>, String>(
      (ref, id) => ref.watch(recurringRepoProvider).watchExecutionsOf(id),
    );
