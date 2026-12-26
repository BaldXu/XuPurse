import 'package:drift/drift.dart';
import 'package:drift/native.dart'
    if (dart.library.js_interop) 'native_web_stub.dart'
    show NativeDatabase;
import 'package:drift_flutter/drift_flutter.dart';

import 'tables.dart';

part 'global_database.g.dart';

/// 全局库 `xupurse.db`：账本列表、每账本账单统计缓存与应用级数据。
@DriftDatabase(tables: [Books, BookStats, CustomIcons])
class GlobalDatabase extends _$GlobalDatabase {
  GlobalDatabase(super.e);

  factory GlobalDatabase.open() => GlobalDatabase(
    driftDatabase(
      name: 'xupurse',
      web: DriftWebOptions(
        sqlite3Wasm: Uri.parse('sqlite3.wasm'),
        driftWorker: Uri.parse('drift_worker.js'),
      ),
    ),
  );

  factory GlobalDatabase.memory() => GlobalDatabase(NativeDatabase.memory());

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      // 增量迁移：结构变更一律走 migration，禁止删库重建。
      if (from < 2) {
        // v2：每账本账单统计缓存（纯派生数据，可随时整算重填）。
        await m.createTable(bookStats);
      }
      if (from < 3) {
        // v3：用户自定义分类图标（图片仅存本机，不进入备份）。
        await m.createTable(customIcons);
      }
    },
  );
}
