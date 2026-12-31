import 'package:drift/drift.dart';

import '../../core/utils/ids.dart';
import '../database/app_database.dart';
import 'bill_photo_codec.dart';
import 'bill_photo_path.dart';
import 'bill_photo_store.dart';

/// 一次批量添加照片的结果（用于 UI 提示成功 / 失败数量）。
class BillPhotoAddResult {
  const BillPhotoAddResult({required this.added, required this.failed});

  final int added;
  final int failed;
}

/// 明细照片的业务操作：文件落盘 + 数据库关联 + 添加顺序维护。
///
/// 每个账本一个实例（[bookId] 在创建时固定）；照片文件按账本隔离。
class BillPhotoService {
  const BillPhotoService(this._db, {required this.bookId});

  final AppDatabase _db;
  final String bookId;

  static const int maxPhotos = kBillPhotoMaxCount;

  /// 按添加顺序（sort 升序）监听某条明细的全部照片。
  Stream<List<BillPhoto>> watchPhotos(String billId) {
    return (_db.select(_db.billPhotos)
          ..where((t) => t.billId.equals(billId))
          ..orderBy([
            (t) => OrderingTerm.asc(t.sort),
            (t) => OrderingTerm.asc(t.createdAt),
            (t) => OrderingTerm.asc(t.id),
          ]))
        .watch();
  }

  Future<List<BillPhoto>> listPhotos(String billId) =>
      (_db.select(_db.billPhotos)
            ..where((t) => t.billId.equals(billId))
            ..orderBy([
              (t) => OrderingTerm.asc(t.sort),
              (t) => OrderingTerm.asc(t.createdAt),
              (t) => OrderingTerm.asc(t.id),
            ]))
          .get();

  Future<int> countPhotos(String billId) async =>
      (await listPhotos(billId)).length;

  /// 批量保存照片并关联到明细；超过剩余上限的部分不再处理。
  ///
  /// 单张失败只计入 failed，不影响其余照片。数据库插入失败时立刻删掉刚
  /// 写入的文件，避免留下数据库无法引用的孤儿文件。
  Future<BillPhotoAddResult> addPhotos(
    String billId,
    List<Uint8List> sources,
  ) async {
    if (sources.isEmpty) {
      return const BillPhotoAddResult(added: 0, failed: 0);
    }
    if (!isSafeBillPhotoSegment(bookId) || !isSafeBillPhotoSegment(billId)) {
      return BillPhotoAddResult(added: 0, failed: sources.length);
    }
    final existing = await listPhotos(billId);
    var sort = existing.isEmpty ? 0 : existing.last.sort + 1;
    var added = 0;
    var failed = 0;
    for (final raw in sources) {
      if (existing.length + added >= maxPhotos) break;
      if (raw.isEmpty) {
        failed++;
        continue;
      }
      final processed = await encodeBillPhoto(raw) ?? raw;
      final photoId = genId();
      final path = newBillPhotoPath(billId, photoId);
      final saved = await saveBillPhotoFile(bookId, path, processed);
      if (saved == null) {
        failed++;
        continue;
      }
      try {
        await _db
            .into(_db.billPhotos)
            .insert(
              BillPhotosCompanion.insert(
                id: photoId,
                billId: billId,
                path: path,
                sort: Value(sort),
                createdAt: nowMs(),
              ),
            );
        sort++;
        added++;
      } catch (_) {
        // 库没写成功：清掉刚保存的文件，数据库里不留下孤儿引用。
        await deleteBillPhotoFile(bookId, path);
        failed++;
      }
    }
    return BillPhotoAddResult(added: added, failed: failed);
  }

  /// 删除单张照片：先删数据库关联，再清理本地文件。
  Future<void> deletePhoto(BillPhoto photo) async {
    await (_db.delete(
      _db.billPhotos,
    )..where((t) => t.id.equals(photo.id))).go();
    await deleteBillPhotoFile(bookId, photo.path);
  }

  /// 读取照片字节；路径非法 / 文件缺失 / 损坏统一返回 null。
  Future<Uint8List?> read(String? relativePath) async {
    if (relativePath == null || relativePath.isEmpty) return null;
    return readBillPhotoFile(bookId, relativePath);
  }

  /// 删除某条明细的整个照片目录（删除明细时由 BillService 调用）。
  Future<void> deleteBillDirectory(String billId) async {
    await deleteBillPhotoDirectory(bookId, billId);
  }

  /// 删除当前账本的全部照片文件（清空数据时用）。
  Future<void> deleteAllForBook() async {
    await deleteBookPhotoDirectory(bookId);
  }
}
