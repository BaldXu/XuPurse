import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 「金额已隐藏」全局状态。
///
/// 只做最基础的一层：用户离开 App（进入后台/切到别的应用）时，只要账本里
/// 有任意账户开启了金额隐藏，就置为 true；用户单击某笔打码金额后，只把
/// 那一项恢复显示。回前台不自动恢复，避免「切出去再回来金额还是露着」。
final amountsHiddenProvider = StateProvider<bool>((ref) => false);

/// 总资产这类「非账户」金额的显示 key（不会与账户 id 冲突）。
const String kTotalAmountKey = '__total__';

/// 当前隐藏会话内、已被用户单击显示出来的金额 key 集合。
///
/// 账户金额用账户 id；总资产用 [kTotalAmountKey]。
final revealedAmountsProvider = StateProvider<Set<String>>((ref) => const {});
