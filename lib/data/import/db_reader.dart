import 'dart:convert';
import 'dart:typed_data';

import 'package:sqlite3/common.dart';

import 'db_reader_platform_io.dart'
    if (dart.library.js_interop) 'db_reader_platform_web.dart'
    as platform;

/// 打开内存中的第三方 .db 文件字节流（跨平台：Native 走 FFI，Web 走 WASM）。
///
/// 通过 sqlite3 包的 [InMemoryFileSystem] 把字节流挂载为虚拟文件后以只读方式打开，
/// 使用方读取完所有表后必须调用 [CommonDatabase.dispose] 释放连接。
/// Web 端首次调用需异步加载 sqlite3.wasm，故返回 [Future]。
Future<CommonDatabase> openDatabaseFromBytes(Uint8List bytes) {
  return platform.openDatabaseFromBytes(bytes);
}

// ---------- 通用查询与行值安全读取（sqlite3 返回 int/double/String/Uint8List/null） ----------

/// 执行 SELECT 并返回行列表；表不存在或 SQL 失败返回空列表（防御第三方库结构差异）。
List<Map<String, Object?>> queryRows(CommonDatabase db, String sql) {
  try {
    final result = db.select(sql);
    return [for (final row in result) Map<String, Object?>.from(row)];
  } catch (_) {
    return [];
  }
}

int? asInt(Object? v) => switch (v) {
  int i => i,
  // sqlite3 WASM 对超出 JS 安全整数（2^53）的 INTEGER 返回 BigInt（钱迹 billid
  // 是 19 位毫秒级 ID），不处理会导致 asInt 返回 null 把账单整条跳过。
  BigInt b => b.toInt(),
  double d => d.round(),
  String s => int.tryParse(s.trim()),
  _ => null,
};

double? asDouble(Object? v) => switch (v) {
  int i => i.toDouble(),
  BigInt b => b.toDouble(),
  double d => d,
  String s => double.tryParse(s.trim()),
  _ => null,
};

/// 大整数 ID 的精确十进制文本（幂等映射 key 用）。
///
/// 先转 int 再拼字符串在 Web 上会丢低位（JS number 只有 2^53 精度），这里对
/// BigInt / 字符串原样保留；无有效值返回空串。
String asIdString(Object? v) => switch (v) {
  int i => '$i',
  BigInt b => b.toString(),
  String s => s.trim(),
  _ => '',
};

String asString(Object? v) => v?.toString() ?? '';

bool asBool(Object? v) => v == 1 || v == true || v == '1';

/// 安全解析 JSON 字符串为 Map；非法或空返回 {}。
Map<String, Object?> safeParseJson(Object? v) {
  if (v is! String || v.isEmpty) return {};
  try {
    final decoded = jsonDecode(v);
    if (decoded is Map) {
      return decoded.map((k, value) => MapEntry(k.toString(), value));
    }
    return {};
  } catch (_) {
    return {};
  }
}
