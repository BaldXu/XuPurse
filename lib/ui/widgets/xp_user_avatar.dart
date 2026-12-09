import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/user_profile_provider.dart';

/// 头像图片（base64 → MemoryImage）。按资料变化缓存，避免每次 build 重复解码。
final userAvatarImageProvider = Provider<ImageProvider?>((ref) {
  final b64 = ref.watch(
    userProfileProvider.select((p) => p.avatarBase64),
  );
  if (b64 == null || b64.isEmpty) return null;
  try {
    return MemoryImage(base64Decode(b64));
  } catch (_) {
    return null;
  }
});

/// 用户头像：有图显示图，没图显示用户名首字色块。整块可点（传 [onTap]）。
class XpUserAvatar extends ConsumerWidget {
  const XpUserAvatar({super.key, this.size = 72, this.onTap});

  final double size;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final profile = ref.watch(userProfileProvider);
    final image = ref.watch(userAvatarImageProvider);

    final avatar = CircleAvatar(
      radius: size / 2,
      backgroundColor: colorScheme.primary.withValues(alpha: 0.12),
      foregroundColor: colorScheme.primary,
      backgroundImage: image,
      child: image != null
          ? null
          : Text(
              profile.displayName.characters.first.toUpperCase(),
              style: textTheme.headlineSmall?.copyWith(
                color: colorScheme.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
    );

    if (onTap == null) return avatar;
    return InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: avatar,
    );
  }
}
