import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/ids.dart';
import '../../data/auto_capture/auto_capture_platform.dart';
import '../../data/auto_capture/auto_capture_template_store.dart';
import '../../data/database/app_database.dart';
import '../../domain/asset_ocr/asset_ocr_template.dart';
import '../../domain/auto_capture/auto_capture_ai_template.dart';
import '../../domain/auto_capture/auto_capture_models.dart';
import '../../domain/auto_capture/auto_capture_snapshot.dart';
import '../../domain/auto_capture/auto_capture_template.dart';
import '../../domain/auto_capture/auto_capture_template_matcher.dart';
import '../../state/auto_capture_provider.dart';
import '../../state/providers.dart';
import '../tokens/design_tokens.dart';
import 'xp_picker_sheet.dart';
import 'xp_sheet.dart';
import 'xp_snack.dart';

/// 教它识别的数据来源：一个页面文字快照（来自候选草稿或最近一次手动识别）。
class AutoCaptureLearnSource {
  const AutoCaptureLearnSource({
    required this.packageName,
    required this.appLabel,
    required this.snapshot,
    this.draft,
  });

  final String packageName;
  final String appLabel;
  final AutoCaptureSnapshot snapshot;

  /// 从候选草稿进入时带上，保存模板后会顺手把当前草稿按模板重算。
  final AutoCaptureDraft? draft;

  /// 原生 `latestLearnSample` 返回的 JSON → 学习数据。
  static AutoCaptureLearnSource? fromSampleJson(Map<String, dynamic> json) {
    final nodes = <CaptureNode>[];
    final rawNodes = json['nodes'];
    if (rawNodes is List) {
      for (final item in rawNodes) {
        if (item is Map) {
          nodes.add(CaptureNode.fromJson(Map<String, dynamic>.from(item)));
        }
      }
    }
    final width = (json['w'] as num?)?.toInt() ?? 0;
    final height = (json['h'] as num?)?.toInt() ?? 0;
    final pkg = (json['package'] as String?) ?? '';
    if (width <= 0 || height <= 0 || nodes.isEmpty || pkg.isEmpty) {
      return null;
    }
    return AutoCaptureLearnSource(
      packageName: pkg,
      appLabel: (json['appLabel'] as String?) ?? pkg,
      snapshot: AutoCaptureSnapshot(
        width: width,
        height: height,
        windowClass: 'ocr',
        nodes: nodes,
      ),
    );
  }
}

Future<bool?> showAutoCaptureLearnSheet(
  BuildContext context, {
  required AutoCaptureLearnSource source,
}) {
  return showXpSheet<bool>(
    context: context,
    heightFactor: 0.92,
    builder: (_) => AutoCaptureLearnSheet(source: source),
  );
}

class AutoCaptureLearnSheet extends ConsumerStatefulWidget {
  const AutoCaptureLearnSheet({super.key, required this.source});

  final AutoCaptureLearnSource source;

  @override
  ConsumerState<AutoCaptureLearnSheet> createState() =>
      _AutoCaptureLearnSheetState();
}

