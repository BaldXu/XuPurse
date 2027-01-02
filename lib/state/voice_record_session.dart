/// 语音录音会话：麦克风录音（16k mono PCM16，仅内存）→ 本地 ASR 识别。
///
/// 与界面解耦：底部录音卡片与「更多功能 → 语音记账」页共用这一份会话逻辑。
/// - 录音开始时就并行预加载本地 ASR 模型（isolate 内加载，不阻塞 UI）；
/// - 录音数据只存在内存 BytesBuilder 里，取消/识别完即释放，不写文件、不上传；
/// - 支持暂停 / 继续 / 取消 / 重新录音；页面销毁时统一释放麦克风与引擎。
library;

import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';

import '../domain/asr/asr_engine_factory.dart';
import 'asr_provider.dart';

enum VoiceRecordPhase { idle, recording, paused, recognizing, textReady, error }

class VoiceRecordSession extends ChangeNotifier {
  VoiceRecordSession({
    required Future<AsrActiveModel?> Function() resolveActiveModel,
  }) : _resolveActiveModel = resolveActiveModel;

  final Future<AsrActiveModel?> Function() _resolveActiveModel;

  final AudioRecorder _recorder = AudioRecorder();
  StreamSubscription<Uint8List>? _pcmSub;
  StreamSubscription<RecordState>? _stateSub;
  final BytesBuilder _pcm = BytesBuilder(copy: false);
  Timer? _timer;

  AsrEngine? _engine;
  String? _engineKey;
  Future<AsrEngine?>? _engineFuture;
  Object? _engineError;
  AsrActiveModel? _active;

  VoiceRecordPhase _phase = VoiceRecordPhase.idle;
  int _seconds = 0;
  int _decodeMs = 0;
  String _transcript = '';
  String? _errorMessage;
  bool _disposed = false;
  bool _finishing = false;

  /// 自己主动 stop/cancel 产生的 stop 事件不算「系统打断」。
  bool _selfStopping = false;

  VoiceRecordPhase get phase => _phase;
  int get seconds => _seconds;
  int get decodeMs => _decodeMs;
  String get transcript => _transcript;
  String? get errorMessage => _errorMessage;

  /// 麦克风权限是否已经被永久拒绝（提示用户去系统设置）。
  bool permanentlyDenied = false;

  /// 是否是「本地语音模型不可用」导致的错误（提示用户去语音记账设置）。
  bool suggestModelSettings = false;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  static Float32List pcm16ToFloat32(Uint8List bytes) {
    final count = bytes.length ~/ 2;
    final out = Float32List(count);
    final data = ByteData.sublistView(bytes);
    for (var i = 0; i < count; i++) {
      out[i] = data.getInt16(i * 2, Endian.little) / 32768.0;
    }
    return out;
  }

  Future<AsrEngine> _ensureEngine(AsrActiveModel active) async {
    final key = '${active.spec.id}|${active.language.code}';
    final existing = _engine;
    if (existing != null && _engineKey == key) return existing;
    if (existing != null) {
      await existing.dispose();
      _engine = null;
      _engineKey = null;
    }
    final engine = createAsrEngine();
    try {
      await engine.load(
        modelPath: active.paths.modelPath,
        tokensPath: active.paths.tokensPath,
        language: active.language,
      );
    } catch (_) {
      await engine.dispose();
      rethrow;
    }
    _engine = engine;
    _engineKey = key;
    return engine;
  }

