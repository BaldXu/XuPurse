/// 本地 ASR 引擎（Web / 不支持 io 的平台空实现）。
library;

import 'dart:typed_data';

import 'asr_engine.dart';
import 'asr_models.dart';

const bool kAsrPlatformSupported = false;

AsrEngine createAsrEngine() => _UnsupportedAsrEngine();

class _UnsupportedAsrEngine implements AsrEngine {
  @override
  bool get supported => false;

  @override
  Future<void> load({
    required String modelPath,
    required String tokensPath,
    required AsrLanguage language,
    int numThreads = 2,
  }) async {
    throw const AsrEngineException('当前平台不支持本地语音识别');
  }

  @override
  Future<AsrRecognizeResult> transcribe(
    Float32List samples, {
    int sampleRate = 16000,
  }) async {
    throw const AsrEngineException('当前平台不支持本地语音识别');
  }

  @override
  Future<void> dispose() async {}
}
