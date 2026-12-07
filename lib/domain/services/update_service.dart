import 'dart:convert';

import 'package:http/http.dart' as http;

/// 检查更新：GitHub 官方 REST API（免费、无需 key、无需自建服务器）。
///
/// 数据源固定是本仓库的 Releases：
/// - `GET /repos/{owner}/{repo}/releases/latest`：只认**正式版**，最省事；
/// - `GET /repos/{owner}/{repo}/releases?per_page=5`：列表，**包含 prerelease**。
///
/// 本仓库的历史 Release 全部勾了 prerelease，`/releases/latest` 会返回 404，
/// 因此先走 latest（以后发正式版时是快路径），失败再退回列表取第一条非
/// draft。两条路都读不到就当「已是最新」——检查更新永远不打扰用户。

/// 更新检查仓库（唯一配置点）。
const String kUpdateOwner = 'BaldXu';
const String kUpdateRepo = 'XuPurse';

const String _apiRoot = 'https://api.github.com/repos/$kUpdateOwner/$kUpdateRepo';

/// 发布页地址（打不开 API 时的兜底跳转目标，也是 Web 端按钮的目标）。
const String kUpdateReleasesPage =
    'https://github.com/$kUpdateOwner/$kUpdateRepo/releases';

/// 接口超时：检查更新是后台行为，8 秒拿不到就当没网。
const Duration kUpdateTimeout = Duration(seconds: 8);

/// 一次发布（只保留检查更新需要的字段）。
class AppRelease {
  const AppRelease({
    required this.tag,
    required this.version,
    required this.pageUrl,
    this.apkUrl,
    this.apkSize = 0,
    this.title = '',
    this.body = '',
    this.publishedAt,
  });

  /// 原始 tag，如 `v0.5.0`。
  final String tag;

  /// 归一化版本号（去掉前缀 v），如 `0.5.0` / `0.5.0+12`。
  final String version;

  /// GitHub 发布页（浏览器打开）。
  final String pageUrl;

  /// Android 安装包直链；该 Release 没传 APK 时为 null。
  final String? apkUrl;

  /// 安装包字节数；未知为 0。
  final int apkSize;

  /// 发布标题（如「v0.5.0 — 检查更新」）。
  final String title;

  /// 发布正文：GitHub Release 里写的 Markdown 更新说明；没写正文时为空串。
  final String body;

  final DateTime? publishedAt;

  /// 展示用的版本号：统一带 `v` 前缀。
  String get displayVersion => 'v$version';

  /// 从 GitHub Release JSON 构造；缺少必要字段时返回 null。
  static AppRelease? fromJson(Map<String, dynamic> json) {
    if (json['draft'] == true) return null;
    final tag = (json['tag_name'] as String?)?.trim() ?? '';
    if (tag.isEmpty) return null;
    final assets = (json['assets'] as List?) ?? const [];
    Map<dynamic, dynamic>? apk;
    for (final raw in assets) {
      if (raw is! Map) continue;
      final name = (raw['name'] as String?)?.toLowerCase() ?? '';
      if (name.endsWith('.apk')) {
        apk = raw;
        break;
      }
    }
    final pageUrl = (json['html_url'] as String?)?.trim();
    return AppRelease(
      tag: tag,
      version: normalizeVersion(tag),
      // html_url 缺失时退回 releases 页，保证按钮永远有目标。
      pageUrl: (pageUrl == null || pageUrl.isEmpty)
          ? kUpdateReleasesPage
          : pageUrl,
      apkUrl: apk?['browser_download_url'] as String?,
      apkSize: (apk?['size'] as num?)?.toInt() ?? 0,
      title: (json['name'] as String?)?.trim() ?? '',
      body: (json['body'] as String?)?.trim() ?? '',
      publishedAt: DateTime.tryParse((json['published_at'] as String?) ?? ''),
    );
  }
}

/// 去掉 `v` / `V` 前缀和空白，统一成可比较的版本号。
String normalizeVersion(String raw) {
  var v = raw.trim();
  while (v.isNotEmpty && (v[0] == 'v' || v[0] == 'V')) {
    v = v.substring(1).trim();
  }
  return v;
}

/// 逐段比较两个版本号：返回 <0 / 0 / >0（语义同 [Comparable.compareTo]）。
///
/// 规则：`major.minor.patch` 按数字比，段数不足补 0；三段相同时再比 `+`
/// 后面的构建号（`0.4.0+11` 里的 11）。非数字段按 0 处理，避免脏 tag 抛异常。
int compareVersions(String a, String b) {
  List<int> parse(String raw) {
    final normalized = normalizeVersion(raw);
    final plus = normalized.indexOf('+');
    final core = plus >= 0 ? normalized.substring(0, plus) : normalized;
    final build = plus >= 0
        ? int.tryParse(normalized.substring(plus + 1)) ?? 0
        : 0;
    final nums = core
        .split('.')
        .map((e) => int.tryParse(e.trim()) ?? 0)
        .toList();
    while (nums.length < 3) {
      nums.add(0);
    }
    // 只认前三位（semver 的主次修订），多余的段落直接忽略。
    return [nums[0], nums[1], nums[2], build];
  }

  final pa = parse(a);
  final pb = parse(b);
  for (var i = 0; i < pa.length; i++) {
    if (pa[i] != pb[i]) return pa[i] - pb[i];
  }
  return 0;
}

/// 远端版本是否比本地新（本地版本来自 pubspec，如 `0.4.0+11`）。
bool isReleaseNewer(AppRelease release, String localVersion) =>
    compareVersions(release.version, localVersion) > 0;

/// 拉取最新发布；网络失败 / 限流 / 响应异常统一返回 null。
///
/// 不抛异常是刻意的：调用方按「没有更新」处理，不打扰用户。
Future<AppRelease?> fetchLatestRelease({
  http.Client? client,
  Duration timeout = kUpdateTimeout,
}) async {
  final owned = client == null;
  final c = client ?? http.Client();
  try {
    // 快路径：正式版。仓库全是 prerelease 时这里是 404。
    final latest = await _getJson(c, '$_apiRoot/releases/latest', timeout);
    if (latest is Map<String, dynamic>) {
      final release = AppRelease.fromJson(latest);
      if (release != null) return release;
    }
    // 回退：列表（含 prerelease），取第一条非 draft。
    final list = await _getJson(c, '$_apiRoot/releases?per_page=5', timeout);
    if (list is List) {
      for (final item in list) {
        if (item is! Map<String, dynamic>) continue;
        final release = AppRelease.fromJson(item);
        if (release != null) return release;
      }
    }
    return null;
  } finally {
    if (owned) c.close();
  }
}

/// GET + JSON 解码；任何失败返回 null（404 / 403 限流 / 断网 / 坏 JSON）。
Future<Object?> _getJson(
  http.Client client,
  String url,
  Duration timeout,
) async {
  try {
    final resp = await client.get(
      Uri.parse(url),
      headers: const {
        'Accept': 'application/vnd.github+json',
        'X-GitHub-Api-Version': '2022-11-28',
      },
    ).timeout(timeout);
    if (resp.statusCode != 200) return null;
    return jsonDecode(utf8.decode(resp.bodyBytes));
  } catch (_) {
    return null;
  }
}
