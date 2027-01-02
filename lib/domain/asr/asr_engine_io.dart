/// 本地 ASR 引擎：SenseVoiceSmall + sherpa-onnx（后台 isolate，不卡 UI）。
///
/// 模型加载与解码都放在同一个常驻 isolate 里；音频采样通过 TransferableTypedData
/// 传入，原始音频不落盘、不联网。
library;

import 'dart:async';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:sherpa_onnx/sherpa_onnx.dart' as sherpa;

import 'asr_engine.dart';
import 'asr_models.dart';

const bool kAsrPlatformSupported = true;

AsrEngine createAsrEngine() => _IsolateAsrEngine();

/// 常驻识别 isolate 的入口（顶层函数，可被 Isolate.spawn 调用）。
void _asrWorkerEntry(SendPort replyPort) {
  final commandPort = ReceivePort();
  replyPort.send(commandPort.sendPort);
  sherpa.OfflineRecognizer? recognizer;

  commandPort.listen((message) {
    if (message is! Map) return;
    final id = message['id'];
    final cmd = message['cmd'];
    void reply(Map<String, Object?> data) {
      replyPort.send({'id': id, ...data});
    }

    try {
      switch (cmd) {
        case 'init':
          // 每个 isolate 有自己的 FFI binding 状态，必须在本 isolate 初始化一次。
          sherpa.initBindings();
          recognizer?.free();
          recognizer = null;
          final config = sherpa.OfflineRecognizerConfig(
            feat: const sherpa.FeatureConfig(sampleRate: 16000, featureDim: 80),
            model: sherpa.OfflineModelConfig(
              senseVoice: sherpa.OfflineSenseVoiceModelConfig(
                model: message['modelPath'] as String,
                language: message['language'] as String,
                useInverseTextNormalization: true,
              ),
              tokens: message['tokensPath'] as String,
              numThreads: message['numThreads'] as int? ?? 2,
              debug: false,
              provider: 'cpu',
            ),
          );
          final sw = Stopwatch()..start();
          recognizer = sherpa.OfflineRecognizer(config);
          sw.stop();
          reply({'ok': true, 'loadMs': sw.elapsedMilliseconds});
        case 'decode':
          final rec = recognizer;
          if (rec == null) {
            throw const AsrEngineException('语音模型尚未加载');
          }
          final data = message['samples'] as TransferableTypedData;
          final samples = data.materialize().asFloat32List();
          final sampleRate = message['sampleRate'] as int? ?? 16000;
          final sw = Stopwatch()..start();
          final stream = rec.createStream();
          try {
            stream.acceptWaveform(samples: samples, sampleRate: sampleRate);
            rec.decode(stream);
            final r = rec.getResult(stream);
            sw.stop();
            reply({
              'ok': true,
              'text': r.text,
              'lang': r.lang,
              'decodeMs': sw.elapsedMilliseconds,
            });
          } finally {
            stream.free();
          }
        case 'dispose':
          recognizer?.free();
          recognizer = null;
          reply({'ok': true});
        default:
          throw AsrEngineException('未知指令：$cmd');
      }
    } catch (e) {
      reply({'ok': false, 'error': e.toString()});
    }
  });
}

class _IsolateAsrEngine implements AsrEngine {
  Isolate? _isolate;
  ReceivePort? _replyPort;
  ReceivePort? _errorPort;
  List<StreamSubscription<dynamic>> _exitSubs = const [];
  StreamSubscription<dynamic>? _replySub;
  SendPort? _commandPort;
  final Map<int, Completer<Map<String, Object?>>> _pending = {};
  int _nextId = 1;
  bool _disposed = false;

  @override
  bool get supported => true;

