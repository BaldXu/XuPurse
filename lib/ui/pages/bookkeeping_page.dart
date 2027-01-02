import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/constants/enums.dart';
import '../../core/utils/amount.dart';
import '../../core/utils/amount_expression.dart';
import '../../core/utils/app_colors.dart';
import '../../core/utils/bill_extra.dart';
import '../../core/utils/icons.dart';
import '../../data/bill_photo/bill_photo_service.dart';
import '../../data/database/app_database.dart';
import '../../domain/location/geo_fix.dart';
import '../../domain/services/currency_service.dart';
import '../../domain/services/location_coordinator.dart';
import '../../state/bookkeeping_simple_mode_provider.dart';
import '../../state/location_precision_provider.dart';
import '../../state/default_account_provider.dart';
import '../../state/keyboard_haptic_provider.dart';
import '../../state/providers.dart';
import '../layout/xp_page_scaffold_mixin.dart';
import '../tokens/currency_meta.dart';
import '../tokens/design_tokens.dart';
import '../widgets/amount_keyboard_controller.dart';
import '../widgets/app_icon.dart';
import '../widgets/bill_photo_actions.dart';
import '../widgets/bill_photo_card.dart';
import '../widgets/bill_photo_image.dart';
import '../widgets/bill_photo_manager_sheet.dart';
import '../widgets/calculator_view.dart';
import '../widgets/category_icon_field.dart';
import '../widgets/floating_calculator_container.dart';
import '../widgets/tag_avatar.dart';
import '../widgets/xp_capsule_chip.dart';
import '../widgets/xp_card.dart';
import '../widgets/xp_glass_menu.dart';
import '../widgets/xp_location_wait_dialog.dart';
import '../widgets/xp_menu_options.dart';
import '../widgets/xp_param_row.dart';
import '../widgets/xp_switch.dart';
import '../widgets/xp_picker_sheet.dart';
import '../widgets/xp_sheet.dart';
import '../widgets/xp_sliding_segmented.dart';
import '../widgets/xp_snack.dart';
import 'bill_photo_viewer_page.dart';

/// 分类网格列数与单元格宽高比。
const int _categoryColumns = 5;
const double _categoryAspect = 0.95;

/// 备注 / 手续费内嵌输入框宽度。
const double _inlineFieldWidth = 160;

/// 分类选中态的描边宽度。
const double _cellBorderWidth = 1.5;

/// 简约模式键盘可用高度下限：低于此值（横屏 / web 矮窗口等过扁界面）
/// 按键会被压得过扁，自动退回标准模式，由悬浮计算器占满可用高度。
const double _simpleKeypadMinHeight = 200.0;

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
    this.tagIds = const [],
    this.currencyCode,
  });

  /// 万分之元；<= 0 表示留空让用户自己填。
  final int amount;

  final BillType type;
  final String? categoryId;
  final String? accountId;
  final DateTime? date;
  final String? comment;

  /// AI 识别（截图 / 语音 / 文字）带入的标签与币种。
  final List<String> tagIds;
  final String? currencyCode;
}

