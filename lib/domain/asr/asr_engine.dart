/// 本地语音识别引擎接口（平台无关部分）。
///
/// 实现：SenseVoiceSmall + sherpa-onnx（见 `asr_engine_io.dart`）。
/// 语音识别完全在本机进行：不联网、不上传音频。
library;

import 'dart:typed_data';

import 'asr_models.dart';

/// 一次识别的结果。
class AsrRecognizeResult {
  const AsrRecognizeResult({
    required this.text,
    required this.lang,
    required this.decodeMs,
  });

  /// 识别文本（可能为空字符串）。
  final String text;

  /// 模型/框架返回的语言标记（如 zh / yue / en）。
  final String lang;

  /// 本次解码耗时（毫秒），用于技术验证与状态展示。
  final int decodeMs;
}

/// 引擎异常（模型初始化失败、解码失败、平台不支持等）。
class AsrEngineException implements Exception {
  const AsrEngineException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// 本地识别引擎：一次只服务一个模型实例；调用方负责 [dispose]。
abstract class AsrEngine {
  /// 是否当前平台支持（Web 为 false）。
  bool get supported;

  /// 加载模型。重复调用会先释放旧模型。
  Future<void> load({
    required String modelPath,
    required String tokensPath,
    required AsrLanguage language,
    int numThreads = 2,
  });

  /// 对 16kHz 单声道 float32 采样（[-1, 1]）做一次离线识别。
  Future<AsrRecognizeResult> transcribe(
    Float32List samples, {
    int sampleRate = 16000,
  });

  /// 释放原生资源；调用后可再次 [load]。
  Future<void> dispose();
}
