import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/enums.dart';
import '../../data/import/import_models.dart';
import '../../domain/activity/activity_message.dart';
import '../../state/activity_provider.dart';
import '../../state/providers.dart';
import '../layout/xp_page_scaffold_mixin.dart';
import '../widgets/app_icon.dart';
import '../widgets/xp_card.dart';
import '../widgets/xp_sheet.dart';
import '../tokens/design_tokens.dart';

/// 数据导入页（一木 / 昼虎 / 钱迹）。
///
/// 三步流程：选择来源与文件 → 预览弹窗（统计 + 覆盖/增量模式 + 同名账户
/// 合并候选）→ 确认导入并展示结果。
class ImportPage extends ConsumerStatefulWidget {
  const ImportPage({super.key});

  @override
  ConsumerState<ImportPage> createState() => _ImportPageState();
}

class _ImportPageState extends ConsumerState<ImportPage>
    with XpPageScaffold<ImportPage> {
  ImportSource? _source;
  PlatformFile? _file;
  ImportPreview? _preview;
  bool _importing = false;
  ImportWriteResult? _result;
  String? _error;

  static const _sourceInfo = {
    ImportSource.yimu: (name: '一木记账', desc: '导入 一木记账 的备份 .db 文件'),
    ImportSource.zhouhu: (name: '昼虎记账', desc: '导入 昼虎记账 的备份 .db 文件'),
    ImportSource.qianji: (name: '钱迹', desc: '导入 钱迹 的备份 .db 文件'),
  };

  @override
  Widget build(BuildContext context) {
    return buildXpScaffold(
      appBar: AppBar(title: const Text('数据导入')),
      body: _result != null
          ? _buildResult()
          : ListView(
              padding: const EdgeInsets.all(XpSpacing.l),
              children: [
                if (_importing) ...[
                  const LinearProgressIndicator(),
                  const SizedBox(height: XpSpacing.l),
                ],
                _buildSourceSelector(),
                const SizedBox(height: XpSpacing.l),
                _buildFilePicker(),
                if (_error != null) _buildError(),
                if (_preview != null) ...[
                  const SizedBox(height: XpSpacing.l),
                  XpCard(
                    padding: EdgeInsets.zero,
                    clipBehavior: Clip.antiAlias,
                    child: ListTile(
                      leading: const AppIcon(icon: Icons.visibility),
                      title: const Text('已生成预览'),
                      subtitle: Text('${_file?.name ?? ''} · 点击重新查看预览弹窗'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: _showPreviewSheet,
                    ),
                  ),
                ],
              ],
            ),
    );
  }

  // ---------- 步骤 1：来源 ----------

  Widget _buildSourceSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '1 · 选择来源',
          style: Theme.of(
            context,
          ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: XpSpacing.s),
        RadioGroup<ImportSource>(
          groupValue: _source,
          onChanged: (v) => setState(() {
            _source = v;
            _file = null;
            _preview = null;
            _result = null;
            _error = null;
          }),
          child: Column(
            children: [
              for (final entry in _sourceInfo.entries)
                Padding(
                  padding: const EdgeInsets.only(bottom: XpSpacing.s),
                  child: XpCard(
                    padding: EdgeInsets.zero,
                    clipBehavior: Clip.antiAlias,
                    child: RadioListTile<ImportSource>(
                      value: entry.key,
                      title: Text(entry.value.name),
                      subtitle: Text(entry.value.desc),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  // ---------- 步骤 1：文件 ----------

  Widget _buildFilePicker() {
    final enabled = _source != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: XpSpacing.l),
        Text(
          '2 · 选择文件',
          style: Theme.of(
            context,
          ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: XpSpacing.s),
        XpCard(
          padding: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          child: ListTile(
            enabled: enabled,
            leading: const AppIcon(icon: Icons.folder_open),
            title: Text(_file?.name ?? '选择备份文件'),
            subtitle: Text(
              _file == null
                  ? '支持 .db 或 App 数据库文件（无扩展名也可）'
                        '${_source == null ? '' : '，当前来源：${_sourceInfo[_source]!.name}'}'
                  : '${_file!.size} 字节',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: enabled ? _pickFile : null,
          ),
        ),
      ],
    );
  }

  Future<void> _pickFile() async {
    try {
      // 用 FileType.any 而非 custom+db：部分平台不支持 db 扩展名过滤
      final result = await FilePicker.platform.pickFiles(
        type: FileType.any,
        withData: true,
      );
      if (result == null || result.files.isEmpty) return;
      final file = result.files.first;
      // 钱迹等 App 的数据库文件可能没有扩展名（如 data/data/.../qianjiapp），
      // 因此除了 .db 后缀，还按 SQLite 文件头判断，避免误拒合法数据库。
      final isDb =
          file.name.toLowerCase().endsWith('.db') ||
          (file.bytes != null && _isSqliteFile(file.bytes!));
      if (!isDb) {
        setState(() {
          _error = '请选择 App 数据库文件（.db 或 SQLite 数据库，当前文件：${file.name}）';
          _file = null;
        });
        return;
      }
      setState(() {
        _file = file;
        _preview = null;
        _result = null;
        _error = null;
      });
      await _doPreview();
    } catch (e) {
      setState(() => _error = '读取文件失败：$e');
    }
  }

  Future<void> _doPreview() async {
    final file = _file;
    final source = _source;
    if (file == null || source == null || file.bytes == null) return;
    setState(() {
      _preview = null;
      _error = null;
    });
    try {
      final preview = await ref
          .read(importServiceProvider)
          .preview(source: source, bytes: file.bytes!, fileName: file.name);
      if (!mounted) return;
      // 解析期间用户可能切换来源或换文件：结果只对「发起时的来源+文件」有效，
      // 校验仍一致才提交，否则丢弃（避免旧来源预览覆盖新选择，误导入错误数据）。
      if (_source != source || _file != file) return;
      setState(() => _preview = preview);
      await _showPreviewSheet();
    } catch (e) {
      if (!mounted) return;
      if (_source != source || _file != file) return;
      setState(() => _error = '解析失败，请确认文件为 ${_sourceInfo[source]!.name} 备份：$e');
    }
  }

  Widget _buildError() {
    // 语义色提示条（errorContainer），非常规卡片表面，保留裸 Card。
    return Card(
      color: Theme.of(context).colorScheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(XpSpacing.m),
        child: Row(
          children: [
            Icon(
              Icons.error_outline,
              color: Theme.of(context).colorScheme.onErrorContainer,
            ),
            const SizedBox(width: XpSpacing.s),
            Expanded(child: Text(_error!)),
          ],
        ),
      ),
    );
  }

  // ---------- 步骤 2：预览弹窗 ----------

  Future<void> _showPreviewSheet() async {
    final preview = _preview;
    if (preview == null) return;
    final result =
        await showXpSheet<({ImportMode mode, Map<String, String> mergeMap})>(
          context: context,
          builder: (_) => _ImportPreviewSheet(preview: preview),
        );
    if (result == null || !mounted) return;
    await _import(result.mode, result.mergeMap);
  }

  // ---------- 步骤 3：导入 ----------

  Future<void> _import(ImportMode mode, Map<String, String> mergeMap) async {
    final preview = _preview;
    if (preview == null) return;
    setState(() {
      _importing = true;
      _error = null;
    });
    try {
      final result = await ref
          .read(importServiceProvider)
          .write(preview, mergeMap: mergeMap, mode: mode);
      if (!mounted) return;
      // 导入可能写入更早的账单/快照,失效时间下界缓存(首页/统计/趋势自定义范围用)
      ref.invalidate(minBillTimeProvider);
      ref.invalidate(minDataTimeProvider);
      setState(() {
        _result = result;
        _importing = false;
      });
      ref
          .read(activitySessionProvider.notifier)
          .addRecord(
            type: 'importSucceeded',
            title: '导入完成',
            body: '新增 ${result.created} 条，更新 ${result.updated} 条',
            related: const ActivityRelated('import'),
            searchParts: ['导入', '${result.created}', '${result.updated}'],
          );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _importing = false;
        _error = '导入失败：$e';
      });
      ref
          .read(activitySessionProvider.notifier)
          .addPending(
            type: 'importFailed',
            title: '导入失败',
            body: '$e',
            related: const ActivityRelated('import'),
            searchParts: const ['导入', '失败'],
          );
    }
  }

  Widget _buildResult() {
    final r = _result!;
    final colorScheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(XpSpacing.xl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.check_circle, size: 64, color: colorScheme.primary),
            const SizedBox(height: XpSpacing.l),
            Text('导入完成', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: XpSpacing.xl),
            _ResultRow(label: '新增', value: '${r.created}'),
            _ResultRow(label: '更新', value: '${r.updated}'),
            if (r.skipped > 0)
              _ResultRow(label: '跳过（增量模式）', value: '${r.skipped}'),
            if (r.skippedAccounts > 0)
              _ResultRow(label: '跳过（账户缺失）', value: '${r.skippedAccounts}'),
            if (r.mergedAccounts > 0)
              _ResultRow(label: '合并账户', value: '${r.mergedAccounts}'),
            const SizedBox(height: 32),
            FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('完成'),
            ),
          ],
        ),
      ),
    );
  }
}

