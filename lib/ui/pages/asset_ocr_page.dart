import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/utils/amount.dart';
import '../../core/utils/ids.dart';
import '../../data/asset_ocr/asset_ocr_template_store.dart';
import '../../data/auto_capture/auto_capture_platform.dart';
import '../../data/database/app_database.dart';
import '../../domain/asset_ocr/asset_ocr_ai_import.dart';
import '../../domain/asset_ocr/asset_ocr_image.dart';
import '../../domain/asset_ocr/asset_ocr_matcher.dart';
import '../../domain/asset_ocr/asset_ocr_parser.dart';
import '../../domain/asset_ocr/asset_ocr_template.dart';
import '../../state/providers.dart';
import '../layout/xp_page_scaffold_mixin.dart';
import '../tokens/design_tokens.dart';
import '../widgets/adjust_sheet.dart';
import '../widgets/app_icon.dart';
import '../widgets/xp_card.dart';
import '../widgets/xp_list.dart';
import '../widgets/xp_picker_sheet.dart';
import '../widgets/xp_sheet.dart';
import '../widgets/xp_snack.dart';

/// 识图调账：从相册选一张资产截图 → 本机 OCR → 金额列表 → 选金额 + 选账户 → 调账。
///
/// 支持保存「识别方案」：手动匹配后保存（标签别名 + 金额区域 + 账户），下次同
/// 页面自动标出建议账户；也支持把网页端 AI 给出的 JSON 方案粘贴进来。方案只
/// 产出建议（点行预选账户），最终仍由用户确认 `AdjustSheet` 才写账。
class AssetOcrPage extends ConsumerStatefulWidget {
  const AssetOcrPage({super.key});

  @override
  ConsumerState<AssetOcrPage> createState() => _AssetOcrPageState();
}

