/// 自动记账：候选草稿保存的页面文字快照（节点 + 坐标 + 尺寸）。
///
/// 用户点「教它识别」时从这里恢复页面文字，用于点选金额/商户文字、
/// 生成归一化区域模板。旧草稿没有这列，快照缺失时不能教。
library;

import 'dart:convert';

import 'auto_capture_models.dart';

class AutoCaptureSnapshot {
  const AutoCaptureSnapshot({
    required this.width,
    required this.height,
    required this.windowClass,
    required this.nodes,
  });

  final int width;
  final int height;
  final String windowClass;
  final List<CaptureNode> nodes;

  bool get isUsable => width > 0 && height > 0 && nodes.isNotEmpty;

  factory AutoCaptureSnapshot.fromEvent(NativeCaptureEvent event) {
    return AutoCaptureSnapshot(
      width: event.width,
      height: event.height,
      windowClass: event.windowClass,
      nodes: event.nodes,
    );
  }

  Map<String, dynamic> toJson() => {
    'w': width,
    'h': height,
    'wc': windowClass,
    'nodes': [
      for (final n in nodes)
        {
          't': n.text,
          'c': n.className,
          'b': [n.left, n.top, n.right, n.bottom],
        },
    ],
  };

  String toJsonString() => jsonEncode(toJson());

  static AutoCaptureSnapshot? tryParse(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      final nodes = <CaptureNode>[];
      final rawNodes = decoded['nodes'];
      if (rawNodes is List) {
        for (final item in rawNodes) {
          if (item is Map) {
            nodes.add(CaptureNode.fromJson(Map<String, dynamic>.from(item)));
          }
        }
      }
      if (nodes.isEmpty) return null;
      final width = (decoded['w'] as num?)?.toInt() ?? 0;
      final height = (decoded['h'] as num?)?.toInt() ?? 0;
      if (width <= 0 || height <= 0) return null;
      return AutoCaptureSnapshot(
        width: width,
        height: height,
        windowClass: (decoded['wc'] as String?) ?? '',
        nodes: nodes,
      );
    } catch (_) {
      return null;
    }
  }
}
