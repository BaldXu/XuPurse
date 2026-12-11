import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:xupurse/data/database/book_selection_store.dart';
import 'package:xupurse/data/database/database_manager.dart';

/// 账本切换持久化（回归测试）：
/// 切换账本 → 退出 App / 杀进程 → 重新进入，必须停在切换后的账本上，
/// 而不是退回最早创建的默认账本。
void main() {
  group('当前账本持久化', () {
    test('切换账本后 ID 真的写进了 SharedPreferences（重启可读回）', () async {
      SharedPreferences.setMockInitialValues({});
      final mgr = DatabaseManager.inMemory(
        onCurrentBookChanged: BookSelectionStore.write,
      );

      final first = await mgr.createBook(name: '默认账本');
      final second = await mgr.createBook(name: '旅行账本');
      await mgr.switchBook(second);
      expect(await BookSelectionStore.read(), second);

      await mgr.switchBook(first);
      // 换一个新实例读（等价于冷启动重新 getInstance）。
      expect(await BookSelectionStore.read(), first);
      await mgr.dispose();
    });

    test('打开 / 切换账本都会持久化，重启后仍打开上次的账本', () async {
      final written = <String>[];
      final mgr = DatabaseManager.inMemory(
        onCurrentBookChanged: (id) async => written.add(id),
      );

      final first = await mgr.createBook(name: '默认账本');
      final second = await mgr.createBook(name: '旅行账本');
      await mgr.switchBook(second);
      await mgr.switchBook(first);

      // 每次打开账本都写一次，最后一条 = 当前账本。
      expect(written.first, first);
      expect(written, contains(second));
      expect(written.last, first);
      expect(mgr.currentBookId, first);

      // 模拟杀进程后重启：只剩持久化的 ID + 账本列表，按启动流程重新打开。
      final savedBookId = written.last;
      final books = await mgr.listBooks();
      final target = DatabaseManager.pickStartupBook(books, savedBookId);

      expect(target?.id, first, reason: '应恢复到最后一次切换的账本');
      await mgr.openBook(target!.id);
      expect(mgr.currentBookId, first);
      expect(written.last, first, reason: '重启打开后记录保持一致');

      await mgr.dispose();
    });

    test('没有记录时退回列表第一个账本（默认账本）', () async {
      final mgr = DatabaseManager.inMemory();
      await mgr.createBook(name: '默认账本');
      await mgr.createBook(name: '旅行账本');

      final books = await mgr.listBooks();
      final target = DatabaseManager.pickStartupBook(books, null);

      expect(target?.id, books.first.id);
      await mgr.dispose();
    });

    test('记录指向已删除的账本时退回列表第一个账本', () async {
      final mgr = DatabaseManager.inMemory();
      final first = await mgr.createBook(name: '默认账本');
      final second = await mgr.createBook(name: '旅行账本');
      await mgr.deleteBook(second);
      await mgr.openBook(first);

      final books = await mgr.listBooks();
      final target = DatabaseManager.pickStartupBook(books, second);

      expect(target?.id, books.first.id, reason: '旧记录失效时不能打开不存在的账本');
      await mgr.dispose();
    });

    test('账本列表为空时不挑账本（启动流程会建默认账本）', () {
      expect(DatabaseManager.pickStartupBook(const [], 'any-id'), isNull);
    });
  });
}
