import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/user_profile_provider.dart';
import '../layout/xp_page_scaffold_mixin.dart';
import '../tokens/design_tokens.dart';
import '../widgets/xp_card.dart';
import '../widgets/xp_snack.dart';
import '../widgets/xp_user_avatar.dart';

/// 用户设置页：只改用户名与头像（账户切换暂不做）。
///
/// 头像以 256px PNG 的 base64 存 SharedPreferences：桌面与 Web 行为一致，
/// 且随备份的 settings 段一起导出。
class UserProfilePage extends ConsumerStatefulWidget {
  const UserProfilePage({super.key});

  @override
  ConsumerState<UserProfilePage> createState() => _UserProfilePageState();
}

class _UserProfilePageState extends ConsumerState<UserProfilePage>
    with XpPageScaffold<UserProfilePage> {
  late final TextEditingController _nameCtrl;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: ref.read(userProfileProvider).name);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final hasAvatar = ref.watch(userProfileProvider).avatarBase64 != null;

    return buildXpScaffold(
      appBar: AppBar(
        title: const Text('用户设置'),
        actions: [
          TextButton(onPressed: _save, child: const Text('保存')),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          XpSpacing.l,
          XpSpacing.l,
          XpSpacing.l,
          32,
        ),
        children: [
          Center(
            child: Column(
              children: [
                XpUserAvatar(size: 96, onTap: _pickAvatar),
                const SizedBox(height: XpSpacing.xs),
                TextButton(
                  onPressed: _pickAvatar,
                  child: const Text('更换头像'),
                ),
                if (hasAvatar)
                  TextButton(
                    onPressed: () =>
                        ref.read(userProfileProvider.notifier).setAvatar(null),
                    child: Text(
                      '恢复默认头像',
                      style: TextStyle(color: colorScheme.onSurfaceVariant),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: XpSpacing.l),
          XpCard(
            padding: const EdgeInsets.all(XpSpacing.l),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '用户名',
                  style: textTheme.labelMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                TextField(
                  controller: _nameCtrl,
                  maxLength: 16,
                  textInputAction: TextInputAction.done,
                  decoration: const InputDecoration(
                    hintText: UserProfile.defaultName,
                    counterText: '',
                    border: InputBorder.none,
                    isDense: true,
                  ),
                  style: textTheme.titleMedium,
                  onSubmitted: (_) => _save(),
                ),
                Text(
                  '只在本机的「我的」页展示，不上传、不入备份之外的任何地方。',
                  style: textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _save() async {
    await ref.read(userProfileProvider.notifier).setName(_nameCtrl.text);
    if (!mounted) return;
    showXpSnack(context, '已保存');
    Navigator.of(context).pop();
  }

  Future<void> _pickAvatar() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        withData: true,
      );
      final bytes = result?.files.isEmpty ?? true
          ? null
          : result!.files.first.bytes;
      if (bytes == null || !mounted) return;
      final encoded = await _encodeAvatar(bytes);
      if (encoded == null || !mounted) return;
      await ref.read(userProfileProvider.notifier).setAvatar(encoded);
      if (!mounted) return;
      showXpSnack(context, '头像已更新');
    } catch (e) {
      if (!mounted) return;
      showXpSnack(context, '选择头像失败：$e', error: true);
    }
  }

  /// 缩到 256px 宽再编 PNG（头像最大显示 96，3x 屏也够）。
  Future<String?> _encodeAvatar(Uint8List bytes) async {
    final codec = await ui.instantiateImageCodec(bytes, targetWidth: 256);
    final frame = await codec.getNextFrame();
    final data = await frame.image.toByteData(format: ui.ImageByteFormat.png);
    if (data == null) return null;
    return base64Encode(data.buffer.asUint8List());
  }
}
