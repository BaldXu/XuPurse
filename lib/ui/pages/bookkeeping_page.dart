import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/constants/enums.dart';
import '../../core/utils/amount.dart';
import '../../core/utils/amount_expression.dart';
import '../../core/utils/bill_extra.dart';
import '../../data/database/app_database.dart';
import '../../domain/location/geo_fix.dart';
import '../../domain/services/currency_service.dart';
import '../../domain/services/location_coordinator.dart';
import '../../state/location_precision_provider.dart';
import '../../state/default_account_provider.dart';
import '../../state/keyboard_haptic_provider.dart';
import '../../state/providers.dart';
import '../layout/xp_page_scaffold_mixin.dart';
import '../tokens/currency_meta.dart';
import '../tokens/design_tokens.dart';
import '../widgets/app_icon.dart';
import '../widgets/category_icon_picker.dart';
import '../widgets/xp_card.dart';
import '../widgets/xp_location_wait_dialog.dart';
import '../widgets/xp_param_row.dart';
import '../widgets/xp_picker_sheet.dart';
import '../widgets/xp_sheet.dart';
import '../widgets/xp_sliding_segmented.dart';
import '../widgets/xp_snack.dart';

/// 数字键盘按键高度。
const double _keyHeight = 60;

/// 键盘按键之间的间隙（相邻键各留一半内边距，合计 [_keyGap]）。
const double _keyGap = 10;

/// 键盘内金额显示行高度。
const double _amountRowHeight = 35;

/// 键盘底部额外空白：内容不变，仅把键盘整体上顶，
/// 避免数字键贴近全面屏手势区 / 底部导航。
const double _keyboardBottomSpace = 50;

/// 分类网格列数与单元格宽高比。
const int _categoryColumns = 5;
const double _categoryAspect = 0.95;

/// 备注 / 手续费内嵌输入框宽度。
const double _inlineFieldWidth = 160;

/// 分类选中态的描边宽度。
const double _cellBorderWidth = 1.5;

/// 记账页的预填值（新建账单时使用）。
///
/// 供「自动记账结果页」这类入口把识别结果直接带进标准记账页，
/// 用户在同一个页面里改完保存，保存后由 [BookkeepingPage.onSaved] 回传账单 id。
class BookkeepingPrefill {
  const BookkeepingPrefill({
    required this.amount,
    this.type = BillType.expense,
    this.categoryId,
    this.accountId,
    this.date,
    this.comment,
  });

  /// 万分之元；<= 0 表示留空让用户自己填。
  final int amount;

  final BillType type;
  final String? categoryId;
  final String? accountId;
  final DateTime? date;
  final String? comment;
}

/// 记账页：支出 / 收入 / 转账 + 二级分类 + 明细参数 + 独立数字键盘。
///
/// 进入页面不自动弹出键盘；点击顶部金额区或页面右下角可上下拖拽的悬浮
/// 按钮唤起键盘。
/// 键盘「确认」与标题栏右上角「保存」等价：均提交整笔账单并关闭本页。
/// [initialBill] 非空时为编辑模式（保存走 updateBill）。
class BookkeepingPage extends ConsumerStatefulWidget {
  const BookkeepingPage({
    super.key,
    this.initialBill,
    this.listId,
    this.prefill,
    this.onSaved,
  });

  final Bill? initialBill;

  /// 非空时表示「在某个消费清单里记一笔」，保存后自动加入该清单。
  final String? listId;

  /// 新建时的预填值（分类/账户/金额/日期/备注），[initialBill] 非空时忽略。
  final BookkeepingPrefill? prefill;

  /// 保存成功后回传账单 id（页面随后自行关闭）。
  ///
  /// 用回调而不是 pop 返回值：本页既可能被 `XpRoute<void>` 直接 push，
  /// 也可能被带类型的入口 push，回调不会踩到路由返回值类型不匹配。
  final void Function(String billId)? onSaved;

  /// 全库统一样式进入本页（[XpRoute] 转场）。
  static Future<void> push(BuildContext context, {Bill? bill, String? listId}) {
    return Navigator.of(context).push(
      XpRoute<void>(
        builder: (_) => BookkeepingPage(initialBill: bill, listId: listId),
      ),
    );
  }

  @override
  ConsumerState<BookkeepingPage> createState() => _BookkeepingPageState();
}

