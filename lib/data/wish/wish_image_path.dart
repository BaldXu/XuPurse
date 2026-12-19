/// 愿望图片路径约定。
///
/// 数据库只保存这里的相对路径，文件本体位于应用私有目录 / 浏览器 OPFS，
/// 不进入数据库备份。路径限制在 `wish_images/` 下一层，防止备份里的脏
/// 路径越界删除应用其他文件。
const String kWishImageDir = 'wish_images';

final RegExp _safeName = RegExp(r'^[A-Za-z0-9._-]+$');

bool isSafeWishImagePath(String? path) {
  if (path == null) return false;
  final parts = path.split('/');
  if (parts.length != 2 || parts[0] != kWishImageDir) return false;
  final name = parts[1];
  if (name.isEmpty || name == '.' || name == '..') return false;
  return _safeName.hasMatch(name);
}

String newWishImagePath(String id) => '$kWishImageDir/$id.png';
