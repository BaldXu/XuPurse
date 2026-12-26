import 'package:flutter/material.dart';

import '../../layout/xp_page_scaffold_mixin.dart';
import '../../tokens/design_tokens.dart';
import 'help_widgets.dart';

/// 说明页：预算管理的计算口径、历史规则与提醒。
class BudgetHelpPage extends StatefulWidget {
  const BudgetHelpPage({super.key});

  @override
  State<BudgetHelpPage> createState() => _BudgetHelpPageState();
}

class _BudgetHelpPageState extends State<BudgetHelpPage>
    with XpPageScaffold<BudgetHelpPage> {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return buildXpScaffold(
      appBar: AppBar(title: const Text('预算管理说明')),
      buildBody: (_) => ListView(
        padding: const EdgeInsets.fromLTRB(
          XpSpacing.l,
          XpSpacing.s,
          XpSpacing.l,
          32,
        ),
        children: [
          Text(
            '预算以月为单位：设置一次月度预算后，分类分配、周预算、年度预算和提醒'
            '都由月度预算推算。修改预算不会改动已经发生的账单和账户余额。',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: XpSpacing.xl),
          const HelpSectionTitle('怎么设置月度预算'),
          const SizedBox(height: XpSpacing.m),
          const HelpPointCard(
            icon: Icons.savings_outlined,
            title: '一个月度总预算，可继续分配到分类',
            points: [
              '只需要设置月度总预算；本周预算和年度预算自动推算，不支持单独设置。',
              '支持两种方式：先填总预算再按比例分配，或逐个填分类金额自动算出总预算。'
                  '两种方式最终存下来的结果一致。',
              '分类可以选一级或二级：选一级分类时，会汇总它下面所有子分类的支出；'
                  '为避免重复统计，父子分类不能同时设置预算。',
              '未分配预算 = 月度总预算 − 各分类预算之和。没有单独设置预算的分类，'
                  '其支出仍然计入总预算，并会在「未分配支出」里单独列出。',
              '分类金额可以直接点击输入；输入金额超过剩余可用额度时，会自动提高月度总预算。',
            ],
          ),
          const SizedBox(height: XpSpacing.xl),
          const HelpSectionTitle('周预算和年度预算怎么算'),
          const SizedBox(height: XpSpacing.m),
          const HelpPointCard(
            icon: Icons.calendar_view_week_outlined,
            title: '都由月度预算自动推算',
            points: [
              '周预算按自然周（周一至周日）计算：月预算先按当月总天数均摊到每天，'
                  '再累加本周中属于该月份的天数。',
              '跨月的自然周会分别取两个月的每日额度再相加，不是「月预算 ÷ 4」。',
              '年度预算只统计已经设置过预算的月份，并自动包含特殊月份。'
                  '例如 10 月才开始设置预算，今年 1—9 月没有预算，就不计入今年统计。',
              '周预算和年度预算在预算详情页展示，不能单独编辑。',
            ],
          ),
          const SizedBox(height: XpSpacing.xl),
          const HelpSectionTitle('历史预算与特殊月份'),
          const SizedBox(height: XpSpacing.m),
          const HelpPointCard(
            icon: Icons.history,
            title: '历史按月份保留，不会被后来的设置回溯',
            points: [
              '修改默认月预算只从「当前月份」开始生效，过去的月份继续使用当时的额度和分类分配'
                  '（粒度到月）。',
              '如果在 2023 年设置了 5K、2024 年改成 4K，回看 2023 年时仍然按 5K 判断，'
                  '不会因为 2024 年的设置而显示 2023 年超支。',
              '在第一次设置预算之前的月份会显示「未设置预算」，不会拿现在的预算倒推历史。',
              '预算修改不影响已经记下的账单、账户余额和快照。',
            ],
          ),
          const SizedBox(height: XpSpacing.xs),
          const HelpPointCard(
            icon: Icons.event_outlined,
            title: '特殊月份',
            points: [
              '可以只给某一年某个月单独设预算，例如春节、国庆旅行或生日月份。',
              '特殊月份只影响指定的那一个月；修改默认月预算不会改变已设置的特殊月份。',
              '特殊月份可以单独调整分类分配；删除特殊月份后，该月恢复使用默认月预算。',
              '只能对未来及当前月份新增特殊预算。',
            ],
          ),
          const SizedBox(height: XpSpacing.xl),
          const HelpSectionTitle('哪些账单计入预算'),
          const SizedBox(height: XpSpacing.m),
          const HelpPointCard(
            icon: Icons.receipt_long_outlined,
            title: '统计口径',
            points: [
              '普通支出计入预算；收入、账户间转账和信用卡还款不计入支出预算。',
              '消费退款按原消费冲减支出；删除或取消的消费会撤销原来的预算影响。',
              '标记为「不计入收支」的账单不参与预算统计。',
              '分类预算按分类汇总：一级分类的预算包含其全部子分类的支出。',
            ],
          ),
          const SizedBox(height: XpSpacing.xl),
          const HelpSectionTitle('预算提醒'),
          const SizedBox(height: XpSpacing.m),
          const HelpPointCard(
            icon: Icons.notifications_none,
            title: '即将耗尽与超支',
            points: [
              '即将耗尽提醒默认是使用率 90%，可在「预算设置」里拖动调整，范围 50%—95%。',
              '超支提醒在使用率达到 100% 时触发；它与即将耗尽提醒是两个独立事件。',
              '同一个预算对象（总预算或某个分类）、同一个周期（周/月/年）、同一种提醒只提醒一次。'
                  '使用率回落后再次达到，也不会在同一周期重复提醒；新周期重新计算。',
              '关闭提醒不会影响预算统计；重新开启后会恢复对应类型的提醒。',
              '提醒会进入动态中心。可以对「本周」或「本月」设置临时免打扰，'
                  '到对应周期结束自动恢复；本周期内不影响其他周期的提醒。',
              '多条提醒同时触发时会合并成一条展示，但每条提醒的去重与免打扰仍独立计算。',
            ],
          ),
          const SizedBox(height: XpSpacing.l),
          const HelpNote(
            '入口：我的 → 预算管理。首页顶部卡片也会显示预算使用率和本月剩余天数，'
            '点击预算区域即可进入预算详情。',
          ),
        ],
      ),
    );
  }
}
