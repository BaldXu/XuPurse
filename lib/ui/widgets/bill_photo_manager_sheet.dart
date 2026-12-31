import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../data/bill_photo/bill_photo_service.dart';
import '../../data/database/app_database.dart';
import '../tokens/design_tokens.dart';
import 'bill_photo_actions.dart';
import 'bill_photo_image.dart';
import 'xp_button.dart';
import 'xp_empty_state.dart';
import 'xp_sheet.dart';
import 'xp_snack.dart';

/// 照片编辑草稿：已有照片的保留列表 + 本次新增的内存照片。
class BillPhotoStaging {
  const BillPhotoStaging({required this.existing, required this.pending});

  final List<BillPhoto> existing;
  final List<Uint8List> pending;

  int get count => existing.length + pending.length;
}

/// 照片管理面板：所有增删都只改草稿，点明细「保存」后才真正落库/删文件。
class BillPhotoManagerSheet extends StatefulWidget {
  const BillPhotoManagerSheet({
    super.key,
    required this.initialExisting,
    required this.initialPending,
    required this.onChanged,
  });

  final List<BillPhoto> initialExisting;
  final List<Uint8List> initialPending;
  final ValueChanged<BillPhotoStaging> onChanged;

  @override
  State<BillPhotoManagerSheet> createState() => _BillPhotoManagerSheetState();
}

class _BillPhotoManagerSheetState extends State<BillPhotoManagerSheet> {
  late final List<BillPhoto> _existing = List<BillPhoto>.of(
    widget.initialExisting,
  );
  late final List<Uint8List> _pending = List<Uint8List>.of(
    widget.initialPending,
  );
  bool _adding = false;

  int get _count => _existing.length + _pending.length;

  void _emit() {
    widget.onChanged(
      BillPhotoStaging(
        existing: List<BillPhoto>.unmodifiable(_existing),
        pending: List<Uint8List>.unmodifiable(_pending),
      ),
    );
  }

  Future<void> _add() async {
    if (_adding) return;
    final remaining = BillPhotoService.maxPhotos - _count;
    if (remaining <= 0) {
      showXpSnack(context, '每条明细最多添加 ${BillPhotoService.maxPhotos} 张照片');
      return;
    }
    setState(() => _adding = true);
    try {
      final picked = await pickBillPhotoBytes(
        context: context,
        remaining: remaining,
        busyMessage: '正在处理照片…',
      );
      if (picked == null || !mounted) return;
      final compressed = await compressBillPhotoBytes(picked.raw);
      if (!mounted) return;
      setState(() {
        _pending.addAll(compressed.take(remaining));
      });
      _emit();
      if (compressed.isEmpty) {
        showXpSnack(context, '没有可保存的照片', error: true);
      } else {
        showXpSnack(
          context,
          picked.truncated
              ? '已添加 ${compressed.length} 张，超出上限的照片已忽略；保存明细后生效'
              : '已添加 ${compressed.length} 张，保存明细后生效',
        );
      }
    } finally {
      if (mounted) setState(() => _adding = false);
    }
  }

  Future<void> _deleteExisting(int index) async {
    final ok = await confirmXpDialog(
      context,
      title: '删除这张照片？',
      content: '保存明细后才会真正删除这张照片。',
      confirmLabel: '删除',
      danger: true,
    );
    if (!ok || !mounted || index >= _existing.length) return;
    setState(() => _existing.removeAt(index));
    _emit();
    showXpSnack(context, '已移出，保存明细后生效');
  }

