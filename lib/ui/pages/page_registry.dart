import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kDebugMode, kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/voice_ai_gate.dart';
import '../tokens/xp_accents.dart';
import 'about_page.dart';
import 'account_manage_page.dart';
import 'activity_center_page.dart';
import 'ai_analysis_privacy_page.dart';
import 'ai_chat_page.dart';
import 'ai_scope_help_page.dart';
import 'ai_scope_page.dart';
import 'ai_settings_page.dart';
import 'asset_ocr_page.dart';
import 'auto_capture_page.dart';
import 'backup_page.dart';
import 'bill_lists_page.dart';
import 'book_manage_page.dart';
import 'brand_icon_gallery_page.dart';
import 'budget/budget_home_page.dart';
import 'budget/budget_settings_page.dart';
import 'category_manage_page.dart';
import 'category_merge_page.dart';
import 'currency_settings_page.dart';
import 'data_manage_page.dart';
import 'date_header_tint_page.dart';
import 'default_account_page.dart';
import 'encryption_help_page.dart';
import 'feature_order_page.dart';
import 'help/help_index_page.dart';
import 'help/help_topics.dart';
import 'icon_settings_page.dart';
import 'import_page.dart';
import 'ledger_manage_page.dart';
import 'liquid_glass_settings_page.dart';
import 'nav_bar_style_page.dart';
import 'notification_settings_page.dart';
import 'page_search_page.dart';
import 'preference_page.dart';
import 'quick/quick_manage_page.dart';
import 'quick/quick_recommendations_page.dart';
import 'recurring/recurring_page.dart';
import 'report/report_list_page.dart';
import 'report/report_providers.dart';
import 'report/total_report_page.dart';
import 'restore_page.dart';
import 'root_capture_page.dart';
import 'search_page.dart';
import 'tag_manage_page.dart';
import 'tag_category_manage_page.dart';
import 'theme_settings_page.dart';
import 'trend_page.dart';
import 'user_profile_page.dart';
import 'voice_bookkeeping_page.dart';
import 'voice_settings_page.dart';
import 'wishlist/wish_list_page.dart';

/// 页面搜索自身条目的 id（搜索/收藏/历史展示时排除自身）。
const String kPageSearchEntryId = 'page-search';

/// 页面在搜索里的分组（空关键词时按分组展示）。
enum XpPageGroup {
  feature('功能'),
  asset('资产与统计'),
  data('数据'),
  appearance('外观'),
  settings('设置'),
  ai('AI'),
  help('帮助');

  const XpPageGroup(this.label);

  final String label;
}

/// 页面可见性分类。
///
/// - [normal]：所有构建可搜索（满足运行时门槛时）；
/// - [debugOnly]：仅 Debug 构建可搜索 / 可从「我的-功能」进入。当前还没有
///   页面归入这一类（全库没有整页只在 Debug 展示的页面），机制预留。
enum XpPageVisibility {
  normal,
  debugOnly;

  bool get visibleInCurrentBuild => this == normal || kDebugMode;
}

/// 一条可搜索页面（路由登记表的最小单元）。
///
/// **新增页面时**：
/// 1. 适合无参直达的，在 [xpPageEntries] 里登记一条（要出现在「我的-功能」
///    宫格时再填 [mineOrder]，顺序即宫格顺序）；
/// 2. 需要业务上下文 / 编辑状态、不适合直达的，登记进
///    [kPageRegistryExclusions] 并写原因；
/// 3. 只有 Debug 才该出现的，把 [visibility] 设为 [XpPageVisibility.debugOnly]。
///
/// 守卫测试 `test/page_registry_guard_test.dart` 会扫描 `lib/ui/pages`，
/// 发现既未登记也未排除的页面就失败——以后新增页面不会再漏掉搜索适配。
@immutable
class XpPageEntry {
  const XpPageEntry({
    required this.id,
    required this.title,
    required this.icon,
    required this.accent,
    required this.group,
    required this.buildPage,
    this.keywords = const [],
    this.visibility = XpPageVisibility.normal,
    this.mineOrder,
    this.isUnlocked,
    this.isSupported,
    this.lockedMessage = '当前暂不可用',
  });

