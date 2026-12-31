import 'package:drift/drift.dart' show OrderingTerm, Value;

import '../../core/utils/ids.dart';
import '../bill_photo/bill_photo_store.dart';
import '../seed/default_accounts.dart';
import '../seed/default_categories.dart';
import 'app_database.dart';
import 'global_database.dart';

/// 账本工厂与切换器。
///
/// - 全局库存账本列表；每个账本对应独立数据库 `book-<id>`，数据完全隔离。
/// - 新建账本时自动写入种子数据（默认分类、默认账户）。
/// - 测试时可注入内存数据库工厂（[DatabaseManager.inMemory]）。
class DatabaseManager {
  DatabaseManager({
    GlobalDatabase Function()? globalFactory,
    AppDatabase Function(String bookId)? bookFactory,
    Future<void> Function(String bookId)? onCurrentBookChanged,
  }) : _globalFactory = globalFactory ?? GlobalDatabase.open,
       _bookFactory = bookFactory ?? AppDatabase.forBook,
       _onCurrentBookChanged = onCurrentBookChanged;

  /// 测试专用：全部使用内存数据库。
  DatabaseManager.inMemory({
    Future<void> Function(String bookId)? onCurrentBookChanged,
  }) : this(
         globalFactory: GlobalDatabase.memory,
         bookFactory: (_) => AppDatabase.memory(),
         onCurrentBookChanged: onCurrentBookChanged,
       );

  final GlobalDatabase Function() _globalFactory;
  final AppDatabase Function(String bookId) _bookFactory;

  /// 当前账本变化回调（生产环境 = 写入 SharedPreferences，供下次启动恢复）。
  final Future<void> Function(String bookId)? _onCurrentBookChanged;

  GlobalDatabase? _global;
  final Map<String, AppDatabase> _openedBooks = {};
  String? _currentBookId;

  /// 打开（或复用）全局库
  Future<GlobalDatabase> global() async {
    if (_global == null) {
      final db = _globalFactory();
      await db.customSelect('SELECT 1').get();
      _global = db;
    }
    return _global!;
  }

  /// 全部账本列表（按创建时间升序）
  Future<List<Book>> listBooks() async {
    final globalDb = await global();
    return (globalDb.select(
      globalDb.books,
    )..orderBy([(t) => OrderingTerm.asc(t.createdAt)])).get();
  }

  /// 当前账本 ID
  String? get currentBookId => _currentBookId;

  /// 启动时该打开哪个账本。
  ///
  /// 优先上次使用的账本（[savedBookId]），记录为空或指向已删除账本时退回
  /// 列表第一个（列表按创建时间升序 = 最早的默认账本）。无账本返回 null。
  static Book? pickStartupBook(List<Book> books, String? savedBookId) {
    if (books.isEmpty) return null;
    for (final book in books) {
      if (book.id == savedBookId) return book;
    }
    return books.first;
  }

  /// 打开（或复用）账本库
  ///
  /// 打开即视为「切到该账本」，同时把 ID 交给 [_onCurrentBookChanged] 持久化，
  /// 保证杀进程重启后仍停在这个账本上。
  Future<AppDatabase> openBook(String bookId) async {
    final existing = _openedBooks[bookId];
    if (existing != null) {
      _currentBookId = bookId;
      await _persistCurrentBookId(bookId);
      return existing;
    }
    final db = _bookFactory(bookId);
    await db.customSelect('SELECT 1').get();
    _openedBooks[bookId] = db;
    _currentBookId = bookId;
    await _persistCurrentBookId(bookId);
    return db;
  }

  /// 持久化当前账本 ID。
  ///
  /// 写偏好失败只影响「下次启动停在哪个账本」，绝不能因此让本次打开失败
  /// （磁盘满 / 平台通道异常时仍然要能正常用账本）。
  Future<void> _persistCurrentBookId(String bookId) async {
    final callback = _onCurrentBookChanged;
    if (callback == null) return;
    try {
      await callback(bookId);
    } catch (_) {
      // 静默：下次启动退回列表第一个账本，不阻断当前会话。
    }
  }

  /// 当前账本库（未打开则抛错，调用方应先完成账本初始化流程）
  AppDatabase get current {
    final id = _currentBookId;
    final db = id == null ? null : _openedBooks[id];
    if (db == null) {
      throw StateError('当前没有已打开的账本，请先调用 openBook()');
    }
    return db;
  }

  /// 创建账本（全局库登记 + 建库 + 种子数据），返回账本 ID。
  ///
  /// 种子写失败（磁盘满 / 库损坏）时回滚全局登记并关闭刚建的库，避免留下
  /// 一个 0 条分类的「空壳账本」——那样的账本连记账页都打不开。
  Future<String> createBook({
    required String name,
    String baseCurrency = 'CNY',
    String? remark,
    String? id,
  }) async {
    final globalDb = await global();
    final bookId = id ?? genId();
    final now = DateTime.now().millisecondsSinceEpoch;
    await globalDb
        .into(globalDb.books)
        .insert(
          BooksCompanion.insert(
            id: bookId,
            name: name,
            baseCurrency: Value(baseCurrency),
            remark: Value(remark),
            createdAt: now,
            updatedAt: now,
          ),
        );
    try {
      final bookDb = await openBook(bookId);
      await seedBook(bookDb);
      return bookId;
    } catch (_) {
      // 建库/播种失败：撤销全局登记，避免留下不可用的账本。
      await _openedBooks.remove(bookId)?.close();
      if (_currentBookId == bookId) _currentBookId = null;
      await (globalDb.delete(
        globalDb.books,
      )..where((t) => t.id.equals(bookId))).go();
      rethrow;
    }
  }

