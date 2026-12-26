import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:crop_your_image/crop_your_image.dart';
import 'package:flutter/material.dart';

import '../layout/xp_page_scaffold_mixin.dart';
import '../tokens/design_tokens.dart';
import '../widgets/xp_snack.dart';

/// 自定义分类图标裁剪页：固定 1:1 裁剪框，图片可拖动/缩放。
class CategoryIconCropPage extends StatefulWidget {
  const CategoryIconCropPage({super.key, required this.imageBytes});

  final Uint8List imageBytes;

  @override
  State<CategoryIconCropPage> createState() => _CategoryIconCropPageState();
}

class _CategoryIconCropPageState extends State<CategoryIconCropPage>
    with XpPageScaffold<CategoryIconCropPage> {
  final _controller = CropController();
  CropStatus _status = CropStatus.loading;
  bool _cropping = false;

  void _crop() {
    if (_cropping || _status != CropStatus.ready) return;
    setState(() => _cropping = true);
    _controller.crop();
  }

  Future<void> _onCropped(CropResult result) async {
    if (result is CropSuccess) {
      final png = await _resizeToPng(result.croppedImage);
      if (!mounted) return;
      if (png == null) {
        setState(() => _cropping = false);
        showXpSnack(context, '裁剪结果处理失败，请重试', error: true);
        return;
      }
      Navigator.of(context).pop(png);
    } else if (result is CropFailure) {
      if (!mounted) return;
      setState(() => _cropping = false);
      showXpSnack(context, '裁剪失败：${result.cause}', error: true);
    }
  }

  /// 统一缩到 192×192 PNG；分类图标最大显示 44dp，这个尺寸足够清晰。
  Future<Uint8List?> _resizeToPng(Uint8List raw) async {
    ui.Codec? codec;
    ui.Image? image;
    try {
      codec = await ui.instantiateImageCodec(
        raw,
        targetWidth: 192,
        targetHeight: 192,
      );
      final frame = await codec.getNextFrame();
      image = frame.image;
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) return null;
      return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    } catch (_) {
      return null;
    } finally {
      image?.dispose();
      codec?.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    return buildXpScaffold(
      appBar: AppBar(title: const Text('裁剪图标')),
      body: Column(
        children: [
          Expanded(
            child: Container(
              color: Colors.black,
              padding: const EdgeInsets.all(XpSpacing.l),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final side = math.min(
                    constraints.maxWidth,
                    constraints.maxHeight,
                  );
                  return Center(
                    child: SizedBox(
                      width: side,
                      height: side,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(XpRadius.l),
                        child: Crop(
                          image: widget.imageBytes,
                          controller: _controller,
                          aspectRatio: 1,
                          interactive: true,
                          fixCropRect: true,
                          radius: 20,
                          baseColor: Colors.black,
                          maskColor: Colors.black.withValues(alpha: 0.55),
                          cornerDotBuilder: (_, __) => const SizedBox.shrink(),
                          progressIndicator: const Center(
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                          onStatusChanged: (status) {
                            if (mounted && status != _status) {
                              setState(() => _status = status);
                            }
                          },
                          onCropped: _onCropped,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                XpSpacing.l,
                XpSpacing.m,
                XpSpacing.l,
                XpSpacing.l,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _cropping
                          ? null
                          : () => Navigator.of(context).pop(),
                      child: const Text('取消'),
                    ),
                  ),
                  const SizedBox(width: XpSpacing.m),
                  Expanded(
                    child: FilledButton(
                      onPressed: _cropping || _status != CropStatus.ready
                          ? null
                          : _crop,
                      child: Text(_cropping ? '处理中…' : '完成'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
