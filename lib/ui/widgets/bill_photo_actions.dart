import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../data/bill_photo/bill_photo_codec.dart';
import '../../data/bill_photo/bill_photo_service.dart';
import 'xp_snack.dart';

/// 一次多选的结果：已读取的原始字节 + 是否因为超过剩余额度被截断。
class PickedBillPhotoBytes {
  const PickedBillPhotoBytes({required this.raw, required this.truncated});

  final List<Uint8List> raw;
  final bool truncated;
}

/// 调起系统图片选择器并按剩余额度读取原始字节。
///
/// 选择器本身会按 [remaining] 限制本次可选张数；平台不支持 limit 时
/// 在这里兜底截断。失败/取消返回 null。
Future<PickedBillPhotoBytes?> pickBillPhotoBytes({
  required BuildContext context,
  required int remaining,
  required String busyMessage,
}) async {
  if (remaining <= 0) {
    if (context.mounted) {
      showXpSnack(context, '每条明细最多添加 ${BillPhotoService.maxPhotos} 张照片');
    }
    return null;
  }

  List<XFile> picked;
  try {
    picked = await ImagePicker().pickMultiImage(
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 88,
      limit: remaining,
    );
  } catch (_) {
    if (context.mounted) {
      showXpSnack(context, '无法打开系统图片选择器，请稍后重试', error: true);
    }
    return null;
  }
  if (picked.isEmpty || !context.mounted) return null;

  final truncated = picked.length > remaining;
  final selected = picked.take(remaining).toList(growable: false);
  showXpSnack(context, busyMessage);

  final raw = <Uint8List>[];
  for (final file in selected) {
    try {
      final bytes = await file.readAsBytes();
      if (bytes.isNotEmpty) raw.add(bytes);
    } catch (_) {
      // 单张读取失败由最终数量提示；不中断其余照片。
    }
  }
  return PickedBillPhotoBytes(raw: raw, truncated: truncated);
}

/// 逐张压缩（最长边 1600 / JPEG 86），供尚未落库的新账单照片使用。
Future<List<Uint8List>> compressBillPhotoBytes(List<Uint8List> raw) async {
  final result = <Uint8List>[];
  for (final bytes in raw) {
    result.add(await encodeBillPhoto(bytes) ?? bytes);
  }
  return result;
}
