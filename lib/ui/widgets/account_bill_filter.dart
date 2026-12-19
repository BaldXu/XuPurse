import 'package:flutter/material.dart';

import '../../core/utils/app_colors.dart';
import '../../data/database/app_database.dart';
import '../tokens/design_tokens.dart';
import 'xp_filter_chip_bar.dart';
import 'xp_search_field.dart';

/// 该账户流水里实际用到的**一级分类**（按使用笔数降序）。
///
/// 账户详情/流水记录页只给「有账单的分类」出 chip，避免列出一堆
/// 选了一定是空结果的分类；分类筛选按一级归并，选一级会包含所有子孙。
List<Category> accountBillTopCategories(
  List<Bill> bills,
  List<Category> categories,
) {
  final byId = {for (final c in categories) c.id: c};
  final counts = <String, int>{};
  for (final bill in bills) {
    final topId = _topCategoryId(bill.categoryId, byId);
    if (topId != null) counts[topId] = (counts[topId] ?? 0) + 1;
  }
  final list = <Category>[];
  for (final id in counts.keys) {
    final category = byId[id];
    if (category != null) list.add(category);
  }
  list.sort((a, b) {
    final countCompare = (counts[b.id] ?? 0).compareTo(counts[a.id] ?? 0);
    if (countCompare != 0) return countCompare;
    final sortCompare = a.sort.compareTo(b.sort);
    if (sortCompare != 0) return sortCompare;
    return a.name.compareTo(b.name);
  });
  return list;
}

/// 按关键词 + 一级分类过滤该账户流水。
///
/// 关键词匹配备注、分类名（含父级分类名）；分类按一级归并。
List<Bill> filterAccountBills(
  List<Bill> bills, {
  required String query,
  required String? categoryId,
  required List<Category> categories,
}) {
  final keyword = query.trim().toLowerCase();
  if (keyword.isEmpty && categoryId == null) return bills;
  final byId = {for (final c in categories) c.id: c};
  final result = <Bill>[];
  for (final bill in bills) {
    if (categoryId != null &&
        _topCategoryId(bill.categoryId, byId) != categoryId) {
      continue;
    }
    if (keyword.isNotEmpty && !_billSearchText(bill, byId).contains(keyword)) {
      continue;
    }
    result.add(bill);
  }
  return result;
}

String? _topCategoryId(String categoryId, Map<String, Category> byId) {
  var current = byId[categoryId];
  var depth = 0;
  while (current != null && depth++ < 16) {
    final parentId = current.parentId;
    if (parentId == null) break;
    final parent = byId[parentId];
    if (parent == null) break;
    current = parent;
  }
  return current?.id ?? (byId.containsKey(categoryId) ? categoryId : null);
}

String _billSearchText(Bill bill, Map<String, Category> byId) {
  final parts = <String>[];
  final comment = bill.comment;
  if (comment != null && comment.isNotEmpty) parts.add(comment);
  var category = byId[bill.categoryId];
  var depth = 0;
  while (category != null && depth++ < 16) {
    parts.add(category.name);
    final parentId = category.parentId;
    category = parentId == null ? null : byId[parentId];
  }
  return parts.join(' ').toLowerCase();
}

/// 账户流水筛选栏：搜索框 + 一级分类 chips。
class AccountBillFilterBar extends StatelessWidget {
  const AccountBillFilterBar({
    super.key,
    required this.searchController,
    required this.categories,
    required this.selectedCategoryId,
    required this.onQueryChanged,
    required this.onCategoryChanged,
  });

  final TextEditingController searchController;

  /// 已经由 [accountBillTopCategories] 筛过的分类列表。
  final List<Category> categories;
  final String? selectedCategoryId;
  final ValueChanged<String> onQueryChanged;
  final ValueChanged<String?> onCategoryChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: XpSpacing.l),
          child: XpSearchField(
            controller: searchController,
            hintText: '搜索备注 / 分类',
            onChanged: onQueryChanged,
          ),
        ),
        const SizedBox(height: XpSpacing.xs),
        XpFilterChipBar<String>(
          options: [
            for (final category in categories)
              XpFilterOption(
                value: category.id,
                label: category.name,
                iconName: category.icon,
                color: hexToColor(category.color),
              ),
          ],
          selected: selectedCategoryId,
          onChanged: onCategoryChanged,
          allLabel: '全部分类',
        ),
      ],
    );
  }
}
