import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../domain/services/update_platform.dart';
import '../domain/services/update_service.dart';

/// 检查更新的界面状态机。
enum UpdatePhase {
  /// 还没查（启动后极短时间内）。
  idle,

  /// 正在查 GitHub。
  checking,

  /// 已是最新 / 查询失败（两者对用户一致：没有更新）。
  upToDate,

  /// 有新版本，可下载（Android）或可跳发布页（Web）。
  available,

  /// 正在下载安装包。
  downloading,

  /// 安装包已就绪，等待用户点安装。
  downloaded,
}

/// 检查更新状态。
class UpdateState {
  const UpdateState({
    this.phase = UpdatePhase.idle,
    this.release,
    this.received = 0,
    this.total = 0,
  });

  final UpdatePhase phase;

  /// 查到的新版本；无更新时为 null。
  final AppRelease? release;

  /// 已下载字节数。
  final int received;

  /// 总字节数（来自 Release asset 的 size；未知为 0）。
  final int total;

  /// 是否处于「有新版未安装」的任一阶段（用于「我的」页 NEW 角标）。
  bool get hasUpdate =>
      release != null &&
      (phase == UpdatePhase.available ||
          phase == UpdatePhase.downloading ||
          phase == UpdatePhase.downloaded);

  bool get isDownloading => phase == UpdatePhase.downloading;

  /// 0~1；总字节未知时返回 0。
  double get progress =>
      total > 0 ? (received / total).clamp(0.0, 1.0).toDouble() : 0.0;
}

final updateProvider = NotifierProvider<UpdateNotifier, UpdateState>(
  UpdateNotifier.new,
);

/// 检查更新：启动时查一次，失败静默。
///
/// 下载与安装状态放在 Notifier 里（而不是页面 state），好处是用户离开
/// 应用信息页再回来，进度不丢、下载也不中断。
class UpdateNotifier extends Notifier<UpdateState> {
  /// 本进程只查一次（每次打开 App 查一次，不是每次进页面）。
  static bool _checked = false;
  static String? _localVersion;

  String? _apkPath;
  DateTime _lastProgressAt = DateTime.fromMillisecondsSinceEpoch(0);

  @override
  UpdateState build() => const UpdateState();

  /// 启动时调用：整进程只执行一次。
  Future<void> checkOnLaunch() async {
    if (_checked) return;
    _checked = true;
    // 先清安装包：上一次安装成功的话，这次启动的版本号已经变新了。
    await _cleanupInstalledApk();
    await check();
  }

  /// 删除已经装上的安装包（含未完成分片）。
  ///
  /// 判断依据：文件名里的版本号 <= 当前 App 版本号 → 说明这个包已经装上，
  /// 留着只是占空间。取消安装 / 安装失败时版本号没变，文件保留可重试。
  Future<void> _cleanupInstalledApk() async {
    try {
      final local = await _localVersionString();
      if (local == null) return;
      await cleanupInstalledApks(
        (version) => compareVersions(version, local) <= 0,
      );
    } catch (_) {
      // 清理失败不影响检查更新本身。
    }
  }

  /// 页面兜底：启动检查还没落到结果时补一次（不会重复请求）。
  Future<void> ensureChecked() async {
    if (state.phase != UpdatePhase.idle) return;
    await checkOnLaunch();
  }

  /// 下拉刷新触发的手动检查。
  ///
  /// 5 秒内拿不到结果就按「已是最新」处理：只有确实查到比本地更新的版本才
  /// 返回 true（界面随之切到更新页），断网 / 超时 / 限流 / 解析失败一律
  /// 返回 false 并落回 [UpdatePhase.upToDate]，不弹任何错误。
  Future<bool> checkManually() async {
    // 下载中不覆盖进度；已经处于「有新版」状态也直接算查到。
    if (state.phase == UpdatePhase.downloading) return true;

    const limit = Duration(seconds: 5);
    final local = await _localVersionString();
    if (local == null) {
      state = const UpdateState(phase: UpdatePhase.upToDate);
      return false;
    }
    AppRelease? release;
    try {
      release = await fetchLatestRelease(
        timeout: limit,
      ).timeout(limit, onTimeout: () => null);
    } catch (_) {
      release = null;
    }
    if (release == null || !isReleaseNewer(release, local)) {
      state = const UpdateState(phase: UpdatePhase.upToDate);
      return false;
    }
    final path = await downloadedApkPath(release.version);
    _apkPath = path;
    state = UpdateState(
      phase: path == null ? UpdatePhase.available : UpdatePhase.downloaded,
      release: release,
      received: path == null ? 0 : release.apkSize,
      total: release.apkSize,
    );
    return true;
  }

