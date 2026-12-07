import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../domain/services/update_platform.dart';
import '../../state/update_provider.dart';
import '../layout/xp_page_scaffold_mixin.dart';
import '../tokens/design_tokens.dart';
import '../widgets/xp_button.dart';
import '../widgets/xp_card.dart';
import '../widgets/xp_markdown.dart';
import '../widgets/xp_sheet.dart';
import '../widgets/xp_snack.dart';

/// 应用信息页。
///
/// 平时是「当前版本信息页」；检查到新版本时，正文换成更新卡片：
/// 新版本号、安装包大小、下载按钮（下载中 → 进度条，下载完 → 安装按钮）。
/// 再往下的品牌图标、应用名、当前版本号、简介保持不动。
class AboutPage extends ConsumerStatefulWidget {
  const AboutPage({super.key});

  @override
  ConsumerState<AboutPage> createState() => _AboutPageState();
}

class _AboutPageState extends ConsumerState<AboutPage>
    with XpPageScaffold<AboutPage> {
  /// 应用版本号（读 pubspec 的 version）；获取失败时回退「--」。
  String _version = '--';

  @override
  void initState() {
    super.initState();
    _loadVersion();
    // 兜底：启动时的检查还没出结果就补一次（同一进程最多请求一次）。
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(updateProvider.notifier).ensureChecked();
    });
  }

  Future<void> _loadVersion() async {
    final info = await PackageInfo.fromPlatform();
    if (!mounted) return;
    setState(() => _version = info.version);
  }

  /// 「下载更新」：Web 直接打开发布页；Android 先确认再下载，下载完自动请求安装。
  Future<void> _onDownload() async {
    final notifier = ref.read(updateProvider.notifier);
    final state = ref.read(updateProvider);
    final release = state.release;
    if (release == null) return;

    // Web：没有安装包概念，点了直接开浏览器新标签页（同步调用，避免被拦截）。
    if (!supportsApkDownload) {
      final ok = await notifier.openReleasePageInBrowser();
      if (!ok && mounted) {
        showXpSnack(context, '打开发布页失败，请手动访问 GitHub Releases', error: true);
      }
      return;
    }

    final size = _formatSize(state.total);
    final confirmed = await confirmXpDialog(
      context,
      title: '下载新版本 ${release.displayVersion}',
      content: '安装包约 $size，下载完成后会请求安装，现有账本数据不受影响。',
      confirmLabel: '下载',
      cancelLabel: '取消',
    );
    if (!confirmed || !mounted) return;

    final error = await notifier.download();
    if (!mounted) return;
    if (error != null) {
      showXpSnack(context, error, error: true);
      return;
    }
    // 下载完成 → 直接请求安装。
    await _onInstall();
  }

  /// 拉起系统安装器。
  Future<void> _onInstall() async {
    final outcome = await ref.read(updateProvider.notifier).install();
    if (!mounted) return;
    switch (outcome) {
      case InstallOutcome.started:
        // 系统安装器已覆盖全屏，不用再提示。
        break;
      case InstallOutcome.needPermission:
        showXpSnack(context, '请允许「安装未知应用」，回到这里再点「安装更新」');
        break;
      case InstallOutcome.missingFile:
        showXpSnack(context, '安装包已丢失，请重新下载', error: true);
        break;
      case InstallOutcome.unsupported:
        showXpSnack(context, '当前平台不支持应用内安装', error: true);
        break;
      case InstallOutcome.failed:
        showXpSnack(context, '拉起安装器失败，可到发布页手动下载', error: true);
        break;
    }
  }

  /// 下拉刷新：手动查一次最新版本。
  ///
  /// 只有确实查到比本地新的版本才会切到更新页；没更新、断网、5 秒超时
  /// 都按「已是最新」处理，只给一句轻提示。
  Future<void> _onRefresh() async {
    // 已经有新版（更新页 / 下载中）时不重复查，避免状态被覆盖。
    if (ref.read(updateProvider).hasUpdate) return;
    final found = await ref.read(updateProvider.notifier).checkManually();
    if (!mounted) return;
    if (!found) showXpSnack(context, '已是最新版本');
  }

  /// 「版本特性说明」：把 Release 正文（Markdown）放进只读弹窗。
  ///
  /// 正文随检查更新的那次 GitHub 请求一起返回（`AppRelease.body`），
  /// 点开不再发网络请求；没写正文时给一句兜底文案。
  Future<void> _showReleaseNotes() async {
    final release = ref.read(updateProvider).release;
    if (release == null) return;
    final body = release.body.trim();
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    await showXpDialog<void>(
      context: context,
      title: '${release.displayVersion} 版本特性',
      maxWidth: 440,
      contentWidget: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.6,
        ),
        child: SelectionArea(
          child: SingleChildScrollView(
            child: body.isEmpty
                ? Text(
                    '该版本没有提供更新说明，可点下方「打开发布页」查看完整内容。',
                    style: textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  )
                : XpMarkdown(data: body),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () async {
            Navigator.pop(context);
            final ok = await ref
                .read(updateProvider.notifier)
                .openReleasePageInBrowser();
            if (!ok && mounted) {
              showXpSnack(
                context,
                '打开发布页失败，请手动访问 GitHub Releases',
                error: true,
              );
            }
          },
          child: const Text('打开发布页'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('知道了'),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final update = ref.watch(updateProvider);
    final hasUpdate = update.hasUpdate;
    return buildXpScaffold(
      appBar: AppBar(title: const Text('应用信息')),
      body: RefreshIndicator(
        onRefresh: _onRefresh,
        child: Center(
          child: SingleChildScrollView(
            // 内容不满一屏时也能下拉（否则下拉手势会被滚动视图吃掉）。
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(32),
            // ListView 的 cross-axis 是 tight 约束，会把图标宽度强制拉满
            // （高度正常、宽度占满导致变扁）；Column 不强制子项宽度。
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // 固定展示 App 品牌图标（assets/icon/icon.png），不走 AppIcon，
                  // 不随图标包（简约/Twitter 表情）切换而变化。
                  // 显式 width/height + BoxFit.contain：1:1 源图在 1:1 框中
                  // 完整显示，不被裁剪放大；SizedBox 再锁一层防外层拉伸。
                  Center(
                    child: SizedBox(
                      width: 64,
                      height: 64,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(18),
                        child: Image.asset(
                          'assets/icon/icon.png',
                          width: 64,
                          height: 64,
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: XpSpacing.m),
                  Center(
                    child: Text(
                      'XuPurse',
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(height: XpSpacing.xs),
                  Center(
                    child: Text(
                      'v$_version',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  const SizedBox(height: XpSpacing.xl),
                  if (hasUpdate)
                    _UpdateCard(
                      update: update,
                      currentVersion: _version,
                      onDownload: _onDownload,
                      onInstall: _onInstall,
                      onShowNotes: _showReleaseNotes,
                    )
                  else
                    Text(
                      '本地优先的记账应用：适配一木 / 昼虎 / 钱迹第三方数据库导入，'
                      '支持多币种、多账本、资产趋势与统计。数据完全保存在本地。',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                      textAlign: TextAlign.center,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 更新卡片：版本信息 + 下载/进度/安装三态。
class _UpdateCard extends StatelessWidget {
  const _UpdateCard({
    required this.update,
    required this.currentVersion,
    required this.onDownload,
    required this.onInstall,
    required this.onShowNotes,
  });

  final UpdateState update;
  final String currentVersion;
  final Future<void> Function() onDownload;
  final Future<void> Function() onInstall;
  final VoidCallback onShowNotes;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final release = update.release;
    if (release == null) return const SizedBox.shrink();
    final downloading = update.phase == UpdatePhase.downloading;
    final downloaded = update.phase == UpdatePhase.downloaded;

    return XpCard(
      padding: const EdgeInsets.all(XpSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: ShapeDecoration(
                  color: scheme.primary.withValues(alpha: 0.12),
                  shape: XpShape.smooth(
                    borderRadius: BorderRadius.circular(XpRadius.c),
                  ),
                ),
                child: Icon(
                  Icons.system_update_alt_rounded,
                  size: 22,
                  color: scheme.primary,
                ),
              ),
              const SizedBox(width: XpSpacing.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      downloaded ? '安装包已就绪' : '发现新版本',
                      style: textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      release.displayVersion,
                      style: textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: XpSpacing.l),
          _InfoRow(label: '当前版本', value: 'v$currentVersion'),
          if (update.total > 0) ...[
            const SizedBox(height: XpSpacing.xs),
            _InfoRow(label: '安装包大小', value: _formatSize(update.total)),
          ],
          const SizedBox(height: XpSpacing.s),
          // 「版本特性说明」：整行可点，打开 Release 正文弹窗。
          InkWell(
            onTap: onShowNotes,
            borderRadius: BorderRadius.circular(XpRadius.s),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: XpSpacing.xs),
              child: Row(
                children: [
                  Icon(
                    Icons.article_outlined,
                    size: 16,
                    color: scheme.primary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '版本特性说明',
                    style: textTheme.bodySmall?.copyWith(
                      color: scheme.primary,
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: scheme.onSurfaceVariant.withValues(alpha: 0.5),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: XpSpacing.xl),
          if (downloading) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(XpRadius.pill),
              child: LinearProgressIndicator(
                value: update.total > 0 ? update.progress : null,
                minHeight: 6,
                backgroundColor: scheme.surfaceContainerHighest,
              ),
            ),
            const SizedBox(height: XpSpacing.s),
            Text(
              update.total > 0
                  ? '${_formatSize(update.received)} / '
                        '${_formatSize(update.total)} · '
                        '${(update.progress * 100).toStringAsFixed(0)}%'
                  : '已下载 ${_formatSize(update.received)}',
              style: textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ] else ...[
            XpButton(
              expand: true,
              height: 44,
              icon: downloaded
                  ? Icons.install_mobile_rounded
                  : Icons.download_rounded,
              onPressed: () {
                if (downloaded) {
                  unawaited(onInstall());
                } else {
                  unawaited(onDownload());
                }
              },
              child: Text(downloaded ? '安装更新' : '下载更新'),
            ),
            const SizedBox(height: XpSpacing.s),
            Text(
              downloaded
                  ? '点安装会拉起系统安装器；取消安装后仍可回来再点一次。'
                  : supportsApkDownload
                  ? '下载完成后会自动请求安装。'
                  : '点击后会在浏览器打开 GitHub 发布页。',
              style: textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant.withValues(alpha: 0.7),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }
}

/// 左标签右值的一行。
class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
        ),
        Text(value, style: textTheme.bodyMedium),
      ],
    );
  }
}

/// 字节数 → 人类可读大小（MB 保留 1 位，KB 取整）。
String _formatSize(int bytes) {
  if (bytes <= 0) return '未知大小';
  const mb = 1024 * 1024;
  if (bytes >= mb) return '${(bytes / mb).toStringAsFixed(1)} MB';
  return '${(bytes / 1024).toStringAsFixed(0)} KB';
}
