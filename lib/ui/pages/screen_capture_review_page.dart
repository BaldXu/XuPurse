/// 截图记账：识别流程页（AI 识别中 → 单笔直接进结果页 / 多笔列表）。
///
/// 截图字节只保存在本页内存里：识别过程可重试（网络错误），页面销毁即释放；
/// 已识别的明细全部先落待确认草稿，用户逐条确认后才入账。
library;

import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/amount.dart';
import '../../data/auto_capture/auto_capture_platform.dart';
import '../../data/database/app_database.dart';
import '../../domain/screen_capture/screen_capture_models.dart';
import '../../state/auto_capture_provider.dart';
import '../../state/screen_capture_provider.dart';
import '../layout/xp_page_scaffold_mixin.dart';
import '../tokens/design_tokens.dart';
import '../widgets/xp_card.dart';
import '../widgets/xp_empty_state.dart';
import 'auto_capture_result_page.dart';

class ScreenCaptureReviewPage extends ConsumerStatefulWidget {
  const ScreenCaptureReviewPage({super.key, required this.shot});

  final ScreenCaptureShot shot;

  @override
  ConsumerState<ScreenCaptureReviewPage> createState() =>
      _ScreenCaptureReviewPageState();
}

class _ScreenCaptureReviewPageState
    extends ConsumerState<ScreenCaptureReviewPage>
    with XpPageScaffold<ScreenCaptureReviewPage> {
  bool _loading = true;
  bool _busy = false;
  Uint8List? _bytes;
  String? _error;
  bool _duplicate = false;
  List<AutoCaptureDraft> _drafts = const [];

  @override
  void initState() {
    super.initState();
    _run();
  }

  /// 首次：读走原生临时截图并删除；之后重试直接用内存里的字节。
  Future<void> _run({bool forceNew = false}) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _loading = true;
      _error = null;
      _duplicate = false;
    });
    try {
      if (_bytes == null) {
        final raw = await AutoCapturePlatform.readScreenCaptureBytes(
          widget.shot.path,
        );
        await AutoCapturePlatform.deleteScreenCaptureFile(widget.shot.path);
        _bytes = raw == null ? null : Uint8List.fromList(raw);
      }
      if (_bytes == null || _bytes!.isEmpty) {
        if (mounted) {
          setState(() {
            _error = '截图文件已失效，请回到要识别的页面重新点「识别」';
            _loading = false;
          });
        }
        return;
      }
      final outcome = await ref
          .read(screenCaptureControllerProvider)
          .process(widget.shot, _bytes!, forceNew: forceNew);
      if (!mounted) return;
      if (outcome.ok) {
        if (outcome.draftIds.length == 1) {
          // 单笔：直接进结果确认页。
          await Navigator.of(context).pushReplacement(
            XpRoute<void>(
              builder: (_) =>
                  AutoCaptureResultPage(draftId: outcome.draftIds.first),
            ),
          );
          return;
        }
        final repo = ref.read(autoCaptureRepoProvider);
        final list = <AutoCaptureDraft>[];
        for (final id in outcome.draftIds) {
          final d = await repo.byId(id);
          if (d != null) list.add(d);
        }
        if (!mounted) return;
        setState(() {
          _drafts = list;
          _loading = false;
        });
        return;
      }
      setState(() {
        _error = outcome.error ?? '识别失败';
        _duplicate = outcome.duplicate;
        _loading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = '识别失败：$e';
          _loading = false;
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openDraft(String draftId) async {
    await AutoCaptureResultPage.open(context, draftId);
    if (!mounted) return;
    final repo = ref.read(autoCaptureRepoProvider);
    final remaining = <AutoCaptureDraft>[];
    for (final d in _drafts) {
      final latest = await repo.byId(d.id);
      if (latest != null && latest.status == 'pending') remaining.add(latest);
    }
    if (!mounted) return;
    setState(() => _drafts = remaining);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return buildXpScaffold(
      appBar: AppBar(title: const Text('识屏记账')),
      body: _loading
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(XpSpacing.xl),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(
                      width: 32,
                      height: 32,
                      child: CircularProgressIndicator(strokeWidth: 3),
                    ),
                    const SizedBox(height: XpSpacing.l),
                    Text('AI 正在识别截图…', style: theme.textTheme.titleMedium),
                    const SizedBox(height: XpSpacing.s),
                    Text(
                      '截图会发送给你配置的 AI 服务商；处理完成后临时截图立即删除。',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            )
          : _error != null
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  XpEmptyState(
                    icon: Icons.error_outline,
                    title: '截图识别没成功',
                    message: _error!,
                    actionLabel: _duplicate ? '仍然新建一笔' : '重试',
                    onAction: _bytes == null
                        ? null
                        : () => _run(forceNew: _duplicate),
                  ),
                  if (_bytes != null)
                    TextButton(
                      onPressed: () => Navigator.of(context).maybePop(),
                      child: const Text('关闭'),
                    ),
                ],
              ),
            )
          : _drafts.isEmpty
          ? Center(
              child: XpEmptyState(
                icon: Icons.task_alt,
                title: '没有待确认的明细',
                message: '这些明细已经处理过了。',
                actionLabel: '返回',
                onAction: () => Navigator.of(context).maybePop(),
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(XpSpacing.l),
              children: [
                Text(
                  '识别到 ${_drafts.length} 笔交易，点一笔确认或修改。'
                  '确认前不会入账。',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: XpSpacing.m),
                for (final d in _drafts)
                  Padding(
                    padding: const EdgeInsets.only(bottom: XpSpacing.s),
                    child: XpCard(
                      onTap: () => _openDraft(d.id),
                      child: ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          (d.merchant ?? '').trim().isEmpty
                              ? '未识别商家'
                              : d.merchant!.trim(),
                        ),
                        subtitle: Text(
                          [
                            _typeLabel(d.type),
                            (d.suggestedCategoryName ?? '').trim(),
                          ].where((e) => e.isNotEmpty).join(' · '),
                        ),
                        trailing: Text(
                          d.amount == null
                              ? '金额待补'
                              : '¥${formatYuan(d.amount!)}',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }

  static String _typeLabel(String type) => switch (type) {
    'income' => '收入',
    'refund' => '退款',
    'transfer' => '转账',
    'expense' => '支出',
    _ => '待确认',
  };
}
