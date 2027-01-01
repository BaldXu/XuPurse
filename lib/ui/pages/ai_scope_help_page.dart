import 'package:flutter/material.dart';

import '../layout/xp_page_scaffold_mixin.dart';
import '../tokens/design_tokens.dart';
import '../widgets/app_icon.dart';
import '../widgets/xp_card.dart';

/// AI 数据读取与脱敏介绍页：解释应用如何给 AI 提供数据、摘要如何生成、
/// 如何脱敏（纯文本卡片排版，样式与 AI 介绍页一致）。
class AiScopeHelpPage extends StatefulWidget {
  const AiScopeHelpPage({super.key});

  @override
  State<AiScopeHelpPage> createState() => _AiScopeHelpPageState();
}

class _AiScopeHelpPageState extends State<AiScopeHelpPage>
    with XpPageScaffold<AiScopeHelpPage> {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return buildXpScaffold(
      appBar: AppBar(title: const Text('AI 如何读取我的数据？')),
      // 转场期间只渲染骨架（buildBody 门）：整页多张要点卡片，首帧全量
      // 构建会与转场动画抢帧；completed 后首次构建真实内容。
      buildBody: (_) => ListView(
        padding: const EdgeInsets.fromLTRB(
          XpSpacing.l,
          XpSpacing.s,
          XpSpacing.l,
          32,
        ),
        children: [
          Text(
            '你在聊天窗提问时，应用会先在本机准备数据再随问题发送。'
            '发多少由「数据范围设置」里的模式决定：标准=聚合统计，详细=可读逐笔明细；'
            '若当前模型支持工具调用，AI 改为按需调用只读工具查询账本，'
            '同样受这里的时间范围与开关约束。',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: XpSpacing.xl),

          Text(
            '数据是怎么发出去的',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: XpSpacing.m),
          const _PointCard(
            icon: Icons.description_outlined,
            title: '标准模式：只允许聚合数据',
            points: [
              '模型不支持工具调用时：发送前，应用在你本机把账单聚合成一段 '
                  'Markdown 文本（一份脱敏后的「财务简报」），再随问题发给 AI。',
              '模型支持工具调用时：不再预先发送摘要，而是把只读查询工具交给模型，'
                  '由它按问题调用；工具只允许聚合统计，并受时间范围与开关约束。',
              '只涉及金额合计、分类排行、趋势等汇总数据，'
                  '不含单笔账单的备注、地点、标签、附件等明细。',
              '你配置的 AI 服务商只会收到摘要（或工具查询结果）+ 你的对话内容，'
                  '不会拿到你的完整账本数据。',
            ],
          ),
          const SizedBox(height: XpSpacing.m),
          const _PointCard(
            icon: Icons.list_alt_outlined,
            title: '详细模式：逐笔明细（高风险）',
            points: [
              '模型不支持工具调用时：把范围内每一笔账单以 JSON 发送：时间、金额、'
                  '收支类型、分类、账户；备注默认不发送。',
              '模型支持工具调用时：明细通过只读工具按需查询，范围仍限于下方设置的区间；'
                  '备注只有开启后才可读取。',
              '首次切换会弹出确认；页面常驻警示条，可随时查看「数据边界」说明。',
              '范围较大时只做提示，不会阻止保存与上传；不同 AI 模型对单次上传大小的限制不同，可能出现上传失败，失败后可缩小范围再试。',
            ],
          ),
          const SizedBox(height: XpSpacing.m),
          const _PointCard(
            icon: Icons.build_circle_outlined,
            title: '工具调用（模型支持时）',
            points: [
              '保存配置后会自动检测模型能力；只有模型支持工具调用时，'
                  'AI 才能按需查询账本。',
              '工具全部为只读（账单查询/统计/预算/资产/基础资料），'
                  '受本页设置的时间范围与开关约束，越界会被拒绝。',
              '不支持工具调用的模型仍可正常聊天（使用上面的摘要/明细注入方式）。',
              '工具调用的参数与结果摘要会显示在聊天里，可展开查看。',
            ],
          ),
          const SizedBox(height: XpSpacing.m),
          const _PointCard(
            icon: Icons.dns_outlined,
            title: '全部在你本机完成',
            points: [
              '摘要的读取与聚合都在你本机完成，不上传任何原始数据；'
                  'API Key 与对话内容也只发送到你配置的 API 端点。',
              '不支持工具时每次提问都会带上数据快照（不是只发一次），'
                  '所以追问也能对得上具体账目；支持工具时由模型按需再查。',
            ],
          ),
          const SizedBox(height: XpSpacing.xl),

          Text(
            '标准模式的摘要怎么生成',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: XpSpacing.m),
          const _PointCard(
            icon: Icons.tune,
            title: '按「数据范围设置」聚合',
            points: [
              '每次发送前，应用读取本机账本，按你在「数据范围设置」页勾选的内容做聚合计算。',
              '时间范围：决定统计覆盖的时间窗口（近1个月 / 3个月 / 6个月 / 1年 / 全部）。',
              '资产情况：账户余额与资产趋势。',
              '收支情况：收支汇总、按月趋势与预算执行。',
              '分类 Top N：支出 / 收入分类金额排行。',
              '备注与标签（可选）：账单标签排行、备注文本的金额排行，'
                  '默认关闭，开启需谨慎（涉及隐私）。',
            ],
          ),
          const SizedBox(height: XpSpacing.xl),

          Text(
            '如何脱敏（隐私保护）',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: XpSpacing.m),
          const _PointCard(
            icon: Icons.shield_outlined,
            title: '多重保护',
            points: [
              '标准模式默认只允许汇总，不开放逐笔明细；工具模式下同样只暴露聚合统计。',
              '详细模式额外脱敏：备注里的手机号 / 身份证 / 银行卡 / 邮箱 / '
                  '6 位以上连续数字会替换为 ***，单条备注超过 60 字截断。',
              '标签/备注需主动开启：这两项贴近消费明细、涉及隐私，默认关闭；'
                  '只有你在「数据范围设置」里开启后，相关排行/筛选/工具读取才会放行。',
              '不含敏感标识：账户名、分类名是你本地的自定义名称；'
                  '系统提示词同时禁止 AI 复述或索要身份证号、卡号等敏感信息。',
              '总开关兜底（仅标准模式）：在「数据范围设置」关闭总开关后，应用完全不向 AI '
                  '发送任何本机数据，聊天退回纯聊天模式。',
            ],
          ),
          const SizedBox(height: XpSpacing.m),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: XpSpacing.xs),
            child: Text(
              '提示：你可以随时在「数据范围设置」页调整这些范围，'
              '保存后全局生效。',
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 要点卡片：图标 + 标题 + 说明点（样式与 AI 介绍页功能卡一致）。
class _PointCard extends StatelessWidget {
  const _PointCard({
    required this.icon,
    required this.title,
    required this.points,
  });

  final IconData icon;
  final String title;
  final List<String> points;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return XpCard(
      padding: const EdgeInsets.fromLTRB(
        XpSpacing.l,
        XpSpacing.m,
        XpSpacing.l,
        XpSpacing.m,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AppIcon(icon: icon, size: 22, color: scheme.primary),
              const SizedBox(width: XpSpacing.s),
              Expanded(
                child: Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: XpSpacing.m),
          for (var i = 0; i < points.length; i++)
            Padding(
              padding: EdgeInsets.only(
                bottom: i == points.length - 1 ? 0 : XpSpacing.s,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '·',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.primary,
                    ),
                  ),
                  const SizedBox(width: XpSpacing.s),
                  Expanded(
                    child: Text(points[i], style: theme.textTheme.bodyMedium),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
