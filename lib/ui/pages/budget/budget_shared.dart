import 'package:flutter/material.dart';

import '../../../core/utils/app_colors.dart';
import '../../../data/database/app_database.dart';
import '../../../domain/budget/budget_models.dart';
import '../../tokens/design_tokens.dart';
import '../../widgets/app_icon.dart';

/// 预算语义色：正常走主题主色，即将耗用警示黄，超支用错误红（克制）。
Color budgetHealthColor(BuildContext context, BudgetHealth health) {
  final scheme = Theme.of(context).colorScheme;
  return switch (health) {
    BudgetHealth.normal => scheme.primary,
    BudgetHealth.near => XpSemanticColors.warning,
    BudgetHealth.over => scheme.error,
  };
}

/// 金额显示：带千分位，去掉无意义的 .00。
String budgetMoneyText(int amount) {
  final raw = budgetYuanText(amount);
  final negative = raw.startsWith('-');
  final body = negative ? raw.substring(1) : raw;
  final parts = body.split('.');
  final digits = parts[0];
  final buf = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    buf.write(digits[i]);
    final remain = digits.length - 1 - i;
    if (remain > 0 && remain % 3 == 0) buf.write(',');
  }
  final grouped = parts.length > 1
      ? '${buf.toString()}.${parts[1]}'
      : buf.toString();
  return '${negative ? '-' : ''}¥$grouped';
}

/// 不带符号的千分位金额（输入/紧凑场景用）。
String budgetNumberText(int amount) {
  final raw = budgetYuanText(amount);
  final parts = raw.split('.');
  final digits = parts[0];
  final buf = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    buf.write(digits[i]);
    final remain = digits.length - 1 - i;
    if (remain > 0 && remain % 3 == 0) buf.write(',');
  }
  return parts.length > 1 ? '${buf.toString()}.${parts[1]}' : buf.toString();
}

/// 预算进度条：正常主色、即将耗尽警示黄、超支错误红。
class BudgetProgressBar extends StatelessWidget {
  const BudgetProgressBar({
    super.key,
    required this.usage,
    required this.health,
    this.height = 8,
  });

  final double usage;
  final BudgetHealth health;
  final double height;

  @override
  Widget build(BuildContext context) {
    final color = budgetHealthColor(context, health);
    final value = usage.clamp(0.0, 1.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(XpRadius.pill),
      child: LinearProgressIndicator(
        value: value,
        minHeight: height,
        color: color,
        backgroundColor: color.withValues(alpha: 0.12),
      ),
    );
  }
}

/// 预算状态胶囊（正常 / 即将耗尽 / 已超支）。
class BudgetStatusPill extends StatelessWidget {
  const BudgetStatusPill({super.key, required this.health});

  final BudgetHealth health;

  @override
  Widget build(BuildContext context) {
    final color = budgetHealthColor(context, health);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: XpSpacing.s, vertical: 2),
      decoration: ShapeDecoration(
        color: color.withValues(alpha: 0.12),
        shape: XpShape.smooth(
          borderRadius: BorderRadius.circular(XpRadius.pill),
        ),
      ),
      child: Text(
        health.label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: health == BudgetHealth.normal
              ? Theme.of(context).colorScheme.onSurfaceVariant
              : color,
          fontWeight: FontWeight.w600,
          height: 1.2,
        ),
      ),
    );
  }
}

/// 特殊月份标识（避免用户把特殊预算误认为普通月度预算）。
class BudgetSpecialPill extends StatelessWidget {
  const BudgetSpecialPill({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: XpSpacing.s, vertical: 2),
      decoration: ShapeDecoration(
        color: XpSemanticColors.warning.withValues(alpha: 0.12),
        shape: XpShape.smooth(
          borderRadius: BorderRadius.circular(XpRadius.pill),
        ),
      ),
      child: Text(
        '特殊预算',
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: XpSemanticColors.warning,
          fontWeight: FontWeight.w600,
          height: 1.2,
        ),
      ),
    );
  }
}

/// 分类预算进度行（可点击进入分类预算详情）。
class BudgetCategoryRow extends StatelessWidget {
  const BudgetCategoryRow({
    super.key,
    required this.progress,
    required this.category,
    this.onTap,
  });