  /// 稳定 id：收藏/历史持久化与按 id 查找都用它，不要随意改。
  final String id;

  final String title;
  final IconData icon;
  final XpAccent accent;
  final XpPageGroup group;

  /// 页面构造器（无参，独立打开）。
  final Widget Function() buildPage;

  /// 别名（含拼音首字母、英文、近义词），参与模糊搜索；匹配优先级低于标题。
  final List<String> keywords;

  /// 可见性分类；debugOnly 在 release 构建里不出现在搜索和「我的」宫格。
  final XpPageVisibility visibility;

  /// 「我的-功能」宫格顺序（null = 不在宫格展示）。
  final int? mineOrder;

  /// 运行时门槛（如「年度报告」需解锁）；返回 false 时搜索里隐藏、宫格里置灰。
  /// 回调在 build 阶段调用，内部用 `ref.watch` 才能跟随数据变化。
  final bool Function(WidgetRef ref)? isUnlocked;

  /// 平台能力门槛（如 iOS 暂不支持文件夹备份）；false 时搜索里隐藏、入口不显示。
  final bool Function()? isSupported;

  /// 被门槛挡住时的提示文案（宫格里点击时展示）。
  final String lockedMessage;

  bool get visibleInCurrentBuild => visibility.visibleInCurrentBuild;

  bool isAvailable(WidgetRef ref) =>
      visibleInCurrentBuild &&
      (isSupported?.call() ?? true) &&
      (isUnlocked?.call(ref) ?? true);
}

/// iOS 暂不支持 V3 备份文件夹（系统限制 + 原生目录授权未实现），先隐藏入口。
bool backupFeatureSupported() =>
    kIsWeb || defaultTargetPlatform != TargetPlatform.iOS;

bool _reportUnlocked(WidgetRef ref) =>
    ref.watch(reportGateProvider).value?.unlocked ?? false;

const String _reportLockedMessage = '记账满 10 条、跨度超过一周后解锁';

/// 语音记账解锁条件：已配置可用的 AI 模型，且能力检测确认支持文本理解
/// 与结构化输出（语音只负责本地转文字，明细分类由 AI 生成）。
bool _voiceBookkeepingUnlocked(WidgetRef ref) => voiceBookkeepingAiReady(ref);

