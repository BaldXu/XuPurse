import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 「金额已隐藏」全局状态。
///
/// 默认就是隐藏态：冷启动（杀进程后重开）时直接打码，不依赖「先离开一次」。
/// 离开 App（后台/多任务）时清空已点开项重新打码；用户单击某笔打码金额后，
/// 只把那一项恢复显示，回前台不自动恢复。
final amountsHiddenProvider = StateProvider<bool>((ref) => true);

/// 总资产这类「非账户」金额的显示 key（不会与账户 id 冲突）。
const String kTotalAmountKey = '__total__';

/// 当前隐藏会话内、已被用户单击显示出来的金额 key 集合。
///
/// 账户金额用账户 id；总资产用 [kTotalAmountKey]。
final revealedAmountsProvider = StateProvider<Set<String>>((ref) => const {});
