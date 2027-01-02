/// V3 备份（文件夹式）数据模型。
///
/// 磁盘格式：`XuPurseBackup/`
/// - `format.json`：文件夹格式标识（version 3）
/// - `snapshots/<id>/snapshot.json`：快照元数据（文件清单、图片引用、统计）
/// - `snapshots/<id>/data.json`：业务数据快照（按开关可选）
/// - `snapshots/<id>/config.json`：应用配置快照（按开关可选，敏感项已剔除）
/// - `snapshots/<id>/commit.txt`：提交标记 = snapshot.json 的 sha256
/// - `images/<sha256>`：按内容哈希去重的图片库（所有快照共用）
library;

const String kBackupV3FolderFormat = 'xupurse-backup-folder';
const String kBackupV3SnapshotFormat = 'xupurse-backup-snapshot';
const int kBackupV3Version = 3;
const String kBackupV3RootFolderName = 'XuPurseBackup';
const int kBackupV3DefaultRetention = 30;
const int kBackupV3MaxRetention = 500;

/// 备份 / 恢复互斥锁（同一进程里同一时间只允许一个备份或恢复操作）。
abstract final class BackupV3Lock {
  static bool busy = false;
}

class BackupV3Exception implements Exception {
  const BackupV3Exception(this.message);
  final String message;

  @override
  String toString() => message;
}

class BackupV3FormatException extends BackupV3Exception {
  const BackupV3FormatException(super.message);
}

class BackupV3BusyException extends BackupV3Exception {
  const BackupV3BusyException() : super('正在执行备份或恢复，请稍后再试');
}

class BackupV3Components {
  const BackupV3Components({
    required this.database,
    required this.config,
    required this.images,
  });

  static const BackupV3Components all = BackupV3Components(
    database: true,
    config: true,
    images: true,
  );

  final bool database;
  final bool config;
  final bool images;

  bool get any => database || config || images;

  BackupV3Components copyWith({bool? database, bool? config, bool? images}) =>
      BackupV3Components(
        database: database ?? this.database,
        config: config ?? this.config,
        images: images ?? this.images,
      );

  Map<String, Object?> toJson() => {
    'database': database,
    'config': config,
    'images': images,
  };

  factory BackupV3Components.fromJson(Object? raw) {
    if (raw is! Map) {
      return const BackupV3Components(
        database: true,
        config: true,
        images: true,
      );
    }
    final m = Map<String, Object?>.from(raw);
    return BackupV3Components(
      database: m['database'] != false,
      config: m['config'] != false,
      images: m['images'] != false,
    );
  }
}

enum BackupV3Trigger {
  auto,
  manual;

  static BackupV3Trigger parse(Object? raw) =>
      raw == 'auto' ? BackupV3Trigger.auto : BackupV3Trigger.manual;
}

class BackupV3FileEntry {
  const BackupV3FileEntry({
    required this.path,
    required this.sha256,
    required this.size,
  });

  /// 快照目录内的相对文件名（如 data.json / config.json）。
  final String path;
  final String sha256;
  final int size;

  Map<String, Object?> toJson() => {
    'path': path,
    'sha256': sha256,
    'size': size,
  };

  static BackupV3FileEntry? tryParse(Object? raw) {
    if (raw is! Map) return null;
    final m = Map<String, Object?>.from(raw);
    final path = m['path'];
    final sha = m['sha256'];
    final size = m['size'];
    if (path is! String || sha is! String || size is! num) return null;
    return BackupV3FileEntry(path: path, sha256: sha, size: size.toInt());
  }
}

class BackupV3ImageEntry {
  const BackupV3ImageEntry({
    required this.key,
    required this.hash,
    required this.size,
  });

  /// 逻辑路径：`bill_photos/<bookId>/<billId>/<photoId>.jpg`、
  /// `wish_images/<name>`、`custom_icons/<id>`。
  final String key;
  final String hash;
  final int size;

  Map<String, Object?> toJson() => {
    'key': key,
    'hash': hash,
    'size': size,
  };

  static BackupV3ImageEntry? tryParse(Object? raw) {
    if (raw is! Map) return null;
    final m = Map<String, Object?>.from(raw);
    final key = m['key'];
    final hash = m['hash'];
    final size = m['size'];
    if (key is! String || hash is! String || size is! num) return null;
    return BackupV3ImageEntry(key: key, hash: hash, size: size.toInt());
  }
}