/// 全站可搜索页面的唯一登记表。
///
/// 页面标题一般与 AppBar 标题一致；图标/配色复用各入口既有的 [XpAccent]，
/// 保证「我的」宫格和搜索结果里同一页面同色同图标。
final List<XpPageEntry> xpPageEntries = <XpPageEntry>[
  // ── 功能 ──────────────────────────────────────────────────────
  XpPageEntry(
    id: kPageSearchEntryId,
    title: '页面搜索',
    icon: Icons.manage_search_outlined,
    accent: XpAccent.pageSearch,
    group: XpPageGroup.feature,
    mineOrder: 0,
    keywords: const ['ymss', 'page search', '搜索页面', '找页面', '跳转'],
    buildPage: () => const PageSearchPage(),
  ),
  XpPageEntry(
    id: 'books',
    title: '账本管理',
    icon: Icons.menu_book_outlined,
    accent: XpAccent.bookManage,
    group: XpPageGroup.feature,
    mineOrder: 11,
    keywords: const ['zbgl', '账本', 'books'],
    buildPage: () => const BookManagePage(),
  ),
  XpPageEntry(
    id: 'recurring',
    title: '周期记账',
    icon: Icons.event_repeat,
    accent: XpAccent.recurring,
    group: XpPageGroup.feature,
    mineOrder: 1,
    keywords: const ['zqjz', '周期', 'recurring'],
    buildPage: () => const RecurringPage(),
  ),
  XpPageEntry(
    id: 'quick',
    title: '快捷记账',
    icon: Icons.bolt_outlined,
    accent: XpAccent.quickEntry,
    group: XpPageGroup.feature,
    mineOrder: 12,
    keywords: const ['kjz', 'kuaijie', '快速记账', 'quick'],
    buildPage: () => const QuickManagePage(),
  ),
  XpPageEntry(
    id: 'quick-recommendations',
    title: '快捷记账推荐',
    icon: Icons.auto_awesome_outlined,
    accent: XpAccent.quickEntry,
    group: XpPageGroup.feature,
    keywords: const ['kjjztj', '快捷推荐', '推荐', 'quick recommend'],
    buildPage: () => const QuickRecommendationsPage(),
  ),
  XpPageEntry(
    id: 'categories',
    title: '分类管理',
    icon: Icons.category_outlined,
    accent: XpAccent.category,
    group: XpPageGroup.feature,
    mineOrder: 2,
    keywords: const ['flgl', '分类', 'categories'],
    buildPage: () => const CategoryManagePage(),
  ),
  XpPageEntry(
    id: 'category-merge',
    title: '分类合并',
    icon: Icons.merge_type,
    accent: XpAccent.category,
    group: XpPageGroup.feature,
    keywords: const ['flhb', '合并分类', 'merge'],
    buildPage: () => const CategoryMergePage(),
  ),
  XpPageEntry(
    id: 'tags',
    title: '标签管理',
    icon: Icons.label_outline,
    accent: XpAccent.tag,
    group: XpPageGroup.feature,
    mineOrder: 3,
    keywords: const ['bqgl', '标签', 'tags'],
    buildPage: () => const TagManagePage(),
  ),
  XpPageEntry(
    id: 'tag-categories',
    title: '标签分类',
    icon: Icons.folder_outlined,
    accent: XpAccent.tag,
    group: XpPageGroup.feature,
    keywords: const ['bqfl', '标签分类', 'tag categories'],
    buildPage: () => const TagCategoryManagePage(),
  ),
  XpPageEntry(
    id: 'auto-capture',
    title: '识屏记账',
    icon: Icons.document_scanner_outlined,
    accent: XpAccent.autoCapture,
    group: XpPageGroup.feature,
    mineOrder: 4,
    keywords: const ['zdjz', '识屏记账', '自动记账', '截图记账', '识屏', 'auto capture'],
    buildPage: () => const AutoCapturePage(),
  ),
  XpPageEntry(
    id: 'root-capture',
    title: 'ROOT 权限',
    icon: Icons.admin_panel_settings_outlined,
    accent: XpAccent.autoCapture,
    group: XpPageGroup.feature,
    keywords: const ['root', 'root权限', 'root 权限', '实验性'],
    buildPage: () => const RootCapturePage(),
  ),
  XpPageEntry(
    id: 'voice-bookkeeping',
    title: '语音记账',
    icon: Icons.mic_none_outlined,
    accent: XpAccent.ai,
    group: XpPageGroup.feature,
    mineOrder: 14,
    keywords: const ['yyjz', '语音记账', '语音', '录音', 'voice'],
    buildPage: () => const VoiceBookkeepingPage(),
    isUnlocked: _voiceBookkeepingUnlocked,
    lockedMessage: kVoiceAiLockedMessage,
  ),
  XpPageEntry(
    id: 'voice-settings',
    title: '语音识别设置',
    icon: Icons.graphic_eq_rounded,
    accent: XpAccent.ai,
    group: XpPageGroup.ai,
    keywords: const ['yyjz', '语音记账', '模型', 'asr', 'sensevoice', 'sherpa'],
    buildPage: () => const VoiceSettingsPage(),
  ),
  XpPageEntry(
    id: 'asset-ocr',
    title: '识图调账',
    icon: Icons.document_scanner_outlined,
    accent: XpAccent.autoCapture,
    group: XpPageGroup.feature,
    mineOrder: 13,
    keywords: const ['sttz', '识图调账', '截图调账', '余额', 'ocr'],
    buildPage: () => const AssetOcrPage(),
  ),
  XpPageEntry(
    id: 'bill-lists',
    title: '消费清单',
    icon: Icons.receipt_long_outlined,
    accent: XpAccent.billLists,
    group: XpPageGroup.feature,
    mineOrder: 5,
    keywords: const ['xfqd', '购物清单', '清单', 'bill lists'],
    buildPage: () => const BillListsPage(),
  ),
  XpPageEntry(
    id: 'wishlist',
    title: '愿望单',
    icon: Icons.auto_awesome_outlined,
    accent: XpAccent.wish,
    group: XpPageGroup.feature,
    mineOrder: 6,
    keywords: const ['ywd', '愿望', '心愿', 'wish'],
    buildPage: () => const WishListPage(),
  ),
  XpPageEntry(
    id: 'currency',
    title: '汇率设置',
    icon: Icons.currency_exchange,
    accent: XpAccent.currency,
    group: XpPageGroup.feature,
    mineOrder: 8,
    keywords: const ['hl', 'hlsz', '汇率', 'currency'],
    buildPage: () => const CurrencySettingsPage(),
  ),
  XpPageEntry(
    id: 'budget',
    title: '预算管理',
    icon: Icons.savings_outlined,
    accent: XpAccent.budget,
    group: XpPageGroup.feature,
    mineOrder: 9,
    keywords: const ['ysgl', '预算', 'budget'],
    buildPage: () => const BudgetHomePage(),
  ),
  XpPageEntry(
    id: 'budget-settings',
    title: '预算设置',
    icon: Icons.tune,
    accent: XpAccent.budget,
    group: XpPageGroup.feature,
    keywords: const ['yssz', '预算设置', 'budget settings'],
    buildPage: () => const BudgetSettingsPage(),
  ),
  XpPageEntry(
    id: 'budget-special-months',
    title: '特殊月份',
    icon: Icons.date_range_outlined,
    accent: XpAccent.budget,
    group: XpPageGroup.feature,
    keywords: const ['tsyf', '特殊预算', 'special months'],
    buildPage: () => const SpecialMonthsPage(),
  ),
  XpPageEntry(
    id: 'budget-history',
    title: '历史预算配置',
    icon: Icons.history,
    accent: XpAccent.budget,
    group: XpPageGroup.feature,
    keywords: const ['lsysz', '历史预算', 'budget history'],
    buildPage: () => const BudgetHistoryPage(),
  ),
  XpPageEntry(
    id: 'ledger',
    title: '业务记录',
    icon: Icons.handshake_outlined,
    accent: XpAccent.business,
    group: XpPageGroup.feature,
    mineOrder: 10,
    keywords: const ['ywjl', '业务', '借还', 'ledger'],
    buildPage: () => const LedgerManagePage(),
  ),

  // ── 资产与统计 ────────────────────────────────────────────────
  XpPageEntry(
    id: 'account-manage',
    title: '账户管理',
    icon: Icons.manage_accounts_outlined,
    accent: XpAccent.bookManage,
    group: XpPageGroup.asset,
    keywords: const ['zhgl', '账户', 'accounts'],
    buildPage: () => const AccountManagePage(),
  ),
  XpPageEntry(
    id: 'trend',
    title: '趋势',
    icon: Icons.show_chart,
    accent: XpAccent.annualReport,
    group: XpPageGroup.asset,
    keywords: const ['qs', '资产趋势', 'trend'],
    buildPage: () => const TrendPage(),
  ),
  XpPageEntry(
    id: 'bill-search',
    title: '搜索账单',
    icon: Icons.search,
    accent: XpAccent.dataManage,
    group: XpPageGroup.asset,
    keywords: const ['sszd', '搜索明细', '找账单', '搜索账单', 'search bills'],
    buildPage: () => const SearchPage(),
  ),
  XpPageEntry(
    id: 'reports',
    title: '年度报告',
    icon: Icons.insights_outlined,
    accent: XpAccent.annualReport,
    group: XpPageGroup.asset,
    mineOrder: 7,
    keywords: const ['ndbg', '年报', '报告', 'report'],
    buildPage: () => const ReportListPage(),
    isUnlocked: _reportUnlocked,
    lockedMessage: _reportLockedMessage,
  ),
  XpPageEntry(
    id: 'total-report',
    title: '总报告',
    icon: Icons.summarize_outlined,
    accent: XpAccent.annualReport,
    group: XpPageGroup.asset,
    keywords: const ['zbg', '总结', 'total report'],
    buildPage: () => const TotalReportPage(),
    isUnlocked: _reportUnlocked,
    lockedMessage: _reportLockedMessage,
  ),

  // ── 数据 ──────────────────────────────────────────────────────
  XpPageEntry(
    id: 'data-manage',
    title: '数据管理',
    icon: Icons.folder_open_outlined,
    accent: XpAccent.dataManage,
    group: XpPageGroup.data,
    keywords: const ['sjgl', '数据', 'data'],
    buildPage: () => const DataManagePage(),
  ),
  XpPageEntry(
    id: 'import',
    title: '数据导入',
    icon: Icons.file_download_outlined,
    accent: XpAccent.importData,
    group: XpPageGroup.data,
    keywords: const ['sjdr', '导入', 'import'],
    buildPage: () => const ImportPage(),
  ),
  XpPageEntry(
    id: 'backup',
    title: '备份',
    icon: Icons.backup_outlined,
    accent: XpAccent.backup,
    group: XpPageGroup.data,
    keywords: const ['bf', '备份', 'backup'],
    isSupported: backupFeatureSupported,
    buildPage: () => const BackupPage(),
  ),
  XpPageEntry(
    id: 'restore',
    title: '恢复备份',
    icon: Icons.restore,
    accent: XpAccent.business,
    group: XpPageGroup.data,
    keywords: const ['hfbf', '恢复', 'restore'],
    isSupported: backupFeatureSupported,
    buildPage: () => const RestorePage(),
  ),

  // ── 外观 ──────────────────────────────────────────────────────
  XpPageEntry(
    id: 'theme',
    title: '主题外观',
    icon: Icons.palette_outlined,
    accent: XpAccent.theme,
    group: XpPageGroup.appearance,
    keywords: const ['ztwg', '主题', 'theme'],
    buildPage: () => const ThemeSettingsPage(),
  ),
  XpPageEntry(
    id: 'icons',
    title: '图标',
    icon: Icons.emoji_emotions_outlined,
    accent: XpAccent.iconStyle,
    group: XpPageGroup.appearance,
    keywords: const ['tb', '图标风格', 'icons'],
    buildPage: () => const IconSettingsPage(),
  ),
  XpPageEntry(
    id: 'date-header-tint',
    title: '日期条背景色',
    icon: Icons.view_day_outlined,
    accent: XpAccent.dateBar,
    group: XpPageGroup.appearance,
    keywords: const ['rqtbjs', '日期条', 'date header'],
    buildPage: () => const DateHeaderTintPage(),
  ),
  XpPageEntry(
    id: 'liquid-glass',
    title: '液态玻璃',
    icon: Icons.blur_on,
    accent: XpAccent.liquidGlass,
    group: XpPageGroup.appearance,
    keywords: const ['ytbl', '磨砂', 'glass'],
    buildPage: () => const LiquidGlassSettingsPage(),
  ),
  XpPageEntry(
    id: 'nav-bar-style',
    title: '导航栏样式',
    icon: Icons.dock_outlined,
    accent: XpAccent.navStyle,
    group: XpPageGroup.appearance,
    keywords: const ['dhly', '导航栏', 'nav bar'],
    buildPage: () => const NavBarStylePage(),
  ),
  XpPageEntry(
    id: 'brand-icons',
    title: '品牌图标库',
    icon: Icons.apps,
    accent: XpAccent.brand,
    group: XpPageGroup.appearance,
    keywords: const ['pptbk', '品牌图标', 'brand'],
    buildPage: () => const BrandIconGalleryPage(),
  ),

  // ── 设置 ──────────────────────────────────────────────────────
  XpPageEntry(
    id: 'preferences',
    title: '偏好设置',
    icon: Icons.tune,
    accent: XpAccent.preference,
    group: XpPageGroup.settings,
    keywords: const ['phsz', '偏好', 'preferences'],
    buildPage: () => const PreferencePage(),
  ),
  XpPageEntry(
    id: 'feature-order',
    title: '调整功能顺序',
    icon: Icons.swap_vert,
    accent: XpAccent.preference,
    group: XpPageGroup.settings,
    keywords: const ['tzgnsx', 'sx', '功能排序', '功能顺序', '我的功能', 'feature order'],
    buildPage: () => const FeatureOrderPage(),
  ),
  XpPageEntry(
    id: 'default-account',
    title: '默认账户',
    icon: Icons.account_balance_wallet_outlined,
    accent: XpAccent.bookManage,
    group: XpPageGroup.settings,
    keywords: const ['mrzh', '默认账户', 'default account'],
    buildPage: () => const DefaultAccountPage(),
  ),
  XpPageEntry(
    id: 'notifications',
    title: '通知设置',
    icon: Icons.notifications_outlined,
    accent: XpAccent.reminder,
    group: XpPageGroup.settings,
    keywords: const ['tzsz', '通知', '提醒', 'notifications'],
    buildPage: () => const NotificationSettingsPage(),
  ),
  XpPageEntry(
    id: 'user-profile',
    title: '用户设置',
    icon: Icons.person_outline,
    accent: XpAccent.about,
    group: XpPageGroup.settings,
    keywords: const ['yhsz', '用户名', '头像', 'profile'],
    buildPage: () => const UserProfilePage(),
  ),
  XpPageEntry(
    id: 'activity-center',
    title: '动态中心',
    icon: Icons.inbox_outlined,
    accent: XpAccent.activity,
    group: XpPageGroup.settings,
    keywords: const ['dtzx', '消息', '待办', 'activity'],
    buildPage: () => const ActivityCenterPage(),
  ),
  XpPageEntry(
    id: 'about',
    title: '应用信息',
    icon: Icons.info_outline,
    accent: XpAccent.about,
    group: XpPageGroup.settings,
    keywords: const ['yyxx', '关于', '版本', 'about'],
    buildPage: () => const AboutPage(),
  ),

  // ── AI ────────────────────────────────────────────────────────
  XpPageEntry(
    id: 'ai-settings',
    title: 'AI 设置',
    icon: Icons.smart_toy_outlined,
    accent: XpAccent.ai,
    group: XpPageGroup.ai,
    keywords: const ['ai', 'ai设置', 'ai settings'],
    buildPage: () => const AiSettingsPage(),
  ),
  XpPageEntry(
    id: 'ai-chat',
    title: 'AI 助手',
    icon: Icons.smart_toy_outlined,
    accent: XpAccent.ai,
    group: XpPageGroup.ai,
    keywords: const ['ai', 'ai助手', '聊天', 'ai chat'],
    buildPage: () => const AiChatPage(),
  ),
  XpPageEntry(
    id: 'ai-scope',
    title: '数据范围设置',
    icon: Icons.dataset_outlined,
    accent: XpAccent.ai,
    group: XpPageGroup.ai,
    keywords: const ['sjfwsz', 'ai数据', '数据范围'],
    buildPage: () => const AiScopePage(),
  ),
  XpPageEntry(
    id: 'ai-privacy',
    title: '数据边界',
    icon: Icons.privacy_tip_outlined,
    accent: XpAccent.ai,
    group: XpPageGroup.ai,
    keywords: const ['sjbj', '隐私', 'ai隐私'],
    buildPage: () => const AiAnalysisPrivacyPage(),
  ),

  // ── 帮助 ──────────────────────────────────────────────────────
  XpPageEntry(
    id: 'help',
    title: '说明',
    icon: Icons.menu_book_outlined,
    accent: XpAccent.help,
    group: XpPageGroup.help,
    keywords: const ['sm', '帮助', 'help'],
    buildPage: () => const HelpIndexPage(),
  ),
  XpPageEntry(
    id: 'encryption-help',
    title: '加密备份有什么用？',
    icon: Icons.lock_outline,
    accent: XpAccent.backup,
    // 新版备份不再提供加密，这个说明页只在 Debug 保留。
    visibility: XpPageVisibility.debugOnly,
    group: XpPageGroup.help,
    keywords: const ['jmbf', '加密备份', 'encryption'],
    buildPage: () => const EncryptionHelpPage(),
  ),
  XpPageEntry(
    id: 'ai-scope-help',
    title: 'AI 如何读取我的数据？',
    icon: Icons.privacy_tip_outlined,
    accent: XpAccent.ai,
    group: XpPageGroup.ai,
    keywords: const ['ai', 'ai读取', '数据隐私'],
    buildPage: () => const AiScopeHelpPage(),
  ),
  for (final topic in helpTopics)
    XpPageEntry(
      id: 'help-${topic.id}',
      title: topic.title,
      icon: topic.icon,
      accent: topic.accent,
      group: XpPageGroup.help,
      keywords: [topic.id, topic.subtitle],
      buildPage: topic.buildPage,
    ),
];

