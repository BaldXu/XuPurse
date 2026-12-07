#version 460 core
#include <flutter/runtime_effect.glsl>

// Liquid glass optics for XuPurse.
//
// This shader is painted over a captured picture of the page (see
// lib/ui/liquid_glass/glass_nav_bar.dart). It samples that picture directly,
// which keeps the same optics working on Impeller and on Skia (web/desktop).
//
// All lengths are logical pixels in the glass widget's coordinate space.
//
// Every uniform is a vec4 so the layout stays on 4-float boundaries.

precision highp float;

uniform vec4 uPage;      // page size (width, height, -, -)
uniform vec4 uBar;       // bar rect: x, y, width, height
uniform vec4 uBarOptics; // corner radius, bevel, refraction, dispersion
uniform vec4 uBarTint;   // rgb, alpha (surface veil)
uniform vec4 uBarLight;  // rim strength, rim width, light x, light y
uniform vec4 uLens;      // lens rect: x, y, width, height (width <= 0 hides)
uniform vec4 uLensOptics;
uniform vec4 uLensLight; // rim strength, rim width, tint alpha, top shine
uniform vec4 uGlow;      // touch center x,y, strength, reach
uniform vec4 uAdjust;    // saturation, contrast, blur radius, -
uniform vec4 uProfile;   // surface profile: 0 = arc, 1 = flat-top droplet

uniform sampler2D uTexture;

out vec4 fragColor;

const vec3 kLuma = vec3(0.2126, 0.7152, 0.0722);

float sdRoundRect(vec2 p, vec2 halfSize, float radius) {
  float r = clamp(radius, 0.0, min(halfSize.x, halfSize.y));
  vec2 q = abs(p) - (halfSize - vec2(r));
  return length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - r;
}

float circleMap(float x) {
  float c = clamp(x, 0.0, 1.0);
  return 1.0 - sqrt(max(0.0, 1.0 - c * c));
}

vec4 pageAt(vec2 point) {
  vec2 uv = point / max(uPage.xy, vec2(1.0));
  return texture(uTexture, clamp(uv, vec2(0.0), vec2(1.0)));
}

vec3 straight(vec4 color) {
  return color.a > 0.001 ? color.rgb / color.a : color.rgb;
}

vec3 blurred(vec2 point) {
  float radius = max(uAdjust.z, 0.0);
  vec3 base = straight(pageAt(point));
  if (radius < 0.25) {
    return base;
  }
  // 5x5 高斯核：环形采样会在文字边缘留下「重影」，网格加高斯权重更均匀。
  float sigma = max(radius * 0.5, 0.5);
  float step = radius * 0.5;
  vec3 sum = vec3(0.0);
  float weightSum = 0.0;
  for (int y = -2; y <= 2; y++) {
    for (int x = -2; x <= 2; x++) {
      vec2 offset = vec2(float(x), float(y)) * step;
      float weight = exp(-0.5 * dot(offset, offset) / (sigma * sigma));
      sum += straight(pageAt(point + offset)) * weight;
      weightSum += weight;
    }
  }
  return sum / weightSum;
}

