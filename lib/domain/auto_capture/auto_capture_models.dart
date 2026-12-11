/// 自动记账：采集事件与候选账单的数据模型。
///
/// 分层约定：
/// - [NativeCaptureEvent]：原生侧如实 dump 出来的「页面文本快照」，不含业务判断；
/// - [TransactionCandidate]：Dart 解析后的候选账单，字段可缺失（缺失即待用户补全）；
/// - [AutoCaptureStatus]：原生能力/权限/连接状态快照，供设置页与状态卡展示。
library;

import '../../core/constants/enums.dart';

/// 采集状态常量（原生与 Dart 共用的口径，见计划文档第 6 章）。
abstract final class CaptureStatus {
  /// 采集正常，字段由解析器评估。
  static const String ok = 'ok';

  /// 节点树可读，但关键字段缺失。
  static const String nodesUnreadable = 'nodes_unreadable';

  /// 页面含 secure 内容，截屏必然失败（本阶段不截图，仅预留口径）。
  static const String secureWindow = 'secure_window';

  /// 因配额/开关/内存等原因跳过 OCR（本阶段尚未接入 OCR）。
  static const String ocrSkipped = 'ocr_skipped';

  /// 采集超时。
  static const String timeout = 'timeout';

  /// 有结果但可信度低。
  static const String lowConfidence = 'low_confidence';
}

/// 目标应用（第一版只覆盖微信与支付宝；其它应用由用户自行添加包名）。
class AutoCaptureTarget {
  const AutoCaptureTarget({
    required this.packageName,
    required this.label,
    required this.accountType,
    this.supported = true,
  });

  final String packageName;
  final String label;

  /// 对应账户类型（[AccountType] 的 dbName），用于自动匹配账户。
  final String accountType;

  /// 当前是否真的能采集。
  ///
  /// 微信：8.0.52+ 起无障碍节点对第三方服务不透明，Android 14+ 还有
  /// 「敏感内容」保护，实测读到 0 个文字节点 —— 采集不到就不该让用户
  /// 打开这个开关（详见自动记账说明页）。
  final bool supported;
}

/// 内置目标应用清单。
const List<AutoCaptureTarget> kAutoCaptureTargets = [
  AutoCaptureTarget(
    packageName: 'com.tencent.mm',
    label: '微信',
    accountType: 'wechat',
    // 实测微信支付页读到 0 个文字节点：节点对第三方无障碍服务不透明。
    supported: false,
  ),
  AutoCaptureTarget(
    packageName: 'com.eg.android.AlipayGphone',
    label: '支付宝',
    accountType: 'alipay',
  ),
];

/// 当前真正支持采集的目标包名（开关只对这些展示，也只下发这些）。
Set<String> get kSupportedTargetPackages => {
  for (final t in kAutoCaptureTargets)
    if (t.supported) t.packageName,
};

/// 目标应用包名 → 元信息。
AutoCaptureTarget? targetOfPackage(String? packageName) {
  if (packageName == null) return null;
  for (final t in kAutoCaptureTargets) {
    if (t.packageName == packageName) return t;
  }
  return null;
}

/// 候选账单的来源应用展示名。
///
/// 原生侧 `getApplicationInfo` 在 Android 11+ 的包可见性限制下可能失败，
/// 会把包名当展示名落库（旧数据里就有），所以这里统一兜底：
/// 展示名等于包名或为空时，用内置目标应用的名称（支付宝/微信）。
String autoCaptureAppLabel(String? sourceApp, String? appLabel) {
  final label = (appLabel ?? '').trim();
  if (label.isNotEmpty && label != sourceApp) return label;
  return targetOfPackage(sourceApp)?.label ?? (label.isEmpty ? '未知应用' : label);
}

/// 节点快照中的一行文字（带屏幕坐标，解析器用它排阅读顺序）。
class CaptureNode {
  const CaptureNode({
    required this.text,
    required this.className,
    required this.left,
    required this.top,
    required this.right,
    required this.bottom,
  });

  final String text;
  final String className;
  final int left;
  final int top;
  final int right;
  final int bottom;

