import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:showcaseview/showcaseview.dart';

import 'data/backup/backup_v3_restore.dart';
import 'data/backup/backup_v3_service.dart';
import 'data/database/book_selection_store.dart';
import 'data/database/database_manager.dart';
import 'domain/activity/activity_message.dart';
import 'domain/ai/ai_capability.dart';
import 'domain/ai/ai_config.dart';
import 'domain/ai/ai_scope.dart';
import 'domain/ai/ai_service.dart';
import 'domain/services/currency_service.dart';
import 'state/auto_backup_provider.dart';
import 'state/auto_capture_provider.dart';
import 'state/asr_provider.dart';
import 'state/activity_provider.dart';
import 'state/amount_privacy_provider.dart';
import 'state/backup_reminder_provider.dart';
import 'state/bookkeeping_simple_mode_provider.dart';
import 'state/default_account_provider.dart';
import 'state/date_header_tap_provider.dart';
import 'state/date_header_tint_provider.dart';
import 'state/providers.dart';
import 'state/recurring_provider.dart';
import 'state/root_capture_provider.dart';
import 'state/screen_capture_provider.dart';
import 'state/icon_pack_provider.dart';
import 'state/instant_open_provider.dart';
import 'state/keyboard_haptic_provider.dart';
import 'state/liquid_glass_provider.dart';
import 'state/location_precision_provider.dart';
import 'state/mine_feature_order_provider.dart';
import 'state/page_search_provider.dart';
import 'state/quick_provider.dart';
import 'state/screen_orientation_provider.dart';
import 'state/theme_provider.dart';
import 'state/update_provider.dart';
import 'state/user_profile_provider.dart';
import 'state/voice_ai_submitter.dart';
import 'state/voice_ui_provider.dart';
import 'ui/liquid_glass/glass_program.dart';
import 'ui/layout/xp_page_scaffold_mixin.dart';
import 'ui/pages/activity_center_page.dart';
import 'ui/pages/main_shell.dart';
import 'ui/pages/auto_capture_result_page.dart';
import 'ui/pages/screen_capture_review_page.dart';
import 'ui/theme.dart';
import 'ui/tokens/design_tokens.dart';
import 'ui/widgets/xp_snack.dart';

/// 全局导航 key：供性能基线采集（lib/main_profile.dart）程序化导航使用，
/// 生产路径无业务依赖。
final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