class BackupV3CustomIcon {
  const BackupV3CustomIcon({
    required this.id,
    required this.hash,
    required this.size,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String hash;
  final int size;
  final int createdAt;
  final int updatedAt;

  Map<String, Object?> toJson() => {
    'id': id,
    'hash': hash,
    'size': size,
    'createdAt': createdAt,
    'updatedAt': updatedAt,
  };

  static BackupV3CustomIcon? tryParse(Object? raw) {
    if (raw is! Map) return null;
    final m = Map<String, Object?>.from(raw);
    final id = m['id'];
    final hash = m['hash'];
    final size = m['size'];
    final createdAt = m['createdAt'];
    final updatedAt = m['updatedAt'];
    if (id is! String ||
        hash is! String ||
        size is! num ||
        createdAt is! num ||
        updatedAt is! num) {
      return null;
    }
    return BackupV3CustomIcon(
      id: id,
      hash: hash,
      size: size.toInt(),
      createdAt: createdAt.toInt(),
      updatedAt: updatedAt.toInt(),
    );
  }
}

class BackupV3Stats {
  const BackupV3Stats({
    this.bookCount = 0,
    this.billCount = 0,
    this.dataBytes = 0,
    this.configBytes = 0,
    this.imageCount = 0,
    this.imageBytes = 0,
    this.missingImageCount = 0,
  });

  final int bookCount;
  final int billCount;
  final int dataBytes;
  final int configBytes;

  /// 图片条目数（含自定义图标）。
  final int imageCount;

  /// 本快照实际包含的图片字节数（去重后）。
  final int imageBytes;
  final int missingImageCount;

  Map<String, Object?> toJson() => {
    'bookCount': bookCount,
    'billCount': billCount,
    'dataBytes': dataBytes,
    'configBytes': configBytes,
    'imageCount': imageCount,
    'imageBytes': imageBytes,
    'missingImageCount': missingImageCount,
  };

  static BackupV3Stats fromJson(Object? raw) {
    if (raw is! Map) return const BackupV3Stats();
    final m = Map<String, Object?>.from(raw);
    int read(String k) => (m[k] as num?)?.toInt() ?? 0;
    return BackupV3Stats(
      bookCount: read('bookCount'),
      billCount: read('billCount'),
      dataBytes: read('dataBytes'),
      configBytes: read('configBytes'),
      imageCount: read('imageCount'),
      imageBytes: read('imageBytes'),
      missingImageCount: read('missingImageCount'),
    );
  }
}

class BackupV3SnapshotInfo {
  const BackupV3SnapshotInfo({
    required this.id,
    required this.createdAt,
    required this.trigger,
    required this.components,
    required this.files,
    required this.images,
    required this.missingImages,
    required this.customIcons,
    required this.stats,
    this.configHasSecrets = false,
  });

  final String id;
  final int createdAt;
  final BackupV3Trigger trigger;
  final BackupV3Components components;

  /// 数据/配置文件（相对快照目录）。
  final List<BackupV3FileEntry> files;

  /// 图片条目（逻辑路径 → 内容哈希）。
  final List<BackupV3ImageEntry> images;

  /// 备份时就知道源文件缺失的逻辑路径。
  final List<String> missingImages;

  /// 自定义图标元数据（图片本体也在 images 里，key = `custom_icons/<id>`）。
  final List<BackupV3CustomIcon> customIcons;

  final BackupV3Stats stats;

  /// 仅本机回滚快照为 true：配置里保留了敏感项（API Key 等）。
  final bool configHasSecrets;

  int get totalBytes =>
      files.fold<int>(0, (s, f) => s + f.size) +
      images.fold<int>(0, (s, f) => s + f.size);

  Map<String, Object?> toJson() => {
    'format': kBackupV3SnapshotFormat,
    'version': kBackupV3Version,
    'id': id,
    'createdAt': createdAt,
    'trigger': trigger.name,
    'components': components.toJson(),
    'files': [for (final f in files) f.toJson()],
    'images': [for (final i in images) i.toJson()],
    'missingImages': missingImages,
    'customIcons': [for (final c in customIcons) c.toJson()],
    'stats': stats.toJson(),
    'configHasSecrets': configHasSecrets,
  };

  static BackupV3SnapshotInfo? tryParse(Object? raw) {
    if (raw is! Map) return null;
    final m = Map<String, Object?>.from(raw);
    if (m['format'] != kBackupV3SnapshotFormat || m['version'] != kBackupV3Version) {
      return null;
    }
    final id = m['id'];
    final createdAt = m['createdAt'];
    if (id is! String || id.isEmpty || createdAt is! num) return null;
    final files = <BackupV3FileEntry>[];
    for (final raw in (m['files'] as List? ?? const [])) {
      final f = BackupV3FileEntry.tryParse(raw);
      if (f != null) files.add(f);
    }
    final images = <BackupV3ImageEntry>[];
    for (final raw in (m['images'] as List? ?? const [])) {
      final i = BackupV3ImageEntry.tryParse(raw);
      if (i != null) images.add(i);
    }
    final missing = <String>[
      for (final raw in (m['missingImages'] as List? ?? const []))
        if (raw is String) raw,
    ];
    final icons = <BackupV3CustomIcon>[];
    for (final raw in (m['customIcons'] as List? ?? const [])) {
      final c = BackupV3CustomIcon.tryParse(raw);
      if (c != null) icons.add(c);
    }
    return BackupV3SnapshotInfo(
      id: id,
      createdAt: createdAt.toInt(),
      trigger: BackupV3Trigger.parse(m['trigger']),
      components: BackupV3Components.fromJson(m['components']),
      files: files,
      images: images,
      missingImages: missing,
      customIcons: icons,
      stats: BackupV3Stats.fromJson(m['stats']),
      configHasSecrets: m['configHasSecrets'] == true,
    );
  }
}

/// 一次完整度检查的结果（单快照）。
class BackupV3SnapshotCheck {
  BackupV3SnapshotCheck({
    required this.snapshotId,
    required this.committed,
    List<String>? missingFiles,
    List<String>? corruptFiles,
    List<String>? missingImageBlobs,
    List<String>? corruptImageBlobs,
    List<String>? missingImageRefs,
    List<String>? declaredMissingImages,
    this.error,
  }) : missingFiles = missingFiles ?? const [],
       corruptFiles = corruptFiles ?? const [],
       missingImageBlobs = missingImageBlobs ?? const [],
       corruptImageBlobs = corruptImageBlobs ?? const [],
       missingImageRefs = missingImageRefs ?? const [],
       declaredMissingImages = declaredMissingImages ?? const [];

  final String snapshotId;
  final bool committed;
  final List<String> missingFiles;
  final List<String> corruptFiles;
  final List<String> missingImageBlobs;
  final List<String> corruptImageBlobs;

  /// 业务数据里引用了，但快照里没有任何说明的图片（连 missing 列表都没有）。
  final List<String> missingImageRefs;

  /// 备份时就确认源文件缺失的图片（快照创建时记录）。
  final List<String> declaredMissingImages;
  final String? error;

  bool get dataFilesOk =>
      committed && missingFiles.isEmpty && corruptFiles.isEmpty;

  bool get imagesOk =>
      missingImageBlobs.isEmpty &&
      corruptImageBlobs.isEmpty &&
      missingImageRefs.isEmpty &&
      declaredMissingImages.isEmpty;

  int get missingImageCount =>
      declaredMissingImages.length +
      missingImageBlobs.length +
      missingImageRefs.length;

  int get problemImageCount => missingImageCount + corruptImageBlobs.length;

  bool get ok => dataFilesOk && imagesOk;

  BackupV3SnapshotCheck copyWith({
    bool? committed,
    List<String>? missingFiles,
    List<String>? corruptFiles,
    List<String>? missingImageBlobs,
    List<String>? corruptImageBlobs,
    List<String>? missingImageRefs,
    String? error,
  }) => BackupV3SnapshotCheck(
    snapshotId: snapshotId,
    committed: committed ?? this.committed,
    missingFiles: missingFiles ?? this.missingFiles,
    corruptFiles: corruptFiles ?? this.corruptFiles,
    missingImageBlobs: missingImageBlobs ?? this.missingImageBlobs,
    corruptImageBlobs: corruptImageBlobs ?? this.corruptImageBlobs,
    missingImageRefs: missingImageRefs ?? this.missingImageRefs,
    declaredMissingImages: declaredMissingImages,
    error: error ?? this.error,
  );
}

/// 一个备份文件夹的概览（快速检查 / 列表用）。
class BackupV3FolderInspection {
  const BackupV3FolderInspection({
    required this.snapshots,
    required this.checks,
    required this.totalBytes,
    this.invalidSnapshotDirs = const [],
  });

  final List<BackupV3SnapshotInfo> snapshots;
  final Map<String, BackupV3SnapshotCheck> checks;
  final int totalBytes;

  /// 没有 commit.txt 或 snapshot.json 损坏的快照目录。
  final List<String> invalidSnapshotDirs;

  BackupV3SnapshotInfo? get latest =>
      snapshots.isEmpty ? null : snapshots.first;
}

class BackupV3Estimate {
  const BackupV3Estimate({
    this.databaseBytes = 0,
    this.configBytes = 0,
    this.imageCount = 0,
    this.imageBytes = 0,
    this.pendingImageCount = 0,
    this.pendingImageBytes = 0,
    this.dataPending = false,
    this.configPending = false,
  });

  final int databaseBytes;
  final int configBytes;
  final int imageCount;
  final int imageBytes;
  final int pendingImageCount;
  final int pendingImageBytes;
  final bool dataPending;
  final bool configPending;

  bool get hasPending =>
      dataPending || configPending || pendingImageCount > 0;
}

enum BackupV3Stage {
  preparing,
  data,
  config,
  images,
  verifying,
  cleaning,
  copying,
  restoring,
}

class BackupV3Progress {
  const BackupV3Progress({
    required this.stage,
    this.current = 0,
    this.total = 0,
    this.message = '',
  });

  final BackupV3Stage stage;
  final int current;
  final int total;
  final String message;

  double? get fraction => total > 0 ? current / total : null;

  String get stageLabel {
    switch (stage) {
      case BackupV3Stage.preparing:
        return '准备中';
      case BackupV3Stage.data:
        return '备份业务数据';
      case BackupV3Stage.config:
        return '备份应用配置';
      case BackupV3Stage.images:
        return '备份图片';
      case BackupV3Stage.verifying:
        return '校验备份';
      case BackupV3Stage.cleaning:
        return '清理旧备份';
      case BackupV3Stage.copying:
        return '复制备份文件夹';
      case BackupV3Stage.restoring:
        return '恢复数据';
    }
  }
}