  /// 拉 GitHub 最新 Release，和本地版本比。
  ///
  /// 任何失败（断网 / 超时 / 限流 / 解析失败）都落到 [UpdatePhase.upToDate]：
  /// 按「当前就是最新」处理，不弹任何提示。
  Future<void> check() async {
    if (state.phase == UpdatePhase.downloading) return; // 下载中别覆盖进度
    final local = await _localVersionString();
    if (local == null) {
      state = const UpdateState(phase: UpdatePhase.upToDate);
      return;
    }
    state = const UpdateState(phase: UpdatePhase.checking);
    final release = await fetchLatestRelease();
    if (release == null || !isReleaseNewer(release, local)) {
      state = const UpdateState(phase: UpdatePhase.upToDate);
      return;
    }
    // 上次已下完但没装（或下完后 App 被杀掉）→ 直接显示「安装」。
    final path = await downloadedApkPath(release.version);
    _apkPath = path;
    state = UpdateState(
      phase: path == null ? UpdatePhase.available : UpdatePhase.downloaded,
      release: release,
      received: path == null ? 0 : release.apkSize,
      total: release.apkSize,
    );
  }

  /// 下载安装包（Android）。成功返回 null，失败返回中文原因。
  Future<String?> download() async {
    final release = state.release;
    if (release == null) return '没有可更新的版本';
    if (!supportsApkDownload) return '当前平台不支持应用内下载';
    final url = release.apkUrl;
    if (url == null || url.isEmpty) return '该版本没有提供安装包';

    _lastProgressAt = DateTime.fromMillisecondsSinceEpoch(0);
    state = UpdateState(
      phase: UpdatePhase.downloading,
      release: release,
      total: release.apkSize,
    );
    final error = await downloadApk(
      version: release.version,
      url: url,
      // 当前没有「取消」入口：离开页面继续下，杀进程后靠 .part 续传。
      isCancelled: () => false,
      onProgress: (received, total) {
        // 约 8 帧/秒的刷新频率足够顺滑，又能避免每 64KB 重建整页。
        final now = DateTime.now();
        if (now.difference(_lastProgressAt) <
            const Duration(milliseconds: 120)) {
          return;
        }
        _lastProgressAt = now;
        state = UpdateState(
          phase: UpdatePhase.downloading,
          release: release,
          received: received,
          total: total > 0 ? total : state.total,
        );
      },
    );
    if (error != null) {
      state = UpdateState(
        phase: UpdatePhase.available,
        release: release,
        total: release.apkSize,
      );
      return error;
    }
    _apkPath = await downloadedApkPath(release.version);
    if (_apkPath == null) {
      state = UpdateState(
        phase: UpdatePhase.available,
        release: release,
        total: release.apkSize,
      );
      return '下载完成但找不到安装包，请重试';
    }
    state = UpdateState(
      phase: UpdatePhase.downloaded,
      release: release,
      received: release.apkSize,
      total: release.apkSize,
    );
    return null;
  }

  /// 安装已下载的 APK。安装包丢失时退回「可下载」状态。
  Future<InstallOutcome> install() async {
    final release = state.release;
    if (release == null) return InstallOutcome.unsupported;
    if (!supportsApkDownload) {
      final ok = await openReleasePage(release.pageUrl);
      return ok ? InstallOutcome.started : InstallOutcome.failed;
    }
    final path = _apkPath ?? await downloadedApkPath(release.version);
    if (path == null) {
      _apkPath = null;
      state = UpdateState(
        phase: UpdatePhase.available,
        release: release,
        total: release.apkSize,
      );
      return InstallOutcome.missingFile;
    }
    final outcome = await installApk(path);
    if (outcome == InstallOutcome.missingFile) {
      _apkPath = null;
      state = UpdateState(
        phase: UpdatePhase.available,
        release: release,
        total: release.apkSize,
      );
    }
    return outcome;
  }

  /// 打开发布页（Web 的「下载更新」按钮走这里）。
  Future<bool> openReleasePageInBrowser() async {
    final release = state.release;
    return openReleasePage(release?.pageUrl ?? kUpdateReleasesPage);
  }

  Future<String?> _localVersionString() async {
    if (_localVersion != null) return _localVersion;
    try {
      final info = await PackageInfo.fromPlatform();
      if (info.version.isEmpty) return null;
      _localVersion = info.buildNumber.isEmpty
          ? info.version
          : '${info.version}+${info.buildNumber}';
      return _localVersion;
    } catch (_) {
      return null;
    }
  }
}