/// 液态玻璃开启时的滚动行为：关掉 Android 的 stretch（下拉拉伸）过滚动指示器。
///
/// 液滴镜片靠 `BackdropFilter` 实时采样背后画面；而 Android 12+ 的
/// `StretchingOverscrollIndicator` 会把整块滚动内容包进一个 `ImageFiltered`
/// 离屏层做拉伸，镜片在离屏层里读不到真实 backdrop，采样结果全黑——表现为
/// 按住镜片继续下拉时液滴变黑。这里只关闭过滚动指示器（滚动、惯性、iOS
/// 回弹都不受影响）；玻璃关闭时仍用默认行为，恢复原生拉伸。
final ScrollBehavior _glassSafeScrollBehavior = const MaterialScrollBehavior()
    .copyWith(overscroll: false);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // ShowcaseView（Coach Mark 引导）全局注册一次：长按语音记账入口的引导用。
  ShowcaseView.register(overlayColor: Colors.black, overlayOpacity: 0.55);
  // 数据库管理器提前建好：先检查上次恢复是否被中断，必要时用本机回滚快照
  // 恢复，再初始化各 provider（让恢复出来的配置被正确读到）。
  final manager = DatabaseManager(
    onCurrentBookChanged: BookSelectionStore.write,
  );
  try {
    await BackupV3RestoreService(manager).recoverPendingIfNeeded();
  } catch (_) {
    // 回滚失败不阻塞启动；pending 标记保留，下次继续尝试。
  }
  await CurrencyService.init();
  await ThemeNotifier.init();
  await FrostedGlassNotifier.init();
  await LiquidGlassNotifier.init();
  await TransitionBlurNotifier.init();
  await IconPackNotifier.init();
  await IconAccentModeNotifier.init();
  await DateHeaderTintNotifier.init();
  await DateHeaderTapAddNotifier.init();
  await KeyboardHapticNotifier.init();
  await InstantOpenNotifier.init();
  await BookkeepingSimpleModeNotifier.init();
  await LocationPrecisionNotifier.init();
  // 屏幕方向：默认锁定竖屏，用户开启「跟随系统设置旋转」后放行旋转。
  await ScreenRotationNotifier.init();
  await DefaultAccountNotifier.init();
  await AiConfigNotifier.init();
  await AiCapabilityNotifier.init();
  await AiScopeNotifier.init();
  await AiChatNotifier.init();
  await AutoBackupNotifier.init();
  await BackupReminderNotifier.init();
  await AutoCaptureNotifier.init();
  await ScreenCaptureNotifier.init();
  await RootCaptureNotifier.init();
  await AsrController.init();
  await VoiceUiPrefsNotifier.init();
  await VoiceAiQueueNotifier.init();
  await ActivityPrefs.init();
  await UserProfileNotifier.init();
  await PageSearchNotifier.init();
  await MineFeatureOrderNotifier.init();
  await QuickHomeCardNotifier.init();

  // 打开全局库 → 无账本则创建默认账本 → 打开**上次使用
  // 的账本**（记录为空或指向已删除账本时才退回最早创建的账本）。
  final books = await manager.listBooks();
  if (books.isEmpty) {
    await manager.createBook(name: '默认账本');
  } else {
    final savedBookId = await BookSelectionStore.read();
    final target = DatabaseManager.pickStartupBook(books, savedBookId);
    if (target != null) {
      try {
        await manager.openBook(target.id);
      } catch (_) {
        // 上次的账本库打不开（文件缺失 / 库损坏）→ 退回默认账本，别让启动挂死。
        if (target.id != books.first.id) {
          await manager.openBook(books.first.id);
        } else {
          rethrow;
        }
      }
    }
  }

  // liquid_glass_widgets：预热玻璃着色器（首条 toast 不走首次编译的卡顿）。
  // 性能监视器关掉——它会在调试期对超预算帧抛 FlutterError，噪音太大。
  await LiquidGlassWidgets.initialize(enablePerformanceMonitor: false);

  runApp(
    ProviderScope(
      overrides: [databaseManagerProvider.overrideWithValue(manager)],
      // 玻璃组件读不到 Material 的 ThemeMode，必须把亮度解析器桥进去，
      // 否则暗色主题下 toast 仍按系统浅色出深色字。
      child: LiquidGlassWidgets.wrap(
        brightnessResolver: Theme.maybeBrightnessOf,
        child: const XuPurseApp(),
      ),
    ),
  );

  // 先加载好玻璃着色器，首帧就能走折射，避免先渲染模糊再等重建。
  await GlassProgram.load();
}

class XuPurseApp extends ConsumerStatefulWidget {
  const XuPurseApp({super.key});

  @override
  ConsumerState<XuPurseApp> createState() => _XuPurseAppState();
}