  Future<void> _deletePending(int index) async {
    final ok = await confirmXpDialog(
      context,
      title: '移除这张照片？',
      content: '保存明细后这张照片不会被添加。',
      confirmLabel: '移除',
      danger: true,
    );
    if (!ok || !mounted || index >= _pending.length) return;
    setState(() => _pending.removeAt(index));
    _emit();
    showXpSnack(context, '已移除，保存明细后生效');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final count = _count;
    final atLimit = count >= BillPhotoService.maxPhotos;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final existingCount = _existing.length;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            XpSpacing.l,
            XpSpacing.s,
            XpSpacing.l,
            XpSpacing.s,
          ),
          child: Row(
            children: [
              Text(
                '管理照片',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              Text(
                '$count / ${BillPhotoService.maxPhotos} 张',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: count == 0
              ? const XpEmptyState(
                  icon: Icons.photo_library_outlined,
                  title: '还没有照片',
                  message: '可以一次选择多张，最多 10 张。',
                )
              : GridView.builder(
                  padding: const EdgeInsets.fromLTRB(
                    XpSpacing.l,
                    0,
                    XpSpacing.l,
                    XpSpacing.m,
                  ),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: XpSpacing.s,
                    mainAxisSpacing: XpSpacing.s,
                  ),
                  itemCount: count,
                  itemBuilder: (context, index) {
                    if (index < existingCount) {
                      final photo = _existing[index];
                      return _PhotoTileFrame(
                        isCover: index == 0,
                        onDelete: () => _deleteExisting(index),
                        image: BillPhotoImage(
                          path: photo.path,
                          fit: BoxFit.cover,
                          cacheWidth: (160 * dpr).ceil(),
                          placeholder: const BillPhotoPlaceholder(
                            compact: true,
                          ),
                        ),
                      );
                    }
                    final pendingIndex = index - existingCount;
                    return _PhotoTileFrame(
                      isCover: index == 0,
                      onDelete: () => _deletePending(pendingIndex),
                      image: Image.memory(
                        _pending[pendingIndex],
                        fit: BoxFit.cover,
                        cacheWidth: (160 * dpr).ceil(),
                        gaplessPlayback: true,
                        errorBuilder: (_, __, ___) =>
                            const BillPhotoPlaceholder(compact: true),
                      ),
                    );
                  },
                ),
        ),
        SafeArea(
          top: false,
          child: _ManagerAddButton(
            atLimit: atLimit,
            adding: _adding,
            onPressed: () {
              if (atLimit) {
                showXpSnack(
                  context,
                  '每条明细最多添加 ${BillPhotoService.maxPhotos} 张照片',
                );
                return;
              }
              _add();
            },
          ),
        ),
      ],
    );
  }
}

class _ManagerAddButton extends StatelessWidget {
  const _ManagerAddButton({
    required this.atLimit,
    required this.adding,
    required this.onPressed,
  });

  final bool atLimit;
  final bool adding;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        XpSpacing.l,
        XpSpacing.s,
        XpSpacing.l,
        XpSpacing.l,
      ),
      child: XpButton(
        expand: true,
        icon: Icons.add_photo_alternate_outlined,
        onPressed: adding ? null : onPressed,
        child: Text(atLimit ? '已达上限 10 张' : '添加照片'),
      ),
    );
  }
}

class _PhotoTileFrame extends StatelessWidget {
  const _PhotoTileFrame({
    required this.image,
    required this.isCover,
    required this.onDelete,
  });

  final Widget image;
  final bool isCover;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(XpRadius.m),
      child: Stack(
        fit: StackFit.expand,
        children: [
          image,
          if (isCover)
            Positioned(
              left: 6,
              bottom: 6,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(XpRadius.pill),
                ),
                child: const Text(
                  '封面',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    height: 1.1,
                  ),
                ),
              ),
            ),
          Positioned(
            top: 2,
            right: 2,
            child: IconButton(
              tooltip: '删除照片',
              onPressed: onDelete,
              style: IconButton.styleFrom(
                backgroundColor: Colors.black.withValues(alpha: 0.45),
                foregroundColor: Colors.white,
                minimumSize: const Size(36, 36),
                padding: EdgeInsets.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              icon: const Icon(Icons.close, size: 18),
            ),
          ),
        ],
      ),
    );
  }
}
