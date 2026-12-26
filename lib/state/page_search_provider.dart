import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 页面搜索的收藏与访问历史。
///
/// 只保存页面 id（元数据在 `lib/ui/pages/page_registry.dart` 的登记表里），
/// 页面被下线或改 id 后，展示时解析不到会自动忽略，旧数据不影响使用。
class PageSearchState {
  const PageSearchState({
    this.favorites = const <String>[],
    this.history = const <String>[],
  });

  /// 收藏的页面 id，最近收藏的在前。
  final List<String> favorites;

  /// 搜索页点击进入过的页面 id，最近访问的在前、按页面去重。
  final List<String> history;

  PageSearchState copyWith({List<String>? favorites, List<String>? history}) {
    return PageSearchState(
      favorites: favorites ?? this.favorites,
      history: history ?? this.history,
    );
  }
}

final pageSearchProvider =
    NotifierProvider<PageSearchNotifier, PageSearchState>(
      PageSearchNotifier.new,
    );

class PageSearchNotifier extends Notifier<PageSearchState> {
  static const String favoritesKey = 'page_search_favorites';
  static const String historyKey = 'page_search_history';

  /// 历史最多保留条数（超出丢弃最旧的）。
  static const int maxHistory = 50;

  static SharedPreferences? _prefsCache;

  /// main 启动时调用，预热 SharedPreferences 缓存（build 需要同步读取）。
  static Future<void> init() async {
    _prefsCache = await SharedPreferences.getInstance();
  }

  @override
  PageSearchState build() {
    final prefs = _prefsCache;
    return PageSearchState(
      favorites: _dedupe(prefs?.getStringList(favoritesKey)),
      history: _dedupe(prefs?.getStringList(historyKey)),
    );
  }

  static List<String> _dedupe(List<String>? raw) {
    if (raw == null) return const <String>[];
    final seen = <String>{};
    return <String>[
      for (final id in raw)
        if (id.isNotEmpty && seen.add(id)) id,
    ];
  }

  bool isFavorite(String id) => state.favorites.contains(id);

  Future<void> addFavorite(String id) async {
    if (state.favorites.contains(id)) return;
    state = state.copyWith(favorites: <String>[id, ...state.favorites]);
    await _saveFavorites();
  }

  Future<void> removeFavorite(String id) async {
    if (!state.favorites.contains(id)) return;
    state = state.copyWith(
      favorites: <String>[
        for (final favorite in state.favorites)
          if (favorite != id) favorite,
      ],
    );
    await _saveFavorites();
  }

  /// 记录一次「从搜索结果点击进入」的页面访问（最近在前、按 id 去重）。
  Future<void> addHistory(String id) async {
    final next = <String>[
      id,
      for (final item in state.history)
        if (item != id) item,
    ];
    state = state.copyWith(
      history: next.length > maxHistory ? next.sublist(0, maxHistory) : next,
    );
    await _saveHistory();
  }

  Future<void> clearHistory() async {
    if (state.history.isEmpty) return;
    state = state.copyWith(history: const <String>[]);
    await _saveHistory();
  }

  Future<void> _saveFavorites() async {
    final prefs = _prefsCache ?? await SharedPreferences.getInstance();
    _prefsCache = prefs;
    await prefs.setStringList(favoritesKey, state.favorites);
  }

  Future<void> _saveHistory() async {
    final prefs = _prefsCache ?? await SharedPreferences.getInstance();
    _prefsCache = prefs;
    await prefs.setStringList(historyKey, state.history);
  }
}
