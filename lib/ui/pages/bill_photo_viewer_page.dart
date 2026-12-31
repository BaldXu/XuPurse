import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:viewfinder/viewfinder.dart';

import '../../data/database/app_database.dart';
import '../../state/providers.dart';
import '../tokens/design_tokens.dart';
import '../widgets/bill_photo_image.dart';

/// 明细分屏照片查看器（深色背景、缩放 / 滑动 / 下拉关闭）。
///
/// 页面骨架使用 viewfinder 1.1.0：双指缩放、双击放大、拖动、左右翻页、
/// 下拉关闭、相邻页预加载和返回键处理都由组件提供。底部缩略图条放在
/// viewfinder 之外的独立区域（通过 [ViewfinderController] 同步），避免
/// 覆盖照片本身。
class BillPhotoViewerPage extends ConsumerStatefulWidget {
  const BillPhotoViewerPage({super.key, required List<BillPhoto> this.photos})
    : bytes = null;

  /// 新建 / 编辑明细尚未落库时的内存照片（无需从数据库路径读取）。
  /// 元素为 null 表示该位置图片读取失败，用占位页兜底。
  const BillPhotoViewerPage.fromBytes({
    super.key,
    required List<Uint8List?> this.bytes,
  }) : photos = null;

  final List<BillPhoto>? photos;
  final List<Uint8List?>? bytes;

  @override
  ConsumerState<BillPhotoViewerPage> createState() =>
      _BillPhotoViewerPageState();
}

class _BillPhotoViewerPageState extends ConsumerState<BillPhotoViewerPage> {
  late final Future<List<Uint8List?>> _bytesFuture;
  final ViewfinderController _controller = ViewfinderController();
  final ScrollController _stripScroll = ScrollController();
  int _lastCentered = 0;

  @override
  void initState() {
    super.initState();
    final pending = widget.bytes;
    if (pending != null) {
      _bytesFuture = Future.value(List<Uint8List?>.from(pending));
    } else {
      final service = ref.read(billPhotoServiceProvider);
      _bytesFuture = Future.wait([
        for (final photo in widget.photos!) service.read(photo.path),
      ]);
    }
    _controller.addListener(_onPageChanged);
  }

