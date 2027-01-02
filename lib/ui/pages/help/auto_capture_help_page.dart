import 'package:flutter/material.dart';

import '../../layout/xp_page_scaffold_mixin.dart';
import '../../tokens/design_tokens.dart';
import 'help_widgets.dart';

/// 识屏记账说明页（自动监测 + 手动识别 + 可选 AI 识图）。
///
/// 与 AI 说明同一套排版（help_widgets）：识屏记账页的入口卡片、
/// 「我的 → 关于 → 说明」都跳这一页，内容只此一份。
class AutoCaptureHelpPage extends StatefulWidget {
  const AutoCaptureHelpPage({super.key});

  @override
  State<AutoCaptureHelpPage> createState() => _AutoCaptureHelpPageState();
}

class _AutoCaptureHelpPageState extends State<AutoCaptureHelpPage>
    with XpPageScaffold<AutoCaptureHelpPage> {
  static const _steps = <String>[
    '「我的」→「功能」→「识屏记账」',
    '先开「无障碍权限」（系统设置 → 无障碍里找到 XuPurse 并开启）——「自动监测」和「手动识别」都需要它',
    '按需打开「自动监测」和/或「手动识别」；手动识别还需要通知权限，开启后状态栏会常驻「识屏记账」卡片',
    '小米 / Redmi 建议同时允许自启动、关闭电池优化，否则服务会被系统清理',
    '默认识图走本机 OCR（不联网）；如果在「AI 设置」里配置了支持图片输入的模型，本页会出现「AI 识别」开关，打开后截图交给你的 AI 服务商识别（消耗 Token）',
    '识别结果先进入「待确认」，点「查看」核对；确认无误才入账，识别错了可以编辑或放弃',
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return buildXpScaffold(
      appBar: AppBar(title: const Text('识屏记账说明')),
      buildBody: (_) => ListView(
        padding: const EdgeInsets.fromLTRB(
          XpSpacing.l,
          XpSpacing.s,
          XpSpacing.l,
          32,
        ),
        children: [
          Text(
            '识屏记账有两种触发方式：\n'
            '· 自动监测：付款后自动读页面文字；节点读不到金额且文字很少时，会补截一张当前页面做本机 OCR（带冷却）；\n'
            '· 手动识别：下拉状态栏点「识屏记账」卡片右侧的「识别」，截取当前页面。\n\n'
            '两条路都只生成「待确认账单」，不会自动入账。识图默认在手机本地做 OCR，'
            '不联网；只有你配置了支持图片输入的 AI 并打开「AI 识别」开关时，'
            '截图才会发送给你配置的 AI 服务商。',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
              height: 1.5,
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
            title: '自动监测覆盖支付与主流电商应用，手动识别不限应用',
            points: [
              '自动监测覆盖微信、支付宝、美团、美团外卖、淘宝、京东、拼多多、抖音、'
                  '闲鱼、小红书、饿了么，不再需要逐项勾选「监听目标」',
              '其它应用（如微信小程序）付款后，下拉状态栏点「识屏记账」通知里的「识别」，'
                  '手动截图识别不限制应用',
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
            title: '微信：节点读不到，可手动截图识别兜底',
            points: [
              '微信从 8.0.52 起对无障碍服务做了「节点不透明」处理：'
                  '只对少数被认可的无障碍工具（如系统旁白、随选朗读）'
                  '暴露控件树，普通第三方 App 读到的是空节点',
              '所以微信里的自动节点采集经常拿到 0 个文字；这不是「不是微信」'
                  '被拦截，而是页面本身读不到',
              '这时下拉状态栏，点「识屏记账」通知里的「识别」，'
                  '截一张当前页面做本机 OCR（或开启 AI 识别后交给 AI），'
                  '微信支付结果页也能进同一套待确认流程',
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
            title: '截图识别（默认本机 OCR，可选 AI）',
            points: [
              '对「节点读不出来」的页面截图：默认在手机本地做 OCR，'
                  '再把文字送进同一套解析与待确认流程',
              '手动识别只在你点「识别」那一刻截屏；自动监测只在节点读不到金额'
                  '且文字很少时自动补截一张当前页面（带冷却），系统禁止截图的窗口会直接失败',
              '打开「AI 识别」后，截图会发送给你配置的 AI 服务商识别，会消耗你的 Token；'
                  'AI 识别的临时截图处理完即删除，不进入相册',
              '手动识别走本机 OCR 时，最近一次截图与文字会保存在应用私有目录，'
                  '供「教它识别」使用，下一次手动识别覆盖；自动兜底截图不保留',
              '自动节点采集的文字只在手机本地处理；只有你打开「AI 识别」时，'
                  '截图才会被发送给 AI 服务商',
            ],
          ),
          const SizedBox(height: XpSpacing.xl),

          const HelpSectionTitle('隐私边界'),
          const SizedBox(height: XpSpacing.m),
          const HelpPointCard(
            icon: Icons.privacy_tip_outlined,
            title: '只把像交易的页面生成候选',
            points: [
              '自动监测覆盖支付与主流电商应用；其它应用只有你点「识别」时才截一张当前页面，'
                  '且只有出现支付结果特征并读到金额 / 单号才生成候选',
              '不读通讯录、不读短信；只为诊断在本地保留最近一次判定页面的少量文字'
                  '（最多 8 条）和节点数，下一次判定覆盖，不上传',
              '默认本机 OCR 不联网、不上传任何识别结果；'
                  '只有打开「AI 识别」（且当前模型支持图片输入）时，截图会发送给'
                  '你自己配置的 AI 服务商',
              '候选只存在本机账本库里，随时可以长按删除',
            ],
          ),
        ],
      ),
    );
  }
}
