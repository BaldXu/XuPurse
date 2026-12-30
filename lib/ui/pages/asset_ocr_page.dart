import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/utils/amount.dart';
import '../../data/auto_capture/auto_capture_platform.dart';
import '../../data/database/app_database.dart';
import '../../domain/asset_ocr/asset_ocr_parser.dart';
import '../../state/providers.dart';
import '../layout/xp_page_scaffold_mixin.dart';
import '../tokens/design_tokens.dart';
import '../widgets/adjust_sheet.dart';
import '../widgets/app_icon.dart';
import '../widgets/xp_card.dart';
import '../widgets/xp_list.dart';
import '../widgets/xp_picker_sheet.dart';
import '../widgets/xp_snack.dart';

/// 识图调账：从相册选一张资产截图 → 本机 OCR → 金额列表 → 选金额 + 选账户 → 调账。
///
/// 不自动判断「哪一行是哪个账户」：金额列表带上方上下文，由用户点选金额再点
/// 账户。一张截图可以连续匹配多个账户（余额宝 / 基金 / 黄金…），每个都走
/// 现成的 [AdjustSheet]（差分预览 + 确认后才写）。
class AssetOcrPage extends ConsumerStatefulWidget {
  const AssetOcrPage({super.key});

  @override
  ConsumerState<AssetOcrPage> createState() => _AssetOcrPageState();
}