class _XuPurseAppState extends ConsumerState<XuPurseApp>
    with WidgetsBindingObserver {
  /// 前台每 10 分钟检查一次周期记账（没有后台任务，只能靠前台补）。
  Timer? _recurringTimer;
  String? _lastBookId;
  bool _autoBackupChecking = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _recurringTimer = Timer.periodic(const Duration(minutes: 10), (_) {
      if (!mounted) return;
      unawaited(ref.read(recurringControllerProvider).runDue());
    });
    // 检查更新：每次打开 App 查一次。等首帧之后再发请求，不抢启动帧和转场；
    // 查不到（断网 / 超时 / GitHub 连不上）按「已是最新」处理，静默。
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(
        ref.read(updateProvider.notifier).checkOnLaunch().then((_) {
          if (!mounted) return;
          // 新版本只提醒一次：如果检测是在退到后台之后才完成（弱网常见），
          // 切后台那一刻的 flushOnBackground 还没看到这条消息，这里补推一次；
          // 前台不推（用户正看着 App，红点胶囊已经够了）。
          if (WidgetsBinding.instance.lifecycleState !=
              AppLifecycleState.resumed) {
            unawaited(
              ref.read(activityPushControllerProvider).flushOnBackground(),
            );
          }
        }),
      );
      // 自动记账：把原生队列里的采集事件搬进数据库（失败静默，不影响启动）。
      unawaited(
        ref
            .read(autoCaptureControllerProvider)
            .sync()
            .then<void>((_) {}, onError: (_) {}),
      );
      // 截图记账：开关打开且权限就绪时，确保状态栏常驻通知在跑。
      unawaited(
        ref.read(screenCaptureSettingsProvider.notifier).ensureTrigger(),
      );
      // ROOT 模式：启动时检查一次 root 授权，让监测线程能自己起来。
      if (ref.read(rootCaptureSettingsProvider).enabled) {
        unawaited(ref.read(rootCaptureSettingsProvider.notifier).check());
      }
      // 截图记账：原生刚截好图并唤起 App 时，取走临时截图进入 AI 识别流程。
      unawaited(_handlePendingScreenCapture());
      // 状态栏通知通道 + 冷启动点击来源（点通知进 App 时直达动态中心）。
      unawaited(ref.read(activityPushControllerProvider).bootstrap());
      // 周期记账：补记所有已到期但没生成的账单（幂等，重复触发安全）。
      unawaited(ref.read(recurringControllerProvider).runDue());
      // 定时备份检查：放在首帧之后，不阻塞启动；失败静默（下次启动重试）。
      unawaited(_runAutoBackupOnce());
    });
  }

  /// 启动后的定时备份检查：跑完刷新状态与提醒，成功时在动态中心记一条。
  ///
  /// 刚备份过就不该再冒出「7 天没备份」；失败了也要立刻能在动态中心看到
  /// 「定时备份失败」待办（原因/分类已由服务写进 prefs）。
  Future<void> _runAutoBackupOnce() async {
    if (_autoBackupChecking) return;
    _autoBackupChecking = true;
    try {
      final result = await BackupV3Service(
        ref.read(databaseManagerProvider),
      ).maybeRunAuto();
      if (!mounted) return;
      await ref.read(autoBackupProvider.notifier).refreshFromPrefs();
      if (!mounted) return;
      if (result != null && ref.read(autoBackupProvider).messagesEnabled) {
        ref
            .read(activitySessionProvider.notifier)
            .addRecord(
              type: 'autoBackupSucceeded',
              title: '自动备份成功',
              body: result.summary,
              related: const ActivityRelated('backup'),
              searchParts: const ['备份', '自动备份', '成功'],
            );
      }
      await ref.read(backupReminderProvider.notifier).reload();
    } catch (_) {
      if (mounted) {
        await ref.read(autoBackupProvider.notifier).refreshFromPrefs();
      }
    } finally {
      _autoBackupChecking = false;
    }
  }

  @override
  void dispose() {
    _recurringTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// 识屏记账·AI 识图：取走原生截好的临时截图。
  ///
  /// - 手动识别（mode=manual）：弹识别页，识别完进确认页；
  /// - 自动监测兜底（mode=auto）：静默跑 AI，结果进待确认草稿（动态中心可见），
  ///   失败只给一句提示，不打断用户。
  Future<void> _handlePendingScreenCapture() async {
    final nav = appNavigatorKey.currentState;
    if (nav == null) return;
    final shot = await ref
        .read(screenCaptureControllerProvider)
        .takePendingShot();
    if (shot == null || !mounted) return;
    if (shot.isAuto) {
      final outcome = await ref
          .read(screenCaptureControllerProvider)
          .processFromFile(shot);
      if (!mounted) return;
      if (!outcome.ok && outcome.error != null) {
        final ctx = nav.context;
        if (ctx.mounted) showXpSnack(ctx, '识屏记账：${outcome.error}', error: true);
      }
      return;
    }
    await nav.push(
      XpRoute<void>(builder: (_) => ScreenCaptureReviewPage(shot: shot)),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // 用户从微信/支付宝切回 App：立刻同步一次，待确认列表马上能看到。
    if (state == AppLifecycleState.resumed) {
      unawaited(
        ref
            .read(autoCaptureControllerProvider)
            .sync()
            .then<void>((_) {}, onError: (_) {}),
      );
      // 换模型 / 授权变化后回前台时，重新同步原生「实际是否走 AI」与常驻通知状态。
      unawaited(
        ref.read(screenCaptureSettingsProvider.notifier).ensureTrigger(),
      );
      // 截图记账：通知按钮截完图唤起 App → 回前台后立刻处理待识别截图。
      unawaited(_handlePendingScreenCapture());
      // 回前台补记周期记账（App 长时间在后台时唯一可靠时机）。
      unawaited(ref.read(recurringControllerProvider).runDue());
      // 回前台也检查一次自动备份（超过 24 小时就补跑），再重算备份提醒。
      unawaited(_runAutoBackupOnce());
      unawaited(ref.read(backupReminderProvider.notifier).reload());
    }
    // 退到后台：把「没推过的未读 / 待处理」合并成一条状态栏通知。
    // 前台不弹（用户正看着 App，红点胶囊已足够），所以这是唯一的提醒时机。
    if (state == AppLifecycleState.paused) {
      unawaited(ref.read(activityPushControllerProvider).flushOnBackground());
    }
    // 金额隐藏：离开 App（切后台 / 进多任务）时，只要账本里有账户开启了金额
    // 隐藏，就进入打码状态；回前台不自动恢复，用户单击金额后才显示。
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      final hidesAmount =
          ref.read(accountsProvider).valueOrNull?.any((a) => a.hideAmount) ??
          false;
      if (hidesAmount) {
        ref.read(amountsHiddenProvider.notifier).state = true;
        // 新一次隐藏会话：之前单独点开过的金额重新打码。
        ref.read(revealedAmountsProvider.notifier).state = const {};
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeState = ref.watch(themeProvider);
    // 主题亮度：默认主题由「颜色切换」决定（跟随系统/浅色/深色）；
    // 用户自建主题沿用「浅色设计 + 系统深色时切暗色」的旧行为(ThemeMode.system)。
    final current = themeState.current;
    final themeMode = current.isPreset
        ? switch (themeState.brightnessMode) {
            ThemeBrightnessMode.light => ThemeMode.light,
            ThemeBrightnessMode.dark => ThemeMode.dark,
            ThemeBrightnessMode.system => ThemeMode.system,
          }
        : ThemeMode.system;
    // 常驻订阅「无障碍权限被关」：不打开动态中心也要能发状态栏提醒 / 生成待办。
    // 用 listen 而不是 watch：状态变化只需通知，不必重建整个 MaterialApp。
    ref.listen(autoCapturePermissionLossProvider, (previous, next) {});
    // 转场动画固定开启；仅尊重系统「减少动画」无障碍设置:开启时禁用主题级转场动画
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    final cardFrosted = ref.watch(frostedGlassProvider).cardsOn;
    // 只盯液态玻璃总开关：细项参数拖动不应重建 MaterialApp。
    final glassOn = ref.watch(
      liquidGlassProvider.select((config) => config.enabled),
    );
    // 切账本后立刻按新账本的规则补记一次（旧账本的规则不跨账本执行）。
    ref.listen(currentBookProvider, (previous, next) {
      final id = next.value?.id;
      if (id == null) return;
      final changed = _lastBookId != null && _lastBookId != id;
      _lastBookId = id;
      if (changed) {
        unawaited(ref.read(recurringControllerProvider).runDue(force: true));
      }
    });
    // 语音记账：AI 5 秒内返回且只有一条明细时，直接打开识屏记账结果页。
    ref.listen<String?>(voiceAiResultOpenProvider, (previous, next) {
      if (next == null || next == previous) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final nav = appNavigatorKey.currentState;
        ref.read(voiceAiResultOpenProvider.notifier).state = null;
        if (nav == null) return;
        nav.push(
          XpRoute<void>(builder: (_) => AutoCaptureResultPage(draftId: next)),
        );
      });
    });
    // 点击状态栏通知 → 打开动态中心（payload = 消息指纹，合并推送时为占位符）。
    ref.listen<String?>(activityOpenProvider, (previous, next) {
      if (next == null || next == previous) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final nav = appNavigatorKey.currentState;
        ref.read(activityOpenProvider.notifier).state = null;
        if (nav == null) return;
        nav.push(
          XpRoute<void>(
            builder: (_) => ActivityCenterPage(
              highlightId: next == kActivityCenterPayload ? null : next,
            ),
          ),
        );
      });
    });
    return MaterialApp(
      title: 'XuPurse',
      navigatorKey: appNavigatorKey,
      scrollBehavior: glassOn ? _glassSafeScrollBehavior : null,
      // 主题切换 200ms lerp 是 MaterialApp 内建 AnimatedTheme(themeAnimationDuration),
      // 保留动画(决策:不动效降级);曲线统一 easeOutCubic,与全站 motion token 一致。
      // buildAppTheme 输入缓存保证:ThemeData 实例不变时 AnimatedTheme 直接短路,
      // 磨砂开关等无关波动不会触发假 lerp + 假全树 rebuild(B3)。
      themeAnimationCurve: XpMotion.easeOut,
      theme: buildAppTheme(
        Brightness.light,
        current,
        animationsEnabled: !reduceMotion,
        cardFrosted: cardFrosted,
      ),
      darkTheme: buildAppTheme(
        Brightness.dark,
        darkThemePreset,
        animationsEnabled: !reduceMotion,
        cardFrosted: cardFrosted,
      ),
      themeMode: themeMode,
      // debugKey 仅给 lib/main_profile.dart 的性能采集用（生产不读取）。
      home: MainShell(key: MainShell.debugKey),
    );
  }
}
