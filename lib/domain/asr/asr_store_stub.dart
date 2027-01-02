/// ASR 模型本地存储（Web / 非 io 平台空实现）。
library;

import 'asr_models.dart';
import 'asr_store_types.dart';

class AsrModelStore {
  const AsrModelStore();

  Future<AsrModelPaths> pathsOf(AsrModelSpec spec) async =>
      const AsrModelPaths(modelPath: '', tokensPath: '');

  Future<AsrModelManifest?> readManifest(AsrModelSpec spec) async => null;

  Future<AsrHealth> inspect(AsrModelSpec spec) async => AsrHealth.notInstalled;

  Future<String?> verifyHashes(AsrModelSpec spec) async => '当前平台不支持本地语音识别';

  Future<void> delete(AsrModelSpec spec) async {}

  Future<int> partialBytes(AsrModelSpec spec) async => 0;

  Future<void> discardPartial(AsrModelSpec spec) async {}

  Future<void> download(
    AsrModelSpec spec, {
    required AsrProgressCallback onProgress,
    required bool Function() isCancelled,
    required AsrPhaseCallback onPhase,
  }) async {
    throw const AsrStoreException('当前平台不支持本地语音识别');
  }
}
