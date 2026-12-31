import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/database/app_database.dart';
import '../../domain/quick/quick_types.dart';
import '../../state/providers.dart';
import '../../state/quick_provider.dart';
import '../layout/xp_page_scaffold_mixin.dart';
import '../pages/quick/quick_entry_form_page.dart';
import '../pages/quick/quick_manage_page.dart';
import '../tokens/design_tokens.dart';
import 'quick_bookkeeping_actions.dart';
import 'quick_entry_visuals.dart';
import 'xp_card.dart';
import 'xp_glass_menu.dart';

/// 首页「快捷记账」卡片。
///
/// 两个前提都满足才显示：偏好设置开关打开 + 当前账本已有快捷项目。
class QuickHomeCard extends ConsumerWidget {
  const QuickHomeCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enabled = ref.watch(quickHomeCardEnabledProvider);
    if (!enabled) return const SizedBox.shrink();
    final entriesAsync = ref.watch(quickEntriesProvider);
    final entries = entriesAsync.value ?? const <QuickEntry>[];
    if (entries.isEmpty) return const SizedBox.shrink();
    final categories =
        ref.watch(categoriesProvider).value ?? const <Category>[];
    final catById = {for (final c in categories) c.id: c};
    final accounts = ref.watch(accountsProvider).value ?? const <Account>[];
    final accById = {for (final a in accounts) a.id: a};

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        XpSpacing.l,
        0,
        XpSpacing.l,
        XpSpacing.s,
      ),
      child: XpCard(
        padding: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: XpSpacing.m),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(
                  left: XpSpacing.l,
                  right: XpSpacing.s,
                ),
                child: Row(
                  children: [
                    Text(
                      '快捷记账',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: () => Navigator.of(context).push(
                        XpRoute<void>(builder: (_) => const QuickManagePage()),
                      ),
                      style: TextButton.styleFrom(
                        minimumSize: Size.zero,
                        padding: const EdgeInsets.symmetric(
                          horizontal: XpSpacing.s,
                          vertical: 4,
                        ),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '管理',
                            style: Theme.of(context).textTheme.labelMedium
                                ?.copyWith(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurfaceVariant,
                                ),
                          ),
                          Icon(
                            Icons.chevron_right,
                            size: 16,
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurfaceVariant,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: XpSpacing.xs),
              SizedBox(
                height: 86,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: XpSpacing.l),
                  itemCount: entries.length + 1,
                  separatorBuilder: (_, __) =>
                      const SizedBox(width: XpSpacing.m),
                  itemBuilder: (context, i) {
                    if (i == entries.length) {
                      return _AddItem(
                        onTap: () => QuickEntryFormPage.push(context),
                      );
                    }
                    final entry = entries[i];
                    final category = catById[entry.categoryId];
                    final currencyCode =
                        entry.currency ?? accById[entry.accountId]?.currency;
                    final mode = QuickAmountMode.parse(entry.amountMode);
                    if (mode == QuickAmountMode.fixed) {
                      // 固定金额：一键落账（不展开）。
                      return _QuickHomeItem(
                        entry: entry,
                        category: category,
                        currencyCode: currencyCode,
                        onTap: () => runQuickBooking(context, entry),
                      );
                    }
                    // 可变金额：从项目位置液态展开金额弹窗。
                    return Builder(
                      builder: (popoverContext) {
                        final mq = MediaQuery.of(popoverContext);
                        final inset = mq.viewInsets.bottom;
                        final popover = XpGlassPopover(
                          semanticLabel: '快捷记账：${entry.name}',
                          width: 260,
                          trigger: _QuickHomeItem(
                            entry: entry,
                            category: category,
                            currencyCode: currencyCode,
                          ),
                          contentBuilder: (popoverCtx, close) =>
                              QuickAmountPopoverContent(
                                entry: entry,
                                currencyCode: currencyCode,
                                onCancel: close,
                                onConfirm: (amount) {
                                  close();
                                  runQuickBooking(
                                    context,
                                    entry,
                                    amountOverride: amount,
                                  );
                                },
                              ),
                        );
                        // 始终包一层 MediaQuery，保证结构稳定（否则键盘
                        // 弹出/收起时 XpGlassPopover 会被重建、弹窗被关掉）；
                        // 键盘弹出时扣掉键盘占用的高度，让弹窗尽量落在键盘上方。
                        return MediaQuery(
                          data: inset > 0
                              ? mq.copyWith(
                                  size: Size(
                                    mq.size.width,
                                    mq.size.height - inset,
                                  ),
                                )
                              : mq,
                          child: popover,
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickHomeItem extends StatelessWidget {
  const _QuickHomeItem({
    required this.entry,
    required this.category,
    this.currencyCode,
    this.onTap,
  });

  final QuickEntry entry;
  final Category? category;

  /// 展示用币种：项目币种 ?? 账户币种 ?? CNY。
  final String? currencyCode;

  /// null = 纯视觉（作为液态弹窗的 trigger，由弹窗接管点击）。
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final content = Column(
      children: [
        QuickEntryIcon(entry: entry, category: category, size: 44),
        const SizedBox(height: 4),
        Text(
          entry.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 2),
        Text(
          quickEntryHintLabel(entry, currencyCode: currencyCode),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: textTheme.labelSmall?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
    return SizedBox(
      width: 64,
      child: onTap == null
          ? content
          : InkWell(
              borderRadius: BorderRadius.circular(XpRadius.s),
              onTap: onTap,
              child: content,
            ),
    );
  }
}

class _AddItem extends StatelessWidget {
  const _AddItem({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return SizedBox(
      width: 64,
      child: InkWell(
        borderRadius: BorderRadius.circular(XpRadius.s),
        onTap: onTap,
        child: Column(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: ShapeDecoration(
                color: scheme.surfaceContainerHighest,
                shape: XpShape.smooth(
                  borderRadius: BorderRadius.circular(XpRadius.m),
                ),
              ),
              alignment: Alignment.center,
              child: Icon(Icons.add, size: 22, color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 4),
            Text(
              '新增',
              style: textTheme.labelMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
