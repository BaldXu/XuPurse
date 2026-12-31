import 'package:flutter/material.dart';

import '../../layout/xp_page_scaffold_mixin.dart';
import '../../tokens/design_tokens.dart';
import 'help_widgets.dart';

/// 自动记账说明页。
///
/// 与 AI 说明同一套排版（help_widgets）：自动记账页的入口卡片、
/// 「我的 → 关于 → 说明」都跳这一页，内容只此一份。
class AutoCaptureHelpPage extends StatefulWidget {
  const AutoCaptureHelpPage({super.key});

  @override
  State<AutoCaptureHelpPage> createState() => _AutoCaptureHelpPageState();
}

class _AutoCaptureHelpPageState extends State<AutoCaptureHelpPage>
    with XpPageScaffold<AutoCaptureHelpPage> {
  static const _steps = <String>[
    '「我的」→「功能」→「自动记账」，打开总开关',
    '点「无障碍权限」，在系统设置里找到「XuPurse 自动记账」并开启',
    '同意通知权限：状态栏会出现「自动记账」，没自动识别时点里面的「识别」兜底',
    '小米 / Redmi 建议同时允许自启动、关闭电池优化，否则服务会被系统清理',
    '付款后识别结果会出现在「自动记账 → 待确认」和「动态中心」待办里',
    '点「查看」核对，确认无误就入账；识别错了可以编辑，不需要就放弃',
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return buildXpScaffold(
      appBar: AppBar(title: const Text('自动记账说明')),
      buildBody: (_) => ListView(
        padding: const EdgeInsets.fromLTRB(
          XpSpacing.l,
          XpSpacing.s,
          XpSpacing.l,
          32,
        ),
        children: [
          Text(
            '自动记账有两条路：付款后自动读页面文字；如果页面读不到（支付宝很多页面'
            '是自绘的），下拉状态栏点「自动记账」里的「识别」，截一张当前页面在本地'
            '做 OCR。两条路都只生成「待确认账单」，不会自动入账，也不会把内容传到网上。',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: XpSpacing.xl),

          const HelpSectionTitle('怎么用'),
          const SizedBox(height: XpSpacing.m),
          const HelpStepsCard(steps: _steps),
          const SizedBox(height: XpSpacing.xl),

          const HelpSectionTitle('现在支持到什么程度'),
          const SizedBox(height: XpSpacing.m),
          const HelpPointCard(
            icon: Icons.all_inclusive,
            title: '自动监听覆盖支付与主流电商应用，一键识别不限应用',
            points: [
              '自动监听覆盖微信、支付宝、美团、美团外卖、淘宝、京东、拼多多、抖音、'
                  '闲鱼、小红书、饿了么，不再需要逐项勾选「监听目标」',
              '其它应用（如微信小程序）付款后，下拉状态栏点「自动记账」通知里的「识别」，'
                  '截图 OCR 不限制应用',
              '只要当前页面像支付结果 / 账单详情，并且读到了金额或交易单号，'
                  '就会生成「待确认」候选',
              '页面里明确写了支付方式（支付宝 / 微信 / XX银行 / 花呗 / 余额宝）时，'
                  '确认入账会自动匹配对应账户',
              '识别不出付款方式时，使用你在记账偏好里设置的默认付款账户',
            ],
          ),
          const SizedBox(height: XpSpacing.m),
          const HelpPointCard(
            icon: Icons.check_circle_outline,
            title: '支付宝：可用',
            points: [
              '付款结果页、账单详情页都能读到金额、对方、创建时间、备注',
              '带正负号的金额会直接决定收入 / 支出（+1,580.00 = 收入）',
              '识别成功后只是「待确认」，你确认前账本不会变动',
            ],
          ),
          const SizedBox(height: XpSpacing.m),
          const HelpPointCard(
            icon: Icons.block_outlined,
            title: '微信：节点读不到，可用截图 OCR 兜底',
            points: [
              '微信从 8.0.52 起对无障碍服务做了「节点不透明」处理：'
                  '只对少数被认可的无障碍工具（如系统旁白、随选朗读）'
                  '暴露控件树，普通第三方 App 读到的是空节点',
              '所以微信里的自动节点采集经常拿到 0 个文字；这不是「不是微信」'
                  '被拦截，而是页面本身读不到',
              '这时下拉状态栏，点「自动记账」通知里的「识别」，'
                  '截一张当前页面做本地 OCR，微信支付结果页也能进同一套待确认流程',
              '绕过微信的访问控制属于对抗性手段，本 App 不做',
            ],
          ),
          const SizedBox(height: XpSpacing.xs),
          const HelpNote(
            '状态页的「最近一次页面（诊断）」会显示实际读到的文字与节点数，'
            '可以据此判断某个页面是可读、字段不全，还是完全不可读。',
          ),
          const SizedBox(height: XpSpacing.xl),

          const HelpSectionTitle('页面读不到的时候'),
          const SizedBox(height: XpSpacing.m),
          const HelpPointCard(
            icon: Icons.image_search_outlined,
            title: '截图 OCR（点状态栏「识别」时才截）',
            points: [
              '对「节点读不出来」的页面截图，在手机本地做文字识别，'
                  '再把结果送进同一套解析与待确认流程',
              '你点「识别」时截图；另外节点读不到金额且文字很少时，会在监听应用内'
                  '自动补截一张当前页面做本地 OCR 兜底（带冷却，不保存）；'
                  '含敏感内容的窗口系统会直接禁止截图',
              '自动识别流程不截图；手动「识别」的截图只在应用私有目录保留最近一张，'
                  '供识别失败 / 有误时「教它识别」，下次手动识别覆盖，不联网、不上传',
            ],
          ),
          const SizedBox(height: XpSpacing.xl),

          const HelpSectionTitle('隐私边界'),
          const SizedBox(height: XpSpacing.m),
          const HelpPointCard(
            icon: Icons.privacy_tip_outlined,
            title: '只把像交易的页面生成候选',
            points: [
              '自动监听覆盖支付与主流电商应用；其它应用只有你点「识别」时才截一张当前页面，'
                  '且只有出现支付结果特征并读到金额 / 单号才生成候选',
              '不读通讯录、不读短信；不保存非交易页面的内容',
              '自动兜底截图只在节点读不到金额时临时发生（不落盘）；不联网、不上传任何识别结果',
              '候选只存在本机账本库里，随时可以长按删除',
            ],
          ),
        ],
      ),
    );
  }
}
