import 'package:flutter/material.dart';

import 'xp_sheet.dart';

/// 标签分类名称输入弹窗（新建/重命名共用）。返回去空白后的名称；取消返回 null。
Future<String?> showTagGroupNameDialog(
  BuildContext context, {
  String title = '新建分类',
  String? initialName,
  String confirmLabel = '确定',
}) async {
  final ctrl = TextEditingController(text: initialName ?? '');
  final result = await showXpDialog<String>(
    context: context,
    title: title,
    contentWidget: TextField(
      controller: ctrl,
      autofocus: true,
      textInputAction: TextInputAction.done,
      decoration: const InputDecoration(
        labelText: '分类名称',
        border: OutlineInputBorder(),
      ),
      onSubmitted: (v) => Navigator.of(context).pop(v.trim()),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('取消'),
      ),
      FilledButton(
        onPressed: () => Navigator.of(context).pop(ctrl.text.trim()),
        child: Text(confirmLabel),
      ),
    ],
  );
  ctrl.dispose();
  if (result == null || result.trim().isEmpty) return null;
  return result.trim();
}
