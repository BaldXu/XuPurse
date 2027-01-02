import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../data/backup/backup_v3_models.dart';
import '../../data/backup/backup_v3_restore.dart';
import '../../data/backup/backup_v3_service.dart';
import '../../data/backup/backup_v3_store.dart';
import '../../data/backup/backup_v3_store_base.dart';
import '../../data/backup/auto_backup_service.dart';
import '../../domain/activity/activity_message.dart';
import '../../state/activity_provider.dart';
import '../../state/auto_backup_provider.dart';
import '../../state/backup_reminder_provider.dart';
import '../../state/providers.dart';
import '../layout/xp_page_scaffold_mixin.dart';
import '../tokens/design_tokens.dart';
import '../tokens/xp_accents.dart';
import '../widgets/xp_card.dart';
import '../widgets/xp_param_row.dart';
import '../widgets/xp_sheet.dart';
import '../widgets/xp_snack.dart';
import '../widgets/xp_switch.dart';
import 'backup_restore_refresh.dart';
import 'restore_page.dart';

/// 备份页（V3）：立即备份 + 自动备份合一，一个备份文件夹 + 历史快照。
class BackupPage extends ConsumerStatefulWidget {
  const BackupPage({super.key});

  @override
  ConsumerState<BackupPage> createState() => _BackupPageState();
}

