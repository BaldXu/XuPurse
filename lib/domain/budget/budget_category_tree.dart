/// 分类树工具：预算可以配置在一级分类或二级分类上。
///
/// - 预算落在一级分类时，其下所有子分类的支出都应汇总进来；
/// - 分类选择器需要按一级/二级层级展示，并禁止同时选择父子分类，
///   避免同一笔支出在两个分类预算里重复归属。
library;

import '../../data/database/app_database.dart';

class BudgetCategoryTree {
  BudgetCategoryTree(Iterable<Category> categories) {
    for (final c in categories) {
      _byId[c.id] = c;
    }
    for (final c in categories) {
      final parent = c.parentId;
      if (parent != null && parent.isNotEmpty && _byId.containsKey(parent)) {
        _children.putIfAbsent(parent, () => []).add(c.id);
      }
    }
    for (final ids in _children.values) {
      ids.sort((a, b) {
        final sa = _byId[a]?.sort ?? 0;
        final sb = _byId[b]?.sort ?? 0;
        final s = sa.compareTo(sb);
        return s != 0
            ? s
            : (_byId[a]?.name ?? '').compareTo(_byId[b]?.name ?? '');
      });
    }
  }

  final Map<String, Category> _byId = {};
  final Map<String, List<String>> _children = {};

  Category? byId(String id) => _byId[id];

  Iterable<Category> get all => _byId.values;

  bool contains(String id) => _byId.containsKey(id);

  bool hasChildren(String id) => (_children[id] ?? const []).isNotEmpty;

  List<Category> roots() {
    final list =
        [
          for (final c in _byId.values)
            if (c.parentId == null ||
                c.parentId!.isEmpty ||
                !_byId.containsKey(c.parentId))
              c,
        ]..sort((a, b) {
          final s = a.sort.compareTo(b.sort);
          return s != 0 ? s : a.name.compareTo(b.name);
        });
    return list;
  }

  List<Category> childrenOf(String id) => [
    for (final cid in _children[id] ?? const <String>[])
      if (_byId[cid] != null) _byId[cid]!,
  ];

  /// [id] 自身及其全部后代。
  Set<String> subtreeOf(String id) {
    final result = <String>{};
    void walk(String current) {
      if (!result.add(current)) return;
      for (final child in _children[current] ?? const <String>[]) {
        walk(child);
      }
    }

    walk(id);
    return result;
  }

  /// 全部祖先（不含自身）。
  Set<String> ancestorIdsOf(String id) {
    final result = <String>{};
    var current = _byId[id]?.parentId;
    while (current != null && current.isNotEmpty && result.add(current)) {
      current = _byId[current]?.parentId;
    }
    return result;
  }
}
