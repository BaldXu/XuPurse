import 'package:flutter/material.dart';

import '../../layout/xp_page_scaffold_mixin.dart';
import '../../tokens/design_tokens.dart';
import 'help_widgets.dart';

/// AI 助手说明页：接入方法、功能与能力边界。
///
/// 两个入口共用同一页面：AI 设置页、我的 → 关于 → 说明。内容只此一份，
/// 不要在别处另写副本。
class AiHelpPage extends StatefulWidget {
  const AiHelpPage({super.key});

  @override
  State<AiHelpPage> createState() => _AiHelpPageState();
}

class _AiHelpPageState extends State<AiHelpPage>
    with XpPageScaffold<AiHelpPage> {
  static const _steps = <String>[
    '进入「我的」→「AI 设置」',
    '点「新增配置」，从服务商列表选择（也可选「自定义」）',
    '填写服务商提供的 Base URL（接口地址）、API Key 和模型名称',
    '点「测试连接」验证可用，再点「保存」',
    '保存后会自动检测模型能力，可在模型能力页查看或重新检测',
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return buildXpScaffold(
      appBar: AppBar(title: const Text('AI助手说明')),
      buildBody: (_) => ListView(
        padding: const EdgeInsets.fromLTRB(
          XpSpacing.l,
          XpSpacing.s,
          XpSpacing.l,
          32,
        ),
        children: [
          Text(
            'AI 助手可以按你的问题查询已授权的账本数据，帮你查账、算账、'
            '看预算和资产。下面是接入方法、功能与边界说明。',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: XpSpacing.xl),
          const HelpSectionTitle('怎么配置 AI'),
          const SizedBox(height: XpSpacing.m),
          const HelpStepsCard(steps: _steps),
          const SizedBox(height: XpSpacing.xs),
          const HelpNote(
            '支持 OpenAI 兼容 / OpenAI Responses / Anthropic / Gemini 等协议；'
            'DeepSeek、火山方舟等多数服务选「OpenAI 兼容」即可。'
            'Temperature、最大输出等专业参数放在「高级设置」，留空由软件自动管理。',
          ),
          const SizedBox(height: XpSpacing.xl),
          const HelpSectionTitle('AI 能帮你做什么'),
          const SizedBox(height: XpSpacing.m),
          const HelpPointCard(
            icon: Icons.smart_toy_outlined,
            title: '统计助手 · 自主查账',
            where: '入口：底部导航「统计」→ AI 悬浮按钮',
            points: [
              '模型支持工具调用时，AI 会自己决定是否查询账单、统计、预算、资产'
                  '和基础资料，并分多步完成分析，不需要你提前贴数据',
              '常见问题：今年哪些分类花得最多、和去年比增长多少、预算还剩多少、'
                  '资产怎么变化',
              '查询范围由「数据范围设置」授权：标准模式只允许聚合统计；'
                  '详细模式可在授权时间段内读取逐笔账单',
              '备注、标签、资产等敏感项有单独开关；超出范围或未授权的查询会被拒绝，'
                  'AI 无法绕过',
              '工具调用的参数、结果与错误可在聊天里展开查看；'
                  '模型不支持工具调用时自动回退为摘要/明细注入',
            ],
          ),
          const SizedBox(height: XpSpacing.m),
          const HelpPointCard(
            icon: Icons.history,
            title: '聊天记录',
            where: '入口：聊天页右上角历史按钮',
            points: [
              '统计助手与消费清单分析各自保存多会话，互不串上下文',
              '聊天历史按日期分组，支持按标题搜索和按日期范围筛选',
              '左滑可删除会话；删除当前会话后会自动切换到最近一条',
            ],
          ),
          const SizedBox(height: XpSpacing.m),
          const HelpPointCard(
            icon: Icons.psychology_outlined,
            title: '思考强度',
            where: '入口：聊天页右上角思考图标（模型能力支持时显示）',
            points: [
              '点击后液态展开滑块，可选：关闭 / 低 / 中 / 高，按模型配置保存',
              '不同服务商映射不同：OpenAI 兼容用 reasoning_effort，'
                  'Anthropic 用 thinking budget，Gemini 用 thinkingBudget；'
                  '部分服务只有开关',
              '档位越高越慢、消耗 token 越多；「关闭」只是不发送思考参数，'
                  '个别模型仍可能按默认行为思考',
            ],
          ),
          const SizedBox(height: XpSpacing.m),
          const HelpPointCard(
            icon: Icons.list_alt_outlined,
            title: '消费清单分析',
            where: '入口：消费清单详情页',
            points: [
              '把整份清单的逐笔明细、清单内分类和退款交给 AI，'
                  '分析这次花了多少、哪里可以省',
              '备注发送前会做本地脱敏；会话历史独立于统计助手',
            ],
          ),
          const SizedBox(height: XpSpacing.m),
          const HelpPointCard(
            icon: Icons.document_scanner_outlined,
            title: '其他 AI 辅助',
            where: '入口：识图调账 / 自动记账学习页',
            points: [
              '可复制提示词到外部看图 AI，再把返回的 JSON 粘贴回来导入模板；'
                  '这部分不经过本 App 配置的 API',
            ],
          ),
          const SizedBox(height: XpSpacing.xl),
          const HelpSectionTitle('数据与隐私'),
          const SizedBox(height: XpSpacing.m),
          const HelpPointCard(
            icon: Icons.shield_outlined,
            title: '授权范围由你决定',
            points: [
              'API Key 只保存在本机；请求只发往你自己填写的接口地址',
              'AI 查询账本通过应用的只读工具执行，受「数据范围设置」中的'
                  '时间范围、模式和开关约束',
              '备注开启后会在本地脱敏（手机号 / 身份证 / 邮箱等 → ***）；'
                  '账单 ID、创建修改时间、地点、图片不会发送',
              'AI 只读当前账本；目前没有写入工具，不能新增、修改或删除账单',
              '工具调用记录会保存在本地会话中供展开查看，不会在后续请求中重发给模型',
            ],
          ),
          const SizedBox(height: XpSpacing.xl),
          const HelpSectionTitle('AI 的边界'),
          const SizedBox(height: XpSpacing.m),
          const HelpPointCard(
            icon: Icons.info_outline,
            title: '这些事它做不到',
            points: [
              '不联网：不启用服务商的联网搜索；最新汇率、股价、新闻、天气等'
                  '实时信息可能过时或出错',
              '不修改账本：目前没有新增/修改/删除账单、预算的写入工具，'
                  'MCP 第三方工具也尚未接入',
              '聊天不支持上传图片/文件；图片和文件能力目前只用于模型能力检测',
              '部分模型/网关对工具调用、思考强度的支持不同；检测会尽量探明，'
                  '失败时自动回退，也可在模型能力页重新检测',
            ],
          ),
          const SizedBox(height: XpSpacing.xs),
          const HelpNote(
            '需要实时数据的功能（如汇率更新）由本 App 直连公开数据源，不经过 AI。',
          ),
        ],
      ),
    );
  }
}