  /// 纵向中心：阅读顺序排序用（同 y 再按 x）。
  int get centerY => (top + bottom) ~/ 2;

  factory CaptureNode.fromJson(Map<String, dynamic> json) {
    final b = (json['b'] as List?) ?? const [];
    int at(int i) => i < b.length ? (b[i] as num).toInt() : 0;
    return CaptureNode(
      text: (json['t'] as String?)?.trim() ?? '',
      className: (json['c'] as String?) ?? '',
      left: at(0),
      top: at(1),
      right: at(2),
      bottom: at(3),
    );
  }
}

/// 原生侧一条采集事件（一行 JSON）。
class NativeCaptureEvent {
  const NativeCaptureEvent({
    required this.id,
    required this.packageName,
    required this.appLabel,
    required this.capturedAt,
    required this.status,
    required this.windowTitle,
    required this.texts,
    required this.nodes,
  });

  final String id;
  final String packageName;
  final String appLabel;
  final int capturedAt;
  final String status;
  final String windowTitle;
  final List<String> texts;
  final List<CaptureNode> nodes;

  factory NativeCaptureEvent.fromJson(Map<String, dynamic> json) {
    final nodes = <CaptureNode>[];
    final rawNodes = json['nodes'];
    if (rawNodes is List) {
      for (final n in rawNodes) {
        if (n is Map) {
          nodes.add(CaptureNode.fromJson(Map<String, dynamic>.from(n)));
        }
      }
    }
    return NativeCaptureEvent(
      id: (json['id'] as String?) ?? '',
      packageName: (json['package'] as String?) ?? '',
      appLabel: (json['appLabel'] as String?) ?? '',
      capturedAt: (json['capturedAt'] as num?)?.toInt() ?? 0,
      status: (json['status'] as String?) ?? CaptureStatus.ok,
      windowTitle: (json['windowTitle'] as String?) ?? '',
      texts:
          (json['texts'] as List?)?.map((e) => e.toString()).toList() ??
          const [],
      nodes: nodes,
    );
  }
}

/// 解析后的候选账单。
class TransactionCandidate {
  const TransactionCandidate({
    required this.sourceApp,
    required this.appLabel,
    required this.amount,
    required this.merchant,
    required this.time,
    required this.type,
    required this.txId,
    required this.rawText,
    required this.confidence,
    required this.missingFields,
    required this.captureStatus,
    required this.capturedAt,
    this.amountSign = 0,
    this.note,
    this.categoryName,
    this.categoryMatchScore = 0,
  });

  /// 来源包名。
  final String sourceApp;

  /// 来源应用展示名。
  final String appLabel;

  /// 万分之元；null = 没识别出来。
  final int? amount;

  final String? merchant;

  /// 交易时间（毫秒）；解析不到时回落到采集时刻。
  final int? time;

  /// 金额原始符号方向：1 = 显式正号收入，-1 = 显式负号支出，0 = 未提供符号。
  final int amountSign;

  /// 页面里的备注/转账附言（如「转账」）。
  final String? note;

  /// 根据 sourceApp + type + 交易语义推测的分类名称；仍需用户确认。
  final String? categoryName;

  /// 0..100，仅供 UI 显示「建议分类」置信度，不自动入账。
  final int categoryMatchScore;

  /// [BillType] 的 dbName，或 refund / unknown。
  final String type;

  final String? txId;

  /// 原始文本（截断），用于人工核对。
  final String rawText;

  /// 0-100。
  final int confidence;

  /// 缺失字段名列表（amount / merchant / time / txId）。
  final List<String> missingFields;

  final String captureStatus;
  final int capturedAt;

  /// 缺金额时不能直接确认入账，UI 需要强制用户补。
  bool get needsAmount => amount == null || amount! <= 0;
}

/// 原生能力/权限/连接状态快照。
///
/// 关键区分（用户明确要求）：
/// - [permissionEnabled]：系统设置里是否开启了无障碍权限；
/// - [serviceConnected]：服务此刻是否真的连着。
/// 进程被杀后服务不再连接，但权限仍然是开着的——两者不能混为一谈。
class AutoCaptureStatus {
  const AutoCaptureStatus({
    required this.supported,
    required this.enabled,
    required this.permissionEnabled,
    required this.serviceConnected,
    required this.targets,
    required this.queueSize,
    required this.lastCaptureAt,
    required this.lastRejectReason,
    required this.lastRejectAt,
    required this.lastEventAt,
    required this.lastSampleReason,
    required this.lastSampleClass,
    required this.lastSampleTexts,
    required this.lastSampleNodeCount,
    required this.lastSampleWindowCount,
  });

