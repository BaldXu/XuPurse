/// 本地语音识别（ASR）状态层：模型安装 / 下载 / 校验 / 删除 / 切换 + 主要输入语言。
///
/// 模型状态以文件系统为准（manifest + 文件大小）；SHA-256 校验与推理引擎
/// 可用性自检在下载安装时、以及用户点「校验」时执行。下载/删除/切换都不会
/// 影响 AI 助手、手动记账等其它功能。
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/asr/asr_engine_factory.dart';
import '../domain/asr/asr_models.dart';
import '../domain/asr/asr_store.dart';

const String _keyLanguage = 'asr_language';
const String _keyCurrent = 'asr_current_model';

/// 模型在 UI 上的阶段。
enum AsrModelPhase {
  notInstalled,
  downloading,
  paused,
  verifying,
  installing,
  installed,
  damaged,
  failed,
}

/// 单个模型的安装状态。
class AsrModelStatus {
  const AsrModelStatus({
    required this.phase,
    this.received = 0,
    this.total = 0,
    this.error,
    this.detail = '',
  });

  final AsrModelPhase phase;
  final int received;
  final int total;
  final String? error;
  final String detail;

  bool get busy =>
      phase == AsrModelPhase.downloading ||
      phase == AsrModelPhase.verifying ||
      phase == AsrModelPhase.installing;

  bool get installed => phase == AsrModelPhase.installed;

  double get progress => total <= 0 ? 0 : (received / total).clamp(0.0, 1.0);
}

class AsrState {
  const AsrState({
    this.loaded = false,
    this.models = const {},
    this.currentModelId,
    this.language = AsrLanguage.auto,
  });

  /// 首次文件系统扫描是否完成。
  final bool loaded;

  final Map<String, AsrModelStatus> models;
  final String? currentModelId;
  final AsrLanguage language;

  AsrModelStatus statusOf(AsrModelSpec spec) =>
      models[spec.id] ??
      const AsrModelStatus(phase: AsrModelPhase.notInstalled);

  AsrModelSpec? get currentModel => asrModelById(currentModelId);

  static const Object _unset = Object();

  AsrState copyWith({
    bool? loaded,
    Map<String, AsrModelStatus>? models,
    Object? currentModelId = _unset,
    AsrLanguage? language,
  }) => AsrState(
    loaded: loaded ?? this.loaded,
    models: models ?? this.models,
    currentModelId: identical(currentModelId, _unset)
        ? this.currentModelId
        : currentModelId as String?,
    language: language ?? this.language,
  );
}

/// 当前选中的可用模型（路径 + 语言），供语音识别流程使用。
class AsrActiveModel {
  const AsrActiveModel({
    required this.spec,
    required this.paths,
    required this.language,
  });

  final AsrModelSpec spec;
  final AsrModelPaths paths;
  final AsrLanguage language;
}

final asrProvider = NotifierProvider<AsrController, AsrState>(
  AsrController.new,
);

class AsrController extends Notifier<AsrState> {
  static SharedPreferences? _prefsCache;

  static Future<void> init() async {
    _prefsCache = await SharedPreferences.getInstance();
  }

  static Future<SharedPreferences> _prefs() async {
    return _prefsCache ??= await SharedPreferences.getInstance();
  }

  final AsrModelStore _store = const AsrModelStore();
  final Set<String> _cancelIds = {};
  final Set<String> _pauseIds = {};

  @override
  AsrState build() {
    final prefs = _prefsCache;
    return AsrState(
      currentModelId: prefs?.getString(_keyCurrent),
      language: AsrLanguage.fromName(prefs?.getString(_keyLanguage)),
    );
  }

  void _setStatus(String id, AsrModelStatus status) {
    state = state.copyWith(models: {...state.models, id: status});
  }

  Future<void> _persistCurrent(String? id) async {
    final prefs = await _prefs();
    if (id == null || id.isEmpty) {
      await prefs.remove(_keyCurrent);
    } else {
      await prefs.setString(_keyCurrent, id);
    }
  }

