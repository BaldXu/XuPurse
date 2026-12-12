import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

/// 组件级玻璃档位：开 = 最高档，关 = 最低档。
///
/// - `premium`：多 pass 真折射 + 色散 + 曲面高光（Impeller 原生效果）。
/// - `minimal`：完全不跑着色器，只留 `BackdropFilter` 模糊——即普通磨砂。
///
/// 设置页里每个组件只有一个开关，不暴露中间档：开关只有「真玻璃」与
/// 「磨砂」两种语义；中间档（standard，单 pass 轻量着色器）留给 Web/桌面
/// 这类平台，由组件自己按平台能力决定。
GlassQuality glassQualityFor(bool detailed) =>
    detailed ? GlassQuality.premium : GlassQuality.minimal;