  Future<SendPort> _ensureStarted() async {
    final existing = _commandPort;
    if (existing != null) return existing;
    if (_disposed) throw const AsrEngineException('语音识别引擎已释放');
    final replyPort = ReceivePort();
    _replyPort = replyPort;
    final ready = Completer<SendPort>();
    _replySub = replyPort.listen((msg) {
      if (msg is SendPort) {
        if (!ready.isCompleted) ready.complete(msg);
        return;
      }
      if (msg is! Map) return;
      final id = msg['id'];
      if (id is! int) return;
      final completer = _pending.remove(id);
      if (completer == null || completer.isCompleted) return;
      if (msg['ok'] == true) {
        completer.complete(Map<String, Object?>.from(msg));
      } else {
        completer.completeError(
          AsrEngineException(msg['error']?.toString() ?? '本地识别失败'),
        );
      }
    });
    final errorPort = ReceivePort();
    final exitPort = ReceivePort();
    _errorPort = errorPort;
    _exitSubs = [
      errorPort.listen((msg) {
        final text = msg is List && msg.isNotEmpty ? '${msg.first}' : '$msg';
        _failAll(AsrEngineException('语音识别进程异常：$text'));
      }),
      exitPort.listen((_) {
        _failAll(const AsrEngineException('语音识别进程已退出'));
      }),
    ];
    try {
      _isolate = await Isolate.spawn(
        _asrWorkerEntry,
        replyPort.sendPort,
        onError: errorPort.sendPort,
        onExit: exitPort.sendPort,
      );
      final port = await ready.future.timeout(const Duration(seconds: 20));
      _commandPort = port;
      return port;
    } catch (e) {
      await dispose();
      throw AsrEngineException('启动本地识别引擎失败：$e');
    }
  }

  Future<Map<String, Object?>> _call(Map<String, Object?> cmd) async {
    final port = await _ensureStarted();
    final id = _nextId++;
    final completer = Completer<Map<String, Object?>>();
    _pending[id] = completer;
    port.send({...cmd, 'id': id});
    return completer.future;
  }

  void _failAll(Object error) {
    final pending = List.of(_pending.values);
    _pending.clear();
    for (final c in pending) {
      if (!c.isCompleted) c.completeError(error);
    }
  }

  @override
  Future<void> load({
    required String modelPath,
    required String tokensPath,
    required AsrLanguage language,
    int numThreads = 2,
  }) async {
    try {
      await _call({
        'cmd': 'init',
        'modelPath': modelPath,
        'tokensPath': tokensPath,
        'language': language.code,
        'numThreads': numThreads,
      });
    } on AsrEngineException catch (e) {
      throw AsrEngineException('加载语音模型失败：${e.message}');
    }
  }

  @override
  Future<AsrRecognizeResult> transcribe(
    Float32List samples, {
    int sampleRate = 16000,
  }) async {
    final payload = TransferableTypedData.fromList([samples]);
    final res = await _call({
      'cmd': 'decode',
      'samples': payload,
      'sampleRate': sampleRate,
    });
    return AsrRecognizeResult(
      text: (res['text'] as String? ?? '').trim(),
      lang: res['lang'] as String? ?? '',
      decodeMs: (res['decodeMs'] as num?)?.toInt() ?? 0,
    );
  }

  @override
  Future<void> dispose() async {
    if (_disposed && _isolate == null) return;
    final port = _commandPort;
    if (port != null) {
      try {
        final id = _nextId++;
        final c = Completer<Map<String, Object?>>();
        _pending[id] = c;
        port.send({'cmd': 'dispose', 'id': id});
        await c.future.timeout(
          const Duration(seconds: 5),
          onTimeout: () => const <String, Object?>{},
        );
      } catch (_) {
        // 忽略释放异常
      }
    }
    _disposed = true;
    _commandPort = null;
    final sub = _replySub;
    _replySub = null;
    await sub?.cancel();
    for (final s in _exitSubs) {
      await s.cancel();
    }
    _exitSubs = const [];
    _errorPort?.close();
    _errorPort = null;
    _replyPort?.close();
    _replyPort = null;
    _isolate?.kill(priority: Isolate.immediate);
    _isolate = null;
    _failAll(const AsrEngineException('语音识别引擎已释放'));
  }
}