/// 「我的-功能」宫格用的页面条目（按 [XpPageEntry.mineOrder] 排序）。
List<XpPageEntry> get xpMineFeaturePages => <XpPageEntry>[
  for (final entry in xpPageEntries)
    if (entry.mineOrder != null && entry.visibleInCurrentBuild) entry,
]..sort((a, b) => a.mineOrder!.compareTo(b.mineOrder!));

/// 按用户保存的顺序解析「我的-功能」入口。
///
/// - 保存过的 id 依次取出；找不到（页面已下线 / 改了 id）的直接忽略；
/// - 未出现在保存列表里的新功能按默认 [XpPageEntry.mineOrder] 追加到末尾，
///   不会打乱用户已经调好的前 7 个入口；
/// - 重复 id 只取第一次。
List<XpPageEntry> xpResolveMineFeatureOrder(Iterable<String> savedIds) {
  final defaults = xpMineFeaturePages;
  final byId = <String, XpPageEntry>{
    for (final entry in defaults) entry.id: entry,
  };
  final seen = <String>{};
  final ordered = <XpPageEntry>[];
  for (final id in savedIds) {
    final entry = byId[id];
    if (entry != null && seen.add(id)) ordered.add(entry);
  }
  for (final entry in defaults) {
    if (seen.add(entry.id)) ordered.add(entry);
  }
  return ordered;
}