  /// 从备份注册账本（恢复用）：仅写全局登记，不写种子数据，不切换当前
  /// 账本。账本内业务数据由恢复流程逐表写入。
  Future<void> registerBook({
    required String id,
    required String name,
    String baseCurrency = 'CNY',
    String? remark,
    int? createdAt,
    int? updatedAt,
  }) async {
    final globalDb = await global();
    final now = DateTime.now().millisecondsSinceEpoch;
    await globalDb
        .into(globalDb.books)
        .insert(
          BooksCompanion.insert(
            id: id,
            name: name,
            baseCurrency: Value(baseCurrency),
            remark: Value(remark),
            createdAt: createdAt ?? now,
            updatedAt: updatedAt ?? now,
          ),
        );
  }

  /// 删除账本（级联：清空并关闭整个账本数据库 + 移除全局登记）。
  Future<void> deleteBook(String bookId) async {
    final db = _openedBooks.remove(bookId);
    if (db != null) {
      await db.wipe();
      await db.close();
    } else {
      // 未打开过的账本：临时打开只为清空数据（文件本身可能残留，内容已清空）。
      final fresh = _bookFactory(bookId);
      try {
        await fresh.wipe();
      } finally {
        await fresh.close();
      }
    }
    final globalDb = await global();
    await (globalDb.delete(
      globalDb.books,
    )..where((t) => t.id.equals(bookId))).go();
    // 统计缓存随账本一起清掉，否则我的页跨账本聚合会继续算进已删账本。
    await (globalDb.delete(
      globalDb.bookStats,
    )..where((t) => t.bookId.equals(bookId))).go();
    if (_currentBookId == bookId) _currentBookId = null;
    // 账本照片文件不在数据库里：随账本一起清掉目录，避免重装/删除后残留。
    // 失败忽略（账本删除本身以数据库结果为准）。
    await deleteBookPhotoDirectory(bookId);
  }

  /// 切换账本
  Future<AppDatabase> switchBook(String bookId) => openBook(bookId);

  /// 打开账本库但不切换当前账本（备份导出等只读场景用，避免副作用
  /// 改变 [currentBookId] 导致当前账本被悄悄切换）。
  Future<AppDatabase> openBookReadOnly(String bookId) async {
    final existing = _openedBooks[bookId];
    if (existing != null) return existing;
    final db = _bookFactory(bookId);
    await db.customSelect('SELECT 1').get();
    _openedBooks[bookId] = db;
    return db;
  }

  /// 修改账本本位币（全局库 books.base_currency）。
  Future<void> updateBookBaseCurrency(String bookId, String code) async {
    final globalDb = await global();
    await (globalDb.update(
      globalDb.books,
    )..where((t) => t.id.equals(bookId))).write(
      BooksCompanion(baseCurrency: Value(code), updatedAt: Value(nowMs())),
    );
  }

  /// 种子数据：默认分类 + 默认账户 + 默认标签分组（幂等，按 key 判断跳过）。
  ///
  /// 整个播种包在一个事务里：首次开账本要插几百条分类，逐条 autocommit 又慢
  /// 又可能留下「一半分类、父子关系错乱」的中间态。
  Future<void> seedBook(AppDatabase db) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.transaction(() async {
      // 分类
      final existing = await db.select(db.categories).get();
      final existingKeys = existing.map((c) => c.seedKey).toSet();
      for (final seed in allSeedCategories) {
        if (existingKeys.contains(seed.key)) continue;
        await db
            .into(db.categories)
            .insert(
              CategoriesCompanion.insert(
                id: genId(),
                type: seed.type.name,
                name: seed.name,
                icon: Value(seed.icon),
                color: Value(seed.color),
                parentId: const Value(null),
                seedKey: Value(seed.key),
                defaultSelect: Value(seed.defaultSelect),
                sort: Value(seed.sort),
                createdAt: now,
                updatedAt: now,
              ),
            );
      }
      // 补齐父子关系（种子父分类的 id 需要按 key 查）
      {
        final all = await db.select(db.categories).get();
        final byKey = {
          for (final c in all)
            if (c.seedKey != null) c.seedKey!: c.id,
        };
        for (final seed in allSeedCategories) {
          if (seed.parentKey == null) continue;
          final childId = byKey[seed.key];
          final parentId = byKey[seed.parentKey];
          if (childId == null || parentId == null) continue;
          final child = all.firstWhere((c) => c.id == childId);
          if (child.parentId == parentId) continue;
          await (db.update(
            db.categories,
          )..where((t) => t.id.equals(childId))).write(
            CategoriesCompanion(
              parentId: Value(parentId),
              updatedAt: Value(now),
            ),
          );
        }
      }

      // 默认账户
      final accounts = await db.select(db.accounts).get();
      if (accounts.isEmpty) {
        for (final seed in defaultAccounts) {
          await db
              .into(db.accounts)
              .insert(
                AccountsCompanion.insert(
                  id: genId(),
                  name: seed.name,
                  category: seed.category,
                  type: seed.type,
                  icon: Value(seed.icon),
                  color: Value(seed.color),
                  initialBalance: Value(seed.initialBalance),
                  currentBalance: Value(seed.initialBalance),
                  createdAt: now,
                  updatedAt: now,
                ),
              );
        }
      }
    });
  }

  /// 关闭全部数据库（应用退出）
  Future<void> dispose() async {
    for (final db in _openedBooks.values) {
      await db.close();
    }
    _openedBooks.clear();
    await _global?.close();
    _global = null;
    _currentBookId = null;
  }
}