/// 记账页：支出 / 收入 / 转账 + 二级分类 + 明细参数 + 独立数字键盘。
///
/// 进入页面默认不自动弹出键盘（秒开模式通过 [autoOpenKeyboard] 进入即弹）；
/// 点击顶部金额区或页面右下角可上下拖拽的悬浮按钮唤起键盘。
/// 键盘「确认」与标题栏右上角「保存」等价：均提交整笔账单并关闭本页。
/// [initialBill] 非空时为编辑模式（保存走 updateBill）。
class BookkeepingPage extends ConsumerStatefulWidget {
  const BookkeepingPage({
    super.key,
    this.initialBill,
    this.listId,
    this.prefill,
    this.onSaved,
    this.onBillInserted,
    this.autoOpenKeyboard = false,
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

  /// 新建账单写入事务提交前的回调；用于把业务状态（自动记账候选确认）
  /// 与账单放进同一个事务，回调抛错会回滚整笔账单。
  final Future<void> Function(String billId)? onBillInserted;

  /// 进入页面并完成转场后自动弹出记账键盘（秒开模式用）；编辑模式无效。
  final bool autoOpenKeyboard;

  /// 全库统一样式进入本页（[XpRoute] 转场）。
  static Future<void> push(
    BuildContext context, {
    Bill? bill,
    String? listId,
    BookkeepingPrefill? prefill,
    bool autoOpenKeyboard = false,
  }) {
    return Navigator.of(context).push(
      XpRoute<void>(
        builder: (_) => BookkeepingPage(
          initialBill: bill,
          listId: listId,
          prefill: prefill,
          autoOpenKeyboard: autoOpenKeyboard,
        ),
      ),
    );
  }

  @override
  ConsumerState<BookkeepingPage> createState() => _BookkeepingPageState();
}

class _BookkeepingPageState extends ConsumerState<BookkeepingPage>
    with XpPageScaffold<BookkeepingPage> {
  late BillType _type;
  // 金额表达式 + 面板模式唯一状态源：顶部金额区与计算器面板共用。
  // 键盘按键只刷新金额显示区，不触发整页 setState。
  final AmountKeyboardController _amountKeyboard = AmountKeyboardController();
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

  /// 本次编辑新增、尚未落库的照片（保存账单时写入 bill_photos）。
  final List<Uint8List> _pendingPhotos = [];

  /// 编辑明细时从数据库加载的照片基线（用于保存时计算删除）。
  final List<BillPhoto> _photoBaseline = [];

  /// 编辑态当前保留的已有照片；删除只移出草稿，保存时才真正删库删文件。
  final List<BillPhoto> _photoExisting = [];

  bool _photosLoaded = false;
  Future<void>? _photoLoadFuture;

  /// 保存后照片写入失败的提示（账单本身已成功）。
  String? _photoSaveWarning;

  /// 不计入收支：仅记流水与余额，不参与收入/支出统计。
  bool _excludeFromStats = false;

  /// 记账币种（[CurrencyService.supportedCodes]；null = 跟随账户币种）。
  String? _currencyCode;

  /// 悬浮计算器面板是否已打开（页面内 Stack 覆盖层，不是 Navigator 路由）。
  bool _calculatorOpen = false;

  /// 本次键盘的震动强度（打开键盘时按「键盘震动」偏好快照，0 = 关闭）。
  double _hapticIntensity = KeyboardHapticNotifier.defaultIntensity;

  /// 本次要记录的位置（IP 城市级 / 系统定位 / 手动输入，统一模型）。
  GeoFix? _fix;

  /// 「记录位置」开关：关 = 这笔完全不定位、保存时不写位置。
  /// 新增时默认跟随设置里的档位，编辑时按已有位置记录判断。
  bool _recordLocation = false;

  /// 自动定位进行中（只影响文案，绝不阻塞输入与保存）。
  bool _locating = false;

  /// 用户手动输入过地点：之后迟到的自动定位结果不再覆盖它。
  bool _manualLocked = false;

  /// 编辑明细时用户是否主动改过位置。
  /// 没改过则保存时原样保留旧位置（即使已过期），不重新定位、不清理。
  bool _locationChanged = false;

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
        ? EnumDbName.fromDbName(BillType.values, bill.type, BillType.expense)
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
      _amountKeyboard.text =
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
        _amountKeyboard.text = formatYuan(prefill.amount);
      }
      _accountId = prefill.accountId;
      _commentController.text = prefill.comment ?? '';
      if (prefill.date != null) _date = prefill.date!;
      _prefillCategoryId = prefill.categoryId;
      if (prefill.tagIds.isNotEmpty) _tagIds.addAll(prefill.tagIds);
      if ((prefill.currencyCode ?? '').trim().isNotEmpty) {
        _currencyCode = prefill.currencyCode!.trim().toUpperCase();
      }
      _applyPrefillCategory();
    }
    // 位置：编辑时读已有；新增时按设置档位在后台起定位。
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initPlace();
      if (_isEdit) unawaited(_ensurePhotosLoaded());
    });
    // 秒开模式：等 push 转场结束再弹出键盘，避免与页面转场抢帧。
    if (bill == null && widget.autoOpenKeyboard) {
      xpRunWhenSettled(_openKeyboard);
    }
  }

  /// 初始化位置：编辑取既有记录，新增按档位后台定位（不阻塞页面）。
  Future<void> _initPlace() async {
    if (_isEdit) {
      final loc = await ref
          .read(billLocationRepoProvider)
          .getByBillId(widget.initialBill!.id);
      // 用户可能在读取期间已经主动改了位置，别用旧记录覆盖。
      if (!mounted || _locationChanged) return;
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
    setState(() {
      _recordLocation = value;
      _locationChanged = true;
    });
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
    await _applyPlaceAction(action);
  }

  /// 执行位置操作：重新定位 / 仅城市级 / 手输 / 清除。
  Future<void> _applyPlaceAction(String action) async {
    if (!mounted) return;
    switch (action) {
      case 'locate':
        _locationChanged = true;
        await _startLocate(force: true);
      case 'ip':
        _locationChanged = true;
        _manualLocked = false;
        final fix = await _coord.ipFix(force: true);
        _mergeFix(fix);
      case 'manual':
        await _promptManualPlace();
      case 'clear':
        setState(() {
          _fix = null;
          _manualLocked = true;
          _locationChanged = true;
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
      _locationChanged = true;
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
    _amountKeyboard.dispose();
    _commentController.dispose();
    _feeController.dispose();
    _refundController.dispose();
    super.dispose();
  }

  // ---------- 悬浮计算器 ----------

  /// 打开悬浮计算器面板；已打开时忽略。
  ///
  /// 不弹 Modal sheet / 路由：面板直接盖在记账页 body 的 Stack 上，
  /// 因此切换全屏/缩小时不需要 push/pop 路由，也不会创建第二个计算器。
  void _openKeyboard() {
    if (_calculatorOpen || !mounted) return;
    // 简约模式键盘常驻页面底部，不打开悬浮计算器；但界面过扁时简约布局
    // 已自动退回标准模式，这里也必须按实际布局放行悬浮计算器。
    if (ref.read(bookkeepingSimpleModeProvider) &&
        _simpleKeypadFitsViewport(context)) {
      return;
    }
    // 先收起系统软键盘（例如备注/手续费输入框刚获得焦点），避免双键盘叠加。
    FocusManager.instance.primaryFocus?.unfocus();
    // 按当前偏好快照震动强度；每次重新打开默认回到悬浮态。
    _hapticIntensity = ref.read(keyboardHapticProvider);
    _amountKeyboard.setFullscreen(false);
    setState(() => _calculatorOpen = true);
  }

  /// 关闭计算器面板：只隐藏面板，保留金额表达式和悬浮位置。
  void _closeKeyboard() {
    if (!_calculatorOpen) return;
    setState(() => _calculatorOpen = false);
  }

  /// 系统返回 / AppBar 返回：全屏先缩回悬浮，悬浮再关闭面板。
  void _handleBack() {
    if (!_calculatorOpen) return;
    if (_amountKeyboard.isFullscreen) {
      _amountKeyboard.setFullscreen(false);
    } else {
      _closeKeyboard();
    }
  }

  /// 计算器「确认」：保存成功 → 收起面板 →（可选）等更准的位置 → 关闭本页。
  ///
  /// 顺序很重要：账目先落库，第三级定位失败只会让位置停在上一次的结果，
  /// 绝不会让这笔账丢失。
  Future<void> _confirm() async {
    final billId = await _save();
    if (billId == null || !mounted) return;
    // 先回传给调用方（自动记账结果页要拿它回写候选），再收起面板关页面。
    widget.onSaved?.call(billId);
    // 先收起面板，再出定位等待框——避免两个覆盖层叠在一起。
    if (_calculatorOpen) setState(() => _calculatorOpen = false);
    // 只有新建账单才在保存时等第三级精确定位；编辑保存不再自动重新定位，
    // 用户没主动改过位置时原样保留旧记录。
    if (!_isEdit && _recordLocation && _precision.waitsOnSave) {
      await _refineLocation(billId);
      if (!mounted) return;
    }
    if (_photoSaveWarning != null && mounted) {
      showXpSnack(context, _photoSaveWarning!, error: true);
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
    _applyPickedTags(tags, picked);
  }

  /// 提交标签选择：更新选中集；新选中的标签若带优先币种，同步记账币种。
  void _applyPickedTags(List<Tag> tags, Set<String> picked) {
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
    _photoSaveWarning = null;
    // 键盘可能是算式（12.5+3×2），这里统一折叠成金额再校验。
    final amountInput = parseAmountInput(_amountKeyboard.text);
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
          onBillInserted: widget.onBillInserted,
        );
      }
      // 退款（仅支出）：原支出金额保持不变，退款作为独立记录写入 refunds 表，
      // 列表与统计读取时按净额（金额 − 退款）计算；填 0 即清除退款。
      if (savedBillId != null && _type == BillType.expense) {
        await ref
            .read(refundServiceProvider)
            .setRefund(billId: savedBillId, amount: refundAmount);
      }
      // 位置（可选）：编辑且用户没改过时原样保留旧位置（即使已过期，
      // 也不因为保存而被清掉）；用户改过或新建时才按当前选择重写/清理。
      if (savedBillId != null) {
        if (!_isEdit || _locationChanged) {
          final locationRepo = ref.read(billLocationRepoProvider);
          final fix = _fix;
          final writable =
              _recordLocation &&
              fix != null &&
              (_isEdit ||
                  !fix.isStale() ||
                  fix.source == LocationSource.manual);
          if (!writable) {
            await locationRepo.delete(savedBillId);
          } else {
            await _writeLocation(savedBillId, fix);
          }
        }
        // 从消费清单进入：保存后自动把这笔加入清单。
        final listId = widget.listId;
        if (listId != null) {
          await ref.read(billListRepoProvider).addBills(listId, [savedBillId]);
        }
      }
      // 照片草稿：新建写入、编辑按增删一起提交；失败不影响账单本身。
      if (savedBillId != null && (_pendingPhotos.isNotEmpty || _isEdit)) {
        try {
          await _commitPhotos(savedBillId);
        } catch (_) {
          _photoSaveWarning = '照片保存失败，可在明细详情页重新添加';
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

  /// 编辑明细时加载已有照片作为草稿基线；新建明细无需加载。
  Future<void> _ensurePhotosLoaded() {
    if (!_isEdit || _photosLoaded) return Future.value();
    return _photoLoadFuture ??= _loadPhotos();
  }

  Future<void> _loadPhotos() async {
    final billId = widget.initialBill?.id;
    if (billId == null) return;
    try {
      final photos = await ref
          .read(billPhotoServiceProvider)
          .listPhotos(billId);
      if (!mounted) return;
      setState(() {
        _photoBaseline
          ..clear()
          ..addAll(photos);
        _photoExisting
          ..clear()
          ..addAll(photos);
        _photosLoaded = true;
      });
    } catch (_) {
      // 下次打开面板/保存时允许重试。
      _photoLoadFuture = null;
    }
  }

  /// 照片设置项入口：所有增删先改草稿，点保存明细才真正落库/删文件。
  Future<void> _openPhotos() async {
    await _ensurePhotosLoaded();
    if (!mounted) return;
    if (_isEdit && !_photosLoaded) {
      showXpSnack(context, '照片加载失败，请稍后重试', error: true);
      return;
    }
    if (_photoExisting.isEmpty && _pendingPhotos.isEmpty) {
      await _pickPhotosToStaging();
      return;
    }
    await showXpSheet<void>(
      context: context,
      builder: (_) => BillPhotoManagerSheet(
        initialExisting: List<BillPhoto>.unmodifiable(_photoExisting),
        initialPending: List<Uint8List>.unmodifiable(_pendingPhotos),
        onChanged: (staging) {
          if (!mounted) return;
          setState(() {
            _photoExisting
              ..clear()
              ..addAll(staging.existing);
            _pendingPhotos
              ..clear()
              ..addAll(staging.pending);
          });
        },
      ),
    );
  }

  Future<void> _pickPhotosToStaging() async {
    final remaining = BillPhotoService.maxPhotos - _photoCountForUi();
    final picked = await pickBillPhotoBytes(
      context: context,
      remaining: remaining,
      busyMessage: '正在处理照片…',
    );
    if (picked == null || !mounted) return;
    final processed = await compressBillPhotoBytes(picked.raw);
    if (!mounted) return;
    setState(() {
      _pendingPhotos.addAll(processed.take(remaining));
    });
    if (processed.isEmpty) {
      showXpSnack(context, '没有可保存的照片', error: true);
    } else if (picked.truncated) {
      showXpSnack(context, '已添加 ${processed.length} 张，超出上限的照片已忽略；保存明细后生效');
    } else {
      showXpSnack(context, '已添加 ${processed.length} 张，保存明细后生效');
    }
  }

  /// 打开当前草稿（已有 + 新增）的全屏查看器。
  Future<void> _openPhotoViewer() async {
    final service = ref.read(billPhotoServiceProvider);
    final bytes = <Uint8List?>[];
    for (final photo in _photoExisting) {
      bytes.add(await service.read(photo.path));
    }
    bytes.addAll(_pendingPhotos);
    if (!mounted) return;
    await Navigator.of(context).push(
      XpRoute<void>(
        builder: (_) => BillPhotoViewerPage.fromBytes(bytes: bytes),
      ),
    );
  }

  Widget _photoCard() {
    final count = _photoCountForUi();
    if (count == 0) return const SizedBox.shrink();
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final screenWidth = MediaQuery.sizeOf(context).width;
    final Widget cover;
    if (_photoExisting.isNotEmpty) {
      cover = BillPhotoImage(
        path: _photoExisting.first.path,
        fit: BoxFit.cover,
        cacheWidth: (screenWidth * dpr).ceil(),
      );
    } else {
      cover = Image.memory(
        _pendingPhotos.first,
        fit: BoxFit.cover,
        cacheWidth: (screenWidth * dpr).ceil(),
        gaplessPlayback: true,
        errorBuilder: (_, __, ___) => const BillPhotoPlaceholder(),
      );
    }
    return BillPhotoCardShell(
      count: count,
      cover: cover,
      onTap: _openPhotoViewer,
    );
  }

  int _photoCountForUi() => _photoExisting.length + _pendingPhotos.length;

  /// 保存明细时提交照片草稿：删除已移出的旧照片，再写入本次新增。
  Future<void> _commitPhotos(String billId) async {
    final service = ref.read(billPhotoServiceProvider);
    var failed = 0;
    if (_isEdit) {
      await _ensurePhotosLoaded();
      if (_photosLoaded) {
        final keepIds = {for (final photo in _photoExisting) photo.id};
        final removed = _photoBaseline
            .where((photo) => !keepIds.contains(photo.id))
            .toList(growable: false);
        for (final photo in removed) {
          try {
            await service.deletePhoto(photo);
          } catch (_) {
            failed++;
          }
        }
      }
    }
    if (_pendingPhotos.isNotEmpty) {
      try {
        final result = await service.addPhotos(
          billId,
          List<Uint8List>.of(_pendingPhotos),
        );
        failed += result.failed;
      } catch (_) {
        failed += _pendingPhotos.length;
      }
    }
    if (failed > 0) {
      _photoSaveWarning = '有 $failed 张照片保存失败，可在明细详情页重新添加';
    }
    if (_pendingPhotos.isNotEmpty) _pendingPhotos.clear();
    if (_isEdit && _photosLoaded) {
      _photoBaseline
        ..clear()
        ..addAll(_photoExisting);
    }
  }

  /// 切换支出 / 收入 / 转账：重置分类并补默认项（标准与简约模式共用）。
  void _switchType(BillType t) {
    if (_type == t) return;
    setState(() {
      _type = t;
      _parentId = null;
      _subId = null;
      _ensureDefaultCategory();
      _ensureDefaultAccount();
    });
  }

  // ---------- 构建 ----------

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // 偏好开启简约模式，但当前视口过扁导致键盘高度不足时自动走标准模式。
    final simple =
        ref.watch(bookkeepingSimpleModeProvider) &&
        _simpleKeypadFitsViewport(context);
    return PopScope(
      // 面板打开时拦截返回：全屏→悬浮→关闭面板，均由 _handleBack 处理。
      // 简约模式没有悬浮计算器，返回直接交给路由。
      canPop: simple || !_calculatorOpen,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop || simple || !_calculatorOpen) return;
        _handleBack();
      },
      child: buildXpScaffold(
        appBar: simple
            ? _buildSimpleAppBar(scheme)
            : _buildStandardAppBar(scheme),
        // buildBody：转场动画期间自动出骨架，completed 后首次构建真实内容。
        buildBody: (_) =>
            simple ? _buildSimpleBody(scheme) : _buildBody(scheme),
      ),
    );
  }

  /// 标准模式标题栏：标题 + 右上角「保存」。
  PreferredSizeWidget _buildStandardAppBar(ColorScheme scheme) {
    return AppBar(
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
    );
  }

  /// 简约模式标题栏：压缩高度，中间直接放支出 / 收入 / 转账切换。
  PreferredSizeWidget _buildSimpleAppBar(ColorScheme scheme) {
    return AppBar(
      toolbarHeight: 48,
      titleSpacing: 0,
      title: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 280),
          child: XpSlidingSegmented<BillType>(
            height: 34,
            items: const [
              XpSegmentedItem(value: BillType.expense, label: '支出'),
              XpSegmentedItem(value: BillType.income, label: '收入'),
              XpSegmentedItem(value: BillType.transfer, label: '转账'),
            ],
            selected: _type,
            onChanged: _switchType,
          ),
        ),
      ),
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
    );
  }

  Widget _buildBody(ColorScheme scheme) {
    final isTransfer = _type == BillType.transfer;
    final accCur = _accountCurrencyOf(_accountId);
    final billCur = _effectiveCurrency;
    String? convertedLabel(int? amountYuan) {
      if (amountYuan == null || billCur == accCur) return null;
      final converted = convertAmount(
        amountYuan,
        billCur,
        accCur,
        ref.read(currencyServiceProvider),
      );
      return '≈ $accCur ${formatYuan(converted)}';
    }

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
                    _photoCard(),
                  ],
                ),
              ),
            ),
          ],
        ),
        // 右下角悬浮按钮：点击唤起计算器，可上下拖动。
        _AmountFab(onPressed: _openKeyboard),
        // 悬浮 / 全屏计算器：页面内覆盖层，不占 Navigator 路由。
        // 常驻组件树以便关闭时播放退场动画；visible=false 且退场结束后不绘制、不拦截事件。
        Positioned.fill(
          child: FloatingCalculatorContainer(
            controller: _amountKeyboard,
            visible: _calculatorOpen,
            billCurrencySymbol: billCur == 'CNY' ? '¥' : billCur,
            convertedLabel: convertedLabel,
            haptic: _hapticIntensity,
            onConfirm: _confirm,
            onDismiss: _closeKeyboard,
          ),
        ),
      ],
    );
  }

  /// 当前视口下简约模式键盘是否仍有足够高度；不足则自动切换标准模式。
  bool _simpleKeypadFitsViewport(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return _simpleKeypadHeight(size.width, size.height) >=
        _simpleKeypadMinHeight;
  }

  /// 简约模式键盘区高度：按内容宽度推出按键高度，再按屏幕高度封顶，
  /// 窄屏/矮屏优先给中间列表留出空间。
  double _simpleKeypadHeight(double bodyWidth, double screenHeight) {
    const gap = 7.0;
    const verticalPadding = 8.0;
    // 简约模式键盘整体高度在原估算上再压 1/5，数字键随之变扁；
    // 仅影响简约模式（标准悬浮/全屏计算器仍用完整高度）。
    const heightScale = 0.8;
    final cellWidth =
        (bodyWidth - CalculatorLayout.horizontalPadding * 2 - gap * 3) / 4;
    final keyHeight = (cellWidth * 0.62).clamp(42.0, 54.0).toDouble();
    final natural = (keyHeight * 5 + gap * 4 + verticalPadding) * heightScale;
    final byHeight = screenHeight * 0.34 * heightScale;
    return natural < byHeight ? natural : byHeight;
  }

  /// 简约模式底部面板占用高度（供滚动区留底，避免内容被面板遮住）。
  double _simplePanelReserve({
    required bool keyboardUp,
    required double keypadHeight,
    required double bottomInset,
  }) {
    const noteStrip = 56.0;
    final controls = keyboardUp ? 0.0 : 44 + keypadHeight;
    return noteStrip + controls + bottomInset;
  }

  /// 简约模式主体：顶部滚动区（分类/转账摘要）+ 底部常驻面板
  /// （备注与金额条 + 横向参数胶囊 + 常驻数字键盘）。
  ///
  /// 面板用 Stack 叠在滚动区之上而不是另起一列：面板顶部圆角外的区域
  /// 透出下方滚动内容，而不是露出一块页面底色。
  Widget _buildSimpleBody(ColorScheme scheme) {
    // 账户异步流到达后刷新胶囊上的默认账户名。
    ref.watch(accountsProvider);
    return LayoutBuilder(
      builder: (context, constraints) {
        final screenHeight = MediaQuery.sizeOf(context).height;
        final keyboardUp = MediaQuery.viewInsetsOf(context).bottom > 0;
        final keypadHeight = _simpleKeypadHeight(
          constraints.maxWidth,
          screenHeight,
        );
        final panelReserve = _simplePanelReserve(
          keyboardUp: keyboardUp,
          keypadHeight: keypadHeight,
          bottomInset: MediaQuery.paddingOf(context).bottom,
        );
        return Stack(
          fit: StackFit.expand,
          children: [
            Listener(
              behavior: HitTestBehavior.translucent,
              // 点分类等滚动区内容时收起系统键盘（备注输入态），键盘区回到页面。
              onPointerDown: (_) =>
                  FocusManager.instance.primaryFocus?.unfocus(),
              child: SingleChildScrollView(
                padding: EdgeInsets.only(
                  top: XpSpacing.s,
                  bottom: panelReserve + XpSpacing.l,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _type == BillType.transfer
                        ? _buildSimpleTransferSummary(scheme)
                        : _buildCategoryBody(),
                    _photoCard(),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                decoration: BoxDecoration(
                  color: xpCardSurfaceColor(Theme.of(context)),
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(XpRadius.l),
                  ),
                ),
                child: SafeArea(
                  top: false,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildSimpleNoteStrip(scheme),
                      if (!keyboardUp) ...[
                        _buildSimpleCapsules(),
                        SizedBox(
                          height: keypadHeight,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(
                              CalculatorLayout.horizontalPadding,
                              0,
                              CalculatorLayout.horizontalPadding,
                              XpSpacing.s,
                            ),
                            child: CalculatorKeypad(
                              controller: _amountKeyboard,
                              haptic: ref.watch(keyboardHapticProvider),
                              onConfirm: _confirm,
                              confirmLabel: '保存',
                              saveAtEnd: true,
                              compact: true,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  /// 简约模式金额条：左侧内嵌备注输入，右侧实时金额（含换算/退款净额提示）。
  Widget _buildSimpleNoteStrip(ColorScheme scheme) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        XpSpacing.l,
        XpSpacing.s,
        XpSpacing.l,
        XpSpacing.xs,
      ),
      child: Row(
        children: [
          Expanded(
            flex: 5,
            child: Container(
              height: 44,
              padding: const EdgeInsets.symmetric(horizontal: XpSpacing.m),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(XpRadius.pill),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.edit_note,
                    size: 18,
                    color: scheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: TextField(
                      controller: _commentController,
                      maxLines: 1,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) =>
                          FocusManager.instance.primaryFocus?.unfocus(),
                      onTapOutside: (_) =>
                          FocusManager.instance.primaryFocus?.unfocus(),
                      style: textTheme.bodyMedium,
                      decoration: InputDecoration(
                        isCollapsed: true,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        hintText: '点此输入备注…',
                        hintStyle: textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant.withValues(alpha: 0.7),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: XpSpacing.m),
          Expanded(flex: 7, child: _buildSimpleAmountDisplay(scheme)),
        ],
      ),
    );
  }

  /// 简约模式金额显示：监听键盘表达式与退款输入，窄宽度下自动缩放。
  Widget _buildSimpleAmountDisplay(ColorScheme scheme) {
    final textTheme = Theme.of(context).textTheme;
    final amountStyle = textTheme.headlineMedium
        ?.copyWith(fontWeight: FontWeight.w700, fontSize: 28, height: 1.15)
        .tabular;
    final symbolStyle = textTheme.titleMedium?.copyWith(
      color: scheme.primary,
      fontWeight: FontWeight.w700,
    );
    final accCur = _accountCurrencyOf(_accountId);
    final billCur = _effectiveCurrency;
    return ListenableBuilder(
      listenable: Listenable.merge([
        _amountKeyboard.textListenable,
        _refundController,
      ]),
      builder: (context, _) {
        final text = _amountKeyboard.text;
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
        final hint = [
          if (converted != null) '≈ $accCur ${formatYuan(converted)}',
          if (refundInput > 0)
            '已退 ${formatYuan(refundInput)}　净额 '
                '${formatYuan((input ?? 0) - refundInput)}',
        ].join('　');
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(billCur == 'CNY' ? '¥' : billCur, style: symbolStyle),
                    const SizedBox(width: 4),
                    Text(text.isEmpty ? '0' : text, style: amountStyle),
                  ],
                ),
              ),
            ),
            if (hint.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  hint,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  /// 键盘上方横向参数胶囊条（可左右滑动）。
  ///
  /// 照片入口固定在左侧，不随横向参数条滚走，保证新建/编辑明细都能看到。
  Widget _buildSimpleCapsules() {
    final chips = _simpleChips();
    final photoCount = _photoCountForUi();
    return SizedBox(
      // 胶囊条与首行数字键的间隔收紧：底部只留 2dp。
      height: 44,
      child: Row(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(XpSpacing.l, 4, 0, 2),
            child: XpCapsuleChip(
              icon: Icons.photo_library_outlined,
              label: photoCount == 0 ? '添加照片' : '管理照片',
              selected: photoCount > 0,
              onTap: _openPhotos,
              maxWidth: 130,
            ),
          ),
          const SizedBox(width: XpSpacing.s),
          Expanded(
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(0, 4, XpSpacing.l, 2),
              itemCount: chips.length,
              separatorBuilder: (_, __) => const SizedBox(width: XpSpacing.s),
              itemBuilder: (_, i) => chips[i],
            ),
          ),
        ],
      ),
    );
  }

  /// 常驻胶囊内容：按当前类型组合可切换的明细参数。
  List<Widget> _simpleChips() {
    final chips = <Widget>[];
    final isTransfer = _type == BillType.transfer;
    final accounts =
        ref.watch(accountsProvider).valueOrNull ?? const <Account>[];

    Widget accountMenu({
      required IconData icon,
      required String fallbackLabel,
      required bool income,
    }) {
      final currentId = income ? _incomeAccountId : _accountId;
      final current = _accountOf(currentId);
      return XpGlassMenu<String?>(
        selected: currentId,
        semanticLabel: '$fallbackLabel：${current?.name ?? '未选择'}',
        menuSemanticLabel: income ? '选择转入账户' : '选择账户',
        menuWidth: 300,
        trigger: XpMenuTriggerCapsule(
          icon: icon,
          label: current?.name ?? fallbackLabel,
          showArrow: false,
        ),
        options: xpAccountMenuOptions(accounts: accounts),
        onSelected: (v) {
          if (v == null) return;
          setState(() {
            if (income) {
              _incomeAccountId = v;
            } else {
              _accountId = v;
              // 切换账户后回到跟随账户币种。
              _currencyCode = null;
            }
          });
        },
      );
    }

    if (isTransfer) {
      chips.add(
        accountMenu(
          icon: Icons.south_west,
          fallbackLabel: '转出账户',
          income: false,
        ),
      );
      chips.add(
        accountMenu(
          icon: Icons.north_east,
          fallbackLabel: '转入账户',
          income: true,
        ),
      );
      final fee = parseYuanInput(_feeController.text) ?? 0;
      chips.add(
        XpCapsuleChip(
          icon: Icons.percent,
          label: fee > 0 ? '手续费 ¥${formatYuan(fee)}' : '手续费',
          selected: fee > 0,
          onTap: _editFeeSimple,
        ),
      );
    } else {
      chips.add(
        accountMenu(
          icon: Icons.account_balance_wallet_outlined,
          fallbackLabel: '账户',
          income: false,
        ),
      );
    }

    chips.add(
      XpCapsuleChip(
        icon: Icons.event_outlined,
        label: _simpleDateLabel(),
        onTap: _pickDate,
      ),
    );

    final tags = ref.watch(tagsProvider).valueOrNull ?? const <Tag>[];
    if (tags.isNotEmpty) {
      chips.add(
        XpGlassPopover(
          semanticLabel: '选择标签：${_simpleTagLabel(tags)}',
          width: 280,
          height: (48 + tags.length * 56 + 8).clamp(140.0, 380.0).toDouble(),
          trigger: XpMenuTriggerCapsule(
            icon: Icons.label_outline,
            label: _simpleTagLabel(tags),
            selected: _tagIds.isNotEmpty,
            showArrow: false,
          ),
          contentBuilder: (context, close) => _TagPickerPopoverContent(
            tags: tags,
            initialIds: _tagIds,
            onConfirm: (picked) {
              _applyPickedTags(tags, picked);
              close();
            },
          ),
        ),
      );
    }

    chips.add(
      XpCapsuleChip(
        icon: Icons.place_outlined,
        label: _recordLocation && _locating && _fix == null ? '定位中…' : '位置',
        selected: _recordLocation,
        onTap: () => _setRecordLocation(!_recordLocation),
        maxWidth: 130,
      ),
    );
    if (_recordLocation) {
      final placeLabel = _locating ? '定位中…' : (_placeLabel ?? '选择地点');
      chips.add(
        XpGlassMenu<String>(
          selected: null,
          enabled: !_locating,
          semanticLabel: '位置：$placeLabel',
          menuSemanticLabel: '位置操作',
          trigger: XpMenuTriggerCapsule(
            icon: Icons.my_location,
            label: placeLabel,
            maxWidth: 170,
            showArrow: false,
          ),
          options: [
            if (_precision.usesSystem)
              const XpMenuOption<String>(
                value: 'locate',
                title: '重新定位',
                subtitle: '请求一次系统定位，精度由系统决定',
                leading: Icon(Icons.my_location, size: 20),
              ),
            XpMenuOption<String>(
              value: 'ip',
              title: '仅城市级（IP）',
              subtitle: '通过 IP 识别城市（如「中国-深圳」）',
              leading: const Icon(Icons.language, size: 20),
              enabled: _precision.isOn,
            ),
            const XpMenuOption<String>(
              value: 'manual',
              title: '手动输入地点',
              leading: Icon(Icons.edit_location_alt_outlined, size: 20),
            ),
            if (_placeLabel != null)
              const XpMenuOption<String>(
                value: 'clear',
                title: '清除位置',
                leading: Icon(Icons.close, size: 20),
              ),
          ],
          onSelected: _applyPlaceAction,
        ),
      );
    }

    if (_type == BillType.expense) {
      final refund = parseYuanInput(_refundController.text) ?? 0;
      chips.add(
        XpCapsuleChip(
          icon: Icons.assignment_return_outlined,
          label: refund > 0 ? '已退 ¥${formatYuan(refund)}' : '退款',
          selected: refund > 0,
          onTap: _editRefundSimple,
        ),
      );
    }

    if (!isTransfer) {
      chips.add(
        XpCapsuleChip(
          icon: Icons.visibility_off_outlined,
          label: '不计入收支',
          selected: _excludeFromStats,
          onTap: () => setState(() => _excludeFromStats = !_excludeFromStats),
        ),
      );
    }

    final accountCurrency = _accountCurrencyOf(_accountId);
    chips.add(
      XpGlassMenu<String?>(
        selected: _currencyCode,
        semanticLabel: '记账币种：$_effectiveCurrency',
        menuSemanticLabel: '选择记账币种',
        menuWidth: 260,
        trigger: XpMenuTriggerCapsule(
          icon: Icons.currency_exchange,
          label:
              '${XpCurrencyMetaConfig.flagOf(_effectiveCurrency)} '
              '$_effectiveCurrency',
          maxWidth: 120,
          showArrow: false,
        ),
        options: xpCurrencyMenuOptions(accountCurrency: accountCurrency),
        onSelected: (v) => setState(() {
          // 选到与账户币种一致时等价于「跟随账户」，归一化成 null。
          _currencyCode = v == accountCurrency ? null : v;
        }),
      ),
    );
    return chips;
  }

  String _simpleDateLabel() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(_date.year, _date.month, _date.day);
    final diff = day.difference(today).inDays;
    if (diff == 0) return '今天';
    if (diff == -1) return '昨天';
    return DateFormat('M月d日').format(_date);
  }

  String _simpleTagLabel(List<Tag> tags) {
    if (_tagIds.isEmpty) return '标签';
    final names = tags
        .where((t) => _tagIds.contains(t.id))
        .map((t) => t.name)
        .toList();
    return names.isEmpty ? '标签' : names.join('、');
  }

  Future<void> _editFeeSimple() => _editSimpleAmountDialog(
    title: '手续费',
    subtitle: '到账金额 = 转出金额 − 手续费',
    controller: _feeController,
  );

  Future<void> _editRefundSimple() => _editSimpleAmountDialog(
    title: '退款',
    subtitle: '退款不计入收入，只冲减这笔支出',
    controller: _refundController,
  );

  /// 胶囊里的金额类参数（退款 / 手续费）：弹窗内输入，确认后写回控制器。
  Future<void> _editSimpleAmountDialog({
    required String title,
    required String subtitle,
    required TextEditingController controller,
  }) async {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final ctrl = TextEditingController(text: controller.text);
    final result = await showXpDialog<String>(
      context: context,
      title: title,
      contentWidget: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            subtitle,
            style: textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: XpSpacing.m),
          TextField(
            controller: ctrl,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textInputAction: TextInputAction.done,
            onSubmitted: (v) => Navigator.of(context).pop(v),
            decoration: const InputDecoration(
              labelText: '金额',
              hintText: '0.00',
              border: OutlineInputBorder(),
            ),
          ),
        ],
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
    if (result == null || !mounted) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => controller.text = result.trim());
  }

  /// 转账模式中间区：转出 → 转入摘要（字段都在胶囊条里切换）。
  Widget _buildSimpleTransferSummary(ColorScheme scheme) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: XpSpacing.l),
      child: XpCard(
        padding: const EdgeInsets.all(XpSpacing.l),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: _SimpleTransferEndpoint(
                    label: '转出',
                    name: _accountOf(_accountId)?.name ?? '未选择',
                    icon: Icons.south_west,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: XpSpacing.s),
                  child: Icon(
                    Icons.arrow_forward_rounded,
                    size: 18,
                    color: scheme.onSurfaceVariant.withValues(alpha: 0.6),
                  ),
                ),
                Expanded(
                  child: _SimpleTransferEndpoint(
                    label: '转入',
                    name: _accountOf(_incomeAccountId)?.name ?? '未选择',
                    icon: Icons.north_east,
                  ),
                ),
              ],
            ),
            const SizedBox(height: XpSpacing.m),
            Text(
              '在键盘上方胶囊里切换账户、日期与手续费，输入金额后点「保存」。',
              style: textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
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
          listenable: Listenable.merge([
            _amountKeyboard.textListenable,
            _refundController,
          ]),
          builder: (context, _) {
            final text = _amountKeyboard.text;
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
        onChanged: _switchType,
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
                CategoryIconField(
                  selected: selectedIcon,
                  color: hexToColor(
                    parent.color,
                    fallback: Theme.of(dialogContext).colorScheme.primary,
                  ),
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
        rows.add(const XpParamDivider());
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

    final photoCount = _photoCountForUi();
    add(
      XpParamRow(
        leadingIcon: Icons.photo_library_outlined,
        label: '照片',
        subtitle: photoCount >= BillPhotoService.maxPhotos
            ? '已达上限 ${BillPhotoService.maxPhotos} 张'
            : '最多 ${BillPhotoService.maxPhotos} 张',
        value: photoCount == 0 ? '添加照片' : '管理照片',
        onTap: _openPhotos,
      ),
    );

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
        valueWidget: XpSwitch(
          // 设置里关闭后仍如实反映「这笔本来有位置」，只是不能再新增定位。
          value: _recordLocation,
          onChanged: locationAvailable ? _setRecordLocation : null,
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
          valueWidget: XpSwitch(
            value: _excludeFromStats,
            onChanged: (v) => setState(() => _excludeFromStats = v),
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

/// 简约模式转账摘要的一侧（方向 / 账户名）。
class _SimpleTransferEndpoint extends StatelessWidget {
  const _SimpleTransferEndpoint({
    required this.label,
    required this.name,
    required this.icon,
  });

  final String label;
  final String name;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 15, color: scheme.onSurfaceVariant),
            const SizedBox(width: XpSpacing.xs),
            Text(
              label,
              style: theme.textTheme.labelMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        const SizedBox(height: XpSpacing.xs),
        Text(
          name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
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
    final isCustom =
        iconName != null && iconName!.startsWith(kCustomIconPrefix);
    // 自定义图标：等比铺满圆角矩形并用 G2 连续圆角（贝塞尔）裁切；
    // 内置字体图标仍保持原来的圆形图标格。
    final iconWidget = isCustom
        ? SizedBox(
            width: 40,
            height: 40,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ClipPath(
                  clipper: ShapeBorderClipper(
                    shape: XpShape.smooth(
                      borderRadius: BorderRadius.circular(XpRadius.c),
                    ),
                  ),
                  child: ColoredBox(
                    color: selected
                        ? selectedColor.withValues(alpha: 0.18)
                        : Colors.transparent,
                    child: AppIcon(name: iconName, size: 40, color: color),
                  ),
                ),
                if (selected)
                  IgnorePointer(
                    child: DecoratedBox(
                      decoration: ShapeDecoration(
                        shape: XpShape.smooth(
                          borderRadius: BorderRadius.circular(XpRadius.c),
                          side: BorderSide(
                            color: selectedColor,
                            width: _cellBorderWidth,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          )
        : Container(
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
          );
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(XpRadius.c),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          iconWidget,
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

/// 简约明细页「标签」液态弹出层内容：多选标签，点「完成」才提交。
///
/// 关闭弹出层（点外部）= 不更改，与原底部弹窗语义一致。
class _TagPickerPopoverContent extends StatefulWidget {
  const _TagPickerPopoverContent({
    required this.tags,
    required this.initialIds,
    required this.onConfirm,
  });

  final List<Tag> tags;
  final Set<String> initialIds;
  final ValueChanged<Set<String>> onConfirm;

  @override
  State<_TagPickerPopoverContent> createState() =>
      _TagPickerPopoverContentState();
}

class _TagPickerPopoverContentState extends State<_TagPickerPopoverContent> {
  late final Set<String> _selected = {...widget.initialIds};

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            XpSpacing.l,
            XpSpacing.xs,
            XpSpacing.xs,
            XpSpacing.xs,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '选择标签',
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => widget.onConfirm({..._selected}),
                child: const Text('完成'),
              ),
            ],
          ),
        ),
        Divider(height: 1, color: xpDividerColor(scheme)),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: XpSpacing.xs),
            itemCount: widget.tags.length,
            itemBuilder: (context, i) {
              final tag = widget.tags[i];
              final selected = _selected.contains(tag.id);
              final prefer = tag.preferCurrency;
              return InkWell(
                onTap: () => setState(() {
                  if (!_selected.remove(tag.id)) _selected.add(tag.id);
                }),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: XpSpacing.l,
                    vertical: XpSpacing.s,
                  ),
                  child: Row(
                    children: [
                      TagAvatar(icon: tag.icon, color: tag.color, size: 32),
                      const SizedBox(width: XpSpacing.m),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tag.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.bodyMedium?.copyWith(
                                fontWeight: selected
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                              ),
                            ),
                            if (prefer != null && prefer.isNotEmpty)
                              Text(
                                '优先币种 $prefer',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.bodySmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (selected)
                        Icon(
                          Icons.check_rounded,
                          size: 18,
                          color: scheme.primary,
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