/// 按 id 取页面条目（找不到返回 null；调用方自行处理旧 id）。
XpPageEntry? xpPageById(String id) {
  for (final entry in xpPageEntries) {
    if (entry.id == id) return entry;
  }
  return null;
}

/// 当前构建里可用的页面（可见性 + 运行时门槛，需在 build 阶段调用）。
List<XpPageEntry> xpSearchablePages(WidgetRef ref) => <XpPageEntry>[
  for (final entry in xpPageEntries)
    if (entry.isAvailable(ref)) entry,
];

final RegExp _xpWhitespace = RegExp(r'\s+');

String _xpNormalize(String value) =>
    value.toLowerCase().replaceAll(_xpWhitespace, '');

bool _xpIsSubsequence(String query, String target) {
  if (query.isEmpty) return true;
  var i = 0;
  final queryRunes = query.runes.toList(growable: false);
  for (final rune in target.runes) {
    if (rune == queryRunes[i]) {
      i++;
      if (i == queryRunes.length) return true;
    }
  }
  return false;
}

int _xpScore(XpPageEntry entry, String query) {
  final title = _xpNormalize(entry.title);
  if (title == query) return 1000;
  if (title.startsWith(query)) return 900;
  if (title.contains(query)) return 800;
  for (final keyword in entry.keywords) {
    final normalized = _xpNormalize(keyword);
    if (normalized == query) return 700;
    if (normalized.startsWith(query)) return 650;
    if (normalized.contains(query)) return 600;
  }
  if (_xpIsSubsequence(query, title)) return 500;
  for (final keyword in entry.keywords) {
    if (_xpIsSubsequence(query, _xpNormalize(keyword))) return 400;
  }
  if (_xpNormalize(entry.group.label).contains(query)) return 300;
  return 0;
}

