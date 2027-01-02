/// 创建平台对应的本地 ASR 引擎实例。
library;

export 'asr_engine_stub.dart'
    if (dart.library.io) 'asr_engine_io.dart'
    show createAsrEngine, kAsrPlatformSupported;
export 'asr_engine.dart';