  final BudgetCategoryProgress progress;
  final Category? category;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final accent = category != null
        ? hexToColor(category!.color, fallback: scheme.primary)
        : scheme.primary;
    final budget = progress.budget;
    final spent = progress.spent;
    final remaining = progress.remaining;
    final health = BudgetHealthX.of(budget, spent);
    final percent = budget > 0 ? spent / budget : 0.0;
    final row = Padding(
      padding: const EdgeInsets.fromLTRB(
        XpSpacing.l,
        XpSpacing.m,
        XpSpacing.l,
        XpSpacing.m,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: ShapeDecoration(
                  color: accent.withValues(alpha: 0.12),
                  shape: XpShape.smooth(
                    borderRadius: BorderRadius.circular(XpRadius.s),
                  ),
                ),
                child: AppIcon(
                  name: category?.icon,
                  icon: category == null ? Icons.category_outlined : null,
                  size: 18,
                  color: accent,
                ),
              ),
              const SizedBox(width: XpSpacing.m),
              Expanded(
                child: Text(
                  category?.name ?? '未分配预算',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: XpSpacing.s),
              Text(
                '${budgetMoneyText(spent)} / ${budgetMoneyText(budget)}',
                style: textTheme.bodySmall
                    ?.copyWith(color: scheme.onSurfaceVariant)
                    .tabular,
              ),
            ],
          ),
          const SizedBox(height: XpSpacing.s),
          BudgetProgressBar(usage: percent, health: health, height: 6),
          const SizedBox(height: XpSpacing.s),
          Row(
            children: [
              Expanded(
                child: Text(
                  remaining >= 0
                      ? '剩余 ${budgetMoneyText(remaining)}'
                      : '超支 ${budgetMoneyText(-remaining)}',
                  style: textTheme.labelSmall
                      ?.copyWith(
                        color: remaining < 0
                            ? scheme.error
                            : scheme.onSurfaceVariant,
                        fontWeight: remaining < 0
                            ? FontWeight.w600
                            : FontWeight.w400,
                      )
                      .tabular,
                ),
              ),
              Text(
                budgetPercentText(percent),
                style: textTheme.labelSmall
                    ?.copyWith(
                      color: health == BudgetHealth.normal
                          ? scheme.onSurfaceVariant
                          : budgetHealthColor(context, health),
                      fontWeight: FontWeight.w600,
                    )
                    .tabular,
              ),
            ],
          ),
        ],
      ),
    );
    if (onTap == null) return row;
    return InkWell(onTap: onTap, child: row);
  }
}

/// 未分配预算行（预算项，不归属具体分类）。
class BudgetUnallocatedRow extends StatelessWidget {
  const BudgetUnallocatedRow({
    super.key,
    required this.budget,
    required this.spent,
    this.onTap,
  });

  final int budget;
  final int spent;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final remaining = budget - spent;
    final percent = budget > 0 ? spent / budget : 0.0;
    final health = BudgetHealthX.of(budget, spent);
    final row = Padding(
      padding: const EdgeInsets.fromLTRB(
        XpSpacing.l,
        XpSpacing.m,
        XpSpacing.l,
        XpSpacing.m,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: ShapeDecoration(
                  color: scheme.onSurfaceVariant.withValues(alpha: 0.10),
                  shape: XpShape.smooth(
                    borderRadius: BorderRadius.circular(XpRadius.s),
                  ),
                ),
                child: Icon(
                  Icons.inbox_outlined,
                  size: 18,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: XpSpacing.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '未分配预算',
                      style: textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      '未设置分类预算的支出',
                      style: textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: XpSpacing.s),
              Text(
                budget > 0
                    ? '${budgetMoneyText(spent)} / ${budgetMoneyText(budget)}'
                    : '支出 ${budgetMoneyText(spent)}',
                style: textTheme.bodySmall
                    ?.copyWith(color: scheme.onSurfaceVariant)
                    .tabular,
              ),
            ],
          ),
          if (budget > 0) ...[
            const SizedBox(height: XpSpacing.s),
            BudgetProgressBar(usage: percent, health: health, height: 6),
            const SizedBox(height: XpSpacing.s),
            Row(
              children: [
                Expanded(
                  child: Text(
                    remaining >= 0
                        ? '剩余 ${budgetMoneyText(remaining)}'
                        : '超支 ${budgetMoneyText(-remaining)}',
                    style: textTheme.labelSmall
                        ?.copyWith(
                          color: remaining < 0
                              ? scheme.error
                              : scheme.onSurfaceVariant,
                        )
                        .tabular,
                  ),
                ),
                Text(
                  budgetPercentText(percent),
                  style: textTheme.labelSmall
                      ?.copyWith(
                        color: health == BudgetHealth.normal
                            ? scheme.onSurfaceVariant
                            : budgetHealthColor(context, health),
                        fontWeight: FontWeight.w600,
                      )
                      .tabular,
                ),
              ],
            ),
          ],
        ],
      ),
    );
    if (onTap == null) return row;
    return InkWell(onTap: onTap, child: row);
  }
}

/// 预算关联账单行：分类图标 + 备注/分类名 + 日期 + 支出净额。
class BudgetBillRow extends StatelessWidget {
  const BudgetBillRow({
    super.key,
    required this.item,
    required this.category,
    this.onTap,
  });

  final BudgetBillItem item;
  final Category? category;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final accent = category != null
        ? hexToColor(category!.color, fallback: scheme.primary)
        : scheme.onSurfaceVariant;
    final comment = (item.bill.comment ?? '').trim();
    final title = comment.isNotEmpty ? comment : (category?.name ?? '未分类');
    final dt = DateTime.fromMillisecondsSinceEpoch(item.bill.time);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: XpSpacing.l,
          vertical: XpSpacing.m,
        ),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: ShapeDecoration(
                color: accent.withValues(alpha: 0.12),
                shape: XpShape.smooth(
                  borderRadius: BorderRadius.circular(XpRadius.s),
                ),
              ),
              child: AppIcon(
                name: category?.icon,
                icon: category == null ? Icons.receipt_long_outlined : null,
                size: 17,
                color: accent,
              ),
            ),
            const SizedBox(width: XpSpacing.m),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${dt.month}月${dt.day}日'
                    '${category != null ? ' · ${category!.name}' : ''}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: XpSpacing.s),
            Text(
              '-${budgetMoneyText(item.netAmount)}',
              style: textTheme.bodyMedium
                  ?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: XpSemanticColors.expense,
                  )
                  .tabular,
            ),
          ],
        ),
      ),
    );
  }
}
