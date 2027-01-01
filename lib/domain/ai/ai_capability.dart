import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ai_config.dart';
import 'ai_capability_detector.dart';

/// AI 能力项。
enum AiCapability {
  textChat,
  streaming,
  tools,
  multipleTools,
  multiToolLoop,
  jsonOutput,
  vision,
  fileInput,
  reasoning,
}

extension AiCapabilityLabel on AiCapability {
  String get label => switch (this) {
    AiCapability.textChat => '普通对话',
    AiCapability.streaming => '流式输出',
    AiCapability.tools => '工具调用',
    AiCapability.multipleTools => '多工具调用',
    AiCapability.multiToolLoop => '多轮工具调用',
    AiCapability.jsonOutput => 'JSON 输出',
    AiCapability.vision => '图片理解',
    AiCapability.fileInput => '文件处理',
    AiCapability.reasoning => '推理能力',
  };
}

/// 能力状态（四态）。
enum AiCapabilityState {
  verified,
  likely,
  unsupported,
  unknown,
}

extension AiCapabilityStateLabel on AiCapabilityState {
  String get label => switch (this) {
    AiCapabilityState.verified => '已验证支持',
    AiCapabilityState.likely => '可能支持',
    AiCapabilityState.unsupported => '明确不支持',
    AiCapabilityState.unknown => '未知',
  };
}

/// 单个能力检测结果。
class AiCapabilityResult {
  const AiCapabilityResult({
    required this.capability,
    required this.state,
    this.reason = '',
    this.checkedAt = 0,
  });

  final AiCapability capability;
  final AiCapabilityState state;
  final String reason;
  final int checkedAt;

  Map<String, Object?> toJson() => {
    'capability': capability.name,
    'state': state.name,
    'reason': reason,
    'checkedAt': checkedAt,
  };

  static AiCapabilityResult? fromJson(dynamic raw) {
    if (raw is! Map) return null;
    final capName = raw['capability'] as String?;
    AiCapability? cap;
    for (final c in AiCapability.values) {
      if (c.name == capName) {
        cap = c;
        break;
      }
    }
    if (cap == null) return null;
    AiCapabilityState st = AiCapabilityState.unknown;
    for (final s in AiCapabilityState.values) {
      if (s.name == raw['state']) {
        st = s;
        break;
      }
    }
    return AiCapabilityResult(
      capability: cap,
      state: st,
      reason: raw['reason'] as String? ?? '',
      checkedAt: (raw['checkedAt'] as num?)?.toInt() ?? 0,
    );
  }
}

/// 某个模型配置的完整能力快照。
///
/// fingerprint 绑定协议/地址/模型/Key，换模型或换地址后旧结果自动失效。
class AiCapabilitySnapshot {
  const AiCapabilitySnapshot({
    required this.configId,
    required this.fingerprint,
    required this.results,
    required this.checkedAt,
  });

  final String configId;
  final String fingerprint;
  final Map<AiCapability, AiCapabilityResult> results;
  final int checkedAt;

  AiCapabilityState stateOf(AiCapability cap) =>
      results[cap]?.state ?? AiCapabilityState.unknown;

  AiCapabilityResult resultOf(AiCapability cap) =>
      results[cap] ??
      AiCapabilityResult(capability: cap, state: AiCapabilityState.unknown);

  Map<String, Object?> toJson() => {
    'configId': configId,
    'fingerprint': fingerprint,
    'results': [
      for (final r in results.values) r.toJson(),
    ],
    'checkedAt': checkedAt,
  };

  static AiCapabilitySnapshot? fromJson(dynamic raw) {
    if (raw is! Map) return null;
    final configId = raw['configId'] as String?;
    if (configId == null) return null;
    final results = <AiCapability, AiCapabilityResult>{};
    final list = raw['results'];
    if (list is List) {
      for (final e in list) {
        final r = AiCapabilityResult.fromJson(e);
        if (r != null) results[r.capability] = r;
      }
    }
    return AiCapabilitySnapshot(
      configId: configId,
      fingerprint: raw['fingerprint'] as String? ?? '',
      results: results,
      checkedAt: (raw['checkedAt'] as num?)?.toInt() ?? 0,
    );
  }
}

/// 配置指纹：协议 + 规范化地址 + 模型 + Key 摘要。
String aiConfigFingerprint(AiConfig config) {
  var base = config.baseUrl.trim();
  while (base.endsWith('/')) {
    base = base.substring(0, base.length - 1);
  }
  return '${config.protocol.name}|$base|${config.model.trim()}|'
      '${_fnv1a(config.apiKey)}';
}

int _fnv1a(String s) {
  var hash = 0x811c9dc5;
  for (final code in utf8.encode(s)) {
    hash ^= code;
    hash = (hash * 0x01000193) & 0x7fffffff;
  }
  return hash;
}

class AiCapabilityStoreState {
  const AiCapabilityStoreState({
    required this.snapshots,
    this.detecting = const <String>{},
  });