  /// 开始录音。权限 / 模型不可用时进入 error 状态并返回 false。
  Future<bool> start() async {
    if (_phase == VoiceRecordPhase.recording ||
        _phase == VoiceRecordPhase.paused ||
        _phase == VoiceRecordPhase.recognizing) {
      return false;
    }
    _selfStopping = false;
    _errorMessage = null;
    _transcript = '';
    _decodeMs = 0;
    _seconds = 0;
    permanentlyDenied = false;
    suggestModelSettings = false;
    _pcm.clear();
    _phase = VoiceRecordPhase.idle;
    _notify();

    try {
      final status = await Permission.microphone.request();
      if (!status.isGranted) {
        permanentlyDenied = status.isPermanentlyDenied;
        _errorMessage = status.isPermanentlyDenied
            ? '麦克风权限被拒绝：请到系统设置里开启 XuPurse 的麦克风权限'
            : '没有麦克风权限，无法录音';
        _phase = VoiceRecordPhase.error;
        _notify();
        return false;
      }
      final active = await _resolveActiveModel();
      if (active == null) {
        _errorMessage = '还没有可用的本地语音模型，请先在「语音记账设置」里下载并安装';
        suggestModelSettings = true;
        _phase = VoiceRecordPhase.error;
        _notify();
        return false;
      }
      _active = active;
      // 提前预加载模型：录音期间在后台 isolate 里加载，结束时尽量已就绪。
      _engineError = null;
      _engineFuture = _ensureEngine(active).then<AsrEngine?>(
        (e) => e,
        onError: (Object e) {
          _engineError = e;
          return null;
        },
      );

      final stream = await _recorder.startStream(
        const RecordConfig(
          encoder: AudioEncoder.pcm16bits,
          sampleRate: 16000,
          numChannels: 1,
          autoGain: true,
          echoCancel: true,
          noiseSuppress: true,
        ),
      );
      await _pcmSub?.cancel();
      _pcmSub = stream.listen((chunk) => _pcm.add(chunk), onError: (_) {});
      // 跟随录音器的真实状态（系统来电 / 其他音频抢占时插件会发 pause/record），
      // 避免打断后 UI 与计时还误以为在录音。
      _stateSub ??= _recorder.onStateChanged().listen(
        _onRecorderState,
        onError: (_) {},
      );
      if (_disposed) {
        await _recorder.cancel();
        return false;
      }
      _timer?.cancel();
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (_disposed) return;
        if (_phase == VoiceRecordPhase.recording) {
          _seconds++;
          _notify();
        }
      });
      _phase = VoiceRecordPhase.recording;
      _notify();
      return true;
    } catch (e) {
      _errorMessage = '无法开始录音：$e';
      _phase = VoiceRecordPhase.error;
      _notify();
      return false;
    }
  }

  void _onRecorderState(RecordState state) {
    if (_disposed) return;
    if (state == RecordState.pause && _phase == VoiceRecordPhase.recording) {
      _phase = VoiceRecordPhase.paused;
      _notify();
    } else if (state == RecordState.record &&
        _phase == VoiceRecordPhase.paused) {
      _phase = VoiceRecordPhase.recording;
      _notify();
    } else if (state == RecordState.stop &&
        !_selfStopping &&
        (_phase == VoiceRecordPhase.recording ||
            _phase == VoiceRecordPhase.paused)) {
      unawaited(_handleInterruption());
    }
  }

  /// 录音被系统打断（来电 / 其它应用抢占麦克风）时，退出录音并提示重录。
  Future<void> _handleInterruption() async {
    if (_disposed) return;
    _timer?.cancel();
    _timer = null;
    await _pcmSub?.cancel();
    _pcmSub = null;
    _pcm.clear();
    _transcript = '';
    _seconds = 0;
    _errorMessage = '录音被系统中断（来电或其他应用占用麦克风），请重新录音';
    _phase = VoiceRecordPhase.error;
    _notify();
  }

  Future<void> pause() async {
    if (_phase != VoiceRecordPhase.recording) return;
    try {
      await _recorder.pause();
      _phase = VoiceRecordPhase.paused;
      _notify();
    } catch (e) {
      _errorMessage = '暂停失败：$e';
      _notify();
    }
  }

  Future<void> resume() async {
    if (_phase != VoiceRecordPhase.paused) return;
    try {
      await _recorder.resume();
      _phase = VoiceRecordPhase.recording;
      _notify();
    } catch (e) {
      _errorMessage = '继续录音失败：$e';
      _notify();
    }
  }

  /// 取消录音并清空：不识别、不保存。
  Future<void> cancel() async {
    _timer?.cancel();
    _timer = null;
    _selfStopping = true;
    try {
      await _recorder.cancel();
    } catch (_) {}
    await _pcmSub?.cancel();
    _pcmSub = null;
    _pcm.clear();
    _transcript = '';
    _seconds = 0;
    _decodeMs = 0;
    _errorMessage = null;
    permanentlyDenied = false;
    suggestModelSettings = false;
    _phase = VoiceRecordPhase.idle;
    _notify();
  }

  /// 重新录音（丢弃上一次的识别文本）。
  Future<bool> restart() async {
    await cancel();
    return start();
  }

  /// App 切到后台：停止录音并释放麦克风（不再后台偷偷录），保留错误态让用户重录。
  Future<void> abortForBackground() async {
    if (_phase != VoiceRecordPhase.recording &&
        _phase != VoiceRecordPhase.paused) {
      return;
    }
    _timer?.cancel();
    _timer = null;
    _selfStopping = true;
    try {
      await _recorder.cancel();
    } catch (_) {}
    await _pcmSub?.cancel();
    _pcmSub = null;
    _pcm.clear();
    _transcript = '';
    _seconds = 0;
    _errorMessage = '已切到后台，录音已取消，请重新录制';
    _phase = VoiceRecordPhase.error;
    _notify();
  }

  /// 停止录音并做本地 ASR。成功返回文本并进入 textReady；失败进入 error。
  Future<String?> finishAndRecognize() async {
    if (_finishing) return null;
    if (_phase != VoiceRecordPhase.recording &&
        _phase != VoiceRecordPhase.paused) {
      return null;
    }
    _finishing = true;
    _timer?.cancel();
    _timer = null;
    _selfStopping = true;
    _phase = VoiceRecordPhase.recognizing;
    _notify();
    try {
      try {
        await _recorder.stop();
      } catch (_) {
        // 停止失败继续用已收到的 PCM 尝试识别。
      }
      await _pcmSub?.cancel();
      _pcmSub = null;
      final bytes = _pcm.takeBytes();
      if (bytes.length < 3200) {
        _errorMessage = '录音太短了，请说完再点「完成」';
        _phase = VoiceRecordPhase.error;
        _notify();
        return null;
      }
      final active = _active ?? await _resolveActiveModel();
      if (active == null) {
        _errorMessage = '语音模型不可用，请先到「语音记账设置」检查模型状态';
        suggestModelSettings = true;
        _phase = VoiceRecordPhase.error;
        _notify();
        return null;
      }
      final samples = pcm16ToFloat32(bytes);
      AsrEngine? engine;
      final future = _engineFuture;
      if (future != null) engine = await future;
      engine ??= await _ensureEngine(active);
      final result = await engine.transcribe(samples);
      final text = result.text.trim();
      _decodeMs = result.decodeMs;
      if (text.isEmpty) {
        _errorMessage = '没有识别到文字，请换一段话重试';
        _phase = VoiceRecordPhase.error;
        _notify();
        return null;
      }
      _transcript = text;
      _phase = VoiceRecordPhase.textReady;
      _notify();
      return text;
    } on AsrEngineException catch (e) {
      _errorMessage = '本地识别失败：${e.message}';
      _phase = VoiceRecordPhase.error;
      _notify();
      return null;
    } catch (e) {
      final err = _engineError;
      _errorMessage = '本地识别失败：${err ?? e}';
      _phase = VoiceRecordPhase.error;
      _notify();
      return null;
    } finally {
      _finishing = false;
    }
  }

  /// 清空回初始状态（保留已加载的模型避免下次重新加载）。
  void reset() {
    _transcript = '';
    _decodeMs = 0;
    _seconds = 0;
    _errorMessage = null;
    permanentlyDenied = false;
    _phase = VoiceRecordPhase.idle;
    _notify();
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    _timer = null;
    _pcmSub?.cancel();
    _pcmSub = null;
    _stateSub?.cancel();
    _stateSub = null;
    _pcm.clear();
    unawaited(_recorder.dispose());
    final engine = _engine;
    _engine = null;
    if (engine != null) unawaited(engine.dispose());
    super.dispose();
  }
}