class _AutoCaptureLearnSheetState extends ConsumerState<AutoCaptureLearnSheet> {
  late final TextEditingController _nameCtrl;
  late final List<CaptureNode> _nodes;
  int? _amountIndex;
  int? _merchantIndex;
  int? _timeIndex;
  int? _txIdIndex;
  final Set<int> _anchorIndexes = {};
  String _type = 'expense';
  String? _categoryId;
  String? _accountId;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nodes =
        [
          for (final n in widget.source.snapshot.nodes)
            if (n.text.trim().isNotEmpty) n,
        ]..sort((a, b) {
          final dy = a.top.compareTo(b.top);
          return dy != 0 ? dy : a.left.compareTo(b.left);
        });
    _nameCtrl = TextEditingController(text: '${widget.source.appLabel} 模板');
    final draft = widget.source.draft;
    if (draft != null) _prefillFromDraft(draft);
    _prefillAnchors();
  }

  void _prefillFromDraft(AutoCaptureDraft draft) {
    if (draft.amount != null) {
      for (var i = 0; i < _nodes.length; i++) {
        if (AutoCaptureTemplateMatcher.amountOfText(_nodes[i].text) ==
            draft.amount) {
          _amountIndex = i;
          break;
        }
      }
    }
    final merchant = draft.merchant?.trim() ?? '';
    if (merchant.isNotEmpty) {
      for (var i = 0; i < _nodes.length; i++) {
        if (_nodes[i].text.contains(merchant)) {
          _merchantIndex = i;
          break;
        }
      }
    }
    _type = draft.type == 'income' ? 'income' : 'expense';
    final categories =
        ref.read(categoriesProvider).valueOrNull ?? const <Category>[];
    final catName = draft.suggestedCategoryName?.trim() ?? '';
    if (catName.isNotEmpty) {
      for (final c in categories) {
        if (c.name == catName && c.type == _type) {
          _categoryId = c.id;
          break;
        }
      }
    }
    final accounts =
        ref.read(accountsProvider).valueOrNull ?? const <Account>[];
    final hint = draft.paymentHint?.trim() ?? '';
    if (hint.isNotEmpty) {
      for (final a in accounts) {
        if (a.name.contains(hint) || hint.contains(a.name)) {
          _accountId = a.id;
          break;
        }
      }
    }
  }

  void _prefillAnchors() {
    const hints = ['订单', '详情', '支付', '成功', '账单', '交易', '实付', '完成', '确认', '收货'];
    var added = 0;
    for (var i = 0; i < _nodes.length && added < 4; i++) {
      final text = _nodes[i].text.trim();
      if (text.length < 2 || text.length > 24) continue;
      if (hints.any(text.contains)) {
        _anchorIndexes.add(i);
        added++;
      }
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  // ---------- 规则生成 ----------

  /// 以选中的文字节点生成规则：区域 = 节点框；标签 = 同行前缀 / 最近的上方或左侧文字。
  AutoCaptureRule? _ruleFor(int? index, {bool isAmount = false}) {
    if (index == null || index < 0 || index >= _nodes.length) return null;
    final node = _nodes[index];
    final snapshot = widget.source.snapshot;
    final regions = <AssetOcrRegion>[];
    final region = AssetOcrRegion.fromPixels(
      left: node.left,
      top: node.top,
      right: node.right,
      bottom: node.bottom,
      imageWidth: snapshot.width,
      imageHeight: snapshot.height,
    );
    if (region.isValid) regions.add(region);

    final labels = <String>[];
    void addLabel(String raw) {
      var text = raw.trim();
      text = text.replaceAll(RegExp(r'^[\s:：\-—]+|[\s:：\-—]+$'), '').trim();
      if (text.length < 2 || text.length > 20) return;
      if (text == node.text.trim()) return;
      if (labels.contains(text)) return;
      labels.add(text);
    }

    if (isAmount) {
      final own = node.text
          .replaceAll(
            RegExp(r'[+\-]?\s*[¥￥]?\s*[0-9][0-9,]*(?:\.[0-9]{1,2})?\s*元?'),
            '',
          )
          .trim();
      if (own.length >= 2 && own.length <= 16) addLabel(own);
    }

    CaptureNode? best;
    var bestDistance = 1 << 30;
    final h = (node.bottom - node.top).clamp(1, 1 << 30);
    for (var i = 0; i < _nodes.length; i++) {
      if (i == index) continue;
      final other = _nodes[i];
      final otherText = other.text.trim();
      if (otherText.length < 2 || otherText.length > 20) continue;
      if (AutoCaptureTemplateMatcher.amountOfText(otherText) != null) continue;
      // 上方最近的一行。
      if (other.bottom <= node.top + h * 0.3) {
        final gap = node.top - other.bottom;
        if (gap <= h * 1.8) {
          final overlap =
              (node.right < other.right ? node.right : other.right) -
              (node.left > other.left ? node.left : other.left);
          final minWidth = (node.right - node.left) < (other.right - other.left)
              ? node.right - node.left
              : other.right - other.left;
          if (overlap >= minWidth * 0.25 && gap < bestDistance) {
            best = other;
            bestDistance = gap;
          }
        }
      }
      // 同一行左侧的标签（如「实付款」与金额左右排列）。
      final overlapY =
          (node.bottom < other.bottom ? node.bottom : other.bottom) -
          (node.top > other.top ? node.top : other.top);
      final minHeight = (node.bottom - node.top) < (other.bottom - other.top)
          ? node.bottom - node.top
          : other.bottom - other.top;
      if (overlapY >= minHeight * 0.5 && other.right <= node.left + h * 0.3) {
        final gap = node.left - other.right;
        if (gap >= 0 && gap <= h * 3 && gap < bestDistance) {
          best = other;
          bestDistance = gap;
        }
      }
    }
    if (best != null) addLabel(best.text);
    if (labels.isEmpty && regions.isEmpty) return null;
    return AutoCaptureRule(
      labels: List<String>.unmodifiable(labels),
      regions: List<AssetOcrRegion>.unmodifiable(regions),
    );
  }

  // ---------- 保存 / AI ----------

  Future<void> _persistTemplate(AutoCaptureTemplate template) async {
    final store = const AutoCaptureTemplateStore();
    final updated = await store.upsert(template);
    try {
      await AutoCapturePlatform.setTemplateAnchors(updated);
    } catch (_) {
      // 桌面 / Web 无通道：模板已存本地，下次同步再下发。
    }
    final draft = widget.source.draft;
    if (draft == null) return;
    final base = TransactionCandidate(
      sourceApp: draft.sourceApp ?? '',
      appLabel: draft.appLabel ?? '',
      amount: draft.amount,
      merchant: draft.merchant,
      time: draft.time,
      type: draft.type,
      txId: draft.txId,
      rawText: draft.rawText ?? '',
      confidence: draft.confidence,
      missingFields: [
        for (final f in (draft.missingFields ?? '').split(','))
          if (f.trim().isNotEmpty) f.trim(),
      ],
      captureStatus: draft.captureStatus,
      capturedAt: draft.capturedAt,
      note: draft.note,
      categoryName: draft.suggestedCategoryName,
      categoryMatchScore: draft.suggestedCategoryScore,
      paymentHint: draft.paymentHint,
    );
    final applied = AutoCaptureTemplateMatcher.apply(
      template: template,
      base: base,
      snapshot: widget.source.snapshot,
    );
    await ref
        .read(autoCaptureRepoProvider)
        .updateFields(
          draft.id,
          amount: applied.amount,
          merchant: applied.merchant,
          time: applied.time,
          type: applied.type,
          txId: applied.txId,
          suggestedCategoryName: applied.categoryName,
          paymentHint: applied.paymentHint,
          missingFields: applied.missingFields.join(','),
          confidence: applied.confidence,
          suggestedCategoryScore: applied.categoryMatchScore,
        );
  }

  Future<void> _save() async {
    if (_saving) return;
    final amountIndex = _amountIndex;
    if (amountIndex == null) {
      showXpSnack(context, '请先点选金额所在的文字', error: true);
      return;
    }
    if (_anchorIndexes.isEmpty) {
      showXpSnack(context, '至少选一个页面固定出现的标题文字（锚点）', error: true);
      return;
    }
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      showXpSnack(context, '请输入模板名称', error: true);
      return;
    }
    final categories =
        ref.read(categoriesProvider).valueOrNull ?? const <Category>[];
    final accounts =
        ref.read(accountsProvider).valueOrNull ?? const <Account>[];
    String? categoryName;
    for (final c in categories) {
      if (c.id == _categoryId) {
        categoryName = c.name;
        break;
      }
    }
    String? accountName;
    for (final a in accounts) {
      if (a.id == _accountId) {
        accountName = a.name;
        break;
      }
    }
    final anchors = <String>[];
    for (final i in _anchorIndexes) {
      if (i >= 0 && i < _nodes.length) {
        final text = _nodes[i].text.trim();
        if (text.isNotEmpty && !anchors.contains(text)) anchors.add(text);
      }
    }
    if (anchors.isEmpty) {
      showXpSnack(context, '锚点文字为空，请重新选择', error: true);
      return;
    }
    final template = AutoCaptureTemplate(
      id: genId(),
      name: name,
      packageName: widget.source.packageName,
      anchors: List<String>.unmodifiable(anchors),
      amount: _ruleFor(amountIndex, isAmount: true),
      merchant: _ruleFor(_merchantIndex),
      time: _ruleFor(_timeIndex),
      txId: _ruleFor(_txIdIndex),
      defaultType: _type,
      defaultCategoryName: categoryName,
      defaultAccountName: accountName,
      createdAt: DateTime.now().millisecondsSinceEpoch,
    );
    if (template.amount == null) {
      showXpSnack(context, '金额文字无法生成可用规则，请换一个节点', error: true);
      return;
    }
    setState(() => _saving = true);
    try {
      await _persistTemplate(template);
      if (!mounted) return;
      showXpSnack(context, '已保存模板「$name」');
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showXpSnack(context, '保存失败：$e', error: true);
    }
  }

  Future<void> _openAi() async {
    final categories =
        ref.read(categoriesProvider).valueOrNull ?? const <Category>[];
    final accounts =
        ref.read(accountsProvider).valueOrNull ?? const <Account>[];
    final categoryNames = [
      for (final c in categories)
        if (c.type == 'expense' || c.type == 'income') c.name,
    ];
    final accountNames = [
      for (final a in accounts)
        if (a.enabled) a.name,
    ];
    final prompt = buildAutoCaptureAiPrompt(
      appLabel: widget.source.appLabel,
      packageName: widget.source.packageName,
      categories: categoryNames,
      accounts: accountNames,
    );
    final pasted = await showXpSheet<String>(
      context: context,
      heightFactor: 0.82,
      builder: (_) => _AutoCaptureAiPasteSheet(prompt: prompt),
    );
    if (!mounted || pasted == null || pasted.trim().isEmpty) return;
    final draft = parseAutoCaptureAiDraft(pasted);
    if (draft == null) {
      showXpSnack(context, 'JSON 解析失败：请粘贴 AI 输出的完整 JSON', error: true);
      return;
    }
    final built = buildAutoCaptureAiTemplate(
      draft: draft,
      packageName: widget.source.packageName,
      snapshot: widget.source.snapshot,
      categories: categoryNames,
      accounts: accountNames,
      id: genId(),
      nowMs: DateTime.now().millisecondsSinceEpoch,
    );
    if (!mounted) return;
    if (!built.ok || built.template == null) {
      showXpSnack(context, built.errors.take(3).join('；'), error: true);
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
                '共 ${built.preview.length} 项，确认后保存：',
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
          child: const Text('保存模板'),
        ),
      ],
    );
    if (confirmed != true || !mounted) return;
    setState(() => _saving = true);
    try {
      await _persistTemplate(template);
      if (!mounted) return;
      showXpSnack(context, '已保存模板「${template.name}」');
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showXpSnack(context, '保存失败：$e', error: true);
    }
  }

  // ---------- 构建 ----------

  @override
  Widget build(BuildContext context) {
    final categories =
        ref.watch(categoriesProvider).value ?? const <Category>[];
    final accounts = ref.watch(accountsProvider).value ?? const <Account>[];
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final usable = [
      for (var i = 0; i < _nodes.length && i < 80; i++)
        if (_nodes[i].text.trim().length <= 60) i,
    ];
    final all = [for (var i = 0; i < _nodes.length; i++) i];
    final categoryName = () {
      for (final c in categories) {
        if (c.id == _categoryId) return c.name;
      }
      return '自动';
    }();
    final accountName = () {
      for (final a in accounts) {
        if (a.id == _accountId) return a.name;
      }
      return '自动';
    }();

    return Padding(
      padding: EdgeInsets.only(
        left: XpSpacing.l,
        right: XpSpacing.l,
        bottom: MediaQuery.viewInsetsOf(context).bottom + XpSpacing.m,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '教它识别 · ${widget.source.appLabel}',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: _saving ? null : _openAi,
                icon: const Icon(Icons.auto_awesome_outlined, size: 16),
                label: const Text('AI 建模板'),
              ),
            ],
          ),
          const SizedBox(height: XpSpacing.xs),
          Text(
            '选一下金额 / 商户在这个页面里的文字位置；保存后，同一应用同一页面'
            '再次被识别时优先按这个模板解析。',
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: XpSpacing.s),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _nameCtrl,
                    maxLength: 24,
                    decoration: const InputDecoration(
                      labelText: '模板名称',
                      hintText: '如：美团订单详情',
                      counterText: '',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: XpSpacing.m),
                  _sectionTitle(theme, '金额所在文字（必选）'),
                  _singleChoice(
                    usable,
                    _amountIndex,
                    (v) => setState(() => _amountIndex = v),
                  ),
                  const SizedBox(height: XpSpacing.m),
                  _sectionTitle(theme, '商户 / 对方所在文字（可选）'),
                  _singleChoice(
                    usable,
                    _merchantIndex,
                    (v) => setState(() => _merchantIndex = v),
                  ),
                  const SizedBox(height: XpSpacing.m),
                  _sectionTitle(theme, '时间所在文字（可选）'),
                  _singleChoice(
                    usable,
                    _timeIndex,
                    (v) => setState(() => _timeIndex = v),
                  ),
                  const SizedBox(height: XpSpacing.m),
                  _sectionTitle(theme, '单号所在文字（可选）'),
                  _singleChoice(
                    usable,
                    _txIdIndex,
                    (v) => setState(() => _txIdIndex = v),
                  ),
                  const SizedBox(height: XpSpacing.m),
                  _sectionTitle(theme, '页面固定出现的标题（锚点，至少 1 个）'),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final i in all.take(60))
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 200),
                          child: FilterChip(
                            label: Text(
                              _nodes[i].text.trim(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            selected: _anchorIndexes.contains(i),
                            onSelected: (_) => setState(() {
                              if (!_anchorIndexes.remove(i)) {
                                _anchorIndexes.add(i);
                              }
                            }),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: XpSpacing.m),
                  _sectionTitle(theme, '默认类型'),
                  Wrap(
                    spacing: 6,
                    children: [
                      ChoiceChip(
                        label: const Text('支出'),
                        selected: _type == 'expense',
                        onSelected: (_) => _changeType('expense'),
                      ),
                      ChoiceChip(
                        label: const Text('收入'),
                        selected: _type == 'income',
                        onSelected: (_) => _changeType('income'),
                      ),
                    ],
                  ),
                  const SizedBox(height: XpSpacing.m),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => _pickCategory(categories),
                          child: Text('默认分类：$categoryName'),
                        ),
                      ),
                      const SizedBox(width: XpSpacing.s),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => _pickAccount(accounts),
                          child: Text('默认账户：$accountName'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: XpSpacing.s),
          FilledButton.icon(
            onPressed: _saving ? null : _save,
            icon: _saving
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.save_outlined, size: 18),
            label: const Text('保存模板'),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(ThemeData theme, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: XpSpacing.xs),
      child: Text(
        text,
        style: theme.textTheme.labelLarge?.copyWith(
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _singleChoice(
    List<int> indexes,
    int? selected,
    ValueChanged<int?> onPick,
  ) {
    if (indexes.isEmpty) {
      return Text(
        '没有可选的文字节点',
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      );
    }
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final i in indexes)
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 200),
            child: ChoiceChip(
              label: Text(
                _nodes[i].text.trim(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              selected: selected == i,
              onSelected: (_) => onPick(selected == i ? null : i),
            ),
          ),
      ],
    );
  }

  void _changeType(String next) {
    if (_type == next) return;
    setState(() {
      _type = next;
      _categoryId = null;
    });
  }

  Future<void> _pickCategory(List<Category> categories) async {
    final scoped = categories.where((c) => c.type == _type).toList();
    final choice = await showCategoryPickerSheet(
      context: context,
      categories: scoped,
      selectedId: _categoryId,
      title: '默认分类',
      allLabel: '自动',
    );
    if (!mounted || choice == null) return;
    setState(() => _categoryId = choice.value);
  }

  Future<void> _pickAccount(List<Account> accounts) async {
    final scoped = accounts.where((a) => a.enabled).toList();
    final choice = await showAccountPickerSheet(
      context: context,
      accounts: scoped,
      selectedId: _accountId,
      title: '默认付款账户',
      autoLabel: '自动',
    );
    if (!mounted || choice == null) return;
    setState(() => _accountId = choice.value);
  }
}

/// AI 建模板的粘贴页：复制提示词、粘贴 JSON、回传文本给学习页校验。
class _AutoCaptureAiPasteSheet extends StatefulWidget {
  const _AutoCaptureAiPasteSheet({required this.prompt});

  final String prompt;

  @override
  State<_AutoCaptureAiPasteSheet> createState() =>
      _AutoCaptureAiPasteSheetState();
}

class _AutoCaptureAiPasteSheetState extends State<_AutoCaptureAiPasteSheet> {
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
              'AI 建自动记账模板',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(XpSpacing.l),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '1. 复制提示词，和同一页面截图一起发给支持看图的网页端 AI。',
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
                    '2. 把 AI 返回的 JSON 粘贴到下面，导入时会用本地文字框校准区域并让你确认。',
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
                      hintText:
                          '{"name": "...", "anchors": [...], "amount": {...}}',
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