  final Map<String, AiCapabilitySnapshot> snapshots;

  /// 正在检测的配置 id。
  final Set<String> detecting;

  AiCapabilityStoreState copyWith({
    Map<String, AiCapabilitySnapshot>? snapshots,
    Set<String>? detecting,
  }) => AiCapabilityStoreState(
    snapshots: snapshots ?? this.snapshots,
    detecting: detecting ?? this.detecting,
  );
}

/// 能力检测状态的 provider（持久化到 SharedPreferences）。
final aiCapabilitiesProvider =
    NotifierProvider<AiCapabilityNotifier, AiCapabilityStoreState>(
      AiCapabilityNotifier.new,
    );

class AiCapabilityNotifier extends Notifier<AiCapabilityStoreState> {
  static const _key = 'ai_capabilities_v1';
  static SharedPreferences? _prefs;

  static Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  @override
  AiCapabilityStoreState build() {
    final raw = _prefs?.getString(_key);
    final snapshots = <String, AiCapabilitySnapshot>{};
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          decoded.forEach((key, value) {
            final snap = AiCapabilitySnapshot.fromJson(value);
            if (snap != null) snapshots[key.toString()] = snap;
          });
        }
      } catch (_) {
        // 损坏数据当作没有检测结果。
      }
    }
    return AiCapabilityStoreState(snapshots: snapshots);
  }

  /// 当前有效的快照（指纹不匹配视为没有）。
  AiCapabilitySnapshot? snapshotOf(AiConfig config) {
    final snap = state.snapshots[config.id];
    if (snap == null) return null;
    if (snap.fingerprint != aiConfigFingerprint(config)) return null;
    return snap;
  }

  AiCapabilityState stateOf(AiConfig config, AiCapability cap) =>
      snapshotOf(config)?.stateOf(cap) ?? AiCapabilityState.unknown;

  bool isDetecting(String configId) => state.detecting.contains(configId);

  /// 运行一次真实探测并存储结果；同一配置正在检测时忽略重复触发。
  Future<void> detect(AiConfig config) async {
    if (state.detecting.contains(config.id)) return;
    setDetecting(config.id, true);
    try {
      final snap = await AiCapabilityDetector(config: config).detect();
      // 配置在检测期间被删除时不再写回孤儿快照。
      final stillExists = ref
          .read(aiConfigProvider)
          .configs
          .any((c) => c.id == config.id);
      if (!stillExists) return;
      await saveSnapshot(snap);
    } catch (_) {
      final now = DateTime.now().millisecondsSinceEpoch;
      final results = {
        for (final cap in AiCapability.values)
          cap: AiCapabilityResult(
            capability: cap,
            state: AiCapabilityState.unknown,
            reason: '检测异常',
            checkedAt: now,
          ),
      };
      await saveSnapshot(
        AiCapabilitySnapshot(
          configId: config.id,
          fingerprint: aiConfigFingerprint(config),
          results: results,
          checkedAt: now,
        ),
      );
    } finally {
      setDetecting(config.id, false);
    }
  }

  Future<void> saveSnapshot(AiCapabilitySnapshot snapshot) async {
    final next = {...state.snapshots, snapshot.configId: snapshot};
    state = state.copyWith(snapshots: next);
    await _persist();
  }

  void setDetecting(String configId, bool detecting) {
    final set = {...state.detecting};
    if (detecting) {
      set.add(configId);
    } else {
      set.remove(configId);
    }
    state = state.copyWith(detecting: set);
  }

  Future<void> removeFor(String configId) async {
    if (!state.snapshots.containsKey(configId)) return;
    final next = {...state.snapshots}..remove(configId);
    state = state.copyWith(snapshots: next);
    await _persist();
  }

  /// 运行时记录：明确不支持（接口拒绝）时更新某一项，success=false 时
  /// 不把「已验证」降级（一次失败不等于不支持）。
  Future<void> recordRuntime(
    AiConfig config,
    AiCapability capability,
    AiCapabilityState state, {
    String reason = '',
  }) async {
    final base =
        snapshotOf(config) ??
        AiCapabilitySnapshot(
          configId: config.id,
          fingerprint: aiConfigFingerprint(config),
          results: const {},
          checkedAt: DateTime.now().millisecondsSinceEpoch,
        );
    final results = {...base.results};
    results[capability] = AiCapabilityResult(
      capability: capability,
      state: state,
      reason: reason,
      checkedAt: DateTime.now().millisecondsSinceEpoch,
    );
    await saveSnapshot(
      AiCapabilitySnapshot(
        configId: config.id,
        fingerprint: base.fingerprint,
        results: results,
        checkedAt: DateTime.now().millisecondsSinceEpoch,
      ),
    );
  }

  Future<void> _persist() async {
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    _prefs = prefs;
    await prefs.setString(
      _key,
      jsonEncode({
        for (final e in state.snapshots.entries) e.key: e.value.toJson(),
      }),
    );
  }
}