/// 导入预览弹窗：统计 + 覆盖/增量模式 + 同名账户合并候选。
///
/// 确认后通过 `Navigator.pop` 返回 `(mode, mergeMap)`；取消返回 null。
class _ImportPreviewSheet extends ConsumerStatefulWidget {
  const _ImportPreviewSheet({required this.preview});

  final ImportPreview preview;

  @override
  ConsumerState<_ImportPreviewSheet> createState() =>
      _ImportPreviewSheetState();
}

class _ImportPreviewSheetState extends ConsumerState<_ImportPreviewSheet> {
  ImportMode _mode = ImportMode.overwrite;
  late final Set<String> _mergeSelections;

  ImportPreview get preview => widget.preview;

  @override
  void initState() {
    super.initState();
    // 默认勾选可自动合并的同名候选（时间范围不冲突）：用户以第三方权威
    // 数据为准，同名账户默认应合并而非新增重复账户；时间范围冲突的候选
    // 需用户逐条确认，不预选。
    _mergeSelections = {
      for (final c in preview.mergeCandidates)
        if (c.autoMerge) c.sourceId,
    };
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.85,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                XpSpacing.l,
                XpSpacing.l,
                XpSpacing.s,
                0,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '导入预览 · ${preview.fileName}',
                      style: Theme.of(context).textTheme.titleMedium,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                XpSpacing.l,
                XpSpacing.s,
                XpSpacing.l,
                0,
              ),
              child: SegmentedButton<ImportMode>(
                segments: const [
                  ButtonSegment(
                    value: ImportMode.overwrite,
                    label: Text('覆盖已有'),
                    icon: AppIcon(icon: Icons.sync, size: 18),
                  ),
                  ButtonSegment(
                    value: ImportMode.incremental,
                    label: Text('增量（跳过已有）'),
                    icon: Icon(Icons.add, size: 18),
                  ),
                ],
                selected: {_mode},
                onSelectionChanged: (s) => setState(() => _mode = s.first),
                showSelectedIcon: false,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                XpSpacing.l,
                XpSpacing.s,
                XpSpacing.l,
                0,
              ),
              child: Text(
                _mode == ImportMode.overwrite
                    ? '覆盖：已导入过的记录用本次文件数据覆盖，以第三方数据为准。'
                    : '增量：已导入过的记录保持本地现状，只新增本次文件里没有的数据。',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(XpSpacing.l),
                children: [
                  _buildStats(),
                  if (preview.mergeCandidates.isNotEmpty) ...[
                    const SizedBox(height: XpSpacing.l),
                    _buildMergeCandidates(),
                  ],
                  if (preview.mapped.warnings.isNotEmpty) ...[
                    const SizedBox(height: XpSpacing.l),
                    _buildWarnings(),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                XpSpacing.l,
                0,
                XpSpacing.l,
                XpSpacing.l,
              ),
              child: FilledButton.icon(
                onPressed: () => Navigator.pop(context, (
                  mode: _mode,
                  mergeMap: {
                    for (final c in preview.mergeCandidates)
                      if (_mergeSelections.contains(c.sourceId))
                        c.sourceId: c.targetId,
                  },
                )),
                icon: const AppIcon(icon: Icons.download_done),
                label: Text(_mode == ImportMode.overwrite ? '确认导入' : '增量导入'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------- 统计 ----------

  Widget _buildStats() {
    final stats = preview.mapped.stats;
    final names = <String, int>{};
    for (final type in stats.createdTypes) {
      names[type] = stats.createdOf(type);
    }
    for (final type in stats.updatedTypes) {
      names[type] = (names[type] ?? 0) + stats.updatedOf(type);
    }
    final ordered = names.keys.toList()
      ..sort(
        (a, b) =>
            (a == 'bill' ? '\u0000' : a).compareTo(b == 'bill' ? '\u0000' : b),
      );
    final incremental = _mode == ImportMode.incremental;
    final verb = incremental ? '跳过' : '覆盖';
    final icon = incremental ? Icons.skip_next : Icons.refresh;

    return XpCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('内容', style: Theme.of(context).textTheme.titleSmall),
              const Spacer(),
              Text(
                '共 ${stats.totalCreated} 新增 · ${stats.totalUpdated} $verb',
                style: Theme.of(context).textTheme.labelMedium,
              ),
            ],
          ),
          const SizedBox(height: XpSpacing.m),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final type in ordered)
                Chip(
                  label: Text('${_entityName(type)} ${names[type]}'),
                  avatar: stats.createdOf(type) > 0
                      ? const Icon(Icons.add, size: 16)
                      : AppIcon(icon: icon, size: 16),
                ),
              if (preview.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(XpSpacing.s),
                  child: Text('未检测到可导入的数据'),
                ),
            ],
          ),
        ],
      ),
    );
  }

  String _entityName(String type) =>
      const {
        'account': '账户',
        'category': '分类',
        'tag': '标签',
        'bill': '账单',
        'snapshot': '快照',
        'transfer': '转账',
        'lend': '借贷',
        'refund': '退款',
        'reimbursement': '报销',
        'instalment': '分期',
        'budget': '预算',
      }[type] ??
      type;

  // ---------- 同名账户合并 ----------

  Widget _buildMergeCandidates() {
    return XpCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('同名账户合并', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: XpSpacing.xs),
          Text(
            '检测到与现有账户同名的账户。合并方向按数据时间戳决定（更新更晚的'
            '账户作为保留方）；勾选后账单将归入保留账户且不会新增重复账户。'
            '保留账户继承导入数据的权威余额，其余引用一并转移。',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: XpSpacing.s),
          for (final c in preview.mergeCandidates)
            CheckboxListTile(
              value: _mergeSelections.contains(c.sourceId),
              onChanged: (v) => setState(() {
                if (v == true) {
                  _mergeSelections.add(c.sourceId);
                } else {
                  _mergeSelections.remove(c.sourceId);
                }
              }),
              title: Text('「${c.name}」→「${c.targetName ?? '新账户'}」'),
              subtitle: c.autoMerge
                  ? null
                  : Text(
                      '${c.conflictReason ?? '存在冲突'}，请确认是否合并',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
              controlAffinity: ListTileControlAffinity.leading,
              dense: true,
            ),
        ],
      ),
    );
  }

  // ---------- 警告 ----------

  Widget _buildWarnings() {
    // 语义色提示条（surfaceContainerHighest），非常规卡片表面，保留裸 Card。
    return Card(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Padding(
        padding: const EdgeInsets.all(XpSpacing.m),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('导入提示', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: XpSpacing.xs),
            for (final w in preview.mapped.warnings)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Text(
                  '• $w',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// 是否为 SQLite 数据库字节流（文件头为 `SQLite format 3\0`）。
bool _isSqliteFile(Uint8List bytes) {
  const header = 'SQLite format 3';
  if (bytes.length < header.length) return false;
  for (var i = 0; i < header.length; i++) {
    if (bytes[i] != header.codeUnitAt(i)) return false;
  }
  return true;
}

class _ResultRow extends StatelessWidget {
  const _ResultRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: XpSpacing.xs),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: XpSpacing.m),
          Text(value, style: Theme.of(context).textTheme.titleMedium),
        ],
      ),
    );
  }
}