  /// 扫描文件系统刷新各模型状态（进语音设置页 / 语音记账页时调用）。
  Future<void> refresh() async {
    final next = <String, AsrModelStatus>{};
    for (final spec in kAsrModels) {
      final cur = state.models[spec.id];
      // busy 保留进行中状态；paused 也保留（同会话内暂停的进度展示），
      // 重启后从文件重新扫描，仍是「未安装」但 .part 会继续用于续传。
      if (cur != null && (cur.busy || cur.phase == AsrModelPhase.paused)) {
        next[spec.id] = cur;
        continue;
      }
      try {
        final health = await _store.inspect(spec);
        next[spec.id] = switch (health.status) {
          AsrHealthStatus.installed => const AsrModelStatus(
            phase: AsrModelPhase.installed,
          ),
          AsrHealthStatus.damaged => AsrModelStatus(
            phase: AsrModelPhase.damaged,
            detail: health.detail,
          ),
          AsrHealthStatus.notInstalled => const AsrModelStatus(
            phase: AsrModelPhase.notInstalled,
          ),
        };
      } catch (e) {
        next[spec.id] = AsrModelStatus(
          phase: AsrModelPhase.failed,
          error: '检查模型失败：$e',
        );
      }
    }
    var current = state.currentModelId;
    if (current != null && next[current]?.installed != true) {
      // 当前指向的模型缺失/损坏：清掉选择，语音记账会提示重新下载。
      current = null;
      await _persistCurrent(null);
    }
    state = state.copyWith(loaded: true, models: next, currentModelId: current);
  }

  /// 下载 → SHA-256 校验 → 推理引擎初始化自检 → 安装。
  Future<void> download(AsrModelSpec spec) async {
    final cur = state.statusOf(spec);
    if (cur.busy) return;
    _cancelIds.remove(spec.id);
    _pauseIds.remove(spec.id);
    final total = spec.downloadBytes;
    var initial = 0;
    try {
      initial = await _store.partialBytes(spec);
    } catch (_) {}
    _setStatus(
      spec.id,
      AsrModelStatus(
        phase: AsrModelPhase.downloading,
        received: initial.clamp(0, total > 0 ? total : initial),
        total: total,
      ),
    );
    var lastBytes = -1;
    var lastAt = 0;
    try {
      await _store.download(
        spec,
        onPhase: (phase) {
          if (phase == kAsrPhaseVerifying) {
            _setStatus(
              spec.id,
              AsrModelStatus(
                phase: AsrModelPhase.verifying,
                received: total,
                total: total,
              ),
            );
          } else if (phase == kAsrPhaseDownloading) {
            _setStatus(
              spec.id,
              AsrModelStatus(phase: AsrModelPhase.downloading, total: total),
            );
          }
        },
        isCancelled: () =>
            _cancelIds.contains(spec.id) || _pauseIds.contains(spec.id),
        onProgress: (received, t) {
          final now = DateTime.now().millisecondsSinceEpoch;
          final finished = received >= t && t > 0;
          // 进度刷新节流：每 512KB 或每 250ms 一次，避免 setState 风暴。
          if (!finished &&
              lastBytes >= 0 &&
              received - lastBytes < 512 * 1024 &&
              now - lastAt < 250) {
            return;
          }
          lastBytes = received;
          lastAt = now;
          _setStatus(
            spec.id,
            AsrModelStatus(
              phase: AsrModelPhase.downloading,
              received: received,
              total: t,
            ),
          );
        },
      );

      // 推理引擎初始化自检：确保下载的模型能真正加载（不通过就当安装失败）。
      _setStatus(
        spec.id,
        AsrModelStatus(
          phase: AsrModelPhase.installing,
          received: total,
          total: total,
        ),
      );
      final paths = await _store.pathsOf(spec);
      final engine = createAsrEngine();
      try {
        await engine.load(
          modelPath: paths.modelPath,
          tokensPath: paths.tokensPath,
          language: state.language,
        );
      } finally {
        await engine.dispose();
      }

      _setStatus(spec.id, const AsrModelStatus(phase: AsrModelPhase.installed));
      if (state.currentModelId == null) {
        await _persistCurrent(spec.id);
        state = state.copyWith(currentModelId: spec.id);
      }
    } on AsrDownloadCancelled {
      if (_cancelIds.remove(spec.id)) {
        _pauseIds.remove(spec.id);
        try {
          await _store.discardPartial(spec);
        } catch (_) {}
        _setStatus(
          spec.id,
          AsrModelStatus(phase: AsrModelPhase.notInstalled, total: total),
        );
      } else if (_pauseIds.remove(spec.id)) {
        var received = 0;
        try {
          received = await _store.partialBytes(spec);
        } catch (_) {}
        _setStatus(
          spec.id,
          AsrModelStatus(
            phase: AsrModelPhase.paused,
            received: received,
            total: total,
          ),
        );
      } else {
        _setStatus(
          spec.id,
          AsrModelStatus(phase: AsrModelPhase.notInstalled, total: total),
        );
      }
    } on AsrEngineException catch (e) {
      // 模型无法初始化：清掉坏文件，避免被当成已安装。
      try {
        await _store.delete(spec);
      } catch (_) {}
      _setStatus(
        spec.id,
        AsrModelStatus(
          phase: AsrModelPhase.failed,
          error: '模型初始化失败：${e.message}',
        ),
      );
    } on AsrStoreException catch (e) {
      _setStatus(
        spec.id,
        AsrModelStatus(phase: AsrModelPhase.failed, error: e.message),
      );
    } catch (e) {
      _setStatus(
        spec.id,
        AsrModelStatus(phase: AsrModelPhase.failed, error: '下载失败：$e'),
      );
    }
  }