/// 模糊搜索页面：标题完全匹配 > 标题前缀 > 标题包含 > 别名匹配 >
/// 标题子序列 > 别名子序列 > 分组名包含；同分保持登记顺序。
///
/// 空关键词返回原始顺序（调用方按分组展示全部页面）。
List<XpPageEntry> xpSearchPages(String query, List<XpPageEntry> entries) {
  final normalized = _xpNormalize(query);
  if (normalized.isEmpty) return List<XpPageEntry>.unmodifiable(entries);
  final hits = <({int index, int score, XpPageEntry entry})>[];
  for (var i = 0; i < entries.length; i++) {
    final score = _xpScore(entries[i], normalized);
    if (score > 0) hits.add((index: i, score: score, entry: entries[i]));
  }
  hits.sort((a, b) {
    final byScore = b.score.compareTo(a.score);
    return byScore != 0 ? byScore : a.index.compareTo(b.index);
  });
  return <XpPageEntry>[for (final hit in hits) hit.entry];
}

/// 不进入页面搜索的页面及原因（守卫测试据此放行）。
///
/// 这些页面要么是主 tab（底部导航直达），要么必须携带业务上下文 / 编辑状态
/// 才能正确打开（详情、表单、预览、选中等）。新增页面若不登记进
/// [xpPageEntries]，就必须在这里写明原因；否则
/// `test/page_registry_guard_test.dart` 会报缺失分类。
const Map<String, String> kPageRegistryExclusions = <String, String>{
  // 主 tab：底部导航直接可达，不作为二级页搜索目标。
  'HomePage': '主 tab：底部导航「明细」直达',
  'AccountsPage': '主 tab：底部导航「资产」直达',
  'StatisticsPage': '主 tab：底部导航「统计」直达',
  'MinePage': '主 tab：底部导航「我的」直达',
  // 详情页：需要业务对象 / 上下文。
  'AccountDetailPage': '需要已有账户（Account）上下文',
  'AccountBillsPage': '需要已有账户（Account）上下文',
  'AccountSnapshotsPage': '需要已有账户（Account）上下文',
  'BillListDetailPage': '需要清单 id 与标题',
  'BillListPickerPage': '需要清单 id',
  'BillListSectionsPage': '需要清单 id',
  'BillPhotoViewerPage': '需要明细照片列表上下文',
  'RecurringDetailPage': '需要周期规则 id',
  'WishDetailPage': '需要愿望 id',
  'WishReportPage': '需要愿望报告数据',
  'AiDraftFeedbackPage': '需要待确认草稿 id 作为 AI 反馈上下文',
  'YearReportPage': '需要年份参数',
  'BudgetDetailPage': '依赖预算范围上下文（由预算页进入）',
  'BudgetBillsPage': '需要预算范围与锚点',
  'BudgetCategoryPage': '需要预算范围与分类 id',
  'AutoCaptureResultPage': '需要待确认草稿 id',
  'ScreenCaptureReviewPage': '截图记账流程页，需要待处理截图（临时文件）上下文',
  // 表单 / 编辑页：需要已有对象或编辑状态。
  'BookkeepingPage': '记一笔 / 编辑明细，依赖初始账单与预填状态',
  'BillBatchEditPage': '批量编辑页，依赖搜索页勾选带入的账单列表',
  'AccountFormPage': '账户编辑表单，需要已有账户上下文',
  'CategoryFormPage': '分类编辑表单，需要分类 / 父分类上下文',
  'CategoryMergeTargetPage': '合并结果确认页，需要类型与已选分类上下文',
  'RecurringFormPage': '周期规则编辑表单，需要规则上下文',
  'QuickEntryFormPage': '快捷项目新建 / 编辑表单，需要项目上下文',
  'WishFormPage': '愿望编辑表单，需要愿望上下文',
  'BudgetEditPage': '预算编辑表单，需要预算数据与请求类型',
  'CategoryIconPickerPage': '图标选择器，需要选中值与配色上下文',
  'CategoryIconCropPage': '图标裁剪页，需要已选图片字节',
  'TagDetailPage': '需要已有标签（tagId）上下文',
  'TagFormPage': '标签新增/编辑整页表单，需要可选标签上下文',
  // 预览 / 中间页 / 内部页。
  'AllFeaturesPage': '「更多功能」中间页，需要入口列表',
  'AiScopePreviewPage': 'AI 摘要预览，需要范围草稿',
  'AiListChatPage': '消费清单 AI 对话，需要清单内容',
  'AiCapabilityPage': '模型能力详情，需要具体 AI 配置 id',
  'AiHistoryPage': '聊天历史页，需要指定助手/清单会话作用域',
};