class _AssetOcrPageState extends ConsumerState<AssetOcrPage>
    with XpPageScaffold<AssetOcrPage> {
  List<AssetAmountCandidate> _candidates = const [];

  /// 已匹配的候选：金额（分）→ 账户。
  final Map<int, Account> _matched = <int, Account>{};

  bool _busy = false;
  bool _picked = false;
  int _lineCount = 0;

  /// 本次选中的截图（展示对照用；只留在内存里，不落盘、不上传）。
  Uint8List? _imageBytes;

  @override
  Widget build(BuildContext context) {
    final android = defaultTargetPlatform == TargetPlatform.android;
    final accounts = ref.watch(accountsProvider).value ?? const <Account>[];
    final base = ref.watch(baseCurrencyProvider).value ?? 'CNY';
    final eligible = accounts
        .where((a) => a.enabled && a.currency == base)
        .toList(growable: false);

    return buildXpScaffold(
      appBar: AppBar(
        title: const Text('识图调账'),
        actions: [
          if (android && _picked)
            IconButton(
              tooltip: '重新选择截图',
              onPressed: _busy ? null : _pickScreenshot,
              icon: const Icon(Icons.refresh),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          XpSpacing.l,
          XpSpacing.m,
          XpSpacing.l,
          32,
        ),
        children: [
          if (!android)
            _buildUnsupported()
          else ...[
            _buildIntro(),
            const SizedBox(height: XpSpacing.l),
            if (_imageBytes != null) ...[
              _buildScreenshotCard(),
              const SizedBox(height: XpSpacing.l),
            ],
            if (_picked && _busy)
              _buildLoadingResult()
            else if (_picked && _candidates.isNotEmpty) ...[
              _buildResultHeader(),
              const SizedBox(height: XpSpacing.s),
              XpListCard(
                children: [
                  for (final c in _candidates)
                    _buildCandidateRow(c, eligible, base),
                ],
              ),
              if (_matched.isNotEmpty) ...[
                const SizedBox(height: XpSpacing.m),
                Text(
                  '已匹配 ${_matched.length} 个账户，可继续点其它金额。',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ] else if (_picked) ...[
              _buildEmptyResult(),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildUnsupported() {
    final theme = Theme.of(context);
    return XpCard(
      padding: const EdgeInsets.all(XpSpacing.l),
      child: Column(
        children: [
          Icon(
            Icons.document_scanner_outlined,
            size: 40,
            color: theme.colorScheme.outline,
          ),
          const SizedBox(height: XpSpacing.s),
          Text(
            '当前平台不支持本机 OCR',
            style: theme.textTheme.titleSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: XpSpacing.xs),
          Text(
            '请在 Android 手机上使用；也可以到账户详情页手动调账。',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIntro() {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return XpCard(
      padding: const EdgeInsets.all(XpSpacing.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AppIcon(
                icon: Icons.document_scanner_outlined,
                size: 22,
                color: scheme.primary,
              ),
              const SizedBox(width: XpSpacing.s),
              Expanded(
                child: Text(
                  '选一张资产截图',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: XpSpacing.s),
          Text(
            '识别出金额后，点一个金额，再点要更新的账户，确认调账即可。'
            '一张截图可以连续匹配多个账户。图片只在本机识别，不上传。',
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
              height: 1.5,
            ),
          ),
          const SizedBox(height: XpSpacing.m),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _busy ? null : _pickScreenshot,
              icon: _busy
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.photo_library_outlined, size: 18),
              label: Text(_busy ? '正在识别…' : '选择截图'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResultHeader() {
    final theme = Theme.of(context);
    return Text(
      '识别到 ${_candidates.length} 个金额，点金额后选择账户',
      style: theme.textTheme.bodySmall?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
  }

  Widget _buildLoadingResult() {
    final theme = Theme.of(context);
    return XpCard(
      padding: const EdgeInsets.symmetric(
        horizontal: XpSpacing.l,
        vertical: XpSpacing.xl,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          const SizedBox(width: XpSpacing.m),
          Text(
            '正在识别截图…',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyResult() {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return XpCard(
      padding: const EdgeInsets.all(XpSpacing.l),
      child: Column(
        children: [
          Icon(Icons.search_off_outlined, size: 40, color: scheme.outline),
          const SizedBox(height: XpSpacing.s),
          Text(
            _lineCount == 0 ? '没识别到文字' : '没找到可用的金额',
            style: theme.textTheme.titleSmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: XpSpacing.xs),
          Text(
            _lineCount == 0 ? '换一张更清晰、尽量完整的截图再试。' : '换一张截图，或到账户详情页手动调账。',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: XpSpacing.m),
          FilledButton.tonal(
            onPressed: _busy ? null : _pickScreenshot,
            child: const Text('重新选择截图'),
          ),
        ],
      ),
    );
  }

  Widget _buildScreenshotCard() {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final bytes = _imageBytes!;
    return XpCard(
      clipBehavior: Clip.antiAlias,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              XpSpacing.l,
              XpSpacing.m,
              XpSpacing.l,
              XpSpacing.s,
            ),
            child: Row(
              children: [
                Icon(
                  Icons.image_outlined,
                  size: 18,
                  color: scheme.onSurfaceVariant,
                ),
                const SizedBox(width: XpSpacing.s),
                Expanded(
                  child: Text(
                    '截图对照',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Text(
                  '点图放大',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          InkWell(
            onTap: _openScreenshot,
            child: Container(
              height: 300,
              color: scheme.surfaceContainerHighest.withValues(alpha: 0.35),
              padding: const EdgeInsets.all(XpSpacing.s),
              child: Image.memory(
                bytes,
                fit: BoxFit.contain,
                filterQuality: FilterQuality.medium,
                gaplessPlayback: true,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _openScreenshot() {
    final bytes = _imageBytes;
    if (bytes == null) return;
    Navigator.of(
      context,
    ).push(XpRoute<void>(builder: (_) => _ScreenshotViewer(bytes: bytes)));
  }

  Widget _buildCandidateRow(
    AssetAmountCandidate c,
    List<Account> eligible,
    String base,
  ) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final matched = _matched[c.cents];
    final amountStyle = theme.textTheme.titleMedium
        ?.copyWith(
          fontWeight: FontWeight.w600,
          color: matched != null ? scheme.onSurfaceVariant : scheme.onSurface,
        )
        .tabular;
    final sub = c.label.isEmpty ? '未识别到说明' : c.label;

    return InkWell(
      onTap: matched != null || _busy ? null : () => _match(c, eligible, base),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: XpSpacing.l,
          vertical: XpSpacing.m,
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          '¥${formatYuan(c.amount)}',
                          style: amountStyle,
                        ),
                      ),
                      if (c.count > 1) ...[
                        const SizedBox(width: XpSpacing.xs),
                        Text(
                          '×${c.count}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    sub,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: XpSpacing.s),
            if (matched != null) ...[
              Icon(Icons.check_circle, size: 18, color: scheme.primary),
              const SizedBox(width: XpSpacing.xs),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 96),
                child: Text(
                  matched.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ] else
              Icon(
                Icons.chevron_right,
                size: 20,
                color: scheme.onSurfaceVariant.withValues(alpha: 0.5),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickScreenshot() async {
    if (_busy) return;
    XFile? file;
    try {
      file = await ImagePicker().pickImage(source: ImageSource.gallery);
    } catch (e) {
      if (mounted) showXpSnack(context, '选择图片失败：$e', error: true);
      return;
    }
    if (file == null || !mounted) return;

    Uint8List bytes;
    try {
      bytes = await file.readAsBytes();
    } catch (e) {
      if (mounted) showXpSnack(context, '读取图片失败：$e', error: true);
      return;
    }
    if (bytes.isEmpty) {
      if (mounted) showXpSnack(context, '图片读取失败，请重试', error: true);
      return;
    }
    if (bytes.length > 30 * 1024 * 1024) {
      if (mounted) showXpSnack(context, '图片太大了，请换一张截图', error: true);
      return;
    }
    if (!mounted) return;

    setState(() {
      _imageBytes = bytes;
      _busy = true;
      _picked = true;
      _matched.clear();
      _candidates = const [];
      _lineCount = 0;
    });
    try {
      final lines = await AutoCapturePlatform.ocrImage(file.path);
      if (!mounted) return;
      final candidates = AssetOcrParser.parse(lines);
      setState(() {
        _busy = false;
        _lineCount = lines.length;
        _candidates = candidates;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _candidates = const [];
        _lineCount = 0;
      });
      showXpSnack(context, '识别失败：$e', error: true);
    }
  }

  Future<void> _match(
    AssetAmountCandidate candidate,
    List<Account> eligible,
    String base,
  ) async {
    if (eligible.isEmpty) {
      showXpSnack(context, '没有启用的 $base 账户，请先到账户管理添加', error: true);
      return;
    }
    final choice = await showAccountPickerSheet(
      context: context,
      accounts: eligible,
      selectedId: null,
      title: '匹配账户 · ¥${formatYuan(candidate.amount)}',
    );
    if (!mounted || choice == null || choice.value == null) return;

    Account? found;
    for (final account in eligible) {
      if (account.id == choice.value) {
        found = account;
        break;
      }
    }
    if (found == null) return;
    final account = found;

    final saved = await AdjustSheet.show(
      context,
      account,
      initialBalance: candidate.amount,
      initialNote: '识图调账',
    );
    if (!mounted) return;
    if (saved == true) {
      setState(() => _matched[candidate.cents] = account);
      showXpSnack(
        context,
        '已更新 ${account.name}：¥${formatYuan(candidate.amount)}',
      );
    }
  }
}

/// 截图全屏对照：黑底原图，双指缩放 / 拖动。仅从识图调账页进入。
class _ScreenshotViewer extends StatelessWidget {
  const _ScreenshotViewer({required this.bytes});

  final Uint8List bytes;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('截图对照'),
      ),
      body: SafeArea(
        child: InteractiveViewer(
          minScale: 1,
          maxScale: 6,
          child: SizedBox.expand(
            child: Image.memory(
              bytes,
              fit: BoxFit.contain,
              filterQuality: FilterQuality.medium,
            ),
          ),
        ),
      ),
    );
  }
}
