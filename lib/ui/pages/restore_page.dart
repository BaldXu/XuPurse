import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../data/backup/backup_v3_models.dart';
import '../../data/backup/backup_v3_restore.dart';
import '../../data/backup/backup_v3_service.dart';
import '../../data/backup/backup_v3_store.dart';
import '../../data/backup/backup_v3_store_base.dart';
import '../../data/backup/encryption_service.dart';
import '../../data/backup/restore_service.dart';
import '../../data/backup/saver.dart';
import '../../state/providers.dart';
import '../layout/xp_page_scaffold_mixin.dart';
import '../tokens/design_tokens.dart';
import '../tokens/xp_accents.dart';
import '../widgets/restore_dialogs.dart';
import '../widgets/xp_card.dart';
import '../widgets/xp_param_row.dart';
import '../widgets/xp_sheet.dart';
import '../widgets/xp_snack.dart';
import 'backup_restore_refresh.dart';

/// 恢复备份页：V3 文件夹（选快照时间点）或旧版 V2 JSON 文件。
class RestorePage extends ConsumerStatefulWidget {
  const RestorePage({super.key});

  @override
  ConsumerState<RestorePage> createState() => _RestorePageState();
}

class _RestorePageState extends ConsumerState<RestorePage>
    with XpPageScaffold<RestorePage> {
  String? _selectedFile;
  bool _restoring = false;

  BackupFolderStore? _folderStore;
  BackupV3FolderInspection? _folderInspection;
  bool _folderLoading = false;
  String? _folderError;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return buildXpScaffold(
      appBar: AppBar(title: const Text('恢复备份')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(XpSpacing.l, XpSpacing.s, XpSpacing.l, 32),
        children: [
          Text(
            'V3 备份文件夹可选任意历史时间点覆盖恢复；恢复前自动生成一份本机回滚快照，'
            '失败会自动回退。旧版 V2 JSON 文件仍可恢复（加密备份需要输入密码）。',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: XpSpacing.xl),
          Text(
            '从备份文件夹恢复',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: XpSpacing.s),
          XpCard(
            padding: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: XpParamRow(
              leadingIcon: Icons.folder_outlined,
              accent: XpAccent.backup,
              label: '选择备份文件夹',
              subtitle: _folderStore?.label ?? '选择 XuPurseBackup 文件夹（或包含它的父文件夹）',
              onTap: (_restoring || _folderLoading) ? null : _pickFolder,
            ),
          ),
          if (_folderLoading)
            const Padding(
              padding: EdgeInsets.all(XpSpacing.l),
              child: Center(child: CircularProgressIndicator()),
            ),
          if (_folderError != null)
            Padding(
              padding: const EdgeInsets.only(top: XpSpacing.s, left: XpSpacing.xs),
              child: Text(
                _folderError!,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: scheme.error,
                ),
              ),
            ),
          if (_folderInspection != null) ...[
            const SizedBox(height: XpSpacing.s),
            if (_folderInspection!.snapshots.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: XpSpacing.xs, vertical: XpSpacing.s),
                child: Text(
                  '这个备份文件夹里没有可恢复的历史快照。',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              )
            else
              for (final s in _folderInspection!.snapshots)
                Padding(
                  padding: const EdgeInsets.only(bottom: XpSpacing.s),
                  child: _snapshotCard(s, scheme),
                ),
          ],
          const SizedBox(height: XpSpacing.xl),
          Text(
            '从旧版 JSON 文件恢复',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: XpSpacing.s),
          XpCard(
            padding: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: XpParamRow(
              leadingIcon: Icons.description_outlined,
              accent: XpAccent.importData,
              label: '选择备份文件',
              subtitle: _selectedFile ?? '选择旧版 .json 备份文件（V2，可加密）',
              onTap: _restoring ? null : _startJsonRestore,
            ),
          ),
          const SizedBox(height: XpSpacing.l),
          Text(
            '旧版 V2 JSON 只保留恢复能力，新版不再生成单文件 JSON 备份。'
            '旧版备份不含照片，恢复后业务数据可用，缺失的图片会明确提示。',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _snapshotCard(BackupV3SnapshotInfo s, ColorScheme scheme) {
    final check = _folderInspection?.checks[s.id];
    final type = s.trigger == BackupV3Trigger.auto ? '自动' : '手动';
    final comps = [
      if (s.components.database) '数据',
      if (s.components.config) '配置',
      if (s.components.images) '图片',
    ].join('+');
    final status = check == null
        ? '未校验'
        : !check.dataFilesOk
        ? '数据文件缺失/损坏'
        : check.corruptImageBlobs.isNotEmpty
        ? '图片损坏 ${check.corruptImageBlobs.length} 张'
        : check.missingImageCount > 0
        ? '缺少图片 ${check.missingImageCount} 张'
        : '完整';
    return XpCard(
      padding: const EdgeInsets.all(XpSpacing.l),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  DateFormat('yyyy-MM-dd HH:mm:ss').format(
                    DateTime.fromMillisecondsSinceEpoch(s.createdAt),
                  ),
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$type · $comps · ${s.stats.imageCount} 张图片 · $status',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: XpSpacing.s),
          FilledButton(
            onPressed: _restoring ? null : () => _restoreFolderSnapshot(s),
            child: const Text('恢复'),
          ),
        ],
      ),
    );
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
        builder: (_) => _RestoreProgressDialog(title: title, progress: notifier),
      ),
    );
    try {
      return await action((p) => notifier.value = p);
    } finally {
      if (mounted) navigator.pop();
      notifier.dispose();
    }
  }

  Future<void> _pickFolder() async {
    setState(() {
      _folderLoading = true;
      _folderError = null;
      _folderInspection = null;
    });
    try {
      final store = await pickBackupV3FolderForRestore();
      if (store == null || !mounted) return;
      final mgr = ref.read(databaseManagerProvider);
      final inspection = await BackupV3RestoreService(mgr).inspectFolder(store);
      if (!mounted) return;
      setState(() {
        _folderStore = store;
        _folderInspection = inspection;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _folderStore = null;
        _folderError = '不是有效的备份文件夹：$e';
      });
    } finally {
      if (mounted) setState(() => _folderLoading = false);
    }
  }

  Future<void> _restoreFolderSnapshot(BackupV3SnapshotInfo s) async {
    if (_restoring) return;
    final store = _folderStore;
    if (store == null) return;
    final mgr = ref.read(databaseManagerProvider);
    setState(() => _restoring = true);
    try {
      BackupV3SnapshotCheck check;
      try {
        check = await _withProgress(
          '正在检查备份',
          (p) => BackupV3Service(mgr).checkSnapshot(store, s, deep: true, checkRefs: true),
        );
      } catch (e) {
        if (!mounted) return;
        showXpSnack(context, '检查失败：$e', error: true);
        return;
      }
      if (!mounted) return;
      if (!check.dataFilesOk) {
        await showXpDialog<void>(
          context: context,
          title: '备份不完整',
          content: '数据文件缺失或损坏，不能恢复。',
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('知道了')),
          ],
        );
        return;
      }
      var allowMissing = false;
      if (check.problemImageCount > 0) {
        allowMissing = await confirmXpDialog(
          context,
          title: '备份里缺少或损坏图片',
          content: '缺少 ${check.missingImageCount} 张、损坏 ${check.corruptImageBlobs.length} 张。'
              '继续恢复后，这些位置会显示占位图。仍要恢复吗？',
          confirmLabel: '仍要恢复',
        );
        if (!allowMissing || !mounted) return;
      }
      final ok = await confirmXpDialog(
        context,
        title: '恢复到这个时间点？',
        content:
            '当前全部数据将被覆盖为 ${DateFormat('yyyy-MM-dd HH:mm:ss').format(DateTime.fromMillisecondsSinceEpoch(s.createdAt))} 的快照。\n'
            '恢复前会自动生成回滚快照，失败时自动回退到恢复前的状态。',
        confirmLabel: '开始恢复',
        danger: true,
      );
      if (ok != true || !mounted) return;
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
            ? '已恢复数据，${result.missingImages} 张图片缺失'
            : '已恢复到 ${DateFormat('yyyy-MM-dd HH:mm').format(DateTime.fromMillisecondsSinceEpoch(s.createdAt))}',
        error: result.missingImages > 0,
      );
    } catch (e) {
      if (!mounted) return;
      await ensureCurrentBookAndRefresh(ref, overwriteSettings: false);
      if (!mounted) return;
      showXpSnack(context, '恢复失败：$e', error: true);
    } finally {
      if (mounted) setState(() => _restoring = false);
    }
  }

  /// 恢复主流程（旧版 JSON）：选文件 → 识别加密 → 校验格式 → 选择方式 → 执行。
  Future<void> _startJsonRestore() async {
    final picked = await pickBackupFile();
    if (picked == null || !mounted) return;
    setState(() => _selectedFile = picked.name);

    final String payloadJson;
    try {
      final head = jsonDecode(picked.content);
      if (head is Map && head['enc'] == BackupEncryption.envelopeMagic) {
        final decrypted = await showDialog<String>(
          context: context,
          builder: (_) => RestorePasswordDialog(envelopeJson: picked.content),
        );
        if (decrypted == null || !mounted) return;
        payloadJson = decrypted;
      } else {
        payloadJson = picked.content;
      }
    } on FormatException {
      _showNotCompatible(picked.name);
      return;
    } catch (_) {
      _showNotCompatible(picked.name);
      return;
    }

    final RestoreSummary summary;
    try {
      summary = RestoreService.inspect(payloadJson);
    } on UnsupportedBackupException catch (e) {
      _showNotCompatible(picked.name, detail: e.message);
      return;
    } catch (_) {
      _showNotCompatible(picked.name);
      return;
    }
    if (!mounted) return;

    final options =
        await showDialog<({RestoreMode mode, bool overwriteSettings})>(
          context: context,
          builder: (_) => RestoreOptionsDialog(summary: summary),
        );
    if (options == null || !mounted) return;

    setState(() => _restoring = true);
    try {
      final mgr = ref.read(databaseManagerProvider);
      await _withProgress(
        '正在恢复',
        (p) => BackupV3RestoreService(mgr).runWithGuard(
          () => RestoreService(mgr).restore(
            payloadJson,
            mode: options.mode,
            overwriteSettings: options.overwriteSettings,
          ),
          onProgress: p,
        ),
      );
      await ensureCurrentBookAndRefresh(
        ref,
        overwriteSettings: options.overwriteSettings,
      );
      if (!mounted) return;
      showXpSnack(
        context,
        options.mode == RestoreMode.overwrite
            ? '已覆盖恢复 ${summary.bookNames.length} 个账本（旧版备份不含照片）'
            : '已追加导入 ${summary.bookNames.length} 个账本（旧版备份不含照片）',
      );
    } catch (e) {
      if (!mounted) return;
      await ensureCurrentBookAndRefresh(ref, overwriteSettings: false);
      if (!mounted) return;
      showXpSnack(context, '恢复失败：$e', error: true);
    } finally {
      if (mounted) setState(() => _restoring = false);
    }
  }

  void _showNotCompatible(String name, {String? detail}) {
    showXpDialog<void>(
      context: context,
      title: '无法恢复此文件',
      content:
          '「$name」不是 XuPurse 的备份文件，或文件格式不受支持。\n\n'
          '目前仅支持恢复本应用导出的 V3 备份文件夹，以及旧版 V2 .json 备份文件'
          '${detail == null ? '' : '\n\n$detail'}',
      actions: [
        FilledButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('知道了'),
        ),
      ],
    );
  }
}

class _RestoreProgressDialog extends StatelessWidget {
  const _RestoreProgressDialog({required this.title, required this.progress});
  final String title;
  final ValueNotifier<BackupV3Progress> progress;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(title),
      content: ValueListenableBuilder<BackupV3Progress>(
        valueListenable: progress,
        builder: (context, p, _) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LinearProgressIndicator(value: p.fraction),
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