// One glass shape. Returns straight-alpha color; alpha is the coverage.
vec4 shade(
  vec2 point,
  vec4 rect,
  vec4 optics,
  vec4 tint,
  vec4 light,
  float topShine,
  float glowStrength
) {
  vec2 halfSize = rect.zw * 0.5;
  vec2 local = point - rect.xy - halfSize;
  float radius = optics.x;
  float distance = sdRoundRect(local, halfSize, radius);
  float inset = max(-distance, 0.0);
  float aa = clamp(0.5 - distance, 0.0, 1.0);

  // Outward normal from central differences of the field.
  float e = 0.75;
  vec2 normal = normalize(vec2(
    sdRoundRect(local + vec2(e, 0.0), halfSize, radius) -
        sdRoundRect(local - vec2(e, 0.0), halfSize, radius),
    sdRoundRect(local + vec2(0.0, e), halfSize, radius) -
        sdRoundRect(local - vec2(0.0, e), halfSize, radius)
  ) + vec2(1e-5));

  // 0.8 次幂让前 1/4 档的「开始变平」更容易看出来，同时保证 0/100
  // 两端仍然精确落在圆弧 / 平顶液滴上。
  float profile = pow(clamp(uProfile.x, 0.0, 1.0), 0.8);

  // 曲面轮廓：0 保持原来的整圈圆弧斜面；越大斜面越窄，中间越接近平面。
  // 这里只改变曲面的分布，不提高折射强度上限，避免变成「单纯加折射」。
  float bevelScale = mix(1.0, 0.46, profile);
  float bevel = max(optics.y * bevelScale, 0.001);
  float edge = clamp(inset / bevel, 0.0, 1.0);

  // edge=0 在边缘，edge=1 在斜面内侧。圆弧曲线在边缘最陡；
  // 平顶液滴用 (1-edge)^3：内侧以零斜率接到平台，边缘圆润地收住。
  float arcProfile = circleMap(1.0 - edge);
  float flatTopProfile = pow(max(1.0 - edge, 0.0), 3.0);
  float bend = mix(arcProfile, flatTopProfile, profile);
  vec2 shift = -normal * (optics.z * bend);

  vec3 color = blurred(point + shift);

  // 保留背景模糊；折射位移仍作用于模糊后的采样，避免文字变清晰后
  // 看起来像透明贴纸而不是玻璃。液滴额外读取少量锐利边缘以增强透镜感。
  if (optics.z < 0.0) {
    vec3 sharpColor = straight(pageAt(point + shift));
    float edgeMix = (1.0 - edge) * (1.0 - edge);
    color = mix(color, sharpColor, clamp(edgeMix * 0.18, 0.0, 0.18));
  }

  float dispersion = optics.w * bend;
  if (dispersion > 0.01) {
    vec2 dir = normalize(shift + normal * 1e-4);
    vec3 fringed = color;
    fringed.r = straight(pageAt(point + shift + dir * dispersion)).r;
    fringed.b = straight(pageAt(point + shift - dir * dispersion)).b;
    color = mix(color, fringed, clamp(bend * 1.15, 0.0, 1.0));
  }

  color = mix(vec3(dot(color, kLuma)), color, uAdjust.x);
  color = (color - 0.5) * uAdjust.y + 0.5;

  // A touch more light at the top, as glass catches a window.
  float vertical = clamp(
    (local.y + halfSize.y) / max(halfSize.y * 2.0, 1.0),
    0.0,
    1.0
  );
  // 平顶时把顶部那层「整体渐变反光」收进上边缘，中间不再有一层薄薄的
  // 拱形高光；圆弧档仍用原来的整面渐变，保证 0 档观感不变。
  float topEdge = (1.0 - smoothstep(0.0, bevel, inset)) *
      smoothstep(0.0, bevel * 2.0, halfSize.y - local.y);
  float topVeil = mix(1.0 - vertical, topEdge, profile);
  color = mix(color, vec3(1.0), 0.05 * topVeil * (1.0 - tint.a));
  vec3 surface = mix(color, tint.rgb, tint.a);

  vec2 lightDir = normalize(vec2(light.z, light.w));
  float facing = clamp(dot(normal, lightDir), 0.0, 1.0);
  float rimBand = 1.0 - smoothstep(0.0, max(light.y, 0.5), inset);
  float rim = light.x * rimBand * pow(facing, 2.2);
  float hairline = exp(-pow(inset / 0.7, 2.0)) * (0.05 + 0.40 * pow(facing, 1.2));
  float topSurface = clamp(
    (halfSize.y - local.y) / max(halfSize.y, 1.0),
    0.0,
    1.0
  );
  float topShape = mix(topSurface, topEdge, profile);
  float top = topShine * topShape * (0.55 + 0.45 * facing);
  float glow = glowStrength *
      (1.0 - smoothstep(0.0, max(uGlow.w, 1.0), length(point - uGlow.xy)));
  float bottomShade = 0.06 * rimBand *
      smoothstep(0.0, 1.0, local.y / max(halfSize.y, 1.0));

  vec3 lit = surface +
      vec3(rim * 0.9 + hairline + top * 0.4 + glow * 0.35) -
      vec3(bottomShade);
  return vec4(lit, aa);
}

void main() {
  vec2 point = FlutterFragCoord().xy;

  vec4 bar = shade(point, uBar, uBarOptics, uBarTint, uBarLight, 0.10, uGlow.z);

  vec4 lens = vec4(0.0);
  if (uLens.z > 0.5) {
    lens = shade(
      point,
      uLens,
      uLensOptics,
      vec4(vec3(0.50), uLensLight.z),
      uLensLight,
      uLensLight.w,
      0.0
    );
  }

  // 液滴是浮在底栏玻璃之上的一层：保留底栏自己的模糊表面，
  // 液滴半透明叠加，而不是把底栏挖掉一块。
  float lensAlpha = lens.a * 0.78;
  float alpha = lensAlpha + bar.a * (1.0 - lensAlpha);
  vec3 color = alpha > 0.0
      ? (lens.rgb * lensAlpha + bar.rgb * bar.a * (1.0 - lensAlpha)) / alpha
      : vec3(0.0);
  fragColor = vec4(color * alpha, alpha);
}
