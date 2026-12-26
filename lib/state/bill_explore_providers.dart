import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repositories/bill_explore_repository.dart';
import 'providers.dart';

/// 账单探索仓储。
final billExploreRepoProvider = Provider<BillExploreRepository>((ref) {
  return BillExploreRepository(ref.watch(dbProvider));
});

/// 账单探索轻量数据版本（账单/标签/退款/分类变化时 bump）。
final billExploreVersionProvider = StreamProvider<int>((ref) {
  return ref.watch(billExploreRepoProvider).watchVersion();
});
