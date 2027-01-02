import 'dart:async';

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/backup_reminder_provider.dart';
import '../../state/providers.dart';
import '../layout/xp_page_scaffold_mixin.dart';
import '../tokens/design_tokens.dart';
import '../tokens/xp_accents.dart';
import '../widgets/app_icon.dart';
import '../widgets/long_press_delete_button.dart';
import '../widgets/xp_accent_icon.dart';
import '../widgets/xp_list.dart';
import '../widgets/xp_sheet.dart';
import '../widgets/xp_snack.dart';
import 'backup_page.dart';
import 'import_page.dart';
import 'restore_page.dart';

bool _backupSupported() =>
    kIsWeb || defaultTargetPlatform != TargetPlatform.iOS;

/// 数据管理页：第三方数据导入 + 备份 + 清空当前账本数据。
class DataManagePage extends ConsumerStatefulWidget {
  const DataManagePage({super.key});

  @override
  ConsumerState<DataManagePage> createState() => _DataManagePageState();
}

class _DataManagePageState extends ConsumerState<DataManagePage>
    with XpPageScaffold<DataManagePage> {
  /// 清空当前账本全部业务数据并重新写入种子（分类/账户）。
  ///
  /// 直接删表而非重建库：drift 的 watch 流会自动刷新，页面即时回到
  /// 全新状态，无需重启。导入映射一并清除，重导时重新幂等映射。
  ///
  /// **表清单从 sqlite_master 动态取**：以前是手写 16 张表，schema 长到 22 张
  /// 后漏了清单（bill_lists/…）、年度报告缓存、自动记账草稿——清空后仍残留
  /// 上一账本的数据。整个清空+重播种包在一个事务里，中途失败不会只清一半。
  Future<void> _clearAllData() async {
    final db = ref.read(dbProvider);
    final mgr = ref.read(databaseManagerProvider);
    final tables = await db
        .customSelect(
          "SELECT name FROM sqlite_master "
          "WHERE type = 'table' AND name NOT LIKE 'sqlite_%'",
        )
        .get();
    await db.transaction(() async {
      for (final row in tables) {
        final name = row.data['name'] as String;
        // 表名来自 schema，且用双引号包裹，无注入面。
        await db.customStatement('DELETE FROM "$name"');
      }
      // 重置为默认分类/账户种子（同一事务，失败一起回滚）。
      await mgr.seedBook(db);
    });
    // 清空所有业务表时 bill_photos 已随动态表清单清掉，再同步删除当前账本
    // 的照片文件目录，避免留下无主图片文件。
    await ref.read(billPhotoServiceProvider).deleteAllForBook();
    // customStatement 的 DELETE 不会通知 drift 流查询（seedBook 只通知分类/账户
    // 表），不手动标记的话明细/资产/统计等 watch 页面会停留在清空前旧数据。
    db.markTablesUpdated(db.allTables);
    // 统计缓存整算一次（清空后条数与首条时间为空）。
    final bookId = mgr.currentBookId;
    if (bookId != null) {
      await ref.read(bookStatsRepoProvider).rebuild(db, bookId);
    }
    // 失效时间下界缓存：清空后最早账单时间变化，首页日期选择器/趋势页
    // 自定义范围下界需重新计算（FutureProvider 只 watch repo 身份不 watch 数据）。
    ref.invalidate(minBillTimeProvider);
    ref.invalidate(minDataTimeProvider);
  }

  void _showClearConfirm() {
    showXpDialog<void>(
      context: context,
      title: '清空所有数据',
      contentWidget: const Text(
        '将删除当前账本的全部账单、账户、分类、预算、导入记录等数据，'
        '并重置为默认分类与默认账户。\n\n此操作不可恢复，'
        '如需保留请先「备份」。\n\n'
        '确认需长按按钮 3 秒（松开即取消）。',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('取消'),
        ),
        LongPressDeleteButton(
          seconds: 3,
          onConfirmed: () async {
            Navigator.pop(context);
            await _clearAllData();
            if (!mounted) return;
            showXpSnack(context, '已清空全部数据，并重置为默认分类/账户');
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final reminderEnabled = ref.watch(backupReminderProvider).enabled;
    return buildXpScaffold(
      appBar: AppBar(title: const Text('数据管理')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          XpSpacing.l,
          XpSpacing.s,
          XpSpacing.l,
          32,
        ),
        children: [
          XpListCard(
            children: [
              ListTile(
                leading: const _TintedIcon(
                  Icons.file_download_outlined,
                  accent: XpAccent.importData,
                ),
                title: const Text('数据导入'),
                subtitle: const Text('导入一木 / 昼虎 / 钱迹备份 .db 文件'),
                trailing: const Icon(Icons.chevron_right, size: 20),
                onTap: () => Navigator.push(
                  context,
                  XpRoute(builder: (_) => const ImportPage()),
                ),
              ),
              if (_backupSupported())
                ListTile(
                  leading: const _TintedIcon(
                    Icons.backup_outlined,
                    accent: XpAccent.backup,
                  ),
                  title: const Text('备份'),
                  subtitle: const Text('备份数据、配置与图片，增量备份 + 历史快照'),
                  trailing: const Icon(Icons.chevron_right, size: 20),
                  onTap: () => Navigator.push(
                    context,
                    XpRoute(builder: (_) => const BackupPage()),
                  ),
                ),
              if (_backupSupported())
                ListTile(
                  leading: const _TintedIcon(
                    Icons.restore,
                    accent: XpAccent.business,
                  ),
                  title: const Text('恢复备份'),
                  subtitle: const Text('从备份文件夹或旧版 JSON 恢复数据'),
                  trailing: const Icon(Icons.chevron_right, size: 20),
                  onTap: () => Navigator.push(
                    context,
                    XpRoute(builder: (_) => const RestorePage()),
                  ),
                ),
              // 备份提醒开关：默认开。动态中心长按「不再提醒」3 秒 = 关掉它。
              if (_backupSupported())
                SwitchListTile.adaptive(
                  secondary: const _TintedIcon(
                    Icons.notifications_active_outlined,
                    accent: XpAccent.reminder,
                  ),
                  title: const Text('备份提醒'),
                  subtitle: const Text('超过 7 天没有备份时，在动态中心提醒你'),
                  value: reminderEnabled,
                  onChanged: (value) async {
                    await ref
                        .read(backupReminderProvider.notifier)
                        .setEnabled(value);
                    if (!context.mounted) return;
                    showXpSnack(context, value ? '已开启备份提醒' : '已关闭备份提醒，不再提醒你备份');
                  },
                ),
            ],
          ),
          const SizedBox(height: XpSpacing.xl),
          // 危险操作提示条：红底白字白图标。
          Card(
            clipBehavior: Clip.antiAlias,
            color: Theme.of(context).colorScheme.error,
            child: ListTile(
              iconColor: Colors.white,
              textColor: Colors.white,
              leading: AppIcon(
                icon: Icons.delete_forever_outlined,
                color: Colors.white,
              ),
              title: const Text(
                '清空所有数据',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: Text(
                '删除当前账本全部数据并重置（不可恢复）',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.85)),
              ),
              trailing: const Icon(
                Icons.chevron_right,
                size: 20,
                color: Colors.white,
              ),
              onTap: _showClearConfirm,
            ),
          ),
        ],
      ),
    );
  }
}

/// primary 色块图标（数据管理分组行用）。
class _TintedIcon extends StatelessWidget {
  const _TintedIcon(this.icon, {required this.accent});

  final IconData icon;
  final XpAccent accent;

  @override
  Widget build(BuildContext context) {
    return XpAccentIcon(accent: accent, icon: icon, tileSize: 36, iconSize: 20);
  }
}
