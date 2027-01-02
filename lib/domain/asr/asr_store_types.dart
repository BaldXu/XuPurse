/// ASR 模型本地存储的公共类型（不依赖 dart:io，Web 端也可引用）。
library;

/// 模型安装后的两个文件路径（绝对路径）。
class AsrModelPaths {
  const AsrModelPaths({required this.modelPath, required this.tokensPath});

  final String modelPath;
  final String tokensPath;
}

/// 已安装模型的清单（manifest.json）。
class AsrModelManifest {
  const AsrModelManifest({
    required this.id,
    required this.precision,
    required this.version,
    required this.modelSha256,
    required this.tokensSha256,
    required this.installedAt,
  });

  final String id;
  final String precision;
  final String version;
  final String modelSha256;
  final String tokensSha256;
  final int installedAt;

  Map<String, Object?> toJson() => {
    'id': id,
    'precision': precision,
    'version': version,
    'modelSha256': modelSha256,
    'tokensSha256': tokensSha256,
    'installedAt': installedAt,
  };

  static AsrModelManifest? fromJson(dynamic raw) {
    if (raw is! Map) return null;
    final id = raw['id']?.toString() ?? '';
    if (id.isEmpty) return null;
    return AsrModelManifest(
      id: id,
      precision: raw['precision']?.toString() ?? '',
      version: raw['version']?.toString() ?? '',
      modelSha256: raw['modelSha256']?.toString() ?? '',
      tokensSha256: raw['tokensSha256']?.toString() ?? '',
      installedAt: (raw['installedAt'] as num?)?.toInt() ?? 0,
    );
  }
}

/// 模型当前健康状态。
enum AsrHealthStatus { notInstalled, installed, damaged }

class AsrHealth {
  const AsrHealth(this.status, [this.detail = '']);

  final AsrHealthStatus status;
  final String detail;

  bool get installed => status == AsrHealthStatus.installed;

  static const AsrHealth notInstalled = AsrHealth(AsrHealthStatus.notInstalled);
  static const AsrHealth ok = AsrHealth(AsrHealthStatus.installed);
}

/// 用户主动取消下载（不算错误）。
class AsrDownloadCancelled implements Exception {
  const AsrDownloadCancelled();

  @override
  String toString() => '已取消下载';
}

/// 下载/校验/存储失败。
class AsrStoreException implements Exception {
  const AsrStoreException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// 下载过程中向 UI 汇报的阶段文案（下载 / 校验 / 安装）。
typedef AsrPhaseCallback = void Function(String phase);

/// 进度回调：已下载字节、总字节。
typedef AsrProgressCallback = void Function(int received, int total);

/// 常用阶段文案。
const String kAsrPhaseDownloading = '正在下载模型…';
const String kAsrPhaseVerifying = '正在校验模型文件（SHA-256）…';
const String kAsrPhaseInstalling = '正在校验推理引擎可用性…';
