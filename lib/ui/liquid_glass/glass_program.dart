import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';

/// 一次性加载液态玻璃着色器（画笔模式，采样捕获层给的页面图）。
abstract final class GlassProgram {
  static ui.FragmentProgram? program;
  static bool failed = false;

  static bool get ready => program != null && !failed;

  static Future<void> load() async {
    if (program != null || failed) {
      return;
    }
    try {
      program = await ui.FragmentProgram.fromAsset('shaders/glass_panel.frag');
    } catch (error) {
      failed = true;
      debugPrint('Liquid glass shader failed to load: $error');
    }
  }
}
