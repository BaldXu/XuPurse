import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/providers.dart';
import '../tokens/design_tokens.dart';

/// 按数据库相对路径读取并展示一张明细照片。
///
/// 读取中显示轻量占位；文件缺失 / 解码失败统一走 [BillPhotoPlaceholder]，
/// 不影响明细页其他内容。
class BillPhotoImage extends ConsumerWidget {
  const BillPhotoImage({
    super.key,
    required this.path,
    this.fit = BoxFit.cover,
    this.cacheWidth,
    this.cacheHeight,
    this.placeholder,
  });

  final String path;
  final BoxFit fit;

  /// 解码目标尺寸（物理像素）；列表 / 网格里传小值可显著降低内存。
  final int? cacheWidth;
  final int? cacheHeight;
  final Widget? placeholder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(billPhotoBytesProvider(path));
    final fallback = placeholder ?? const BillPhotoPlaceholder();
    return async.when(
      data: (bytes) {
        if (bytes == null || bytes.isEmpty) return fallback;
        return Image.memory(
          bytes,
          fit: fit,
          gaplessPlayback: true,
          cacheWidth: cacheWidth,
          cacheHeight: cacheHeight,
          errorBuilder: (_, __, ___) => fallback,
        );
      },
      loading: () => const _BillPhotoLoading(),
      error: (_, __) => fallback,
    );
  }
}

/// 图片读取失败占位。查看器里传 [dark] 保持深色背景上的对比度。
class BillPhotoPlaceholder extends StatelessWidget {
  const BillPhotoPlaceholder({
    super.key,
    this.dark = false,
    this.compact = false,
  });

  final bool dark;

  /// 网格小图只显示图标，避免文字在窄格子里溢出。
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fg = dark ? Colors.white70 : scheme.onSurfaceVariant;
    final bg = dark ? Colors.black : scheme.surfaceContainerHighest;
    return ColoredBox(
      color: bg,
      child: Center(
        child: compact
            ? Icon(Icons.broken_image_outlined, size: 24, color: fg)
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.broken_image_outlined, size: 30, color: fg),
                  const SizedBox(height: XpSpacing.xs),
                  Text(
                    '图片无法加载',
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: fg),
                  ),
                ],
              ),
      ),
    );
  }
}

class _BillPhotoLoading extends StatelessWidget {
  const _BillPhotoLoading();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: const SizedBox.expand(),
    );
  }
}