class _AssetOcrPageState extends ConsumerState<AssetOcrPage>
    with XpPageScaffold<AssetOcrPage> {
  final AssetOcrTemplateStore _templateStore = const AssetOcrTemplateStore();

  List<AssetAmountCandidate> _candidates = const [];

  /// 已匹配的候选：候选对象 → 账户。
  final Map<AssetAmountCandidate, Account> _matched =
      <AssetAmountCandidate, Account>{};

  /// 方案建议：候选对象 → 建议字段（按对象 identity 关联）。
  final Map<AssetAmountCandidate, AssetOcrField> _suggestions =
      <AssetAmountCandidate, AssetOcrField>{};

  List<AssetOcrTemplate> _templates = const [];
  AssetOcrTemplate? _activeTemplate;

  AssetOcrImage _ocr = AssetOcrImage.empty;

  bool _busy = false;
  bool _picked = false;
  int _lineCount = 0;

  /// 本次选中的截图（展示对照用；只留在内存里，不落盘、不上传）。
  Uint8List? _imageBytes;

  @override
  void initState() {
    super.initState();
    _loadTemplates();
  }

  Future<void> _loadTemplates() async {
    final templates = await _templateStore.load();
    if (!mounted) return;
    setState(() => _templates = templates);
  }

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
          if (android) ...[
            IconButton(
              tooltip: 'AI 建模板',
              onPressed: _busy ? null : _openAiTemplateSheet,
              icon: const Icon(Icons.auto_awesome_outlined),
            ),
            IconButton(
              tooltip: '我的模板',
              onPressed: _busy ? null : _openTemplateSheet,
              icon: const Icon(Icons.bookmarks_outlined),
            ),
          ],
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
                const SizedBox(height: XpSpacing.m),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.tonalIcon(
                    onPressed: _saveCurrentAsTemplate,
                    icon: const Icon(Icons.bookmark_add_outlined, size: 18),
                    label: Text('保存为模板（${_matched.length} 项）'),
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
            '一张截图可以连续匹配多个账户。识别后可保存为模板，下次同页面自动标出账户。'
            '图片只在本机识别，不上传。',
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
    final scheme = theme.colorScheme;
    final active = _activeTemplate;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '识别到 ${_candidates.length} 个金额，点金额后选择账户',
          style: theme.textTheme.bodySmall?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
        if (active != null) ...[
          const SizedBox(height: 4),
          Text(
            '已套用模板「${active.name}」：命中 ${_suggestions.length}/${active.fields.length} 项',
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ],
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
    final matched = _matched[c];
    final suggestion = _suggestions[c];
    final suggestedAccount = suggestion == null
        ? null
        : _accountOfField(suggestion, eligible);
    final amountStyle = theme.textTheme.titleMedium
        ?.copyWith(
          fontWeight: FontWeight.w600,
          color: matched != null ? scheme.onSurfaceVariant : scheme.onSurface,
        )
        .tabular;
    final sub = c.label.isEmpty ? '未识别到说明' : c.label;

    return InkWell(
      onTap: matched != null || _busy
          ? null
          : () => _match(c, eligible, base, suggested: suggestedAccount),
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
            ] else if (suggestedAccount != null) ...[
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 96),
                child: Text(
                  '→ ${suggestedAccount.name}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              SizedBox(
                width: 32,
                height: 32,
                child: IconButton(
                  padding: EdgeInsets.zero,
                  visualDensity: VisualDensity.compact,
                  tooltip: '更换账户',
                  onPressed: _busy
                      ? null
                      : () => _match(
                          c,
                          eligible,
                          base,
                          suggested: suggestedAccount,
                          forcePicker: true,
                        ),
                  icon: Icon(
                    Icons.swap_horiz,
                    size: 18,
                    color: scheme.onSurfaceVariant,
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

  Account? _accountOfField(AssetOcrField field, List<Account> eligible) {
    for (final account in eligible) {
      if (account.id == field.accountId) return account;
    }
    if (field.accountName.isNotEmpty) {
      final name = AssetOcrParser.compact(field.accountName);
      for (final account in eligible) {
        if (AssetOcrParser.compact(account.name) == name) return account;
      }
    }
    return null;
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
      _suggestions.clear();
      _activeTemplate = null;
      _candidates = const [];
      _ocr = AssetOcrImage.empty;
      _lineCount = 0;
    });
    try {
      final ocr = await AutoCapturePlatform.ocrImage(file.path);
      if (!mounted) return;
      final candidates = List<AssetAmountCandidate>.from(
        AssetOcrParser.parse(ocr.lines),
      );
      final templates = await _templateStore.load();
      if (!mounted) return;

      final suggestions = <AssetAmountCandidate, AssetOcrField>{};
      AssetOcrTemplate? active;
      if (ocr.width > 0 && ocr.height > 0) {
        final match = AssetOcrMatcher.match(
          templates: templates,
          candidates: candidates,
          lines: ocr.lines,
          imageWidth: ocr.width,
          imageHeight: ocr.height,
        );
        if (match != null) {
          suggestions.addAll(match.suggestions);
          active = match.template;
          // 整图漏读的字段用方案区域裁剪放大再 OCR 一次（失败不影响整图结果）。
          try {
            await _rescueMissingFields(
              path: file.path,
              template: match.template,
              candidates: candidates,
              suggestions: suggestions,
              ocr: ocr,
            );
            candidates.sort((a, b) {
              final byTop = a.top.compareTo(b.top);
              return byTop != 0 ? byTop : a.left.compareTo(b.left);
            });
          } catch (_) {
            // 补识别失败保留整图 OCR 结果，继续手动流程。
          }
        }
      }
      if (!mounted) return;
      setState(() {
        _busy = false;
        _lineCount = ocr.lines.length;
        _candidates = candidates;
        _templates = templates;
        _ocr = ocr;
        _activeTemplate = active;
        _suggestions
          ..clear()
          ..addAll(suggestions);
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _candidates = const [];
        _ocr = AssetOcrImage.empty;
        _lineCount = 0;
        _suggestions.clear();
        _activeTemplate = null;
      });
      showXpSnack(context, '识别失败：$e', error: true);
    }
  }

  /// 对方案里没命中的字段，用保存的区域裁剪放大后 OCR；找到金额就一键补上建议。
  Future<void> _rescueMissingFields({
    required String path,
    required AssetOcrTemplate template,
    required List<AssetAmountCandidate> candidates,
    required Map<AssetAmountCandidate, AssetOcrField> suggestions,
    required AssetOcrImage ocr,
  }) async {
    final width = ocr.width;
    final height = ocr.height;
    if (width <= 0 || height <= 0) return;

    final matchedFields = suggestions.values.toSet();
    final requests = <({AssetOcrField field, AssetOcrRegion region})>[];
    for (final field in template.fields) {
      if (matchedFields.contains(field)) continue;
      for (final region in field.regions) {
        requests.add((field: field, region: region));
      }
    }
    if (requests.isEmpty) return;

    final images = await AutoCapturePlatform.ocrRegions(path, [
      for (final request in requests) request.region,
    ]);
    for (var i = 0; i < requests.length; i++) {
      final request = requests[i];
      if (suggestions.values.contains(request.field)) continue;
      final image = i < images.length ? images[i] : AssetOcrImage.empty;
      if (image.lines.isEmpty) continue;
      final cropCandidates = AssetOcrParser.parse(image.lines);
      if (cropCandidates.isEmpty) continue;
      final picked = cropCandidates.first;

      AssetAmountCandidate? only;
      var sameCount = 0;
      for (final candidate in candidates) {
        if (candidate.cents == picked.cents &&
            !suggestions.containsKey(candidate)) {
          only = candidate;
          sameCount++;
        }
      }
      if (sameCount == 1 && only != null) {
        suggestions[only] = request.field;
        continue;
      }

      final left = (request.region.x * width).round();
      final top = (request.region.y * height).round();
      final right = ((request.region.x + request.region.w) * width).round();
      final bottom = ((request.region.y + request.region.h) * height).round();
      final synthetic = AssetAmountCandidate(
        cents: picked.cents,
        raw: picked.raw,
        label: request.field.labelAliases.isNotEmpty
            ? request.field.labelAliases.first
            : request.field.accountName,
        labels: request.field.labelAliases,
        occurrences: [
          AssetOcrRect(left: left, top: top, right: right, bottom: bottom),
        ],
        count: 1,
        top: top,
        left: left,
      );
      candidates.add(synthetic);
      suggestions[synthetic] = request.field;
    }
  }

  Future<void> _match(
    AssetAmountCandidate candidate,
    List<Account> eligible,
    String base, {
    Account? suggested,
    bool forcePicker = false,
  }) async {
    if (eligible.isEmpty) {
      showXpSnack(context, '没有启用的 $base 账户，请先到账户管理添加', error: true);
      return;
    }
    Account? chosen = forcePicker ? null : suggested;
    if (chosen == null) {
      final choice = await showAccountPickerSheet(
        context: context,
        accounts: eligible,
        selectedId: suggested?.id,
        title: '匹配账户 · ¥${formatYuan(candidate.amount)}',
      );
      if (!mounted || choice == null || choice.value == null) return;
      for (final account in eligible) {
        if (account.id == choice.value) {
          chosen = account;
          break;
        }
      }
      if (chosen == null) return;
    }
    final account = chosen;

    final saved = await AdjustSheet.show(
      context,
      account,
      initialBalance: candidate.amount,
      initialNote: '识图调账',
    );
    if (!mounted) return;
    if (saved == true) {
      setState(() => _matched[candidate] = account);
      showXpSnack(
        context,
        '已更新 ${account.name}：¥${formatYuan(candidate.amount)}',
      );
    }
  }

  Future<void> _saveCurrentAsTemplate() async {
    if (_busy || _matched.isEmpty) return;
    if (_ocr.width <= 0 || _ocr.height <= 0) return;

    final ctrl = TextEditingController(
      text: _activeTemplate?.name ?? '识图模板 ${_templates.length + 1}',
    );
    final defaultName = ctrl.text;
    final name = await showXpDialog<String>(
      context: context,
      title: '保存为识别模板',
      contentWidget: TextField(
        controller: ctrl,
        autofocus: true,
        maxLength: 24,
        textInputAction: TextInputAction.done,
        onSubmitted: (v) => Navigator.of(context).pop(v),
        decoration: const InputDecoration(
          labelText: '方案名称',
          hintText: '如：支付宝资产页',
          counterText: '',
          border: OutlineInputBorder(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('取消'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(ctrl.text),
          child: const Text('保存'),
        ),
      ],
    );
    ctrl.dispose();
    if (!mounted || name == null) return;
    final finalName = name.trim().isEmpty ? defaultName : name.trim();

    final fields = <AssetOcrField>[];
    for (final entry in _matched.entries) {
      final candidate = entry.key;
      final account = entry.value;
      final regions = <AssetOcrRegion>[];
      for (final occurrence in candidate.occurrences) {
        final region = AssetOcrRegion.fromPixels(
          left: occurrence.left,
          top: occurrence.top,
          right: occurrence.right,
          bottom: occurrence.bottom,
          imageWidth: _ocr.width,
          imageHeight: _ocr.height,
        );
        if (region.isValid) regions.add(region);
      }
      if (candidate.labels.isEmpty && regions.isEmpty) continue;
      fields.add(
        AssetOcrField(
          accountId: account.id,
          accountName: account.name,
          labelAliases: candidate.labels,
          regions: regions,
        ),
      );
    }
    if (fields.isEmpty) {
      showXpSnack(context, '没有可保存的字段', error: true);
      return;
    }

    // 同名模板已存在时合并：本次匹配的账户覆盖旧字段，其余旧字段保留，
    // 避免只匹配了部分账户时把旧方案里的其它字段丢掉。
    AssetOcrTemplate? existing;
    for (final t in _templates) {
      if (t.name == finalName) {
        existing = t;
        break;
      }
    }
    final merged = <AssetOcrField>[...?existing?.fields];
    for (final field in fields) {
      final index = merged.indexWhere((f) => f.accountId == field.accountId);
      if (index >= 0) {
        merged[index] = field;
      } else {
        merged.add(field);
      }
    }
    final template = AssetOcrTemplate(
      id: genId(),
      name: finalName,
      anchors: existing?.anchors ?? _activeTemplate?.anchors ?? const [],
      fields: List<AssetOcrField>.unmodifiable(merged),
      createdAt: DateTime.now().millisecondsSinceEpoch,
    );
    final updated = _upsertTemplate(_templates, template);
    await _templateStore.save(updated);
    if (!mounted) return;
    setState(() => _templates = updated);
    showXpSnack(context, '已保存模板「$finalName」：${merged.length} 项');
  }

  List<AssetOcrTemplate> _upsertTemplate(
    List<AssetOcrTemplate> current,
    AssetOcrTemplate template,
  ) {
    final out = List<AssetOcrTemplate>.of(current);
    final index = out.indexWhere((t) => t.name == template.name);
    if (index >= 0) {
      out[index] = template;
    } else {
      out.add(template);
    }
    return out;
  }

  String _templateSubtitle(AssetOcrTemplate template) {
    final names = <String>[];
    for (final field in template.fields) {
      if (field.accountName.isNotEmpty && !names.contains(field.accountName)) {
        names.add(field.accountName);
      }
    }
    final joined = names.isEmpty ? '—' : names.join('、');
    return '${template.fields.length} 项 · $joined';
  }

  Future<void> _deleteTemplate(AssetOcrTemplate template) async {
    final updated = _templates
        .where((t) => t.id != template.id)
        .toList(growable: false);
    await _templateStore.save(updated);
    if (!mounted) return;
    setState(() {
      _templates = updated;
      if (_activeTemplate?.id == template.id) {
        _activeTemplate = null;
        _suggestions.clear();
      }
    });
  }

  Future<void> _openTemplateSheet() async {
    if (_busy) return;
    await showXpSheet<void>(
      context: context,
      heightFactor: 0.6,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final templates = _templates;
            final scheme = Theme.of(context).colorScheme;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    XpSpacing.l,
                    XpSpacing.s,
                    XpSpacing.l,
                    XpSpacing.s,
                  ),
                  child: Text(
                    '我的识别模板（${templates.length}）',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Divider(height: 1, color: xpDividerColor(scheme)),
                Expanded(
                  child: templates.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(XpSpacing.xl),
                            child: Text(
                              '还没有模板\n匹配账户后点「保存为模板」，或点右上角 AI 建模板',
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: scheme.onSurfaceVariant),
                            ),
                          ),
                        )
                      : ListView(
                          padding: const EdgeInsets.only(bottom: 16),
                          children: [
                            for (final template in templates)
                              ListTile(
                                title: Text(template.name),
                                subtitle: Text(_templateSubtitle(template)),
                                trailing: IconButton(
                                  tooltip: '删除模板',
                                  icon: const Icon(Icons.delete_outline),
                                  onPressed: () async {
                                    final ok = await confirmXpDialog(
                                      context,
                                      title: '删除模板「${template.name}」？',
                                      content: '只删除这份识别模板，不影响已调过的余额。',
                                      confirmLabel: '删除',
                                      danger: true,
                                    );
                                    if (!ok) return;
                                    await _deleteTemplate(template);
                                    if (!mounted || !sheetContext.mounted) {
                                      return;
                                    }
                                    setSheetState(() {});
                                  },
                                ),
                              ),
                          ],
                        ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  String _buildAiPrompt(List<Account> eligible) {
    final names = eligible.map((a) => a.name).join('、');
    return '''
你是资产截图结构化助手。请识别这张资产截图里每个目标余额，以及它上方或同行的字段名。
只输出 JSON，不要输出解释、Markdown 代码块或任何多余文字。
JSON 结构：
{
  "name": "页面名称",
  "anchors": ["页面固定标题1", "页面固定标题2"],
  "fields": [
    {
      "accountName": "账户名",
      "label": "金额上方或同行的文字",
      "amountText": "画面上的金额原文，如 79,394.25",
      "approxRegion": { "x": 0, "y": 0, "w": 0, "h": 0 }
    }
  ]
}
要求：
- accountName 只能从这些现有账户里选，不要编造：$names
- approxRegion 是金额位置的近似矩形，坐标用 0~1 的归一化值（x/y 左上角，w/h 宽高），没有把握就省略这个字段。
- 只列出能对应到上面账户的余额，每个账户最多一条；看不清就不要写。
- anchors 写页面上稳定出现的标题文字。
''';
  }

  Future<void> _openAiTemplateSheet() async {
    if (_busy) return;
    if (_ocr.width <= 0 || _ocr.height <= 0) {
      showXpSnack(context, '先选择一张截图识别后再建模板', error: true);
      return;
    }
    final accounts =
        ref.read(accountsProvider).valueOrNull ?? const <Account>[];
    final base = ref.read(baseCurrencyProvider).valueOrNull ?? 'CNY';
    final eligible = accounts
        .where((a) => a.enabled && a.currency == base)
        .toList(growable: false);
    if (eligible.isEmpty) {
      showXpSnack(context, '没有可用的 $base 账户，请先创建账户', error: true);
      return;
    }
    final prompt = _buildAiPrompt(eligible);
    final pasted = await showXpSheet<String>(
      context: context,
      heightFactor: 0.82,
      builder: (_) => _AiTemplateImportSheet(prompt: prompt),
    );
    if (!mounted || pasted == null || pasted.trim().isEmpty) return;
    await _importAiJson(pasted);
  }

  Future<void> _importAiJson(String text) async {
    final draft = parseAssetOcrAiDraft(text);
    if (draft == null) {
      showXpSnack(context, 'JSON 解析失败：请确认粘贴的是 AI 输出的完整 JSON', error: true);
      return;
    }
    final accounts =
        ref.read(accountsProvider).valueOrNull ?? const <Account>[];
    final base = ref.read(baseCurrencyProvider).valueOrNull ?? 'CNY';
    final eligible = accounts
        .where((a) => a.enabled && a.currency == base)
        .toList(growable: false);

    final built = buildAiTemplate(
      draft: draft,
      accounts: [
        for (final a in eligible) AssetOcrAccountRef(id: a.id, name: a.name),
      ],
      candidates: _candidates,
      imageWidth: _ocr.width,
      imageHeight: _ocr.height,
      id: genId(),
      nowMs: DateTime.now().millisecondsSinceEpoch,
    );
    if (!mounted) return;
    if (!built.ok || built.template == null) {
      final errors = built.errors;
      await showXpDialog<void>(
        context: context,
        title: '导入失败',
        content: errors.take(5).join('\n') + (errors.length > 5 ? '\n…' : ''),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('知道了'),
          ),
        ],
      );
      return;
    }
    final template = built.template!;
    final confirmed = await showXpDialog<bool>(
      context: context,
      title: '导入模板「${template.name}」',
      contentWidget: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 280),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '共 ${template.fields.length} 项，确认后保存：',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: XpSpacing.s),
              for (final line in built.preview)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    '• $line',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('取消'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('保存方案'),
        ),
      ],
    );
    if (confirmed != true || !mounted) return;

    final updated = _upsertTemplate(_templates, template);
    await _templateStore.save(updated);
    if (!mounted) return;
    final applied = AssetOcrMatcher.matchTemplate(
      template: template,
      candidates: _candidates,
      lines: _ocr.lines,
      imageWidth: _ocr.width,
      imageHeight: _ocr.height,
    );
    setState(() {
      _templates = updated;
      _activeTemplate = applied.template;
      _suggestions
        ..clear()
        ..addAll(applied.suggestions);
    });
    showXpSnack(context, '已保存模板「${template.name}」');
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

/// AI 建模板的粘贴页：复制提示词、粘贴 JSON、回传文本给页面校验。
class _AiTemplateImportSheet extends StatefulWidget {
  const _AiTemplateImportSheet({required this.prompt});

  final String prompt;

  @override
  State<_AiTemplateImportSheet> createState() => _AiTemplateImportSheetState();
}

class _AiTemplateImportSheetState extends State<_AiTemplateImportSheet> {
  final _jsonCtrl = TextEditingController();
  bool _copied = false;

  @override
  void dispose() {
    _jsonCtrl.dispose();
    super.dispose();
  }

  Future<void> _copyPrompt() async {
    await Clipboard.setData(ClipboardData(text: widget.prompt));
    if (mounted) setState(() => _copied = true);
  }

  void _submit() {
    final text = _jsonCtrl.text.trim();
    if (text.isEmpty) {
      showXpSnack(context, '先粘贴 AI 返回的 JSON', error: true);
      return;
    }
    Navigator.of(context).pop(text);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              XpSpacing.l,
              XpSpacing.s,
              XpSpacing.l,
              XpSpacing.s,
            ),
            child: Text(
              'AI 建模板',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Divider(height: 1, color: xpDividerColor(scheme)),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                XpSpacing.l,
                XpSpacing.m,
                XpSpacing.l,
                XpSpacing.l,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '1. 复制提示词，和截图一起发给支持看图的网页端 AI。',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: XpSpacing.s),
                  Container(
                    padding: const EdgeInsets.all(XpSpacing.m),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerHighest.withValues(
                        alpha: 0.35,
                      ),
                      borderRadius: BorderRadius.circular(XpRadius.s),
                    ),
                    child: SelectableText(
                      widget.prompt,
                      style: theme.textTheme.bodySmall?.copyWith(height: 1.45),
                    ),
                  ),
                  const SizedBox(height: XpSpacing.s),
                  Align(
                    alignment: Alignment.centerRight,
                    child: FilledButton.tonalIcon(
                      onPressed: _copyPrompt,
                      icon: Icon(_copied ? Icons.check : Icons.copy, size: 16),
                      label: Text(_copied ? '已复制' : '复制提示词'),
                    ),
                  ),
                  const SizedBox(height: XpSpacing.l),
                  Text(
                    '2. 把 AI 返回的 JSON 粘贴到下面，导入时会用本地 OCR 校准区域并让你确认。',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: XpSpacing.s),
                  TextField(
                    controller: _jsonCtrl,
                    minLines: 5,
                    maxLines: 8,
                    style: theme.textTheme.bodySmall?.copyWith(height: 1.4),
                    decoration: const InputDecoration(
                      hintText: '{"name": "...", "fields": [...]}',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: XpSpacing.m),
                  FilledButton.icon(
                    onPressed: _submit,
                    icon: const Icon(Icons.check, size: 18),
                    label: const Text('导入并校验'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
