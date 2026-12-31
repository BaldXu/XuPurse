import 'package:flutter/material.dart';

import '../tokens/design_tokens.dart';
import 'xp_card.dart';

/// 照片卡片公共壳：5 内边距、XpCard 圆角/阴影、4:3 展示区、数量胶囊。
///
/// 封面由调用方传入（已有照片走数据库路径，本次新增走内存字节），
/// 便于新建/编辑明细都使用同一套视觉。
class BillPhotoCardShell extends StatelessWidget {
  const BillPhotoCardShell({
    super.key,
    required this.cover,
    required this.count,
    required this.onTap,
  });

  final Widget cover;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        XpSpacing.l,
        XpSpacing.m,
        XpSpacing.l,
        0,
      ),
      child: Semantics(
        button: true,
        label: '查看照片，共 $count 张',
        child: XpCard(
          padding: const EdgeInsets.all(5),
          clipBehavior: Clip.antiAlias,
          onTap: onTap,
          child: AspectRatio(
            aspectRatio: 4 / 3,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(XpRadius.m),
                  child: cover,
                ),
                if (count > 1)
                  Positioned(
                    top: 8,
                    right: 8,
                    child: _PhotoCountCapsule(count: count),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PhotoCountCapsule extends StatelessWidget {
  const _PhotoCountCapsule({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(XpRadius.pill),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.14),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Text(
        '$count 张',
        style: TextStyle(
          color: scheme.primary,
          fontSize: 12,
          fontWeight: FontWeight.w600,
          height: 1.1,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}
