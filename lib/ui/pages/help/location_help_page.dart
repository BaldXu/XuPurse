import 'package:flutter/material.dart';

import '../../layout/xp_page_scaffold_mixin.dart';
import '../../tokens/design_tokens.dart';
import 'help_widgets.dart';

/// 说明页：账单位置（三级定位）的原理、精度与权限取舍。
///
/// 内容口径来自：
/// - `domain/services/location_service.dart`（IP 城市级 + 10 分钟缓存）
/// - `domain/services/system_location_service.dart`（系统定位封装）
/// - `domain/services/location_coordinator.dart`（三级调度与超时）
/// - `state/location_precision_provider.dart`（档位：关闭 / 城市级 / 快速 / 高精度）
///
/// 改定位实现时同步更新本页文案。
class LocationHelpPage extends StatefulWidget {
  const LocationHelpPage({super.key});

  @override
  State<LocationHelpPage> createState() => _LocationHelpPageState();
}

class _LocationHelpPageState extends State<LocationHelpPage>
    with XpPageScaffold<LocationHelpPage> {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return buildXpScaffold(
      appBar: AppBar(title: const Text('账单位置（定位）')),
      buildBody: (_) => ListView(
        padding: const EdgeInsets.fromLTRB(
          XpSpacing.l,
          XpSpacing.s,
          XpSpacing.l,
          32,
        ),
        children: [
          Text(
            '记账时的位置最多会经过三级：IP 城市级兜底、进页面时的快速系统定位、'
            '保存时的高精度定位。定位只在前台发生，失败也不影响记账。',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: XpSpacing.xl),
          const HelpSectionTitle('三级定位分别是什么'),
          const SizedBox(height: XpSpacing.m),
          const HelpPointCard(
            icon: Icons.language,
            title: '① IP 城市级（兜底）',
            points: [
              '向 IP 归属地服务查询当前网络出口的城市，先试 ipwho.is，失败自动切换 ipapi.co。',
              '结果是「国家 + 城市」，例如「中国-深圳」；附带坐标只是 IP 数据库里的'
                  '城市中心点，标为城市级，不当成你站的位置。',
              '结果在本机缓存 10 分钟，避免频繁进出记账页时反复请求。',
              '不需要任何系统定位权限，断网或服务不可用时这一步只是拿不到位置。',
            ],
          ),
          const SizedBox(height: XpSpacing.xs),
          const HelpPointCard(
            icon: Icons.my_location,
            title: '② 快速系统定位（进页面就后台跑）',
            points: [
              '进入「新增明细」页时自动开始，不需要你点按钮，最多等约 3 秒。',
              '先看系统最后一次已知位置：2 分钟内且精度 ≤100 米就直接复用。',
              '不满足条件才请求一次新定位（中等精度），拿到多少算多少。',
              '超时就结束，用已经拿到的 IP 结果，不会卡住填写。',
            ],
          ),
          const SizedBox(height: XpSpacing.xs),
          const HelpPointCard(
            icon: Icons.location_searching,
            title: '③ 高精度系统定位（保存后可选等待）',
            points: [
              '账目先保存成功，然后才弹出一个等待框，最多等约 18 秒。',
              '等待期间可以点「使用当前最佳位置」立刻结束，用已经拿到的最好结果。',
              '拿到的新结果会先比一遍精度：如果新结果还不如之前那次准，就保留之前的。',
              '超时、没权限、定位失败都只回退到上一级，已经保存的账目不受影响。',
            ],
          ),
          const SizedBox(height: XpSpacing.xl),
          const HelpSectionTitle('精度和「更准」是怎么判断的'),
          const SizedBox(height: XpSpacing.m),
          const HelpPointCard(
            icon: Icons.adjust,
            title: 'accuracy 是系统估算的误差，不是保证值',
            points: [
              '系统定位结果会带一个 accuracy（水平误差，单位米），它会随账目一起保存。',
              '精度等级高不等于结果更准：第二级可能拿到 50 米，第三级反而只有 500 米。'
                  '因此最终是按「来源 + 精度 + 时间」综合比较，而不是谁的级别高就用谁。',
              '只有粗略定位（Android 只给「大致位置」、iOS 的「模糊定位」）时，'
                  '精度会明显偏差，结果仍然带 accuracy，不会被当成精确坐标。',
              '超过 30 分钟的位置视为过期，不会当作当前消费位置写入。',
            ],
          ),
          const SizedBox(height: XpSpacing.xl),
          const HelpSectionTitle('权限与隐私'),
          const SizedBox(height: XpSpacing.m),
          const HelpPointCard(
            icon: Icons.lock_outline,
            title: '只在前台用，不申请后台定位',
            points: [
              '只在打开明细页和保存时各取一次位置，没有持续定位、没有后台任务。',
              '不申请 Android 后台定位权限，也不声明 iOS 后台定位能力。',
              '第一次用到系统定位时系统会弹一次权限框；拒绝后不会反复弹，'
                  '你仍然可以正常记账，只是位置留空或用城市级。',
              '系统定位关闭、权限被永久拒绝、网络不可用时，位置留空即可，不会报错弹窗。',
              '位置只写进本机账本；IP 查询那一步会把当前 IP 发给上面提到的第三方服务。'
                  'AI 助手不接收位置：统计摘要里没有地点，逐笔明细 JSON 也刻意不含坐标。',
            ],
          ),
          const SizedBox(height: XpSpacing.xs),
          const HelpNote(
            '档位在「我的 → 设置 → 记录位置」里选：关闭 / 仅城市级（IP）/ 快速定位 / 高精度。'
            '明细页的「记录位置」开关控制单笔是否记录，关了这笔就完全不定位。',
          ),
        ],
      ),
    );
  }
}