class _BackupPageState extends ConsumerState<BackupPage>
    with XpPageScaffold<BackupPage> {
  bool _loading = true;
  bool _busy = false;
  BackupV3FolderInspection? _inspection;
  BackupV3Estimate? _estimate;
  String _locationLabel = '';
  String? _locationHint;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _reloadAll());
  }

  Future<void> _reloadAll() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _locationHint = null;
    });
    final dir = ref.read(autoBackupProvider).dir;
    final mgr = ref.read(databaseManagerProvider);
    final service = BackupV3Service(mgr);
    BackupV3FolderInspection? inspection;
    String? hint;
    try {
      _locationLabel = await backupV3LocationLabel(dir);
    } catch (_) {
      _locationLabel = '';
    }
    try {
      final store = await openCurrentBackupV3Store(dir, create: false);
      final fmt = await store.readBytes('format.json');
      if (fmt == null) {
        inspection = const BackupV3FolderInspection(
          snapshots: [],
          checks: {},
          totalBytes: 0,
        );
      } else {
        inspection = await service.inspectFolder(store: store);
      }
    } catch (e) {
      hint = e.toString();
    }
    BackupV3Estimate? estimate;
    try {
      estimate = await service.estimate(components: BackupV3Components.all);
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _loading = false;
      _inspection = inspection;
      _estimate = estimate;
      _locationHint = hint;
    });
  }

  Future<T> _withProgress<T>(
    String title,
    Future<T> Function(void Function(BackupV3Progress)) action,
  ) async {
    final notifier = ValueNotifier<BackupV3Progress>(
      const BackupV3Progress(stage: BackupV3Stage.preparing),
    );
    final navigator = Navigator.of(context, rootNavigator: true);
    unawaited(
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _BackupProgressDialog(title: title, progress: notifier),
      ),
    );
    try {
      return await action((p) => notifier.value = p);
    } finally {
      if (mounted) navigator.pop();
      notifier.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final auto = ref.watch(autoBackupProvider);
    final snapshots = _inspection?.snapshots ?? const <BackupV3SnapshotInfo>[];
    return buildXpScaffold(
      appBar: AppBar(title: const Text('备份与恢复')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(XpSpacing.l, XpSpacing.s, XpSpacing.l, 32),
        children: [
          if (_loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: XpSpacing.xl),
              child: Center(child: CircularProgressIndicator()),
            )
          else ...[
            _buildStatusCard(auto, scheme),
            const SizedBox(height: XpSpacing.xl),
            const _SectionLabel('备份内容'),
            _buildContentCard(auto, scheme),
            const SizedBox(height: XpSpacing.xl),
            _buildActionButtons(auto),
            const SizedBox(height: XpSpacing.xl),
            _buildHistory(scheme, snapshots),
            const SizedBox(height: XpSpacing.xl),
            const _SectionLabel('历史保留'),
            XpCard(
              padding: EdgeInsets.zero,
              clipBehavior: Clip.antiAlias,
              child: XpParamRow(
                leadingIcon: Icons.history,
                accent: XpAccent.backup,
                label: '保留数量',
                subtitle: '自动清理最早的历史快照（默认 30 次）',
                value: '最近 ${auto.retention} 次',
                onTap: _busy ? null : _onEditRetention,
              ),
            ),
            const SizedBox(height: XpSpacing.xl),
            const _SectionLabel('隐私提醒'),
            XpCard(
              padding: const EdgeInsets.all(XpSpacing.l),
              child: Text(
                '备份文件包含你的账单数据及相关照片，请妥善保管备份文件夹，'
                '避免将其放置在不可信的位置。',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStatusCard(AutoBackupState auto, ColorScheme scheme) {
    final last = auto.lastSuccessAt;
    final status = auto.lastError;
    return XpCard(
      padding: const EdgeInsets.all(XpSpacing.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '自动备份',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '每次打开 App 检查，距上次成功备份超过 24 小时自动执行',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              XpSwitch(value: auto.enabled, onChanged: _onToggleAuto),
            ],
          ),
          const SizedBox(height: XpSpacing.m),
          _InfoRow(
            label: '备份位置',
            value: _locationLabel.isEmpty
                ? '未选择'
                : _locationLabel,
          ),
          if (_locationHint != null)
            _InfoRow(label: '位置状态', value: _locationHint!),
          _InfoRow(
            label: '最近成功备份',
            value: last == null
                ? '尚未备份'
                : DateFormat('yyyy-MM-dd HH:mm').format(
                    DateTime.fromMillisecondsSinceEpoch(last),
                  ),
          ),
          _InfoRow(
            label: '最近状态',
            value: status != null && status.isNotEmpty ? '失败：$status' : '正常',
          ),
          _InfoRow(label: '待备份内容', value: _pendingLabel()),
          _InfoRow(
            label: '备份文件夹',
            value: _inspection == null
                ? '不可用'
                : '${_inspection!.snapshots.length} 个历史 · ${_fmtBytes(_inspection!.totalBytes)}',
          ),
          const SizedBox(height: XpSpacing.s),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _busy ? null : _onChangeLocation,
                  icon: const Icon(Icons.folder_open_outlined, size: 18),
                  label: const Text('更换位置'),
                ),
              ),
              const SizedBox(width: XpSpacing.s),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _busy ? null : _onCheckBackup,
                  icon: const Icon(Icons.verified_outlined, size: 18),
                  label: const Text('检查备份'),
                ),
              ),
            ],
          ),
          const SizedBox(height: XpSpacing.xs),
          Row(
            children: [
              Expanded(
                child: Text(
                  auto.messagesEnabled ? '动态中心会提示自动备份结果' : '动态中心不提示自动备份结果',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
              XpSwitch(
                value: auto.messagesEnabled,
                onChanged: _onToggleMessages,
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _pendingLabel() {
    if (_inspection == null || _inspection!.snapshots.isEmpty) return '还没有备份';
    final e = _estimate;
    if (e == null) return '计算中';
    final parts = <String>[];
    if (e.dataPending) parts.add('数据有更新');
    if (e.configPending) parts.add('配置有更新');
    if (e.pendingImageCount > 0) parts.add('${e.pendingImageCount} 张图片待备份');
    return parts.isEmpty ? '无' : parts.join('、');
  }

  Widget _buildContentCard(AutoBackupState auto, ColorScheme scheme) {
    final e = _estimate;
    return XpCard(
      padding: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          _toggleRow(
            title: '数据库表',
            subtitle: '账单、账户、分类、预算、愿望单等数据'
                '${e == null ? '' : ' · 约 ${_fmtBytes(e.databaseBytes)}'}',
            value: auto.includeDatabase,
            onChanged: _onToggleDatabase,
          ),
          const XpParamDivider(),
          _toggleRow(
            title: 'APP 配置',
            subtitle: '主题、偏好等（不含 AI API Key）'
                '${e == null ? '' : ' · 约 ${_fmtBytes(e.configBytes)}'}',
            value: auto.includeConfig,
            onChanged: _onToggleConfig,
          ),
          const XpParamDivider(),
          _toggleRow(
            title: '图片备份',
            subtitle: e == null
                ? '账单照片、愿望单照片、自定义图标'
                : '${e.imageCount} 张 · 约 ${_fmtBytes(e.imageBytes)} · '
                      '待备份 ${e.pendingImageCount} 张'
                      '${e.pendingImageBytes > 0 ? '（${_fmtBytes(e.pendingImageBytes)}）' : ''}',
            value: auto.includeImages,
            onChanged: _onToggleImages,
          ),
        ],
      ),
    );
  }

  Widget _toggleRow({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: XpSpacing.l, vertical: XpSpacing.s),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.bodyLarge),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: XpSpacing.s),
          XpSwitch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }

  Widget _buildActionButtons(AutoBackupState auto) {
    final anySelected = auto.includeDatabase || auto.includeConfig || auto.includeImages;
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: (_busy || !anySelected) ? null : _onBackupNow,
            icon: _busy
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.backup_outlined),
            label: Text(_busy ? '处理中…' : '立即备份'),
          ),
        ),
        const SizedBox(height: XpSpacing.s),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _busy ? null : _openRestorePage,
            icon: const Icon(Icons.restore),
            label: const Text('恢复备份（含旧版 JSON）'),
          ),
        ),
      ],
    );
  }

  Widget _buildHistory(ColorScheme scheme, List<BackupV3SnapshotInfo> snapshots) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionLabel('历史备份'),
        if (snapshots.isEmpty)
          XpCard(
            padding: const EdgeInsets.all(XpSpacing.l),
            child: Text(
              _locationHint == null
                  ? '还没有备份记录。点上面的「立即备份」生成第一个快照。'
                  : '尚未建立可用备份文件夹：$_locationHint',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          )
        else
          for (final s in snapshots) ...[
            _buildSnapshotCard(s, scheme),
            const SizedBox(height: XpSpacing.s),
          ],
      ],
    );
  }

  Widget _buildSnapshotCard(BackupV3SnapshotInfo s, ColorScheme scheme) {
    final check = _inspection?.checks[s.id];
    final type = s.trigger == BackupV3Trigger.auto ? '自动' : '手动';
    final comps = [
      if (s.components.database) '数据',
      if (s.components.config) '配置',
      if (s.components.images) '图片',
    ].join('+');
    final status = _snapshotStatus(s, check);
    return XpCard(
      padding: const EdgeInsets.all(XpSpacing.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  DateFormat('yyyy-MM-dd HH:mm:ss').format(
                    DateTime.fromMillisecondsSinceEpoch(s.createdAt),
                  ),
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                type,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: scheme.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: XpSpacing.xs),
          Text(
            '$comps · 数据 ${_fmtBytes(s.stats.dataBytes + s.stats.configBytes)}'
            '${s.components.images ? ' · 图片 ${s.stats.imageCount} 张 / ${_fmtBytes(s.stats.imageBytes)}' : ''}'
            ' · $status',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: XpSpacing.xs),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: _busy ? null : () => _onRestoreSnapshot(s),
                child: const Text('恢复'),
              ),
              TextButton(
                onPressed: _busy ? null : () => _onDeleteSnapshot(s),
                style: TextButton.styleFrom(foregroundColor: scheme.error),
                child: const Text('删除'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _snapshotStatus(BackupV3SnapshotInfo s, BackupV3SnapshotCheck? c) {
    if (c == null) return '未校验';
    if (!c.dataFilesOk) return '数据文件缺失/损坏';
    if (c.corruptImageBlobs.isNotEmpty) return '图片损坏 ${c.corruptImageBlobs.length} 张';
    if (c.missingImageCount > 0) return '缺少图片 ${c.missingImageCount} 张';
    return '完整';
  }

  // ---------- actions ----------

  Future<void> _onToggleAuto(bool value) async {
    await ref.read(autoBackupProvider.notifier).setEnabled(value);
    if (!mounted) return;
    showXpSnack(
      context,
      value ? '已开启自动备份：打开 App 时检查，超过 24 小时自动备份' : '已关闭自动备份',
    );
  }

  Future<void> _onToggleMessages(bool value) async {
    await ref.read(autoBackupProvider.notifier).setMessagesEnabled(value);
    if (!mounted) return;
    showXpSnack(context, value ? '已开启备份结果提示' : '已关闭备份结果提示');
  }

  Future<void> _onToggleDatabase(bool v) async {
    await ref.read(autoBackupProvider.notifier).setIncludeDatabase(v);
  }

  Future<void> _onToggleConfig(bool v) async {
    await ref.read(autoBackupProvider.notifier).setIncludeConfig(v);
  }

  Future<void> _onToggleImages(bool v) async {
    await ref.read(autoBackupProvider.notifier).setIncludeImages(v);
  }

  Future<void> _onEditRetention() async {
    final auto = ref.read(autoBackupProvider);
    final controller = TextEditingController(text: '${auto.retention}');
    final result = await showXpDialog<String>(
      context: context,
      title: '历史保留数量',
      contentWidget: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '超过数量时自动清理最早的快照；只清理没有任何快照再引用的图片。',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: XpSpacing.s),
          TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            autofocus: true,
            decoration: const InputDecoration(labelText: '保留最近几次（1~500）'),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('取消')),
        FilledButton(
          onPressed: () => Navigator.pop(context, controller.text),
          child: const Text('保存'),
        ),
      ],
    );
    controller.dispose();
    if (result == null || !mounted) return;
    final parsed = int.tryParse(result.trim());
    if (parsed == null || parsed < 1 || parsed > kBackupV3MaxRetention) {
      showXpSnack(context, '请输入 1~$kBackupV3MaxRetention 之间的数字', error: true);
      return;
    }
    await ref.read(autoBackupProvider.notifier).setRetention(parsed);
    try {
      final store = await openCurrentBackupV3Store(
        ref.read(autoBackupProvider).dir,
      );
      await BackupV3Service(
        ref.read(databaseManagerProvider),
      ).enforceRetention(store, parsed);
    } catch (_) {
      // 位置当前不可用时先记下数量，下次备份成功时再清理。
    }
    if (!mounted) return;
    await _reloadAll();
    if (!mounted) return;
    showXpSnack(context, '已设置保留最近 $parsed 次备份');
  }

  Future<void> _onBackupNow() async {
    if (_busy) return;
    final auto = ref.read(autoBackupProvider);
    final components = BackupV3Components(
      database: auto.includeDatabase,
      config: auto.includeConfig,
      images: auto.includeImages,
    );
    if (!components.any) {
      showXpSnack(context, '至少选择一项备份内容', error: true);
      return;
    }
    final where = _locationLabel.isEmpty ? '默认位置' : _locationLabel;
    final ok = await confirmXpDialog(
      context,
      title: '立即备份？',
      content:
          '将按当前开关备份到：$where\n'
          '每次生成一个历史快照，图片只补新的，不重复复制。',
      confirmLabel: '开始备份',
    );
    if (ok != true || !mounted) return;
    setState(() => _busy = true);
    try {
      final mgr = ref.read(databaseManagerProvider);
      final result = await _withProgress(
        '正在备份',
        (p) => BackupV3Service(mgr).runBackup(
          trigger: BackupV3Trigger.manual,
          components: components,
          onProgress: p,
        ),
      );
      await ref.read(autoBackupProvider.notifier).refreshFromPrefs();
      await ref.read(backupReminderProvider.notifier).reload();
      if (!mounted) return;
      ref.read(activitySessionProvider.notifier).addRecord(
        type: 'backupSucceededManual',
        title: '手动备份已完成',
        body: result.summary,
        related: const ActivityRelated('backup'),
        searchParts: const ['备份', '手动备份'],
      );
      final missing = result.snapshot.missingImages.length;
      showXpSnack(
        context,
        missing > 0
            ? '备份完成，但有 $missing 张源图片缺失（已记录在快照里）'
            : '备份完成：${_fmtTime(result.at)}',
        error: missing > 0,
      );
      await _reloadAll();
    } catch (e) {
      if (!mounted) return;
      showXpSnack(context, '备份失败：${AutoBackupService.describeError(e)}', error: true);
      await _reloadAll();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _onChangeLocation() async {
    if (_busy) return;
    final ok = await confirmXpDialog(
      context,
      title: '更换备份位置？',
      content: '选择新的父目录后，会把当前备份文件夹完整复制过去；复制并校验成功后切换，旧位置不会被删除。',
      confirmLabel: '选择新位置',
    );
    if (ok != true || !mounted) return;
    final BackupLocationChoice? choice;
    try {
      choice = await pickBackupV3Location();
    } catch (e) {
      if (mounted) showXpSnack(context, '选择位置失败：$e', error: true);
      return;
    }
    if (choice == null || !mounted) return;
    final pickedChoice = choice;
    setState(() => _busy = true);
    try {
      final mgr = ref.read(databaseManagerProvider);
      await _withProgress(
        '正在复制备份',
        (p) => BackupV3Service(mgr).changeLocation(pickedChoice, onProgress: p),
      );
      await ref.read(autoBackupProvider.notifier).refreshFromPrefs();
      if (!mounted) return;
      showXpSnack(context, '备份位置已切换到：${pickedChoice.label}');
      await _reloadAll();
    } catch (e) {
      if (!mounted) return;
      showXpSnack(context, '更换位置失败：$e', error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _onCheckBackup() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final mgr = ref.read(databaseManagerProvider);
      final dir = ref.read(autoBackupProvider).dir;
      final result = await _withProgress('正在检查备份', (p) async {
        final store = await openCurrentBackupV3Store(dir, create: true);
        final probe = 'tmp/probe_${DateTime.now().millisecondsSinceEpoch}';
        await store.writeBytes(probe, [1]);
        await store.deleteFile(probe);
        final fmt = await store.readBytes('format.json');
        if (fmt == null) {
          return const BackupV3FolderInspection(
            snapshots: [],
            checks: {},
            totalBytes: 0,
          );
        }
        return BackupV3Service(mgr).inspectFolder(
          store: store,
          deep: true,
          onProgress: p,
        );
      });
      if (!mounted) return;
      setState(() => _inspection = result);
      final bad = result.snapshots.where((s) => result.checks[s.id]?.ok != true).length;
      showXpSnack(
        context,
        result.snapshots.isEmpty
            ? '还没有备份快照'
            : (bad == 0
                  ? '检查完成：${result.snapshots.length} 个快照全部完整'
                  : '检查完成：$bad 个快照存在问题'),
        error: bad > 0 || result.invalidSnapshotDirs.isNotEmpty,
      );
    } catch (e) {
      if (!mounted) return;
      showXpSnack(context, '检查失败：$e', error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _onDeleteSnapshot(BackupV3SnapshotInfo s) async {
    final ok = await confirmXpDialog(
      context,
      title: '删除这次历史备份？',
      content: '删除后无法从该时间点恢复；其他历史备份和仍被引用的图片不受影响。',
      confirmLabel: '删除',
      danger: true,
    );
    if (ok != true || !mounted) return;
    setState(() => _busy = true);
    try {
      final mgr = ref.read(databaseManagerProvider);
      await BackupV3Service(mgr).deleteSnapshot(s.id);
      if (!mounted) return;
      showXpSnack(context, '已删除这次历史备份');
      await _reloadAll();
    } catch (e) {
      if (!mounted) return;
      showXpSnack(context, '删除失败：$e', error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _onRestoreSnapshot(BackupV3SnapshotInfo s) async {
    if (_busy) return;
    final dir = ref.read(autoBackupProvider).dir;
    final mgr = ref.read(databaseManagerProvider);
    final BackupFolderStore store;
    try {
      store = await openCurrentBackupV3Store(dir, create: false);
    } catch (e) {
      if (mounted) showXpSnack(context, '备份位置不可用：$e', error: true);
      return;
    }
    setState(() => _busy = true);
    BackupV3SnapshotCheck check;
    try {
      check = await _withProgress(
        '正在检查备份',
        (p) => BackupV3Service(mgr).checkSnapshot(store, s, deep: true, checkRefs: true),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      showXpSnack(context, '检查失败：$e', error: true);
      return;
    }
    if (!mounted) return;
    if (!check.dataFilesOk) {
      setState(() => _busy = false);
      await showXpDialog<void>(
        context: context,
        title: '备份不完整',
        content: '数据文件缺失或损坏，不能恢复。',
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('知道了'))],
      );
      return;
    }
    var allowMissing = false;
    if (check.problemImageCount > 0) {
      allowMissing = await confirmXpDialog(
        context,
        title: '备份里缺少或损坏图片',
        content: '缺少 ${check.missingImageCount} 张、损坏 ${check.corruptImageBlobs.length} 张。'
            '继续恢复后，这些图片位置会显示占位图。仍要恢复吗？',
        confirmLabel: '仍要恢复',
      ) == true;
      if (!allowMissing || !mounted) {
        setState(() => _busy = false);
        return;
      }
    }
    final ok = await confirmXpDialog(
      context,
      title: '恢复到这个时间点？',
      content:
          '当前全部数据将被覆盖为 ${_fmtTime(s.createdAt)} 的快照。\n'
          '恢复前会自动做一份本机回滚快照，失败时自动回退。',
      confirmLabel: '开始恢复',
      danger: true,
    );
    if (ok != true || !mounted) {
      setState(() => _busy = false);
      return;
    }
    try {
      final result = await _withProgress(
        '正在恢复',
        (p) => BackupV3RestoreService(mgr).restoreSnapshot(
          store,
          s,
          allowMissingImages: allowMissing,
          onProgress: p,
        ),
      );
      await ensureCurrentBookAndRefresh(
        ref,
        overwriteSettings: s.components.config,
      );
      if (!mounted) return;
      showXpSnack(
        context,
        result.missingImages > 0
            ? '已恢复 ${result.restoredBooks} 个账本，${result.missingImages} 张图片缺失'
            : '已恢复 ${result.restoredBooks} 个账本',
        error: result.missingImages > 0,
      );
      await _reloadAll();
    } catch (e) {
      if (!mounted) return;
      await ensureCurrentBookAndRefresh(ref, overwriteSettings: false);
      if (!mounted) return;
      showXpSnack(context, '恢复失败：$e', error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _openRestorePage() {
    Navigator.of(context).push(XpRoute(builder: (_) => const RestorePage()));
  }

  String _fmtTime(int ms) =>
      DateFormat('yyyy-MM-dd HH:mm:ss').format(DateTime.fromMillisecondsSinceEpoch(ms));
}

String _fmtBytes(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
  if (bytes < 1024 * 1024 * 1024) {
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
  return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label);
  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(XpSpacing.xs, 0, XpSpacing.xs, XpSpacing.s),
    child: Align(
      alignment: Alignment.centerLeft,
      child: Text(
        label,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
  );
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 96,
            child: Text(
              label,
              style: textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ),
          Expanded(child: Text(value, style: textTheme.bodySmall)),
        ],
      ),
    );
  }
}

class _BackupProgressDialog extends StatelessWidget {
  const _BackupProgressDialog({required this.title, required this.progress});
  final String title;
  final ValueNotifier<BackupV3Progress> progress;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(title),
      content: ValueListenableBuilder<BackupV3Progress>(
        valueListenable: progress,
        builder: (context, p, _) {
          final frac = p.fraction;
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LinearProgressIndicator(value: frac),
              const SizedBox(height: 12),
              Text('${p.stageLabel}${p.total > 0 ? ' ${p.current}/${p.total}' : ''}'),
              if (p.message.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  p.message,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}
