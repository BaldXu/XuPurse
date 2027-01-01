import 'package:flutter/material.dart';

/// 功能图标的「低饱和多彩」配色体系（仅简约图标包生效）。
///
/// 设计目标：轻盈、清爽、柔和、精致——每个入口有自己的色相，但饱和度压到
/// 中低区间，靠「同色相的极淡底 + 中等明度前景」形成彩色而不刺眼。
///
/// **颜色身份 = 枚举值**。同一个功能在任何页面都必须引用同一个枚举值
/// （例如「周期记账」恒为 [XpAccent.recurring]），这样「我的」宫格与
/// 「全部功能」列表天然同色；新增入口时在这里加一个枚举值，**禁止在页面里
/// 写裸色值**，否则跨页面一致性会立刻被破坏。
///
/// 暗色不是简单调亮：色相不变、饱和度略降、明度抬到浅色档，icon 在深底上
/// 保持同一身份色又不过曝。底色透明度暗色更高一档，避免色块在深色卡片上消失。
enum XpAccent {
  // ── 「我的」功能区（宫格 = 全部功能列表，两者共用同一个枚举） ──
  pageSearch(205, 0.38, 0.45), // 页面搜索：雾蓝
  bookManage(218, 0.42, 0.47), // 账本管理：静谧蓝
  recurring(38, 0.58, 0.47), // 周期记账：暖金（明度略收，白底不发飘）
  category(172, 0.46, 0.40), // 分类管理：青瓷
  tag(268, 0.44, 0.50), // 标签管理：薰衣草紫
  autoCapture(195, 0.46, 0.46), // 自动记账：湖蓝
  screenCapture(210, 0.44, 0.48), // 截图记账：晴空青（主动截屏识别）
  billLists(345, 0.46, 0.50), // 消费清单：玫瑰粉
  annualReport(20, 0.56, 0.51), // 年度报告：陶土橙
  currency(148, 0.44, 0.40), // 汇率设置：鼠尾草绿
  budget(238, 0.46, 0.50), // 预算管理：靛蓝
  business(288, 0.40, 0.48), // 业务记录：藕紫
  wish(322, 0.42, 0.50), // 愿望单：柔雾玫瑰

  // ── 「我的」页设置区 / 应用信息区 ──
  theme(300, 0.46, 0.48), // 主题外观：兰紫
  dataManage(185, 0.40, 0.42), // 数据管理：青碧
  ai(258, 0.44, 0.50), // AI 设置：鸢尾紫
  preference(220, 0.18, 0.47), // 偏好设置：石板灰蓝（刻意低调）
  about(215, 0.42, 0.46), // 应用信息 / 关于：品牌同调蓝
  help(150, 0.42, 0.41), // 说明：草木绿

  // ── 设置页内部条目（同一页内彼此区分即可；与外层入口同色不算冲突） ──
  liquidGlass(205, 0.42, 0.47), // 液态玻璃 / 磨砂
  glassSwitch(232, 0.44, 0.48), // 切换开关
  glassSegmented(286, 0.42, 0.50), // 分段选择器
  glassMenu(96, 0.42, 0.45), // 下拉选择菜单
  glassToast(18, 0.54, 0.50), // 提示条
  glassSlider(158, 0.42, 0.43), // 滑动选择条
  navStyle(192, 0.44, 0.46), // 导航栏样式
  lens(268, 0.40, 0.48), // 液态镜片
  haptics(320, 0.40, 0.48), // 触感反馈 / 键盘震动
  quickEntry(32, 0.55, 0.49), // 秒开模式：琥珀橙
  simpleDetail(210, 0.42, 0.47), // 明细页简约模式：静谧蓝
  backup(210, 0.42, 0.47), // 备份 / 保存位置
  importData(132, 0.40, 0.43), // 数据导入
  reminder(30, 0.52, 0.50), // 提醒 / 消息
  iconStyle(325, 0.42, 0.48), // 图标风格
  dateBar(165, 0.42, 0.42), // 日期条背景色
  brand(335, 0.42, 0.48), // 品牌图标库
  location(190, 0.44, 0.46), // 位置 / 定位

  // ── 其它 ──
  activity(200, 0.44, 0.46), // 动态中心：晴空蓝
  neutral(220, 0.00, 0.45); // 中性灰（「更多」等无独立身份的入口）

  const XpAccent(this.hue, this.saturation, this.lightness);

  /// 色相（0–360）。同一入口浅色/暗色共用，保证身份色不变。
  final double hue;

  /// 浅色模式饱和度（0–1），控制在低饱和区间。
  final double saturation;

  /// 浅色模式明度（0–1）。
  final double lightness;

  /// 前景图标色（浅色 / 暗色两套）。
  Color foreground(Brightness brightness) {
    if (brightness == Brightness.dark) {
      return HSLColor.fromAHSL(
        1,
        hue,
        saturation * 0.90,
        (lightness + 0.20).clamp(0.0, 0.72),
      ).toColor();
    }
    return HSLColor.fromAHSL(1, hue, saturation, lightness).toColor();
  }

  /// 图标底色：同色相极淡填充（暗色略高，避免色块在深色卡片上消失）。
  Color background(Brightness brightness) => foreground(
    brightness,
  ).withValues(alpha: brightness == Brightness.dark ? 0.16 : 0.13);
}
