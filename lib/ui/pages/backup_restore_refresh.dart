import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/ai/ai_config.dart';
import '../../domain/ai/ai_scope.dart';
import '../../domain/ai/ai_service.dart';
import '../../state/auto_backup_provider.dart';
import '../../state/backup_reminder_provider.dart';
import '../../state/custom_icon_providers.dart';
import '../../state/default_account_provider.dart';
import '../../state/icon_pack_provider.dart';
import '../../state/mine_feature_order_provider.dart';
import '../../state/providers.dart';
import '../../state/theme_provider.dart';

/// 恢复后刷新数据源；覆盖了应用设置时连偏好 provider 一并重建。
void refreshAfterBackupRestore(WidgetRef ref, {required bool overwriteSettings}) {
  ref.invalidate(dbProvider);
  ref.invalidate(currentBookProvider);
  ref.invalidate(baseCurrencyProvider);
  ref.invalidate(minBillTimeProvider);
  ref.invalidate(minDataTimeProvider);
  ref.read(homeMonthsProvider.notifier).state = 1;
  ref.read(homeTypeFilterProvider.notifier).state = HomeTypeFilter.all;
  ref.read(homeCustomRangeProvider.notifier).state = null;
  ref.invalidate(customIconsProvider);
  if (overwriteSettings) {
    ref.invalidate(themeProvider);
    ref.invalidate(frostedGlassProvider);
    ref.invalidate(transitionBlurProvider);
    ref.invalidate(iconPackProvider);
    ref.invalidate(legacyFrostedGlassProvider);
    ref.invalidate(legacyTransitionBlurProvider);
    ref.invalidate(legacyIconPackProvider);
    ref.invalidate(defaultAccountProvider);
    ref.invalidate(aiConfigProvider);
    ref.invalidate(aiScopeProvider);
    ref.invalidate(aiChatProvider);
    ref.invalidate(currencyServiceProvider);
    ref.invalidate(mineFeatureOrderProvider);
  }
  ref.invalidate(autoBackupProvider);
  ref.invalidate(backupReminderProvider);
}

/// 覆盖恢复后可能没有当前账本：兜底选一个/建默认账本，再刷新。
Future<void> ensureCurrentBookAndRefresh(
  WidgetRef ref, {
  required bool overwriteSettings,
}) async {
  final mgr = ref.read(databaseManagerProvider);
  if (mgr.currentBookId == null) {
    final rest = await mgr.listBooks();
    if (rest.isNotEmpty) {
      await mgr.openBook(rest.first.id);
    } else {
      await mgr.createBook(name: '默认账本');
    }
  }
  refreshAfterBackupRestore(ref, overwriteSettings: overwriteSettings);
}