class _BookkeepingPageState extends ConsumerState<BookkeepingPage>
    with XpPageScaffold<BookkeepingPage> {
  late BillType _type;
  // 金额局部刷新：键盘按键只更新 notifier + 金额显示区，不再整页 setState
  final ValueNotifier<String> _amountText = ValueNotifier('');
  String? _parentId;
  String? _subId;

  /// 预填分类：分类流就绪后在 [_ensureDefaultCategory] 里一次性落到 _parentId/_subId。
  String? _prefillCategoryId;
  String? _accountId;
  String? _incomeAccountId;
  final _feeController = TextEditingController();
  DateTime _date = DateTime.now();
  final _commentController = TextEditingController();

  /// 退款输入框（仅支出；空 / 0 = 无退款）。
  /// 退款不写进账单 amount——原支出金额保持不变，退款落 refunds 表。
  final _refundController = TextEditingController();

  final Set<String> _tagIds = {};

  /// 不计入收支：仅记流水与余额，不参与收入/支出统计。
  bool _excludeFromStats = false;

  /// 记账币种（[CurrencyService.supportedCodes]；null = 跟随账户币种）。
  String? _currencyCode;

  /// 键盘弹窗是否已打开（防重复弹出，也便于确认时判断是否需要先关弹窗）。
  bool _keyboardOpen = false;

  /// 键盘弹窗关闭的 future：确认后需等弹窗滑出，再关闭本页。
  Future<void>? _keyboardFuture;

  /// 本次键盘是否启用按键震动（打开键盘时按「键盘震动」偏好快照）。
  bool _hapticOn = true;

  /// 本次要记录的位置（IP 城市级 / 系统定位 / 手动输入，统一模型）。
  GeoFix? _fix;

  /// 「记录位置」开关：关 = 这笔完全不定位、保存时不写位置。
  /// 新增时默认跟随设置里的档位，编辑时按已有位置记录判断。
  bool _recordLocation = false;

  /// 自动定位进行中（只影响文案，绝不阻塞输入与保存）。
  bool _locating = false;

  /// 用户手动输入过地点：之后迟到的自动定位结果不再覆盖它。
  bool _manualLocked = false;

  /// 三级定位调度器（懒创建，不用定位的页面不建 HTTP client）。
  LocationCoordinator? _coordinator;

  LocationCoordinator get _coord => _coordinator ??= LocationCoordinator();

  /// 进入页面时快照的定位档位（中途改设置不影响本次账目）。
  LocationPrecision _precision = LocationPrecision.off;

  /// 展示用地点文案；无位置时为 null。
  String? get _placeLabel {
    final fix = _fix;
    if (fix == null) return null;
    final label = fix.displayLabel;
    return label.isEmpty ? null : label;
  }

  /// 带精度的地点文案（如「中国-深圳 · ±45 米」）。
  String? get _placeLabelWithAccuracy => _fix?.displayLabelWithAccuracy;

  bool get _isEdit => widget.initialBill != null;

  @override
  void initState() {
    super.initState();
    final bill = widget.initialBill;
    // 定位档位在进入页面时快照（中途改设置不影响本次账目）。
    _precision = ref.read(locationPrecisionProvider);
    _recordLocation = bill == null && _precision.isOn;
    final prefill = bill == null ? widget.prefill : null;
    _type = bill != null
        ? BillType.values.byName(bill.type)
        : (prefill?.type ?? BillType.expense);
    // 分类 / 账户流就绪时补选默认项（原逻辑写在 build 内，已移出）
    ref.listenManual(
      categoriesProvider,
      (_, __) => _ensureDefaultCategory(),
      fireImmediately: true,
    );
    ref.listenManual(
      accountsProvider,
      (_, __) => _ensureDefaultAccount(),
      fireImmediately: true,
    );
    if (bill != null) {
      // 外币账单编辑时显示原外币金额（保存时按当前汇率重新换算）
      _amountText.value =
          bill.currencyCode != null && bill.currencyAmount != null
          ? formatYuan(bill.currencyAmount!)
          : formatYuan(bill.amount);
      _parentId = bill.categoryId;
      _accountId = bill.accountId;
      _incomeAccountId = bill.incomeAccountId;
      _commentController.text = bill.comment ?? '';
      _date = DateTime.fromMillisecondsSinceEpoch(bill.time);
      _currencyCode = bill.currencyCode;
      _excludeFromStats = BillExtra.fromJson(bill.extra).excludeFromStats;
      if (bill.type == BillType.transfer.name) _loadTransferFee();
      if (bill.type == BillType.expense.name) _loadRefund();
      _loadTags();
    }
    if (prefill != null) {
      if (prefill.amount > 0) {
        _amountText.value = formatYuan(prefill.amount);
      }
      _accountId = prefill.accountId;
      _commentController.text = prefill.comment ?? '';
      if (prefill.date != null) _date = prefill.date!;
      _prefillCategoryId = prefill.categoryId;
      _applyPrefillCategory();
    }
    // 位置：编辑时读已有；新增时按设置档位在后台起定位。
    WidgetsBinding.instance.addPostFrameCallback((_) => _initPlace());
  }

  /// 初始化位置：编辑取既有记录，新增按档位后台定位（不阻塞页面）。
  Future<void> _initPlace() async {
    if (_isEdit) {
      final loc = await ref
          .read(billLocationRepoProvider)
          .getByBillId(widget.initialBill!.id);
      if (!mounted) return;
      setState(() {
        _recordLocation = loc != null;
        if (loc == null) return;
        _fix = GeoFix(
          lat: loc.lat,
          lng: loc.lng,
          accuracy: loc.accuracy,
          source: loc.source,
          capturedAt: DateTime.fromMillisecondsSinceEpoch(loc.capturedAt),
          name: loc.name,
          city: loc.city,
          province: loc.province,
        );
        _manualLocked = loc.source == LocationSource.manual;
      });
      return;
    }
    if (!_precision.isOn) {
      if (mounted) setState(() => _recordLocation = false);
      return;
    }
    setState(() => _recordLocation = true);
    unawaited(_startLocate());
  }

  /// 后台定位：IP 城市级 +（档位允许时）快速系统定位两路并发，
  /// 谁先回来先显示，最终按质量择优。全程静默失败，不打扰用户。
  Future<void> _startLocate({bool force = false}) async {
    if (_locating || !_precision.isOn) return;
    setState(() => _locating = true);
    final coord = _coord;
    final wantsSystem = _precision.usesSystem;
    try {
      await Future.wait<void>([
        coord.ipFix(force: force).then(_mergeFix),
        if (wantsSystem) coord.fastFix().then(_mergeFix),
      ]);
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  /// 合并一路定位结果：质量择优 + 补地名，手动输入过后不再覆盖。
  void _mergeFix(GeoFix? incoming) {
    if (incoming == null || !mounted || _manualLocked || !_recordLocation) {
      return;
    }
    setState(() {
      final current = _fix;
      final best = pickBetterFix(current, incoming);
      // 地名可能只来自另一路（系统定位没有地名，IP 有），补齐展示。
      _fix = best == null
          ? incoming
          : best.withLabelsFrom(current).withLabelsFrom(incoming);
    });
  }

  /// 切换「记录位置」：打开时立刻补一次定位，关闭即放弃本次位置。
  void _setRecordLocation(bool value) {
    setState(() => _recordLocation = value);
    if (value && _fix == null && !_locating) {
      unawaited(_startLocate(force: true));
    }
  }

  /// 位置操作面板：重新定位 / 仅城市级 / 手输 / 清除。
  Future<void> _pickPlace() async {
    final action = await showXpSheet<String>(
      context: context,
      wrapContent: true,
      builder: (sheetCtx) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_precision.usesSystem)
            ListTile(
              leading: const AppIcon(icon: Icons.my_location),
              title: const Text('重新定位'),
              subtitle: const Text('请求一次系统定位，精度由系统决定'),
              onTap: () => Navigator.of(sheetCtx).pop('locate'),
            ),
          ListTile(
            leading: const AppIcon(icon: Icons.language),
            title: const Text('仅城市级（IP）'),
            subtitle: const Text('通过 IP 识别城市（如「中国-深圳」）'),
            enabled: _precision.isOn,
            onTap: () => Navigator.of(sheetCtx).pop('ip'),
          ),
          ListTile(
            leading: const AppIcon(icon: Icons.edit_location_alt_outlined),
            title: const Text('手动输入地点'),
            onTap: () => Navigator.of(sheetCtx).pop('manual'),
          ),
          if (_placeLabel != null)
            ListTile(
              leading: const AppIcon(icon: Icons.close),
              title: const Text('清除位置'),
              onTap: () => Navigator.of(sheetCtx).pop('clear'),
            ),
          const SizedBox(height: XpSpacing.s),
        ],
      ),
    );
    if (action == null || !mounted) return;
    switch (action) {
      case 'locate':
        await _startLocate(force: true);
      case 'ip':
        _manualLocked = false;
        final fix = await _coord.ipFix(force: true);
        _mergeFix(fix);
      case 'manual':
        await _promptManualPlace();
      case 'clear':
        setState(() {
          _fix = null;
          _manualLocked = true;
        });
    }
  }

  /// 手动输入地点名（空内容 = 清除）。
  Future<void> _promptManualPlace() async {
    final ctrl = TextEditingController(text: _placeLabel ?? '');
    final input = await showXpDialog<String>(
      context: context,
      title: '输入地点',
      contentWidget: TextField(
        controller: ctrl,
        autofocus: true,
        maxLength: 20,
        textInputAction: TextInputAction.done,
        onSubmitted: (v) => Navigator.of(context).pop(v),
        decoration: const InputDecoration(
          labelText: '地点名称',
          hintText: '如：公司楼下、深圳',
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
          child: const Text('确定'),
        ),
      ],
    );
    ctrl.dispose();
    if (input == null || !mounted) return;
    final name = input.trim();
    setState(() {
      _manualLocked = name.isNotEmpty;
      _fix = name.isEmpty
          ? null
          : GeoFix(
              source: LocationSource.manual,
              capturedAt: DateTime.now(),
              name: name,
            );
    });
  }

  /// 预填分类落地：分类流就绪后把预填分类映射到 _parentId/_subId。
  ///
  /// 分类可能还没加载完：返回 false 时保留 [_prefillCategoryId]，
  /// 等 provider 就绪后 [_ensureDefaultCategory] 再试一次。
  bool _applyPrefillCategory() {
    final wanted = _prefillCategoryId;
    if (wanted == null) return false;
    final all = ref.read(categoriesProvider).valueOrNull ?? const <Category>[];
    if (all.isEmpty) return false;
    for (final c in all) {
      if (c.id != wanted) continue;
      _parentId = c.parentId ?? c.id;
      final hasSubs = all.any((x) => x.parentId == c.id);
      // 叶子分类直接选中；一级分类有子分类时留给用户选二级。
      _subId = c.parentId == null ? (hasSubs ? null : c.id) : c.id;
      _prefillCategoryId = null;
      return true;
    }
    // 预填分类不在当前账本（换账本/被删）：清掉，回到默认分类。
    _prefillCategoryId = null;
    return false;
  }

  /// 无选中时兜底默认分类（从 build 内移出，避免构建期间写状态）。
  void _ensureDefaultCategory() {
    if (_applyPrefillCategory()) return;
    if (_parentId != null) return;
    final all = ref.read(categoriesProvider).valueOrNull ?? const <Category>[];
    if (_type == BillType.transfer) {
      // 转账：不展示分类选择，兜底直接用转账一级分类（而非误落到收入分类），
      // 与导入 mapper 的 fallbackCategoryId(transfer, ['transfer']) 一致。
      final transfer = all.firstWhere(
        (c) => c.type == BillType.transfer.name && c.parentId == null,
        orElse: () => const Category(
          id: '',
          name: '',
          type: '',
          customName: false,
          defaultSelect: false,
          sort: 0,
          createdAt: 0,
          updatedAt: 0,
        ),
      );
      if (transfer.id.isNotEmpty) _parentId = transfer.id;
      return;
    }
    final type = _type == BillType.expense ? BillType.expense : BillType.income;
    final parents = all
        .where((c) => c.type == type.name && c.parentId == null)
        .toList();
    if (parents.isEmpty) return;
    final def = all.firstWhere(
      (c) => c.type == type.name && c.defaultSelect,
      orElse: () => parents.first,
    );
    _parentId = def.id;
    // 一级分类没有子分类时直接视为已选中，保存时无需再点
    final hasSubs = all.any((c) => c.type == type.name && c.parentId == def.id);
    if (!hasSubs) _subId = def.id;
  }

  /// 无选中时兜底默认账户：优先用「设置 - 默认账户」里的偏好，
  /// 未设置或账户已不在当前账本时取第一个可用账户（见 docs/modules.md）。
  void _ensureDefaultAccount() {
    // 转账的转出 / 转入需用户显式选择，不做兜底
    if (_type == BillType.transfer) return;
    if (_accountOf(_accountId) != null) return;
    final accounts =
        ref.read(accountsProvider).valueOrNull ?? const <Account>[];
    if (accounts.isEmpty) return;
    final prefs = ref.read(defaultAccountProvider);
    final preferred = _type == BillType.expense
        ? prefs.expenseAccountId
        : prefs.incomeAccountId;
    _accountId = _accountOf(preferred)?.id ?? accounts.first.id;
    // 账户变化后回到跟随账户币种
    _currencyCode = null;
  }

  /// 编辑模式：回填账单标签（避免保存时清空原标签）。
  Future<void> _loadTags() async {
    final bill = widget.initialBill;
    if (bill == null) return;
    final ids = await ref.read(billRepoProvider).tagIdsOf(bill.id);
    if (mounted) setState(() => _tagIds.addAll(ids));
  }

  /// 按 id 取账户；未命中返回 null。
  Account? _accountOf(String? id) {
    if (id == null) return null;
    final accounts =
        ref.read(accountsProvider).valueOrNull ?? const <Account>[];
    for (final a in accounts) {
      if (a.id == id) return a;
    }
    return null;
  }

  /// 当前账户币种（无账户或未命中按 CNY 兜底）。
  String _accountCurrencyOf(String? id) => _accountOf(id)?.currency ?? 'CNY';

  /// 记账币种（未显式选择时跟随账户币种）。
  String get _effectiveCurrency =>
      _currencyCode ?? _accountCurrencyOf(_accountId);

  /// 编辑转账账单时，从 Transfers 表回填手续费（避免编辑后丢失原手续费）。
  Future<void> _loadTransferFee() async {
    final bill = widget.initialBill;
    if (bill == null) return;
    final fee = await ref.read(billRepoProvider).transferFeeOf(bill.id);
    if (fee != null && mounted) {
      setState(() => _feeController.text = formatYuan(fee));
    }
  }

  /// 编辑支出账单时回填已有退款。
  ///
  /// 退款按账户币种落库，这里换算回当前记账币种展示（外币账单编辑时
  /// 与金额输入框口径一致）；账户信息尚未加载时按账户币种原值展示。
  Future<void> _loadRefund() async {
    final bill = widget.initialBill;
    if (bill == null) return;
    final total = await ref.read(refundServiceProvider).totalOf(bill.id);
    if (total <= 0 || !mounted) return;
    final accCur = _accountCurrencyOf(bill.accountId);
    final billCur = _effectiveCurrency;
    final shown = accCur == billCur
        ? total
        : convertAmount(
            total,
            accCur,
            billCur,
            ref.read(currencyServiceProvider),
          );
    setState(() => _refundController.text = formatYuan(shown));
  }

  @override
  void dispose() {
    _amountText.dispose();
    _commentController.dispose();
    _feeController.dispose();
    _refundController.dispose();
    super.dispose();
  }

  // ---------- 键盘弹窗 ----------

  /// 弹出键盘弹窗（高度由键盘内容撑起）；已打开时忽略。
  void _openKeyboard() {
    if (_keyboardOpen || !mounted) return;
    _keyboardOpen = true;
    // 按当前偏好快照震动开关（键盘弹窗内容为一次性构建，无需响应式）。
    _hapticOn = ref.read(keyboardHapticProvider);
    _keyboardFuture = showXpSheet<void>(
      context: context,
      wrapContent: true,
      transitionDuration: XpMotion.component,
      transitionCurve: Curves.easeOutCubic,
      builder: (_) => _buildKeyboard(),
    ).whenComplete(() => _keyboardOpen = false);
  }

  /// 键盘「确认」：保存成功 →（可选）等更准的位置 → 先关键盘弹窗 → 再关本页。
  ///
  /// 顺序很重要：账目先落库，第三级定位失败只会让位置停在上一次的结果，
  /// 绝不会让这笔账丢失。
  Future<void> _confirm() async {
    final billId = await _save();
    if (billId == null || !mounted) return;
    // 先回传给调用方（自动记账结果页要拿它回写候选），再收起弹层关页面。
    widget.onSaved?.call(billId);
    // 先收起键盘弹窗，再出等待框——避免两个弹层叠在一起。
    if (_keyboardOpen) {
      Navigator.of(context).pop();
      final pending = _keyboardFuture;
      if (pending != null) await pending;
      if (!mounted) return;
    }
    if (_recordLocation && _precision.waitsOnSave) {
      await _refineLocation(billId);
      if (!mounted) return;
    }
    if (mounted) Navigator.of(context).pop();
  }

  /// 第三级：高精度定位等待。
  ///
  /// 弹窗只负责「拿到最终结果」，写库在拿到结果之后统一做一次：
  /// 用户点「使用当前最佳位置」时取消任务，迟到的系统结果直接丢弃。
  Future<void> _refineLocation(String billId) async {
    final coord = _coord;
    final before = _fix;
    final refined = await showXpLocationWaitDialog(
      context: context,
      acquire: coord.highFix,
      cancel: coord.cancelHigh,
      initial: before,
      timeout: LocationCoordinator.highTimeout,
    );
    // 无论是点按钮、超时还是失败，都确保后台任务被取消/忽略。
    coord.cancelHigh();
    if (!mounted) return;
    // 第三级不一定更准（例如 50 米 vs 500 米），按质量重新择优。
    final best = pickBetterFix(before, refined);
    if (best == null || identical(best, before)) return;
    try {
      await _writeLocation(billId, best);
      if (mounted) setState(() => _fix = best);
    } catch (_) {
      // 补写失败不影响已保存的账目。
    }
  }

  /// 把一条位置结果写入账单位置表（overwrite）。
  Future<void> _writeLocation(String billId, GeoFix fix) {
    return ref
        .read(billLocationRepoProvider)
        .save(
          billId: billId,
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

  // ---------- 输入 ----------

  /// 键盘统一入口：运算符走 [_withOperator]，其余按最后一段操作数追加。
  void _append(String ch) {
    final cur = _amountText.value;
    final next = isAmountOperatorChar(ch)
        ? _withOperator(cur, ch)
        : _appendToOperand(cur, ch);
    if (next != cur) _amountText.value = next;
  }

  /// 追加运算符：末尾已是运算符则替换（避免 `12+×`）；
  /// 末尾是孤立小数点先去掉（`12.` + → `12+`）。空输入不接受运算符。
  String _withOperator(String cur, String op) {
    if (cur.isEmpty) return cur;
    if (isAmountOperatorChar(cur[cur.length - 1])) {
      return '${cur.substring(0, cur.length - 1)}$op';
    }
    final base = cur.endsWith('.') ? cur.substring(0, cur.length - 1) : cur;
    return '$base$op';
  }

  /// 追加数字 / 小数点 / `00`：限制只作用于最后一段操作数
  /// （整数 ≤9 位、小数 ≤2 位，`.` 不重复，`00` 受整数位上限约束）。
  String _appendToOperand(String cur, String ch) {
    final operand = lastAmountOperand(cur);
    final prefix = cur.substring(0, cur.length - operand.length);
    var next = operand;
    if (ch == '.') {
      if (!operand.contains('.')) next = operand.isEmpty ? '0.' : '$operand.';
    } else if (ch == '00') {
      if (operand.isNotEmpty && operand != '0' && !operand.contains('.')) {
        // 与单数字键一致受 9 位整数上限约束（operand 无小数点时 length 即整数位数）。
        if (operand.length + 2 <= 9) next = '${operand}00';
      }
    } else {
      // 数字
      final intPart = operand.split('.').first;
      if (operand.contains('.')) {
        final frac = operand.split('.')[1];
        if (frac.length < 2) next = operand + ch; // 最多两位小数
      } else if (intPart.length < 9) {
        next = operand == '0' ? ch : operand + ch;
      }
    }
    return '$prefix$next';
  }

  /// 「=」：把算式折叠成结果；纯数字输入不动。
  void _equals() {
    final cur = _amountText.value;
    if (!hasAmountOperator(cur)) return;
    final value = evaluateAmountExpression(cur);
    if (value == null) {
      _toast('算式无效');
      return;
    }
    _amountText.value = formatYuan(value);
  }

  void _backspace() {
    final cur = _amountText.value;
    if (cur.isNotEmpty) _amountText.value = cur.substring(0, cur.length - 1);
  }

  void _clear() => _amountText.value = '';

  // ---------- 选择 ----------

  /// 账户选择面板；[income] 为 true 时改的是转入账户。
  Future<void> _pickAccount({required bool income}) async {
    final accounts =
        ref.read(accountsProvider).valueOrNull ?? const <Account>[];
    if (accounts.isEmpty) {
      _toast('暂无可用账户');
      return;
    }
    final choice = await showAccountPickerSheet(
      context: context,
      accounts: accounts,
      selectedId: income ? _incomeAccountId : _accountId,
      title: switch ((_type, income)) {
        (BillType.transfer, false) => '转出账户',
        (BillType.transfer, true) => '转入账户',
        _ => '账户',
      },
    );
    if (choice == null || !mounted) return;
    setState(() {
      if (income) {
        _incomeAccountId = choice.value;
      } else {
        _accountId = choice.value;
        // 切换账户后回到跟随账户币种
        _currencyCode = null;
      }
    });
  }

  /// 记账币种面板（首项「跟随账户」回传 null）。
  Future<void> _pickCurrency() async {
    final accountCurrency = _accountCurrencyOf(_accountId);
    final choice = await showCurrencyPickerSheet(
      context: context,
      accountCurrency: accountCurrency,
      currentCode: _currencyCode,
    );
    if (choice == null || !mounted) return;
    setState(() {
      // 选到与账户币种一致时等价于「跟随账户」，归一化成 null
      _currencyCode = choice.value == accountCurrency ? null : choice.value;
    });
  }

  /// 标签多选面板（新选中的标签若带优先币种，同步记账币种）。
  Future<void> _pickTags() async {
    final tags = ref.read(tagsProvider).valueOrNull ?? const <Tag>[];
    if (tags.isEmpty) return;
    final picked = await showTagPickerSheet(
      context: context,
      tags: tags,
      selectedIds: _tagIds,
    );
    if (picked == null || !mounted) return;
    setState(() {
      final added = picked.difference(_tagIds);
      _tagIds
        ..clear()
        ..addAll(picked);
      for (final tag in tags) {
        if (!added.contains(tag.id)) continue;
        final prefer = tag.preferCurrency;
        if (prefer != null && prefer.isNotEmpty) {
          _currencyCode = prefer;
          break;
        }
      }
    });
  }

  Future<void> _pickDate() async {
    final picked = await showXpDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _date = picked);
  }

  // ---------- 保存 ----------

  /// 保存整笔账单；成功返回新账单 id（不在此处关页面，交给调用方收尾）。
  ///
  /// 返回 null 表示校验失败或保存异常，调用方据此中止后续定位。
  Future<String?> _save() async {
    // 键盘可能是算式（12.5+3×2），这里统一折叠成金额再校验。
    final amountInput = parseAmountInput(_amountText.value);
    if (amountInput == null || amountInput <= 0) {
      _toast('请输入有效金额');
      return null;
    }
    final categoryId = _subId ?? _parentId;
    if (categoryId == null) {
      _toast('请选择分类');
      return null;
    }
    if (_type != BillType.transfer && _accountId == null) {
      _toast('请选择账户');
      return null;
    }
    if (_type == BillType.transfer) {
      if (_accountId == null || _incomeAccountId == null) {
        _toast('请选择转出与转入账户');
        return null;
      }
      if (_accountId == _incomeAccountId) {
        _toast('转出与转入账户不能相同');
        return null;
      }
    }
    final time = DateTime(
      _date.year,
      _date.month,
      _date.day,
      DateTime.now().hour,
      DateTime.now().minute,
    ).millisecondsSinceEpoch;

    // ---- 多币种：输入币种 → 账户币种换算 ----
    final rates = ref.read(currencyServiceProvider);
    final billCur = _effectiveCurrency;
    final base = ref.read(baseCurrencyProvider).value ?? 'CNY';
    var amount = amountInput;
    int? transferToAmount;
    String? currencyCode;
    int? currencyAmount;
    if (_type == BillType.transfer) {
      final fromCur = _accountCurrencyOf(_accountId);
      final toCur = _accountCurrencyOf(_incomeAccountId);
      final feeText = _feeController.text.trim();
      final feeInput = feeText.isEmpty ? 0 : (parseYuanInput(feeText) ?? 0);
      // 转出金额与手续费先换算到转出账户币种，再换算到转入账户币种作为到账金额
      final amountFrom = billCur == fromCur
          ? amountInput
          : convertAmount(amountInput, billCur, fromCur, rates);
      final feeFrom = billCur == fromCur
          ? feeInput
          : convertAmount(feeInput, billCur, fromCur, rates);
      final netFrom = (amountFrom - feeFrom).clamp(0, amountFrom);
      amount = amountFrom;
      transferToAmount = fromCur == toCur
          ? netFrom
          : convertAmount(netFrom, fromCur, toCur, rates);
      if (billCur != fromCur) {
        currencyCode = billCur;
        currencyAmount = amountInput;
      }
    } else {
      final fromCur = _accountCurrencyOf(_accountId);
      if (billCur != fromCur) {
        currencyCode = billCur;
        currencyAmount = amountInput;
        amount = convertAmount(amountInput, billCur, fromCur, rates);
      }
    }

    // ---- 退款（仅支出）：换算到账户币种，与金额同口径 ----
    var refundAmount = 0;
    if (_type == BillType.expense) {
      final refundText = _refundController.text.trim();
      final refundInput = refundText.isEmpty
          ? 0
          : (parseYuanInput(refundText) ?? 0);
      final fromCur = _accountCurrencyOf(_accountId);
      refundAmount = (refundInput == 0 || billCur == fromCur)
          ? refundInput
          : convertAmount(refundInput, billCur, fromCur, rates);
      if (refundAmount > amount) {
        _toast('退款金额不能超过支出金额');
        return null;
      }
    }

    try {
      final billService = ref.read(billServiceProvider);
      String? savedBillId = _isEdit ? widget.initialBill!.id : null;
      if (_isEdit) {
        await billService.updateBill(
          widget.initialBill!.id,
          type: _type,
          categoryId: categoryId,
          amount: amount,
          accountId: _accountId,
          incomeAccountId: _incomeAccountId,
          time: time,
          comment: _commentController.text.trim().isEmpty
              ? null
              : _commentController.text.trim(),
          tagIds: _tagIds.toList(),
          extra: _buildExtra(),
          transferToAmount: transferToAmount,
          currencyCode: currencyCode,
          currencyAmount: currencyAmount,
          baseCurrency: currencyCode == null ? null : base,
          // 编辑外币账单时用户改回「跟随账户币种」= 显式清空外币标记
          // （currencyCode 传 null 本身被 updateBill 的 ?? old 保留，需单独通知）。
          clearCurrency:
              currencyCode == null && widget.initialBill!.currencyCode != null,
          // 备注删空 = 显式置空（comment 传 null 只表示「不改」，会被旧值写回）。
          clearComment: _commentController.text.trim().isEmpty,
        );
      } else {
        savedBillId = await billService.addBill(
          type: _type,
          categoryId: categoryId,
          amount: amount,
          accountId: _accountId,
          incomeAccountId: _incomeAccountId,
          time: time,
          comment: _commentController.text.trim().isEmpty
              ? null
              : _commentController.text.trim(),
          tagIds: _tagIds.toList(),
          extra: _buildExtra(),
          transferToAmount: transferToAmount,
          currencyCode: currencyCode,
          currencyAmount: currencyAmount,
          baseCurrency: currencyCode == null ? null : base,
        );
      }
      // 退款（仅支出）：原支出金额保持不变，退款作为独立记录写入 refunds 表，
      // 列表与统计读取时按净额（金额 − 退款）计算；填 0 即清除退款。
      if (savedBillId != null && _type == BillType.expense) {
        await ref
            .read(refundServiceProvider)
            .setRefund(billId: savedBillId, amount: refundAmount);
      }
      // 位置（可选）：开关关 / 没拿到位置 / 位置明显过期时清掉旧记录，
      // 避免编辑后残留一条不该有的位置。
      if (savedBillId != null) {
        final locationRepo = ref.read(billLocationRepoProvider);
        final fix = _fix;
        final writable =
            _recordLocation &&
            fix != null &&
            (!fix.isStale() || fix.source == LocationSource.manual);
        if (!writable) {
          await locationRepo.delete(savedBillId);
        } else {
          await _writeLocation(savedBillId, fix);
        }
        // 从消费清单进入：保存后自动把这笔加入清单。
        final listId = widget.listId;
        if (listId != null) {
          await ref.read(billListRepoProvider).addBills(listId, [savedBillId]);
        }
      }
      return savedBillId;
    } catch (e) {
      _toast('保存失败：$e');
      return null;
    }
  }

  /// 组装扩展字段：编辑时保留原来源标记（isYimu 等）与业务关联字段，
  /// 仅覆盖「不计入收支」开关，避免保存后丢导入标记。
  BillExtra _buildExtra() {
    final old = widget.initialBill == null
        ? const BillExtra()
        : BillExtra.fromJson(widget.initialBill!.extra);
    return BillExtra(
      isAdjustment: old.isAdjustment,
      isYimu: old.isYimu,
      isZhouhu: old.isZhouhu,
      isQianji: old.isQianji,
      excludeFromStats: _excludeFromStats,
      other: old.other,
    );
  }

  void _toast(String msg) {
    showXpSnack(context, msg);
  }

  // ---------- 构建 ----------

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return buildXpScaffold(
      appBar: AppBar(
        title: Text(_isEdit ? '编辑明细' : '新增明细'),
        // 标题栏右上角「保存」：等价于键盘「确认」，无需再唤起键盘。
        actions: [
          TextButton(
            onPressed: _confirm,
            child: Text(
              '保存',
              style: TextStyle(
                color: scheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
      // buildBody：转场动画期间自动出骨架，completed 后首次构建真实内容。
      buildBody: (_) => _buildBody(scheme),
    );
  }

  Widget _buildBody(ColorScheme scheme) {
    final isTransfer = _type == BillType.transfer;
    return Stack(
      fit: StackFit.expand,
      children: [
        Column(
          children: [
            _buildAmountHeader(scheme),
            _buildTypeTabs(),
            const Divider(height: 1),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(vertical: XpSpacing.m),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (!isTransfer) ...[
                      _buildCategoryBody(),
                      const SizedBox(height: XpSpacing.m),
                    ],
                    _buildSettingsSection(scheme),
                  ],
                ),
              ),
            ),
          ],
        ),
        // 右下角悬浮按钮：点击唤起键盘弹窗，可上下拖动。
        _AmountFab(onPressed: _openKeyboard),
      ],
    );
  }

  /// 页面顶部大号金额：点击同样唤起键盘弹窗；金额随键盘输入实时刷新。
  Widget _buildAmountHeader(ColorScheme scheme) {
    final textTheme = Theme.of(context).textTheme;
    final amountStyle = textTheme.displayMedium
        ?.copyWith(fontWeight: FontWeight.w700)
        .tabular;
    final symbolStyle = textTheme.titleLarge?.copyWith(
      color: scheme.primary,
      fontWeight: FontWeight.w700,
    );
    final accCur = _accountCurrencyOf(_accountId);
    final billCur = _effectiveCurrency;
    return InkWell(
      onTap: _openKeyboard,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          XpSpacing.l,
          XpSpacing.m,
          XpSpacing.l,
          XpSpacing.m,
        ),
        child: ListenableBuilder(
          // 金额 + 退款任一变化都要刷新（净额提示同时依赖两者）
          listenable: Listenable.merge([_amountText, _refundController]),
          builder: (context, _) {
            final text = _amountText.value;
            final input = parseAmountInput(text);
            final converted = billCur != accCur && input != null
                ? convertAmount(
                    input,
                    billCur,
                    accCur,
                    ref.read(currencyServiceProvider),
                  )
                : null;
            final refundInput = _type == BillType.expense
                ? (parseYuanInput(_refundController.text) ?? 0)
                : 0;
            final hintText = [
              if (converted != null) '≈ $accCur ${formatYuan(converted)}',
              if (refundInput > 0)
                '已退 ${formatYuan(refundInput)}　净额 '
                    '${formatYuan((input ?? 0) - refundInput)}',
            ].join('　');
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    AppIcon(
                      icon: Icons.keyboard_alt_outlined,
                      size: 16,
                      color: scheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: XpSpacing.xs),
                    Text(
                      '金额',
                      style: textTheme.labelMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: XpSpacing.xs),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              billCur == 'CNY' ? '¥' : billCur,
                              style: symbolStyle,
                            ),
                            const SizedBox(width: XpSpacing.xs),
                            Text(text.isEmpty ? '0' : text, style: amountStyle),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(
                  height: XpSpacing.l,
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Text(
                      hintText,
                      maxLines: 1,
                      style: textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildTypeTabs() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        XpSpacing.l,
        XpSpacing.s,
        XpSpacing.l,
        XpSpacing.m,
      ),
      child: XpSlidingSegmented<BillType>(
        items: const [
          XpSegmentedItem(
            value: BillType.expense,
            label: '支出',
            icon: Icons.south_west,
          ),
          XpSegmentedItem(
            value: BillType.income,
            label: '收入',
            icon: Icons.north_east,
          ),
          XpSegmentedItem(
            value: BillType.transfer,
            label: '转账',
            icon: Icons.swap_horiz,
          ),
        ],
        selected: _type,
        onChanged: (t) => setState(() {
          _type = t;
          _parentId = null;
          _subId = null;
          _ensureDefaultCategory();
          _ensureDefaultAccount();
        }),
      ),
    );
  }

  /// 分类网格（一级分类；有子分类时选中后展开二级行）
  Widget _buildCategoryBody() {
    final type = _type == BillType.expense ? BillType.expense : BillType.income;
    final categoriesAsync = ref.watch(categoriesProvider);
    if (categoriesAsync.isLoading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(XpSpacing.xl),
          child: CircularProgressIndicator(),
        ),
      );
    }
    final all = categoriesAsync.value ?? const <Category>[];
    final parents = all
        .where((c) => c.type == type.name && c.parentId == null)
        .toList();
    final childrenOf = <String, List<Category>>{};
    for (final c in all) {
      if (c.type != type.name || c.parentId == null) continue;
      childrenOf.putIfAbsent(c.parentId!, () => []).add(c);
    }
    // 逐行构建分类网格：点击带子分类的一级分类后，展开区紧贴该行下方
    // 「裂开」插入（AnimatedSize 平滑撑开），子分类以同列数网格呈现。
    final rows = <Widget>[];
    for (var i = 0; i < parents.length; i += _categoryColumns) {
      final end = i + _categoryColumns < parents.length
          ? i + _categoryColumns
          : parents.length;
      final rowParents = parents.sublist(i, end);
      rows.add(
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final c in rowParents)
              Expanded(
                child: AspectRatio(
                  aspectRatio: _categoryAspect,
                  child: _CategoryCell(
                    category: c,
                    selected: _parentId == c.id,
                    onTap: () => setState(() {
                      _parentId = c.id;
                      final subs = childrenOf[c.id] ?? const [];
                      _subId = subs.isEmpty ? c.id : null;
                    }),
                  ),
                ),
              ),
            // 末行不足 5 列时空位补齐，保持网格对齐
            for (var j = rowParents.length; j < _categoryColumns; j++)
              const Expanded(child: SizedBox.shrink()),
          ],
        ),
      );
      final subs = childrenOf[_parentId] ?? const [];
      // 选中任意一级分类都展开子项面板：即使暂时没有二级分类，
      // 也能通过末尾的「+」当场新建一个。
      if (rowParents.any((c) => c.id == _parentId)) {
        rows.add(_buildSubCategoryPanel(subs));
      }
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: XpSpacing.l),
      child: XpCard(
        padding: const EdgeInsets.all(XpSpacing.m),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: rows,
        ),
      ),
    );
  }

  /// 快速新建二级分类：只在当前一级分类下新增，类型与图标跟随一级分类。
  Future<void> _quickAddSubCategory() async {
    final parentId = _parentId;
    if (parentId == null) return;
    final all = ref.read(categoriesProvider).valueOrNull ?? const <Category>[];
    Category? found;
    for (final c in all) {
      if (c.id == parentId) {
        found = c;
        break;
      }
    }
    if (found == null) return;
    final parent = found;
    final parentName = parent.name;
    final siblingNames = {
      for (final c in all)
        if (c.parentId == parentId) c.name,
    };

    final nameCtrl = TextEditingController();
    // 图标默认继承一级分类，用户可当场改。
    var selectedIcon = parent.icon ?? 'bookmark';
    final input = await showXpDialog<String>(
      context: context,
      title: '新建二级分类',
      contentWidget: StatefulBuilder(
        builder: (dialogContext, setDialogState) => ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 380),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '在「$parentName」下新增，类型自动跟随这个一级分类。',
                  style: Theme.of(dialogContext).textTheme.bodySmall?.copyWith(
                    color: Theme.of(dialogContext).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: XpSpacing.m),
                TextField(
                  controller: nameCtrl,
                  autofocus: true,
                  maxLength: 12,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (v) => Navigator.of(context).pop(v),
                  decoration: const InputDecoration(
                    labelText: '分类名称',
                    border: OutlineInputBorder(),
                    counterText: '',
                  ),
                ),
                const SizedBox(height: XpSpacing.s),
                Text('图标', style: Theme.of(dialogContext).textTheme.titleSmall),
                const SizedBox(height: XpSpacing.s),
                CategoryIconPicker(
                  selected: selectedIcon,
                  onChanged: (v) => setDialogState(() => selectedIcon = v),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('取消'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(nameCtrl.text),
          child: const Text('创建'),
        ),
      ],
    );
    nameCtrl.dispose();
    if (input == null || !mounted) return;

    final name = input.trim();
    if (name.isEmpty) {
      showXpSnack(context, '分类名称不能为空', error: true);
      return;
    }
    if (siblingNames.contains(name)) {
      showXpSnack(context, '「$parentName」下已有同名分类', error: true);
      return;
    }

    final type = _type == BillType.income ? BillType.income : BillType.expense;
    try {
      final id = await ref
          .read(categoryServiceProvider)
          .createCategory(
            type: type,
            name: name,
            icon: selectedIcon,
            parentId: parentId,
          );
      if (!mounted) return;
      setState(() => _subId = id);
      showXpSnack(context, '已新建「$name」');
    } catch (e) {
      if (!mounted) return;
      showXpSnack(context, '创建失败：$e', error: true);
    }
  }

  /// 二级分类展开区：紧贴选中行下方插入，5 列网格 + 首项「全部」+ 末尾「新建」。
  Widget _buildSubCategoryPanel(List<Category> subs) {
    return AnimatedSize(
      duration: XpMotion.component,
      curve: XpMotion.easeOut,
      alignment: Alignment.topCenter,
      child: Padding(
        padding: const EdgeInsets.only(top: XpSpacing.s),
        child: Container(
          padding: const EdgeInsets.all(XpSpacing.m),
          decoration: BoxDecoration(
            // 底色跟随页面背景，避免用收支语义色渲出一块固定的红/绿色底。
            color: Theme.of(context).scaffoldBackgroundColor,
            borderRadius: BorderRadius.circular(XpRadius.s),
          ),
          child: GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: _categoryColumns,
              childAspectRatio: _categoryAspect,
              mainAxisSpacing: XpSpacing.s,
            ),
            itemCount: subs.length + 2,
            itemBuilder: (context, i) {
              if (i == 0) {
                return _SubCategoryCell(
                  icon: Icons.all_inclusive,
                  label: '全部',
                  selected: _subId == null || _subId == _parentId,
                  onTap: () => setState(() => _subId = _parentId),
                );
              }
              // 末位「+」：当场新建一个二级分类。
              if (i == subs.length + 1) {
                return _AddSubCategoryCell(onTap: _quickAddSubCategory);
              }
              final sub = subs[i - 1];
              return _SubCategoryCell(
                iconName: sub.icon,
                label: sub.name,
                selected: _subId == sub.id,
                onTap: () => setState(() => _subId = sub.id),
              );
            },
          ),
        ),
      ),
    );
  }

  /// 明细参数区：账户 / 币种 / 标签 / 日期 / 备注（转账为转出 / 转入 / 手续费）。
  ///
  /// 全部走统一样式的 [XpParamRow]，值折叠展示，点击展开二级选择面板。
  Widget _buildSettingsSection(ColorScheme scheme) {
    final tags = ref.watch(tagsProvider).valueOrNull ?? const <Tag>[];
    final isTransfer = _type == BillType.transfer;
    final accountCurrency = _accountCurrencyOf(_accountId);

    final rows = <Widget>[];
    void add(Widget row) {
      if (rows.isNotEmpty) {
        rows.add(
          const XpParamDivider(indent: kXpParamDividerIndentWithLeading),
        );
      }
      rows.add(row);
    }

    if (isTransfer) {
      add(
        XpParamRow(
          leadingIcon: Icons.south_west,
          label: '转出账户',
          value: _accountOf(_accountId)?.name ?? '未选择',
          onTap: () => _pickAccount(income: false),
        ),
      );
      add(
        XpParamRow(
          leadingIcon: Icons.north_east,
          label: '转入账户',
          value: _accountOf(_incomeAccountId)?.name ?? '未选择',
          onTap: () => _pickAccount(income: true),
        ),
      );
      add(
        XpParamRow(
          leadingIcon: Icons.percent,
          label: '手续费',
          subtitle: '到账金额 = 转出金额 − 手续费',
          showChevron: false,
          valueWidget: _inlineField(
            controller: _feeController,
            hint: '0.00',
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
        ),
      );
    } else {
      add(
        XpParamRow(
          leadingIcon: Icons.account_balance_wallet_outlined,
          label: '账户',
          value: _accountOf(_accountId)?.name ?? '未选择',
          onTap: () => _pickAccount(income: false),
        ),
      );
    }

    add(
      XpParamRow(
        leadingIcon: Icons.currency_exchange,
        label: '记账币种',
        subtitle: _currencyCode == null ? '跟随账户币种' : '账户币种 $accountCurrency',
        value:
            '${XpCurrencyMetaConfig.flagOf(_effectiveCurrency)} '
            '$_effectiveCurrency',
        onTap: _pickCurrency,
      ),
    );

    if (tags.isNotEmpty) {
      add(
        XpParamRow(
          leadingIcon: Icons.label_outline,
          label: '标签',
          value: _tagSummary(tags),
          onTap: _pickTags,
        ),
      );
    }

    add(
      XpParamRow(
        leadingIcon: Icons.event_outlined,
        label: '日期',
        value: DateFormat('M月d日').format(_date),
        onTap: _pickDate,
      ),
    );

    // 位置：纯开关（关 = 这笔不定位、不写位置），开着就按设置里的档位走。
    final locationAvailable = _precision.isOn;
    add(
      XpParamRow(
        leadingIcon: Icons.place_outlined,
        label: '记录位置',
        subtitle: locationAvailable ? _precision.hint : '已关闭（我的 → 设置 → 记录位置）',
        showChevron: false,
        onTap: locationAvailable
            ? () => _setRecordLocation(!_recordLocation)
            : null,
        valueWidget: Switch(
          // 设置里关闭后仍如实反映「这笔本来有位置」，只是不能再新增定位。
          value: _recordLocation,
          onChanged: locationAvailable ? _setRecordLocation : null,
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
      ),
    );
    if (_recordLocation) {
      add(
        XpParamRow(
          leadingIcon: Icons.my_location,
          label: '地点',
          subtitle: _locating ? '正在获取当前位置…' : null,
          value:
              (_placeLabelWithAccuracy ??
              (_locating ? '定位中…' : (_placeLabel ?? '未记录'))),
          onTap: _locating ? null : _pickPlace,
        ),
      );
    }

    add(
      XpParamRow(
        leadingIcon: Icons.edit_note,
        label: '备注',
        showChevron: false,
        valueWidget: _inlineField(controller: _commentController, hint: '可选'),
      ),
    );

    // 退款（仅支出）：原支出金额保持不变，退款单独落库并冲减统计口径
    if (_type == BillType.expense) {
      add(
        XpParamRow(
          leadingIcon: Icons.assignment_return_outlined,
          label: '退款',
          subtitle: '退款不计入收入，只冲减这笔支出',
          showChevron: false,
          valueWidget: _inlineField(
            controller: _refundController,
            hint: '0.00',
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
        ),
      );
    }

    if (!isTransfer) {
      add(
        XpParamRow(
          leadingIcon: Icons.visibility_off_outlined,
          label: '不计入收支',
          subtitle: '仅记录流水与余额，不计入统计',
          showChevron: false,
          onTap: () => setState(() => _excludeFromStats = !_excludeFromStats),
          valueWidget: Switch(
            value: _excludeFromStats,
            onChanged: (v) => setState(() => _excludeFromStats = v),
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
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
            0,
            XpSpacing.l,
            XpSpacing.s,
          ),
          child: Text(
            '明细信息',
            style: Theme.of(
              context,
            ).textTheme.labelMedium?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: XpSpacing.l),
          child: XpCard(
            padding: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: rows,
            ),
          ),
        ),
      ],
    );
  }

  /// 已选标签摘要（未选择时给出占位文案）。
  String _tagSummary(List<Tag> tags) {
    if (_tagIds.isEmpty) return '未选择';
    final names = tags
        .where((t) => _tagIds.contains(t.id))
        .map((t) => t.name)
        .toList();
    return names.isEmpty ? '未选择' : names.join('、');
  }

  /// 参数行内嵌输入框（右对齐、无边框），如备注 / 手续费。
  Widget _inlineField({
    required TextEditingController controller,
    required String hint,
    TextInputType? keyboardType,
  }) {
    final textTheme = Theme.of(context).textTheme;
    return SizedBox(
      width: _inlineFieldWidth,
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        textAlign: TextAlign.right,
        style: textTheme.bodyLarge,
        decoration: InputDecoration(
          isDense: true,
          border: InputBorder.none,
          hintText: hint,
          hintStyle: textTheme.bodyLarge?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }

  /// 键盘弹窗内容：金额显示行 + 数字键 + 「确认」（高度由内容撑起，
  /// 底部留白 [_keyboardBottomSpace]）。
  Widget _buildKeyboard() {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    // 大号金额输入:Display + tabular 等宽数字,输入时不跳动
    final amountStyle = textTheme.displayLarge
        ?.copyWith(fontWeight: FontWeight.w700)
        .tabular;
    final accCur = _accountCurrencyOf(_accountId);
    final billCur = _effectiveCurrency;
    // 金额显示区局部刷新：按键只重建这里（P7）
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        XpSpacing.m,
        XpSpacing.s,
        XpSpacing.m,
        XpSpacing.s + _keyboardBottomSpace,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ValueListenableBuilder<String>(
            valueListenable: _amountText,
            builder: (context, text, _) {
              final input = parseAmountInput(text);
              // 含运算符时实时显示「= 结果」，按键即见算出来多少。
              final result = hasAmountOperator(text) ? input : null;
              final converted = billCur != accCur && input != null
                  ? convertAmount(
                      input,
                      billCur,
                      accCur,
                      ref.read(currencyServiceProvider),
                    )
                  : null;
              return Column(
                children: [
                  SizedBox(
                    height: _amountRowHeight,
                    child: Row(
                      children: [
                        Text(
                          billCur == 'CNY' ? '¥' : billCur,
                          style: amountStyle?.copyWith(color: scheme.primary),
                        ),
                        const SizedBox(width: XpSpacing.s),
                        Expanded(
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: SingleChildScrollView(
                              reverse: true,
                              scrollDirection: Axis.horizontal,
                              child: Text(
                                text.isEmpty ? '0' : text,
                                style: amountStyle,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(
                    // 换算行：算式结果 + 外币换算（都为空时留白一行）。
                    height: XpSpacing.l,
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: Text.rich(
                        TextSpan(
                          children: [
                            if (result != null)
                              TextSpan(
                                text: '= ${formatYuan(result)}',
                                style: TextStyle(
                                  color: scheme.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            if (result != null && converted != null)
                              const TextSpan(text: '　'),
                            if (converted != null)
                              TextSpan(
                                text: '≈ $accCur ${formatYuan(converted)}',
                              ),
                          ],
                        ),
                        maxLines: 1,
                        style: textTheme.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: XpSpacing.s),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 3,
                child: Column(
                  children: [
                    for (final row in [
                      ['1', '2', '3'],
                      ['4', '5', '6'],
                      ['7', '8', '9'],
                      ['00', '0', '.'],
                    ])
                      Row(
                        children: [
                          for (final key in row)
                            Expanded(
                              child: _KeyButton(
                                label: key,
                                haptic: _hapticOn,
                                onTap: () => _append(key),
                              ),
                            ),
                        ],
                      ),
                  ],
                ),
              ),
              Expanded(
                flex: 1,
                child: Column(
                  children: [
                    _KeyButton(
                      label: '⌫',
                      haptic: _hapticOn,
                      onTap: _backspace,
                    ),
                    _KeyButton(label: 'C', haptic: _hapticOn, onTap: _clear),
                    SizedBox(
                      height: 2 * _keyHeight,
                      child: Padding(
                        padding: const EdgeInsets.all(XpSpacing.xs),
                        child: FilledButton(
                          onPressed: _confirm,
                          child: const Text('确认'),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: XpSpacing.s),
          // 运算符行：现场做四则运算，「=」把算式折叠成结果。
          // 求值结果实时显示在金额下方（「= 15.50」），确认保存的就是它。
          Row(
            children: [
              for (final op in amountOperators)
                Expanded(
                  child: _KeyButton(
                    label: op,
                    haptic: _hapticOn,
                    accent: true,
                    onTap: () => _append(op),
                  ),
                ),
              Expanded(
                child: _KeyButton(
                  label: '=',
                  haptic: _hapticOn,
                  accent: true,
                  onTap: _equals,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 记账页右下角悬浮按钮：形同统计页 AI 按钮，仅允许上下拖动
/// （水平锁定右缘），默认停在右下角。
class _AmountFab extends StatefulWidget {
  const _AmountFab({required this.onPressed});

  final VoidCallback onPressed;

  @override
  State<_AmountFab> createState() => _AmountFabState();
}

class _AmountFabState extends State<_AmountFab> {
  /// 右缘留白（与页面左右边距一致）。
  static const double _rightInset = XpSpacing.l;

  /// 拖动时上下最小留白。
  static const double _minMargin = 8;

  /// 按钮尺寸（FAB 标准 56）。
  static const double _fabSize = 56;

  /// 按钮纵向位置（占可用高度比例 0~1）；null = 默认停在右下角。
  double? _fraction;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxH = constraints.maxHeight;
        // 全面屏手势区留白：避免按钮默认位置被手势条遮挡。
        final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
        final minTop = _minMargin;
        final maxTop = maxH - _fabSize - _minMargin - bottomInset;
        if (maxTop < minTop) return const SizedBox.shrink();

        final top = (_fraction == null ? maxTop : _fraction! * maxH)
            .clamp(minTop, maxTop)
            .toDouble();

        return Stack(
          children: [
            Positioned(
              right: _rightInset,
              top: top,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onPanUpdate: (d) {
                  final next = (top + d.delta.dy)
                      .clamp(minTop, maxTop)
                      .toDouble();
                  setState(() => _fraction = next / maxH);
                },
                child: FloatingActionButton(
                  tooltip: '输入金额',
                  heroTag: 'bookkeeping_amount_fab',
                  onPressed: widget.onPressed,
                  child: const AppIcon(icon: Icons.keyboard_alt_outlined),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// 数字键盘按键
class _KeyButton extends StatelessWidget {
  const _KeyButton({
    required this.label,
    required this.onTap,
    this.haptic = true,
    this.accent = false,
  });

  final String label;
  final VoidCallback onTap;

  /// 是否触发按键震动（由「键盘震动」偏好控制）。
  final bool haptic;

  /// 运算符键（`+ − × ÷ =`）：主题色文字 + 淡主题色底，与数字键区分。
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      height: _keyHeight,
      child: Padding(
        // 内边距取间隙的一半：相邻键（左右/上下）合计 [_keyGap]。
        padding: const EdgeInsets.all(_keyGap / 2),
        child: OutlinedButton(
          onPressed: () {
            // 每次按键轻震一下（数字/小数点/⌫/C/运算符统一在此处理）。
            if (haptic) HapticFeedback.mediumImpact();
            onTap();
          },
          style: OutlinedButton.styleFrom(
            padding: EdgeInsets.zero,
            textStyle: XpTextStyles.h3.tabular,
            foregroundColor: accent ? scheme.primary : null,
            backgroundColor: accent
                ? scheme.primary.withValues(alpha: 0.08)
                : null,
            side: accent
                ? BorderSide(color: scheme.primary.withValues(alpha: 0.32))
                : null,
          ),
          child: Text(label),
        ),
      ),
    );
  }
}

/// 一级分类单元格
class _CategoryCell extends StatelessWidget {
  const _CategoryCell({
    required this.category,
    required this.selected,
    required this.onTap,
  });

  final Category category;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return _CategoryCellView(
      iconName: category.icon,
      label: category.name,
      selected: selected,
      onTap: onTap,
    );
  }
}

/// 二级分类末尾的「新建」格：虚线感浅色圆形 + 主题色加号。
class _AddSubCategoryCell extends StatelessWidget {
  const _AddSubCategoryCell({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(XpRadius.c),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: scheme.primary.withValues(alpha: 0.08),
              border: Border.all(color: scheme.primary.withValues(alpha: 0.45)),
            ),
            child: Icon(Icons.add, size: 22, color: scheme.primary),
          ),
          const SizedBox(height: XpSpacing.xs),
          Text(
            '新建',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: XpTextStyles.caption.copyWith(
              color: scheme.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// 二级分类展开区单元格（「全部」用 Material 图标，子分类用图标包）。
class _SubCategoryCell extends StatelessWidget {
  const _SubCategoryCell({
    required this.label,
    required this.selected,
    required this.onTap,
    this.iconName,
    this.icon,
  });

  final String? iconName;
  final IconData? icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return _CategoryCellView(
      iconName: iconName,
      iconData: icon,
      label: label,
      selected: selected,
      onTap: onTap,
    );
  }
}

/// 分类单元格公共视图：圆形图标 + 名称，选中态用主题色描边。
class _CategoryCellView extends StatelessWidget {
  const _CategoryCellView({
    required this.label,
    required this.selected,
    required this.onTap,
    this.iconName,
    this.iconData,
  });

  final String? iconName;
  final IconData? iconData;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // 选中态统一跟随主题色（不再用收支语义色，否则看起来像固定红/绿）。
    final selectedColor = scheme.primary;
    final color = selected ? selectedColor : scheme.onSurfaceVariant;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(XpRadius.c),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(XpSpacing.s),
            decoration: BoxDecoration(
              color: selected ? selectedColor.withValues(alpha: 0.18) : null,
              shape: BoxShape.circle,
              // 选中态:主题色描边强化,与主题色图标呼应
              border: selected
                  ? Border.all(color: selectedColor, width: _cellBorderWidth)
                  : null,
            ),
            // name 为空（分类未配置图标）或 icon 为空（无）时由 AppIcon
            // 内部兜底，不能对二者做非空断言，否则整格渲染失败。
            child: AppIcon(
              name: iconName,
              icon: iconData,
              size: 24,
              color: color,
            ),
          ),
          const SizedBox(height: XpSpacing.xs),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: XpTextStyles.caption.copyWith(
              color: selected ? selectedColor : null,
              fontWeight: selected ? FontWeight.w600 : null,
            ),
          ),
        ],
      ),
    );
  }
}
