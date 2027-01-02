/// ASR 模型本地存储（条件导入：io 平台走文件，Web 走空实现）。
library;

export 'asr_store_stub.dart' if (dart.library.io) 'asr_store_io.dart';
export 'asr_store_types.dart';
