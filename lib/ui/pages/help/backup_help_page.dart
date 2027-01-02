import 'package:flutter/material.dart';

import '../../layout/xp_page_scaffold_mixin.dart';
import '../../tokens/design_tokens.dart';
import 'help_widgets.dart';

/// 说明页：V3 备份文件夹、三个内容开关、历史快照、恢复与隐私提醒。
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
            '新版把备份做成一个本地文件夹 XuPurseBackup：里面保存业务数据快照、'
            '历史记录和全部关联图片。只保留这个文件夹，就能在换设备或重装后恢复。'
            '备份不会上传到云端。',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: XpSpacing.xl),
          const HelpSectionTitle('备份内容（三个开关）'),
          const SizedBox(height: XpSpacing.m),
          const HelpPointCard(
            icon: Icons.inventory_2_outlined,
            title: '数据库表',
            points: [
              '一次备份包含全部账本：账户、分类、标签、账单、账户快照、预算、周期规则、愿望单等全部业务表。',
              '每次成功备份生成一个历史快照，可以恢复到任意保留中的时间点。',
              '备份保留数量默认 30 次，可自行调整；超过数量会清理最早的快照。',
            ],
          ),
          const SizedBox(height: XpSpacing.xs),
          const HelpPointCard(
            icon: Icons.tune_outlined,
            title: 'APP 配置',
            points: [
              '主题外观、磨砂玻璃、图标包、默认账户、汇率覆盖、用户名与头像等本机偏好。',
              'AI 模型配置（API Key、模型、地址、当前选择等）整个都不写入备份；恢复配置时也不会覆盖本机 AI 配置。',
            ],
          ),
          const SizedBox(height: XpSpacing.xs),
          const HelpPointCard(
            icon: Icons.photo_library_outlined,
            title: '图片备份',
            points: [
              '账单明细照片、愿望单照片、自定义分类/标签图标都会备份。',
              '图片按内容哈希只存一份；之后新增的图片会增量加入，旧图片不会重复复制。',
              '清理旧历史快照时，只删除不再被任何剩余快照引用的图片。',
            ],
          ),
          const SizedBox(height: XpSpacing.xl),
          const HelpSectionTitle('自动备份与恢复'),
          const SizedBox(height: XpSpacing.m),
          const HelpPointCard(
            icon: Icons.schedule_outlined,
            title: '自动备份',
            points: [
              '打开 App 或回到前台时检查一次；距上次成功备份超过 24 小时自动执行。',
              '系统不保证刚好在某个时刻执行；失败会记录原因，下次打开 App 再尝试。',
              '自动备份失败不会影响 App 正常使用，已有历史快照也不受影响。',
            ],
          ),
          const SizedBox(height: XpSpacing.xs),
          const HelpPointCard(
            icon: Icons.restore_outlined,
            title: '恢复备份',
            points: [
              '可以选择备份文件夹里的任意历史快照；恢复会覆盖当前数据，照片与业务关联会一起恢复。',
              '恢复前会自动生成一份本机回滚快照；成功即清理，失败会自动回退到恢复前状态。',
              '旧版 V2 JSON 仍可恢复（加密备份需要输入密码），但旧备份不包含照片。',
            ],
          ),
          const SizedBox(height: XpSpacing.xl),
          const HelpSectionTitle('隐私提醒'),
          const SizedBox(height: XpSpacing.m),
          HelpPointCard(
            icon: Icons.privacy_tip_outlined,
            title: '备份不加密，请妥善保管文件夹',
            points: const [
              '备份文件包含你的账单数据及相关照片，请妥善保管备份文件夹，避免将其放置在不可信的位置。',
              '本版本不提供备份加密；旧版加密 JSON 只保留解密恢复能力。',
              '只备份到本机或你选择的本地文件夹，不上传云端，也不做多设备同步。',
            ],
          ),
          const SizedBox(height: XpSpacing.l),
          const HelpNote('入口：我的 → 数据管理 → 备份 / 恢复备份。'),
        ],
      ),
    );
  }
}
