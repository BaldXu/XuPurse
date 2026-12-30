import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/enums.dart';
import '../../data/database/app_database.dart';
import '../../domain/location/geo_fix.dart';
import '../../domain/services/location_coordinator.dart';
import '../../domain/services/system_location_service.dart';
import '../../state/providers.dart';
import '../layout/xp_page_scaffold_mixin.dart';
import '../tokens/design_tokens.dart';
import '../widgets/app_icon.dart';
import '../widgets/bill_tile.dart';
import '../widgets/xp_card.dart';
import '../widgets/xp_empty_state.dart';
import '../widgets/xp_glass_menu.dart';
import '../widgets/xp_param_row.dart';
import '../widgets/xp_sheet.dart';
import '../widgets/xp_sliding_segmented.dart';
import '../widgets/xp_snack.dart';

/// 定位的批量处理方式。
enum _LocationMode { keep, clear, custom, current }

/// 批量修改的待应用补丁：null 字段 = 不修改。
class _BatchPatch {
  const _BatchPatch({
    this.type,
    this.categoryId,
    this.accountId,
    this.date,
    this.locationMode = _LocationMode.keep,
    this.locationName,
    this.locationFix,
  });

  final BillType? type;
  final String? categoryId;
  final String? accountId;
  final DateTime? date;
  final _LocationMode locationMode;
  final String? locationName;

  /// 「现在定位」时拿到的系统定位结果（提示确认前已获取）。
  final GeoFix? locationFix;

  bool get isEmpty =>
      type == null &&
      categoryId == null &&
      accountId == null &&
      date == null &&
      locationMode == _LocationMode.keep;
}

BillType? _billTypeOf(String name) {
  for (final t in BillType.values) {
    if (t.name == name) return t;
  }
  return null;
}

/// 该类型下的默认分类：优先 defaultSelect，其次一级分类，最后任意一个。
String? _defaultCategoryId(BillType type, List<Category> categories) {
  final typed = categories.where((c) => c.type == type.name).toList();
  if (typed.isEmpty) return null;
  for (final c in typed) {
    if (c.defaultSelect) return c.id;
  }
  for (final c in typed) {
    if (c.parentId == null) return c.id;
  }
  return typed.first.id;
}

/// 批量编辑页：带搜索页勾选出来的明细，支持多选 / 全选 / 批量修改。
///
/// 批量修改只应用用户明确选中的字段：记账类型、分类、账户、日期、定位。
/// 转账明细不支持改账户 / 分类 / 类型（只应用日期和定位）。
class BillBatchEditPage extends ConsumerStatefulWidget {
  const BillBatchEditPage({super.key, required this.bills});

  final List<Bill> bills;

  @override
  ConsumerState<BillBatchEditPage> createState() => _BillBatchEditPageState();
}

