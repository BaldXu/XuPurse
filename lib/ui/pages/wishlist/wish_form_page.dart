import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors.dart';
import '../../../core/utils/amount.dart';
import '../../../core/utils/money_display.dart';
import '../../../data/database/app_database.dart';
import '../../../domain/wish/wish_models.dart';
import '../../../state/providers.dart';
import '../../layout/xp_page_scaffold_mixin.dart';
import '../../tokens/design_tokens.dart';
import '../../widgets/wish_liquid_image.dart';
import '../../widgets/xp_button.dart';
import '../../widgets/xp_card.dart';
import '../../widgets/xp_list.dart';
import '../../widgets/xp_snack.dart';

/// 新建 / 编辑愿望。编辑只改名称、备注和图片；价格变更必须去详情页新增
/// 一条价格记录，保证历史价格不被覆盖。
class WishFormPage extends ConsumerStatefulWidget {
  const WishFormPage({super.key, this.initial});

  /// null = 新建；非空 = 编辑对应愿望。
  final WishSummary? initial;

  @override
  ConsumerState<WishFormPage> createState() => _WishFormPageState();
}

class _WishFormPageState extends ConsumerState<WishFormPage>
    with XpPageScaffold<WishFormPage> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _noteCtrl;
  late final TextEditingController _priceCtrl;

  Uint8List? _pickedBytes;
  bool _removeImage = false;
  bool _saving = false;

  bool get _editing => widget.initial != null;

  Wish? get _wish => widget.initial?.wish;

  @override
  void initState() {
    super.initState();
    final wish = _wish;
    _titleCtrl = TextEditingController(text: wish?.title ?? '');
    _noteCtrl = TextEditingController(text: wish?.note ?? '');
    _priceCtrl = TextEditingController();
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _noteCtrl.dispose();
    _priceCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        withData: true,
      );
      final bytes = result?.files.isEmpty ?? true
          ? null
          : result!.files.first.bytes;
      if (bytes == null || bytes.isEmpty || !mounted) return;
      setState(() {
        _pickedBytes = bytes;
        _removeImage = false;
      });
    } catch (e) {
      if (!mounted) return;
      showXpSnack(context, '选择图片失败：$e', error: true);
    }
  }

  void _clearImage() {
    setState(() {
      _pickedBytes = null;
      _removeImage = true;
    });
  }

  bool get _hasVisibleImage =>
      _pickedBytes != null || (_wish?.imagePath != null && !_removeImage);

  Future<void> _save() async {
    if (_saving) return;
    final title = _titleCtrl.text.trim();
    if (title.isEmpty) {
      showXpSnack(context, '先给愿望起个名字吧', error: true);
      return;
    }
    int? price;
    if (!_editing) {
      price = parseYuanInput(_priceCtrl.text);
      if (price == null || price <= 0) {
        showXpSnack(context, '请输入大于 0 的当前价格', error: true);
        return;
      }
    }
    setState(() => _saving = true);
    try {
      final service = ref.read(wishServiceProvider);
      final note = _noteCtrl.text;
      if (_editing) {
        await service.updateWish(
          _wish!.id,
          title: title,
          note: note,
          imageBytes: _pickedBytes,
          removeImage: _removeImage,
        );
        if (!mounted) return;
        Navigator.of(context).pop(true);
      } else {
        final id = await service.createWish(
          title: title,
          price: price!,
          note: note,
          currencyCode: ref.read(baseCurrencyProvider).valueOrNull ?? 'CNY',
          imageBytes: _pickedBytes,
        );
        if (!mounted) return;
        Navigator.of(context).pop(id);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showXpSnack(
        context,
        e is AppException ? e.message : '保存失败：$e',
        error: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final initial = widget.initial;
    final existingPath = _wish?.imagePath;
    final hasImage = _hasVisibleImage;
    final currency =
        _wish?.currencyCode ??
        (ref.watch(baseCurrencyProvider).valueOrNull ?? 'CNY');

    Widget preview;
    if (_pickedBytes != null) {
      preview = WishLiquidImage(
        progress: 1,
        imageBytes: _pickedBytes,
        animate: false,
        borderRadius: BorderRadius.circular(XpRadius.m),
        cacheWidth: 720,
      );
    } else if (existingPath != null && !_removeImage) {
      preview = WishImageByPath(
        path: existingPath,
        progress: 1,
        animate: false,
        borderRadius: BorderRadius.circular(XpRadius.m),
        cacheWidth: 720,
      );
    } else {
      preview = WishLiquidImage(
        progress: 1,
        animate: false,
        borderRadius: BorderRadius.circular(XpRadius.m),
      );
    }

    return buildXpScaffold(
      appBar: AppBar(
        title: Text(_editing ? '编辑愿望' : '新愿望'),
        actions: [
          TextButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(
                    _editing ? '保存' : '创建',
                    style: TextStyle(
                      color: scheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
          ),
          const SizedBox(width: XpSpacing.s),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          XpSpacing.l,
          XpSpacing.m,
          XpSpacing.l,
          32 + MediaQuery.paddingOf(context).bottom,
        ),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        children: [
          const _FormSectionLabel('封面'),
          XpCard(
            padding: const EdgeInsets.all(XpSpacing.l),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 220),
                    child: AspectRatio(aspectRatio: 4 / 5, child: preview),
                  ),
                ),
                const SizedBox(height: XpSpacing.l),
                Row(
                  children: [
                    Expanded(
                      child: XpButton(
                        icon: hasImage
                            ? Icons.photo_library_outlined
                            : Icons.add_photo_alternate_outlined,
                        onPressed: _saving ? null : _pickImage,
                        child: Text(hasImage ? '更换图片' : '从相册选择'),
                      ),
                    ),
                    if (hasImage) ...[
                      const SizedBox(width: XpSpacing.s),
                      Expanded(
                        child: XpButton(
                          icon: Icons.delete_outline,
                          onPressed: _saving ? null : _clearImage,
                          child: const Text('移除'),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: XpSpacing.s),
                Text(
                  '图片只保存在本机，不参与备份；换机恢复后缺失的图片会显示占位图。',
                  style: textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const _FormSectionLabel('愿望信息'),
          XpCard(
            padding: const EdgeInsets.all(XpSpacing.l),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _FieldLabel(text: '愿望名称'),
                const SizedBox(height: XpSpacing.xs),
                TextField(
                  controller: _titleCtrl,
                  textInputAction: TextInputAction.next,
                  maxLength: 80,
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                  decoration: InputDecoration(
                    hintText: '例如：下一台相机',
                    hintStyle: textTheme.titleMedium?.copyWith(
                      color: scheme.onSurfaceVariant.withValues(alpha: 0.6),
                      fontWeight: FontWeight.w400,
                    ),
                    counterText: '',
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
                const SizedBox(height: XpSpacing.m),
                const XpRowDivider(inset: 0),
                const SizedBox(height: XpSpacing.m),
                if (_editing) ...[
                  _FieldLabel(text: '当前价格'),
                  const SizedBox(height: XpSpacing.xs),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            initial?.latestPrice == null
                                ? '还没有价格记录'
                                : formatMoney(
                                    initial!.latestPrice!,
                                    initial.wish.currencyCode,
                                  ),
                            style: textTheme.titleLarge
                                ?.copyWith(fontWeight: FontWeight.w600)
                                .tabular,
                          ),
                        ),
                      ),
                      const SizedBox(width: XpSpacing.s),
                      Text(
                        '在详情页记录新价格',
                        style: textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: XpSpacing.xs),
                  Text(
                    '价格变化只新增历史记录，不覆盖旧记录。',
                    style: textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ] else ...[
                  _FieldLabel(text: '当前价格'),
                  const SizedBox(height: XpSpacing.xs),
                  Row(
                    children: [
                      Text(
                        currencyPrefix(currency),
                        style: textTheme.titleLarge?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(width: XpSpacing.xs),
                      Expanded(
                        child: TextField(
                          controller: _priceCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                              RegExp(r'^\d*\.?\d{0,2}'),
                            ),
                          ],
                          textInputAction: TextInputAction.next,
                          style: textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w600)
                              .tabular,
                          decoration: InputDecoration(
                            hintText: '0.00',
                            hintStyle: textTheme.titleLarge?.copyWith(
                              color: scheme.onSurfaceVariant.withValues(
                                alpha: 0.5,
                              ),
                              fontWeight: FontWeight.w400,
                            ),
                            border: InputBorder.none,
                            isDense: true,
                            contentPadding: EdgeInsets.zero,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: XpSpacing.xs),
                  Text(
                    '创建时会自动保存第一条价格记录，之后价格变化会保留历史。',
                    style: textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
                const SizedBox(height: XpSpacing.m),
                const XpRowDivider(inset: 0),
                const SizedBox(height: XpSpacing.m),
                _FieldLabel(text: '备注（可选）'),
                const SizedBox(height: XpSpacing.xs),
                TextField(
                  controller: _noteCtrl,
                  maxLines: 3,
                  minLines: 2,
                  textInputAction: TextInputAction.newline,
                  style: textTheme.bodyLarge,
                  decoration: InputDecoration(
                    hintText: '为什么想要它，或者想对未来的自己说点什么',
                    hintStyle: textTheme.bodyLarge?.copyWith(
                      color: scheme.onSurfaceVariant.withValues(alpha: 0.6),
                    ),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: XpSpacing.l),
          Text(
            '创建后可以继续记录价格、存钱，进度会自动计算。',
            textAlign: TextAlign.center,
            style: textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Theme.of(context).textTheme.labelMedium?.copyWith(
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    );
  }
}

class _FormSectionLabel extends StatelessWidget {
  const _FormSectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        XpSpacing.xs,
        XpSpacing.l,
        XpSpacing.xs,
        XpSpacing.s,
      ),
      child: Text(
        text,
        style: Theme.of(
          context,
        ).textTheme.labelMedium?.copyWith(color: scheme.onSurfaceVariant),
      ),
    );
  }
}
