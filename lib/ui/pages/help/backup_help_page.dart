import 'package:flutter/material.dart';

import '../../layout/xp_page_scaffold_mixin.dart';
import '../../tokens/design_tokens.dart';
import 'help_widgets.dart';

/// 说明页：备份范围、不备份的内容、加密与恢复注意事项。
class BackupHelpPage extends StatefulWidget {
  const BackupHelpPage({super.key});

  @override
  State<BackupHelpPage> createState() => _BackupHelpPageState();
}

class _BackupHelpPageState extends State<BackupHelpPage>
    with XpPageScaffold<BackupHelpPage> {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return buildXpScaffold(
      appBar: AppBar(title: const Text('备份说明')),
      buildBody: (_) => ListView(
        padding: const EdgeInsets.fromLTRB(
          XpSpacing.l,
          XpSpacing.s,
          XpSpacing.l,
          32,
        ),
        children: [
          Text(
            '备份会生成一个本地文件，包含账本数据和可选的应用设置；'
            '它不会自动上传到云端。下面说明哪些内容会备份、哪些不会，'
            '以及恢复时需要注意什么。',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: XpSpacing.xl),

          const HelpSectionTitle('备份范围'),
          const SizedBox(height: XpSpacing.m),
          const HelpPointCard(
            icon: Icons.inventory_2_outlined,
            title: '账本数据（每次都会备份）',
            points: [
              '一次备份包含全部账本，不只是当前选中的账本。',
              '账户、分类、标签，以及账单和关联的转账、退款、借入借出、报销、分期，还有账户余额快照。',
              '预算（默认月预算、特殊月份、分类分配）、周期记账规则与执行记录、消费清单、愿望单（名称、价格、进度、备注）、自动记账待确认草稿、第三方导入映射和年度报告缓存。',
              '分类的名称、颜色和图标选择会一起备份；其中自定义图标只备份“用了哪个图标”的引用。',
            ],
          ),
          const SizedBox(height: XpSpacing.xs),
          const HelpPointCard(
            icon: Icons.tune_outlined,
            title: '应用设置（可选）',
            points: [
              '手动备份和定时备份都可以勾选「应用设置」：包含主题外观、磨砂玻璃、图标包、默认账户、汇率覆盖、AI 配置、用户名与头像等本机偏好。',
              '如果配置过 AI 的 API Key，它属于设置项，会随应用设置一起进入备份；请妥善保管备份文件，建议开启加密。',
              '不勾选时只备份账本数据，新设备恢复后保持原来的应用设置。',
            ],
          ),
          const SizedBox(height: XpSpacing.xl),

          const HelpSectionTitle('不会备份的内容'),
          const SizedBox(height: XpSpacing.m),
          const HelpPointCard(
            icon: Icons.image_not_supported_outlined,
            title: '图片文件',
            points: [
              '自定义分类图标的图片本身不会备份。分类上“用了哪个图标”的选择会保留：同一台设备恢复且本机图片还在时可以正常显示，换设备或重装后需要重新选择或新建图标。',
              '愿望单的图片文件不会备份，只备份图片路径；恢复后本机找不到原图时会显示占位图，需要重新选择图片。',
              '备份文件本身、安装包、日志，以及导入用的原始 .db 文件也不在备份范围内。',
            ],
          ),
          const SizedBox(height: XpSpacing.xs),
          const HelpPointCard(
            icon: Icons.schedule_outlined,
            title: '定时任务与本机状态',
            points: [
              '定时备份任务本身不会备份：开关、保存目录、上次备份时间、备份提醒状态和定时备份密码都只留在本机；换机后需要重新设置定时任务。',
              '当前选中的账本、新版本更新提醒等只属于本机界面状态，也不会带过去。',
            ],
          ),
          const SizedBox(height: XpSpacing.xl),

          const HelpSectionTitle('加密与恢复'),
          const SizedBox(height: XpSpacing.m),
          const HelpPointCard(
            icon: Icons.lock_outline,
            title: '加密后请记住密码',
            points: [
              '备份可以设置密码加密；密码不会写进备份文件，忘记密码将无法恢复。',
              '备份文件只保存在你选择的位置，应用不会自动上传或同步到云端。',
            ],
          ),
          const SizedBox(height: XpSpacing.xs),
          const HelpPointCard(
            icon: Icons.restore_outlined,
            title: '恢复前先看清覆盖范围',
            points: [
              '覆盖恢复：用备份替换本机现有账本，备份里没有的账本也会被删除；恢复前建议先备份一次当前数据。',
              '追加恢复：把备份里的账本作为新账本导入，保留本机现有账本。',
              '恢复时可以选择是否覆盖应用设置；勾选后会替换当前的主题、AI 配置等偏好，请确认后再覆盖。',
            ],
          ),
          const SizedBox(height: XpSpacing.l),
          const HelpNote(
            '入口：我的 → 数据管理 → 备份 / 恢复备份。',
          ),
        ],
      ),
    );
  }
}