class _BillBatchEditPageState extends ConsumerState<BillBatchEditPage>
    with XpPageScaffold<BillBatchEditPage> {
  late List<Bill> _bills;
  late final Set<String> _selected;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _bills = [...widget.bills];
    _selected = {for (final b in _bills) b.id};
  }

  bool get _allSelected =>
      _bills.isNotEmpty && _bills.every((b) => _selected.contains(b.id));

  void _toggleAll() {
    setState(() {
      if (_allSelected) {
        _selected.clear();
      } else {
        _selected.addAll(_bills.map((b) => b.id));
      }
    });
  }

  void _toggleOne(Bill bill) {
    setState(() {
      if (!_selected.remove(bill.id)) _selected.add(bill.id);
    });
  }

  Category? _categoryOf(List<Category> categories, String? id) {
    if (id == null) return null;
    for (final c in categories) {
      if (c.id == id) return c;
    }
    return null;
  }

  Future<void> _openBatchModify() async {
    if (_busy) return;
    final targets = _bills.where((b) => _selected.contains(b.id)).toList();
    if (targets.isEmpty) return;
    final categories =
        ref.read(categoriesProvider).valueOrNull ?? const <Category>[];
    final accounts =
        ref.read(accountsProvider).valueOrNull ?? const <Account>[];
    final contentKey = GlobalKey<_BatchEditDialogContentState>();
    final patch = await showXpDialog<_BatchPatch>(
      context: context,
      title: '批量修改',
      contentWidget: _BatchEditDialogContent(
        key: contentKey,
        count: targets.length,
        accounts: accounts,
        categories: categories,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('取消'),
        ),
        FilledButton(
          onPressed: () => contentKey.currentState?.save(),
          child: const Text('保存'),
        ),
      ],
    );
    if (patch == null || !mounted) return;
    await _applyPatch(targets, patch);
  }

  Future<void> _applyPatch(List<Bill> targets, _BatchPatch patch) async {
    setState(() => _busy = true);
    final service = ref.read(billServiceProvider);
    final repo = ref.read(billRepoProvider);
    final locationRepo = ref.read(billLocationRepoProvider);
    final categories =
        ref.read(categoriesProvider).valueOrNull ?? const <Category>[];
    final categoryById = {for (final c in categories) c.id: c};
    final now = DateTime.now();

    var updated = 0;
    var skipped = 0;
    var failed = 0;
    var transferSkipped = 0;
    String? firstError;

    for (final bill in targets) {
      try {
        final oldType = _billTypeOf(bill.type) ?? BillType.expense;
        final isTransfer = oldType == BillType.transfer;
        final wantsTypeOrCategory =
            patch.type != null || patch.categoryId != null;

        BillType? nextType;
        String? nextCategoryId;
        String? nextAccountId;
        int? nextTime;

        if (!isTransfer) {
          if (patch.type != null && patch.type != oldType) {
            nextType = patch.type;
            nextCategoryId = patch.categoryId;
          } else if (patch.categoryId != null) {
            final cat = categoryById[patch.categoryId];
            final catType = cat == null ? null : _billTypeOf(cat.type);
            if (catType != null && catType != oldType) nextType = catType;
            nextCategoryId = patch.categoryId;
          }
          if (patch.accountId != null) nextAccountId = patch.accountId;
        } else if (wantsTypeOrCategory || patch.accountId != null) {
          transferSkipped++;
        }

        // 类型变了但没选分类（或选的分类类型不匹配）：用新类型的默认分类兜底。
        if (nextType != null) {
          final cat = _categoryOf(categories, nextCategoryId);
          if (cat == null || cat.type != nextType.name) {
            nextCategoryId = _defaultCategoryId(nextType, categories);
          }
          if (nextCategoryId == null) {
            // 该类型下没有任何可用分类，无法安全改类型。
            skipped++;
            continue;
          }
        }

        if (patch.date != null) {
          final old = DateTime.fromMillisecondsSinceEpoch(bill.time);
          nextTime = DateTime(
            patch.date!.year,
            patch.date!.month,
            patch.date!.day,
            old.hour,
            old.minute,
            old.second,
            old.millisecond,
            old.microsecond,
          ).millisecondsSinceEpoch;
        }

        final touchesBill =
            nextType != null ||
            nextCategoryId != null ||
            nextAccountId != null ||
            nextTime != null;
        if (!touchesBill && patch.locationMode == _LocationMode.keep) {
          skipped++;
          continue;
        }

        if (touchesBill) {
          int? transferToAmount;
          if (isTransfer) {
            // 保留原转账到账金额（手续费差额），避免只改日期时被当成无手续费。
            final fee = await repo.transferFeeOf(bill.id) ?? 0;
            transferToAmount = bill.amount - fee;
          }
          await service.updateBill(
            bill.id,
            type: nextType,
            categoryId: nextCategoryId,
            accountId: nextAccountId,
            time: nextTime,
            transferToAmount: transferToAmount,
          );
        }

        switch (patch.locationMode) {
          case _LocationMode.keep:
            break;
          case _LocationMode.clear:
            await locationRepo.delete(bill.id);
          case _LocationMode.custom:
            await locationRepo.save(
              billId: bill.id,
              name: patch.locationName,
              source: 'manual',
              capturedAt: now.millisecondsSinceEpoch,
            );
          case _LocationMode.current:
            final fix = patch.locationFix;
            if (fix == null) {
              // 没拿到定位结果时不能假装成功（保存前已校验，这里兜底）。
              skipped++;
              continue;
            }
            await locationRepo.save(
              billId: bill.id,
              lat: fix.lat,
              lng: fix.lng,
              accuracy: fix.accuracy,
              name: fix.hasLabel ? fix.displayLabel : null,
              province: fix.province,
              city: fix.city,
              source: fix.source,
              capturedAt: fix.capturedAt.millisecondsSinceEpoch,
            );
        }
        updated++;
      } catch (e) {
        failed++;
        firstError ??= '$e';
      }
    }

    final ids = targets.map((b) => b.id).toList();
    final List<Bill> fresh;
    try {
      fresh = await repo.getByIds(ids);
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      showXpSnack(context, '刷新明细失败：$e', error: true);
      return;
    }
    final freshById = {for (final b in fresh) b.id: b};
    if (!mounted) return;
    setState(() {
      _busy = false;
      _bills = [for (final b in _bills) freshById[b.id] ?? b];
      _selected.removeWhere((id) => !freshById.containsKey(id));
    });

    final parts = <String>[];
    if (updated > 0) parts.add('已修改 $updated 笔');
    if (skipped > 0 && updated == 0 && failed == 0) {
      parts.add('所选内容无法应用到这些明细');
    } else if (skipped > 0) {
      parts.add('$skipped 笔已跳过');
    }
    if (failed > 0) parts.add('$failed 笔失败');
    if (transferSkipped > 0) {
      parts.add('$transferSkipped 笔转账不支持批量改账户/分类/类型');
    }
    final message = parts.isEmpty ? '没有修改任何明细' : parts.join('，');
    showXpSnack(
      context,
      firstError == null ? message : '$message：$firstError',
      error: failed > 0,
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return buildXpScaffold(
      appBar: AppBar(title: const Text('批量编辑')),
      body: Stack(
        children: [
          Positioned.fill(
            child: Column(
              children: [
                _buildSelectAllBar(scheme),
                Expanded(
                  child: _bills.isEmpty
                      ? const Center(
                          child: XpEmptyState(
                            icon: Icons.edit_note,
                            title: '没有可编辑的明细',
                          ),
                        )
                      : ListView(
                          padding: EdgeInsets.fromLTRB(
                            XpSpacing.l,
                            0,
                            XpSpacing.l,
                            48 +
                                10 +
                                XpSpacing.m +
                                MediaQuery.paddingOf(context).bottom,
                          ),
                          children: [
                            XpCard(
                              padding: EdgeInsets.zero,
                              clipBehavior: Clip.antiAlias,
                              child: Column(
                                children: [
                                  for (var i = 0; i < _bills.length; i++) ...[
                                    if (i > 0)
                                      const Divider(height: 1, indent: 56),
                                    BillTile(
                                      bill: _bills[i],
                                      selectable: true,
                                      selected: _selected.contains(
                                        _bills[i].id,
                                      ),
                                      onSelectedChanged: (_) =>
                                          _toggleOne(_bills[i]),
                                      onTap: () => _toggleOne(_bills[i]),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                ),
              ],
            ),
          ),
          Positioned(left: 0, right: 0, bottom: 0, child: _buildBottomBar()),
        ],
      ),
    );
  }

  Widget _buildSelectAllBar(ColorScheme scheme) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        XpSpacing.s,
        XpSpacing.xs,
        XpSpacing.l,
        XpSpacing.xs,
      ),
      child: Row(
        children: [
          Checkbox(
            value: _allSelected,
            onChanged: (_) => _toggleAll(),
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _toggleAll,
            child: Text(
              _allSelected ? '取消全选' : '全选',
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          const Spacer(),
          Text(
            '已选 ${_selected.length} / ${_bills.length} 笔',
            style: Theme.of(
              context,
            ).textTheme.labelMedium?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }

  /// 底部操作按钮：单个悬浮按钮，不再套外层容器。
  Widget _buildBottomBar() {
    final enabled = _selected.isNotEmpty && !_busy;
    return SafeArea(
      top: false,
      child: Padding(
        // 比列表边距再收 10dp（左右各 10dp），按钮整体约窄 20dp。
        padding: const EdgeInsets.fromLTRB(
          XpSpacing.l + 10,
          0,
          XpSpacing.l + 10,
          10,
        ),
        child: SizedBox(
          width: double.infinity,
          height: 48,
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              elevation: 4,
              shape: XpShape.smooth(
                borderRadius: BorderRadius.circular(XpRadius.pill),
              ),
            ),
            onPressed: enabled ? _openBatchModify : null,
            icon: const Icon(Icons.tune),
            label: Text(_busy ? '处理中…' : '批量修改'),
          ),
        ),
      ),
    );
  }
}

enum _TypeChoice { keep, expense, income }

/// 批量修改弹窗内容（居中 Dialog）：只编辑用户选中的字段。
class _BatchEditDialogContent extends StatefulWidget {
  const _BatchEditDialogContent({
    super.key,
    required this.count,
    required this.accounts,
    required this.categories,
  });

  final int count;
  final List<Account> accounts;
  final List<Category> categories;

  @override
  State<_BatchEditDialogContent> createState() =>
      _BatchEditDialogContentState();
}

class _BatchEditDialogContentState extends State<_BatchEditDialogContent> {
  _TypeChoice _typeChoice = _TypeChoice.keep;
  String? _categoryId;
  String? _accountId;
  DateTime? _date;
  _LocationMode _locationMode = _LocationMode.keep;
  final TextEditingController _locationCtrl = TextEditingController();
  bool _locating = false;

  BillType? get _patchType => switch (_typeChoice) {
    _TypeChoice.keep => null,
    _TypeChoice.expense => BillType.expense,
    _TypeChoice.income => BillType.income,
  };

  @override
  void dispose() {
    _locationCtrl.dispose();
    super.dispose();
  }

  Category? _categoryById(String? id) {
    if (id == null) return null;
    for (final c in widget.categories) {
      if (c.id == id) return c;
    }
    return null;
  }

  String _accountName(String id) {
    for (final a in widget.accounts) {
      if (a.id == id) return a.name;
    }
    return id;
  }

  void _setType(_TypeChoice value) {
    setState(() {
      _typeChoice = value;
      final type = _patchType;
      final cat = _categoryById(_categoryId);
      if (type != null && cat != null && cat.type != type.name) {
        _categoryId = null;
      }
    });
  }

  Future<void> _pickDate() async {
    final picked = await showXpDatePicker(
      context: context,
      initialDate: _date ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null || !mounted) return;
    setState(() => _date = picked);
  }

  _BatchPatch _buildPatch() => _BatchPatch(
    type: _patchType,
    categoryId: _categoryId,
    accountId: _accountId,
    date: _date,
    locationMode: _locationMode,
    locationName: _locationMode == _LocationMode.custom
        ? _locationCtrl.text.trim()
        : null,
  );

  String _describePatch(_BatchPatch patch) {
    final lines = <String>[];
    if (patch.type != null) {
      lines.add('• 记账类型：${patch.type == BillType.income ? '收入' : '支出'}');
    }
    if (patch.categoryId != null) {
      lines.add('• 分类：${_categoryById(patch.categoryId)?.name ?? '已选择'}');
    } else if (patch.type != null) {
      lines.add('• 分类：使用该类型的默认分类');
    }
    if (patch.accountId != null) {
      lines.add('• 账户：${_accountName(patch.accountId!)}');
    }
    if (patch.date != null) {
      lines.add(
        '• 日期：${patch.date!.year}年${patch.date!.month}月${patch.date!.day}日',
      );
    }
    switch (patch.locationMode) {
      case _LocationMode.keep:
        break;
      case _LocationMode.clear:
        lines.add('• 定位：清除已有位置');
      case _LocationMode.custom:
        lines.add('• 定位：${patch.locationName}');
      case _LocationMode.current:
        final fix = patch.locationFix;
        lines.add(
          '• 定位：现在定位'
          '${fix == null || fix.displayLabel.isEmpty ? '' : '（${fix.displayLabel}）'}',
        );
    }
    return lines.join('\n');
  }

  String _accessMessage(GeoAccess access) => switch (access) {
    GeoAccess.granted => '',
    GeoAccess.denied => '需要定位权限才能获取当前位置',
    GeoAccess.deniedForever => '定位权限已被永久拒绝，请到系统设置中开启',
    GeoAccess.serviceDisabled => '系统定位服务未开启，请先打开定位',
    GeoAccess.unsupported => '当前设备不支持定位',
  };

  /// 由弹窗「保存」按钮调用：有修改时二次确认，确认后回传补丁。
  Future<void> save() async {
    if (_locating) return;
    var patch = _buildPatch();
    if (patch.isEmpty) {
      showXpSnack(context, '还没有选择要修改的内容');
      return;
    }
    if (patch.locationMode == _LocationMode.custom &&
        (patch.locationName == null || patch.locationName!.isEmpty)) {
      showXpSnack(context, '请输入地点名称', error: true);
      return;
    }
    if (patch.locationMode == _LocationMode.current) {
      final coordinator = LocationCoordinator();
      // 先查权限；没授权就明确发起一次询问（用户主动点的「保存」）。
      var access = await coordinator.access(allowRequest: false);
      if (access == GeoAccess.denied) {
        access = await coordinator.access(
          allowRequest: true,
          forceRequest: true,
        );
      }
      if (!mounted) return;
      if (access != GeoAccess.granted) {
        showXpSnack(context, _accessMessage(access), error: true);
        return;
      }
      setState(() => _locating = true);
      final fix = await coordinator.currentFix();
      if (!mounted) return;
      setState(() => _locating = false);
      if (fix == null) {
        showXpSnack(context, '获取当前位置失败，请稍后重试', error: true);
        return;
      }
      patch = _BatchPatch(
        type: patch.type,
        categoryId: patch.categoryId,
        accountId: patch.accountId,
        date: patch.date,
        locationMode: patch.locationMode,
        locationName: patch.locationName,
        locationFix: fix,
      );
    }
    final ok = await confirmXpDialog(
      context,
      title: '确认批量修改',
      content:
          '将把以下修改应用到选中的 ${widget.count} 笔明细：\n'
          '${_describePatch(patch)}\n\n'
          '保存后账户余额与统计会同步更新，是否确认？',
      confirmLabel: '确认修改',
    );
    if (ok != true || !mounted) return;
    Navigator.of(context).pop(patch);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final mutedStyle = theme.textTheme.labelMedium?.copyWith(
      color: scheme.onSurfaceVariant,
    );

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.58,
      ),
      child: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '已选 ${widget.count} 笔。只修改你选择的项目，未选择的内容保持原样。',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: XpSpacing.m),
              XpCard(
                padding: EdgeInsets.zero,
                clipBehavior: Clip.antiAlias,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        XpSpacing.l,
                        XpSpacing.m,
                        XpSpacing.l,
                        0,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('记账类型', style: mutedStyle),
                          const SizedBox(height: XpSpacing.s),
                          XpSlidingSegmented<_TypeChoice>(
                            items: const [
                              XpSegmentedItem(
                                value: _TypeChoice.keep,
                                label: '不修改',
                              ),
                              XpSegmentedItem(
                                value: _TypeChoice.expense,
                                label: '支出',
                              ),
                              XpSegmentedItem(
                                value: _TypeChoice.income,
                                label: '收入',
                              ),
                            ],
                            selected: _typeChoice,
                            onChanged: _setType,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: XpSpacing.s),
                    // 分类：液态展开，内部保持一级 / 二级层级。
                    XpGlassPopover(
                      width: 300,
                      height: 380,
                      semanticLabel: '选择分类',
                      trigger: XpParamRow(
                        leadingIcon: Icons.category_outlined,
                        label: '分类',
                        value: _categoryById(_categoryId)?.name ?? '不修改',
                      ),
                      contentBuilder: (popoverContext, close) =>
                          _CategoryTreePopover(
                            categories: widget.categories,
                            selectedId: _categoryId,
                            onPicked: (id) {
                              setState(() {
                                _categoryId = id;
                                if (id != null) {
                                  final cat = _categoryById(id);
                                  if (cat != null &&
                                      _typeChoice == _TypeChoice.keep) {
                                    _typeChoice =
                                        cat.type == BillType.income.name
                                        ? _TypeChoice.income
                                        : _TypeChoice.expense;
                                  }
                                }
                              });
                              close();
                            },
                          ),
                    ),
                    const XpParamDivider(),
                    // 账户：液态展开。
                    XpGlassPopover(
                      width: 280,
                      height: 360,
                      semanticLabel: '选择账户',
                      trigger: XpParamRow(
                        leadingIcon: Icons.account_balance_wallet_outlined,
                        label: '账户',
                        value: _accountId == null
                            ? '不修改'
                            : _accountName(_accountId!),
                      ),
                      contentBuilder: (popoverContext, close) =>
                          _AccountPopover(
                            accounts: widget.accounts,
                            selectedId: _accountId,
                            onPicked: (id) {
                              setState(() => _accountId = id);
                              close();
                            },
                          ),
                    ),
                    const XpParamDivider(),
                    XpParamRow(
                      leadingIcon: Icons.event_outlined,
                      label: '日期',
                      value: _date == null
                          ? '不修改'
                          : '${_date!.year}年${_date!.month}月${_date!.day}日',
                      onTap: _pickDate,
                    ),
                    const XpParamDivider(),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        XpSpacing.l,
                        XpSpacing.m,
                        XpSpacing.l,
                        XpSpacing.m,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('定位', style: mutedStyle),
                          const SizedBox(height: XpSpacing.s),
                          XpSlidingSegmented<_LocationMode>(
                            items: const [
                              XpSegmentedItem(
                                value: _LocationMode.keep,
                                label: '不修改',
                              ),
                              XpSegmentedItem(
                                value: _LocationMode.current,
                                label: '现在定位',
                              ),
                              XpSegmentedItem(
                                value: _LocationMode.clear,
                                label: '清除',
                              ),
                              XpSegmentedItem(
                                value: _LocationMode.custom,
                                label: '手动',
                              ),
                            ],
                            selected: _locationMode,
                            onChanged: (v) => setState(() => _locationMode = v),
                          ),
                          if (_locationMode == _LocationMode.current &&
                              !_locating) ...[
                            const SizedBox(height: XpSpacing.xs),
                            Text(
                              '保存时会先请求定位权限，再获取当前位置。',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                          if (_locating) ...[
                            const SizedBox(height: XpSpacing.s),
                            const LinearProgressIndicator(minHeight: 2),
                            const SizedBox(height: XpSpacing.xs),
                            Text(
                              '正在获取当前位置…',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                          if (_locationMode == _LocationMode.custom) ...[
                            const SizedBox(height: XpSpacing.s),
                            TextField(
                              controller: _locationCtrl,
                              maxLength: 20,
                              textInputAction: TextInputAction.done,
                              decoration: const InputDecoration(
                                labelText: '地点名称',
                                hintText: '如：公司楼下、深圳',
                                counterText: '',
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 分类液态弹层内容：一级分类可展开出该一级下的二级分类。
class _CategoryTreePopover extends StatefulWidget {
  const _CategoryTreePopover({
    required this.categories,
    required this.selectedId,
    required this.onPicked,
  });

  final List<Category> categories;
  final String? selectedId;
  final ValueChanged<String?> onPicked;

  @override
  State<_CategoryTreePopover> createState() => _CategoryTreePopoverState();
}

class _CategoryTreePopoverState extends State<_CategoryTreePopover> {
  String? _expandedId;

  static int _bySort(Category a, Category b) =>
      a.sort != b.sort ? a.sort.compareTo(b.sort) : a.name.compareTo(b.name);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final typed = widget.categories
        .where(
          (c) =>
              c.type == BillType.expense.name || c.type == BillType.income.name,
        )
        .toList();
    final childrenByParent = <String, List<Category>>{};
    for (final c in typed) {
      final pid = c.parentId;
      if (pid == null) continue;
      childrenByParent.putIfAbsent(pid, () => []).add(c);
    }
    for (final list in childrenByParent.values) {
      list.sort(_bySort);
    }

    final rows = <Widget>[];
    rows.add(_header('不改分类'));
    rows.add(
      _optionRow(
        title: '不修改',
        selected: widget.selectedId == null,
        onTap: () => widget.onPicked(null),
      ),
    );
    for (final type in [BillType.expense, BillType.income]) {
      final parents =
          typed.where((c) => c.parentId == null && c.type == type.name).toList()
            ..sort(_bySort);
      if (parents.isEmpty) continue;
      rows.add(_header(type == BillType.expense ? '支出分类' : '收入分类'));
      for (final p in parents) {
        final kids = childrenByParent[p.id] ?? const <Category>[];
        final expanded = _expandedId == p.id;
        rows.add(
          InkWell(
            onTap: () {
              if (kids.isEmpty) {
                widget.onPicked(p.id);
              } else {
                setState(() => _expandedId = expanded ? null : p.id);
              }
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: XpSpacing.m,
                vertical: XpSpacing.s,
              ),
              child: Row(
                children: [
                  AppIcon(name: p.icon, size: 20),
                  const SizedBox(width: XpSpacing.s),
                  Expanded(
                    child: Text(
                      p.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: widget.selectedId == p.id
                            ? FontWeight.w600
                            : FontWeight.w400,
                      ),
                    ),
                  ),
                  if (widget.selectedId == p.id)
                    Icon(Icons.check_rounded, size: 18, color: scheme.primary),
                  if (kids.isNotEmpty) ...[
                    const SizedBox(width: XpSpacing.xs),
                    Icon(
                      expanded ? Icons.expand_less : Icons.expand_more,
                      size: 20,
                      color: scheme.onSurfaceVariant,
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
        if (expanded) {
          rows.add(
            _optionRow(
              title: '仅用一级分类「${p.name}」',
              selected: widget.selectedId == p.id,
              indent: XpSpacing.l,
              onTap: () => widget.onPicked(p.id),
            ),
          );
          for (final k in kids) {
            rows.add(
              _optionRow(
                title: k.name,
                selected: widget.selectedId == k.id,
                indent: XpSpacing.l,
                leading: AppIcon(name: k.icon, size: 18),
                onTap: () => widget.onPicked(k.id),
              ),
            );
          }
        }
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            XpSpacing.l,
            XpSpacing.s,
            XpSpacing.l,
            XpSpacing.xs,
          ),
          child: Text(
            '选择分类',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Divider(height: 1, color: scheme.outlineVariant.withValues(alpha: .4)),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.only(bottom: XpSpacing.s),
            children: rows,
          ),
        ),
      ],
    );
  }

  Widget _header(String title) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        XpSpacing.m,
        XpSpacing.m,
        XpSpacing.m,
        XpSpacing.xs,
      ),
      child: Text(
        title,
        style: theme.textTheme.labelSmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _optionRow({
    required String title,
    required bool selected,
    required VoidCallback onTap,
    double indent = 0,
    Widget? leading,
  }) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          XpSpacing.m + indent,
          XpSpacing.s,
          XpSpacing.m,
          XpSpacing.s,
        ),
        child: Row(
          children: [
            if (leading != null) ...[
              leading,
              const SizedBox(width: XpSpacing.s),
            ],
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ),
            if (selected)
              Icon(Icons.check_rounded, size: 18, color: scheme.primary),
          ],
        ),
      ),
    );
  }
}

/// 账户液态弹层内容。
class _AccountPopover extends StatelessWidget {
  const _AccountPopover({
    required this.accounts,
    required this.selectedId,
    required this.onPicked,
  });

  final List<Account> accounts;
  final String? selectedId;
  final ValueChanged<String?> onPicked;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final sorted = [...accounts]..sort((a, b) => a.name.compareTo(b.name));

    Widget row(String title, String? id, {Widget? leading}) {
      final selected = selectedId == id;
      return InkWell(
        onTap: () => onPicked(id),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: XpSpacing.m,
            vertical: XpSpacing.s,
          ),
          child: Row(
            children: [
              if (leading != null) ...[
                leading,
                const SizedBox(width: XpSpacing.s),
              ],
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ),
              if (selected)
                Icon(Icons.check_rounded, size: 18, color: scheme.primary),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            XpSpacing.l,
            XpSpacing.s,
            XpSpacing.l,
            XpSpacing.xs,
          ),
          child: Text(
            '选择账户',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Divider(height: 1, color: scheme.outlineVariant.withValues(alpha: .4)),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.only(bottom: XpSpacing.s),
            children: [
              row('不修改', null, leading: const Icon(Icons.block, size: 18)),
              for (final a in sorted)
                row(a.name, a.id, leading: AppIcon(name: a.icon, size: 20)),
            ],
          ),
        ),
      ],
    );
  }
}