  void _onPageChanged() {
    final index = _controller.currentIndex;
    if (index == _lastCentered) return;
    _lastCentered = index;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_stripScroll.hasClients) return;
      const tile = _BillPhotoThumbnailStrip.tileSize;
      const gap = _BillPhotoThumbnailStrip.gap;
      const padding = _BillPhotoThumbnailStrip.padding;
      final viewport = _stripScroll.position.viewportDimension;
      final target = (padding + index * (tile + gap) - (viewport - tile) / 2)
          .clamp(0.0, _stripScroll.position.maxScrollExtent)
          .toDouble();
      if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
        _stripScroll.jumpTo(target);
      } else {
        _stripScroll.animateTo(
          target,
          duration: const Duration(milliseconds: 200),
          curve: XpMotion.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _controller.removeListener(_onPageChanged);
    _controller.dispose();
    _stripScroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.black,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: Colors.black,
        body: FutureBuilder<List<Uint8List?>>(
          future: _bytesFuture,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const Center(
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2,
                ),
              );
            }
            if (snap.hasError) {
              return const Center(child: BillPhotoPlaceholder(dark: true));
            }
            final bytes = snap.data ?? const <Uint8List?>[];
            return SafeArea(
              bottom: false,
              child: Column(
                children: [
                  _ViewerTopBar(
                    controller: _controller,
                    count: bytes.length,
                    onClose: () => Navigator.of(context).maybePop(),
                  ),
                  Expanded(child: _buildGallery(bytes)),
                  SafeArea(
                    top: false,
                    child: _BillPhotoThumbnailStrip(
                      count: bytes.length,
                      bytes: bytes,
                      controller: _controller,
                      scrollController: _stripScroll,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildGallery(List<Uint8List?> bytes) {
    final count = bytes.length;
    return Viewfinder(
      controller: _controller,
      itemCount: count,
      itemBuilder: (context, index) {
        final data = index < bytes.length ? bytes[index] : null;
        final label = '照片 ${index + 1}，共 $count 张';
        if (data == null || data.isEmpty) {
          return ViewfinderItem.child(
            contentKey: 'missing:$index',
            semanticLabel: label,
            doubleTapScales: const [],
            child: const Center(child: BillPhotoPlaceholder(dark: true)),
          );
        }
        return ViewfinderItem(
          image: MemoryImage(data),
          semanticLabel: label,
          errorBuilder: (_, __, ___) =>
              const Center(child: BillPhotoPlaceholder(dark: true)),
        );
      },
      dismiss: ViewfinderDismiss(
        onDismiss: () => Navigator.of(context).maybePop(),
      ),
      backgroundColor: Colors.black,
      defaultInitialScale: const ViewfinderInitialScale.contain(),
      maxScale: 6.0,
      doubleTapScales: const [1.0, 2.5, 5.0],
      precacheAdjacent: 1,
      decodeSizeMultiplier: 2.0,
      pageAnnouncementBuilder: (index, total) => '第 ${index + 1} 张，共 $total 张',
    );
  }
}

class _ViewerTopBar extends StatelessWidget {
  const _ViewerTopBar({
    required this.controller,
    required this.count,
    required this.onClose,
  });

  final ViewfinderController controller;
  final int count;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        XpSpacing.xs,
        XpSpacing.xs,
        XpSpacing.l,
        0,
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: '关闭',
            onPressed: onClose,
            style: IconButton.styleFrom(foregroundColor: Colors.white),
            icon: const Icon(Icons.close),
          ),
          const Spacer(),
          AnimatedBuilder(
            animation: controller,
            builder: (context, _) => Text(
              '${controller.currentIndex + 1} / $count',
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 13,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 底部横向缩略图导航。它独立于 viewfinder 的照片区域，不遮挡主图。
class _BillPhotoThumbnailStrip extends StatelessWidget {
  const _BillPhotoThumbnailStrip({
    required this.count,
    required this.bytes,
    required this.controller,
    required this.scrollController,
  });

  final int count;
  final List<Uint8List?> bytes;
  final ViewfinderController controller;
  final ScrollController scrollController;

  static const double tileSize = 56;
  static const double gap = 8;
  static const double padding = 12;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final selected = controller.currentIndex;
        return SizedBox(
          height: tileSize + 20,
          child: ListView.separated(
            controller: scrollController,
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(
              horizontal: padding,
              vertical: 10,
            ),
            itemCount: count,
            separatorBuilder: (_, __) => const SizedBox(width: gap),
            itemBuilder: (context, index) => _ThumbnailTile(
              key: ValueKey('bill-photo-thumb-$index'),
              index: index,
              bytes: index < bytes.length ? bytes[index] : null,
              selected: index == selected,
              onTap: () => controller.animateTo(index),
            ),
          ),
        );
      },
    );
  }
}

class _ThumbnailTile extends StatelessWidget {
  const _ThumbnailTile({
    super.key,
    required this.index,
    required this.bytes,
    required this.selected,
    required this.onTap,
  });

  final int index;
  final Uint8List? bytes;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final data = bytes;
    final Widget image;
    if (data == null || data.isEmpty) {
      image = const ColoredBox(
        color: Colors.white12,
        child: Center(
          child: Icon(
            Icons.broken_image_outlined,
            size: 20,
            color: Colors.white54,
          ),
        ),
      );
    } else {
      image = Image.memory(
        data,
        fit: BoxFit.cover,
        gaplessPlayback: true,
        cacheWidth: (_BillPhotoThumbnailStrip.tileSize * dpr).ceil(),
        errorBuilder: (_, __, ___) => const ColoredBox(
          color: Colors.white12,
          child: Center(
            child: Icon(
              Icons.broken_image_outlined,
              size: 20,
              color: Colors.white54,
            ),
          ),
        ),
      );
    }

    return Semantics(
      button: true,
      selected: selected,
      label: '照片 ${index + 1}',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 150),
          opacity: selected ? 1 : 0.55,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            width: _BillPhotoThumbnailStrip.tileSize,
            height: _BillPhotoThumbnailStrip.tileSize,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: selected ? Colors.white : Colors.white24,
                width: selected ? 2.5 : 1,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: image,
          ),
        ),
      ),
    );
  }
}
