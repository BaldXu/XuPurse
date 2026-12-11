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
            title: '微信：暂不支持（这是权限问题，不是解析问题）',
            points: [
              '微信从 8.0.52 起对无障碍服务做了「节点不透明」处理：'
                  '只对少数被认可的无障碍工具（如系统旁白、随选朗读）'
                  '暴露控件树，普通第三方 App 读到的是空节点',
              'Android 14 起系统又加了一层「敏感内容」保护：'
                  '未声明为无障碍工具的服务，连窗口根节点都拿不到',
              '所以本 App 在微信支付页拿到的不是「金额错了」，而是'
                  '「一个字的文字都没读到」——这在状态页里显示为节点数为 0',
              '这不是靠改解析规则能绕过的：绕过微信的访问控制属于对抗性手段，'
                  '本 App 不做，也不建议你装第三方辅助包来绕',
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
              '截图只在你点「识别」的那一刻发生，不后台截屏；'
                  '含敏感内容的窗口系统会直接禁止截图，这时会提示换个页面',
              '识别在本机完成，图片不落盘、不上传，用完立即回收',
            ],
          ),
          const SizedBox(height: XpSpacing.xl),

          const HelpSectionTitle('隐私边界'),
          const SizedBox(height: XpSpacing.m),
          const HelpPointCard(
            icon: Icons.privacy_tip_outlined,
            title: '只读你启用应用的界面文字',
            points: [
              '只监听你在「监听目标」里开着的应用，其他应用系统层就不投递事件',
              '不读通讯录、不读短信、不读取非交易页面的内容',
              '不后台截图、不联网、不上传任何识别结果',
              '候选只存在本机账本库里，随时可以长按删除',
            ],
          ),
        ],
      ),
    );
  }
}