  /// 当前平台是否支持（Web / 桌面为 false）。
  final bool supported;

  /// 用户在 App 内打开的总开关。
  final bool enabled;

  final bool permissionEnabled;
  final bool serviceConnected;

  /// 当前监听的目标应用包名。
  final List<String> targets;

  /// 原生队列里尚未被消费的事件数。
  final int queueSize;

  final int lastCaptureAt;
  final String lastRejectReason;
  final int lastRejectAt;

  /// 最近一次收到目标应用事件的时间（服务心跳）。
  final int lastEventAt;

  /// 最近一次被判定过的页面：判定结果（ok / 具体跳过原因）。
  final String lastSampleReason;

  /// 该页面的窗口根节点类名（判断微信/支付宝改版用）。
  final String lastSampleClass;

  /// 该页面读到的前几条文字（最重要的一条诊断信息）。
  final List<String> lastSampleTexts;

  /// 该页面遍历到的节点数（0 = 节点树确实是空的）。
  final int lastSampleNodeCount;

  /// 抓取时的可见窗口数（0 = 连窗口都没拿到，通常是读错窗口）。
  final int lastSampleWindowCount;

  /// Web / 桌面端的空实现。
  static const AutoCaptureStatus unsupported = AutoCaptureStatus(
    supported: false,
    enabled: false,
    permissionEnabled: false,
    serviceConnected: false,
    targets: <String>[],
    queueSize: 0,
    lastCaptureAt: 0,
    lastRejectReason: '',
    lastRejectAt: 0,
    lastEventAt: 0,
    lastSampleReason: '',
    lastSampleClass: '',
    lastSampleTexts: <String>[],
    lastSampleNodeCount: 0,
    lastSampleWindowCount: 0,
  );

  factory AutoCaptureStatus.fromMap(Map<Object?, Object?> map) {
    int asInt(Object? v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;
    return AutoCaptureStatus(
      supported: true,
      enabled: map['enabled'] == true,
      permissionEnabled: map['permissionEnabled'] == true,
      serviceConnected: map['serviceConnected'] == true,
      targets:
          (map['targets'] as List?)?.map((e) => e.toString()).toList() ??
          const <String>[],
      queueSize: asInt(map['queueSize']),
      lastCaptureAt: asInt(map['lastCaptureAt']),
      lastRejectReason: (map['lastRejectReason'] as String?) ?? '',
      lastRejectAt: asInt(map['lastRejectAt']),
      lastEventAt: asInt(map['lastEventAt']),
      lastSampleReason: (map['lastSampleReason'] as String?) ?? '',
      lastSampleClass: (map['lastSampleClass'] as String?) ?? '',
      lastSampleTexts:
          (map['lastSampleTexts'] as List?)
              ?.map((e) => e.toString())
              .toList() ??
          const <String>[],
      lastSampleNodeCount: asInt(map['lastSampleNodeCount']),
      lastSampleWindowCount: asInt(map['lastSampleWindowCount']),
    );
  }

  /// 三态：未授权 / 已授权但未连接 / 运行中。
  AutoCaptureConnectionState get connectionState {
    if (!permissionEnabled) return AutoCaptureConnectionState.noPermission;
    if (!serviceConnected) return AutoCaptureConnectionState.notConnected;
    return AutoCaptureConnectionState.running;
  }
}

enum AutoCaptureConnectionState { noPermission, notConnected, running }

extension AutoCaptureConnectionStateLabel on AutoCaptureConnectionState {
  String get label => switch (this) {
    AutoCaptureConnectionState.noPermission => '未授权',
    AutoCaptureConnectionState.notConnected => '已授权，服务未连接',
    AutoCaptureConnectionState.running => '运行中',
  };
}