  /// 暂停下载：保留 .part，稍后再点「继续下载」会按 Range 断点续传。
  void pauseDownload(AsrModelSpec spec) {
    final phase = state.statusOf(spec).phase;
    if (phase != AsrModelPhase.downloading) return;
    _pauseIds.add(spec.id);
  }

  /// 取消下载：停止请求并丢弃 .part（已完整下载的文件保留）。
  void cancelDownload(AsrModelSpec spec) {
    final cur = state.statusOf(spec);
    _pauseIds.remove(spec.id);
    if (cur.phase == AsrModelPhase.paused) {
      _cancelIds.remove(spec.id);
      _setStatus(
        spec.id,
        AsrModelStatus(
          phase: AsrModelPhase.notInstalled,
          total: spec.downloadBytes,
        ),
      );
      unawaited(_discardPartial(spec));
      return;
    }
    _cancelIds.add(spec.id);
  }

  Future<void> _discardPartial(AsrModelSpec spec) async {
    try {
      await _store.discardPartial(spec);
    } catch (_) {}
  }

  /// 完整校验（SHA-256）。返回错误文案，通过返回 null。
  Future<String?> verifyModel(AsrModelSpec spec) async {
    try {
      final bad = await _store.verifyHashes(spec);
      if (bad == null) {
        _setStatus(
          spec.id,
          const AsrModelStatus(phase: AsrModelPhase.installed),
        );
        return null;
      }
      _setStatus(
        spec.id,
        AsrModelStatus(phase: AsrModelPhase.damaged, detail: bad),
      );
      if (state.currentModelId == spec.id) {
        await _persistCurrent(null);
        state = state.copyWith(currentModelId: null);
      }
      return bad;
    } catch (e) {
      return '校验失败：$e';
    }
  }

  /// 删除模型（调用方负责当前模型删除前的确认）。
  Future<String?> deleteModel(AsrModelSpec spec) async {
    _cancelIds.add(spec.id);
    _pauseIds.remove(spec.id);
    try {
      await _store.delete(spec);
    } catch (e) {
      _cancelIds.remove(spec.id);
      return '删除失败：$e';
    }
    _cancelIds.remove(spec.id);
    _setStatus(
      spec.id,
      const AsrModelStatus(phase: AsrModelPhase.notInstalled),
    );
    if (state.currentModelId == spec.id) {
      await _persistCurrent(null);
      state = state.copyWith(currentModelId: null);
    }
    return null;
  }

  /// 切换当前模型。先做一次引擎加载自检；失败不改当前选择（保留原模型可用）。
  Future<String?> selectModel(AsrModelSpec spec) async {
    final status = state.statusOf(spec);
    if (!status.installed) return '模型尚未安装或已损坏，请先下载 / 校验';
    if (state.currentModelId == spec.id) return null;
    final paths = await _store.pathsOf(spec);
    final engine = createAsrEngine();
    try {
      await engine.load(
        modelPath: paths.modelPath,
        tokensPath: paths.tokensPath,
        language: state.language,
      );
    } on AsrEngineException catch (e) {
      return '切换失败：${e.message}（已保留原模型）';
    } catch (e) {
      return '切换失败：$e（已保留原模型）';
    } finally {
      await engine.dispose();
    }
    await _persistCurrent(spec.id);
    state = state.copyWith(currentModelId: spec.id);
    return null;
  }

  /// 主要输入语言：只改推理参数，不需要重新下载模型。
  Future<void> setLanguage(AsrLanguage language) async {
    if (state.language == language) return;
    state = state.copyWith(language: language);
    final prefs = await _prefs();
    await prefs.setString(_keyLanguage, language.name);
  }

  /// 当前选中的可用模型（未安装/已损坏/未选择时返回 null）。
  Future<AsrActiveModel?> activeModel() async {
    final spec = asrModelById(state.currentModelId);
    if (spec == null) return null;
    if (!state.statusOf(spec).installed) return null;
    final paths = await _store.pathsOf(spec);
    return AsrActiveModel(spec: spec, paths: paths, language: state.language);
  }
}
