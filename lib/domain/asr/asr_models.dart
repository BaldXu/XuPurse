/// 本地语音识别（ASR）模型目录：SenseVoiceSmall + sherpa-onnx。
///
/// 第一版只提供两个版本：INT8 量化（默认推荐）与 FP32 原始精度（高级选项）。
/// 模型不内置进安装包，由用户按需下载 → 校验 → 安装到应用私有目录。
/// 模型文件来自 sherpa-onnx 官方转换仓库（固定 revision），逐文件直下（可断点续传）。
library;

/// 模型精度。
enum AsrPrecision { int8, fp32 }

/// 主要输入语言（SQLite 无关，仅用于 SenseVoice 的 language 参数）。
enum AsrLanguage {
  auto('auto', '自动识别'),
  zh('zh', '普通话优先'),
  yue('yue', '粤语优先');

  const AsrLanguage(this.code, this.label);

  /// sherpa-onnx SenseVoice 的 language 取值。
  final String code;
  final String label;

  static AsrLanguage fromName(String? raw) {
    for (final l in AsrLanguage.values) {
      if (l.name == raw) return l;
    }
    return AsrLanguage.auto;
  }
}

/// 单个模型文件的规格（大小与 SHA-256 用于下载后完整性校验）。
class AsrFileSpec {
  const AsrFileSpec({
    required this.fileName,
    required this.sizeBytes,
    required this.sha256,
  });

  final String fileName;
  final int sizeBytes;
  final String sha256;
}

/// 一个可下载的本地 ASR 模型版本。
class AsrModelSpec {
  const AsrModelSpec({
    required this.id,
    required this.name,
    required this.precision,
    required this.precisionLabel,
    required this.version,
    required this.languages,
    required this.repo,
    required this.revision,
    required this.modelFile,
    required this.tokensFile,
    required this.licenseNote,
    required this.note,
  });

  /// 稳定 id（prefs / 目录名用）。
  final String id;

  /// 展示名（如 SenseVoiceSmall）。
  final String name;

  final AsrPrecision precision;

  /// 中文精度说明（INT8 量化 / FP32 原始精度）。
  final String precisionLabel;

  /// 模型转换版本（如 2024-07-17）。
  final String version;

  /// 支持的语言说明。
  final String languages;

  /// 模型所在的 HuggingFace 仓库。
  final String repo;

  /// 固定 revision（保证下载内容与校验值稳定）。
  final String revision;

  final AsrFileSpec modelFile;
  final AsrFileSpec tokensFile;

  /// 许可证与归属说明（展示在模型详情/关于里）。
  final String licenseNote;

  /// 选型说明（如 FP32 需要更多存储与运行内存）。
  final String note;

  int get downloadBytes => modelFile.sizeBytes + tokensFile.sizeBytes;

  /// 安装后占用（模型文件 + tokens + 少量 manifest 开销，按下载字节数展示）。
  int get installBytes => downloadBytes;

  List<AsrFileSpec> get files => [modelFile, tokensFile];

  /// 下载地址：国内镜像优先，HuggingFace 官方兜底。
  Iterable<String> downloadUrls(AsrFileSpec file) sync* {
    yield 'https://hf-mirror.com/$repo/resolve/$revision/${file.fileName}';
    yield 'https://huggingface.co/$repo/resolve/$revision/${file.fileName}';
  }
}

const String _senseVoiceRepo =
    'csukuangfj/sherpa-onnx-sense-voice-zh-en-ja-ko-yue-2024-07-17';
const String _senseVoiceRevision = '2365baeacb507f821a0c8120fcee3d484dba7a07';

const AsrFileSpec _tokensFile = AsrFileSpec(
  fileName: 'tokens.txt',
  sizeBytes: 315894,
  sha256: 'f449eb28dc567533d7fa59be34e2abca8784f771850c78a47fb731a31429a1dc',
);

const String _licenseNote =
    '模型权重由 FunAudioLLM 提供（SenseVoiceSmall，按 FunASR 模型许可使用）；'
    '推理框架 sherpa-onnx（Apache-2.0）。本应用不内置模型，由用户按需下载。';

const List<AsrModelSpec> kAsrModels = [
  AsrModelSpec(
    id: 'sensevoice_small_int8',
    name: 'SenseVoiceSmall',
    precision: AsrPrecision.int8,
    precisionLabel: 'INT8 量化',
    version: '2024-07-17',
    languages: '普通话 / 粤语 / 英语 / 日语 / 韩语',
    repo: _senseVoiceRepo,
    revision: _senseVoiceRevision,
    modelFile: AsrFileSpec(
      fileName: 'model.int8.onnx',
      sizeBytes: 239233841,
      sha256:
          'c71f0ce00bec95b07744e116345e33d8cbbe08cef896382cf907bf4b51a2cd51',
    ),
    tokensFile: _tokensFile,
    licenseNote: _licenseNote,
    note: '默认推荐：文件约 228 MB，适合大部分手机日常使用。',
  ),
  AsrModelSpec(
    id: 'sensevoice_small_fp32',
    name: 'SenseVoiceSmall',
    precision: AsrPrecision.fp32,
    precisionLabel: 'FP32 原始精度',
    version: '2024-07-17',
    languages: '普通话 / 粤语 / 英语 / 日语 / 韩语',
    repo: _senseVoiceRepo,
    revision: _senseVoiceRevision,
    modelFile: AsrFileSpec(
      fileName: 'model.onnx',
      sizeBytes: 937617178,
      sha256:
          '977016bd9c79f9eb343430b5cc305e07ab64d5212dff41b0dcfa1694bee9a8cb',
    ),
    tokensFile: _tokensFile,
    licenseNote: _licenseNote,
    note: '高级选项：文件约 894 MB，需要更多存储空间与运行内存；效果需真机实测后再定论。',
  ),
];

const String kDefaultAsrModelId = 'sensevoice_small_int8';

/// 按 id 查模型规格；找不到返回 null（未知模型不自动替换）。
AsrModelSpec? asrModelById(String? id) {
  if (id == null) return null;
  for (final m in kAsrModels) {
    if (m.id == id) return m;
  }
  return null;
}

/// 轻量字节数格式化（1024 进制，UI 展示用）。
String formatAsrBytes(int bytes) {
  if (bytes <= 0) return '0 MB';
  const mb = 1024 * 1024;
  if (bytes >= 1024 * mb) {
    return '${(bytes / (1024 * mb)).toStringAsFixed(2)} GB';
  }
  if (bytes >= mb) {
    return '${(bytes / mb).toStringAsFixed(0)} MB';
  }
  return '${(bytes / 1024).toStringAsFixed(0)} KB';
}
