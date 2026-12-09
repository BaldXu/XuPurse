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
uniform vec4 uReflect;   // reflection strength, reflection range, -, -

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

// Soft studio environment for the glass surface reflection. Analytic, so the
// reflection costs no extra texture fetch.
vec3 environment(vec3 direction) {
  float up = clamp(0.5 - direction.y * 0.5, 0.0, 1.0);
  vec3 floorColor = vec3(0.33, 0.37, 0.47);
  vec3 horizon = vec3(0.72, 0.78, 0.90);
  vec3 sky = vec3(0.98, 0.99, 1.0);
  vec3 color = mix(floorColor, horizon, smoothstep(0.0, 0.55, up));
  color = mix(color, sky, smoothstep(0.50, 1.0, up));
  float window = smoothstep(0.56, 0.70, up) *
      (1.0 - smoothstep(0.78, 0.94, up));
  color += vec3(0.22, 0.25, 0.30) * window;
  color += vec3(0.03, 0.045, 0.075) * clamp(direction.x, 0.0, 1.0);
  return color;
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

  // 曲面轮廓 = 一个弹性球体被水平平面逐渐压扁的连续形变。
  //
  // squeeze 是压缩程度：0 = 原始圆弧，1 = 压得最扁。用 smoothstep 而不是
  // 线性，拖动滑块时形变速率在两端连续；整个轮廓只由这一个参数驱动，
  // 不存在「换一档阈值」的跳变。
  float squeeze = clamp(uProfile.x, 0.0, 1.0);
  squeeze = squeeze * squeeze * (3.0 - 2.0 * squeeze);

  // 接触面（中央平坦区）随挤压大面积铺开；斜面同时收窄并贴到最外缘。
  // 曲率全部集中在一圈很窄的「唇边」上，而不是把圆弧削掉一截。
  float plateau = 0.78 * squeeze;
  float bevelScale = mix(1.0, 0.92, squeeze);
  float bevel = max(optics.y * bevelScale, 0.001);
  float edge = clamp(inset / bevel, 0.0, 1.0);

  // 过渡带坐标：x = 0 在平坦区边缘，x = 1 在外缘。
  // plateau 以内的部分是完全水平的接触面（bend = 0）。
  float x = clamp((1.0 - plateau - edge) / max(1.0 - plateau, 1e-3), 0.0, 1.0);

  // 高度曲线的斜率：x^k 在平坦区边缘的值、一阶导、二阶导都为 0，
  // 因此平顶接唇边时位置/切线/曲率都连续；k 越大曲率越往最外缘挤，
  // 形成「大平顶 + 贴边急转」的轮廓，而不是一条斜肩。
  float k = mix(2.5, 5.5, squeeze);
  float elastic = pow(x, k);
  // 唇边增强：只在最外缘 1/4 段叠一点额外弯曲，让极边缘的折射/色散
  // 明显强于中段（苹果玻璃边缘那圈强扭曲感）。smoothstep 在平坦区
  // 一侧为 0，不破坏平顶处的连续性。
  elastic *= 1.0 + 0.35 * squeeze * smoothstep(0.62, 1.0, x);

  // 0 档精确保持原来的圆弧；随着挤压，圆弧平滑地让位给唇边轮廓，
  // 不是把圆弧和另一条曲线硬拼在一起。
  float arc = circleMap(1.0 - edge);
  float bend = mix(arc, elastic, squeeze);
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
  // 压扁时把顶部那层「整体渐变反光」收进上边缘，中间不再有一层薄薄的
  // 拱形高光；圆弧档仍用原来的整面渐变，保证 0 档观感不变。
  float topEdge = (1.0 - smoothstep(0.0, bevel, inset)) *
      smoothstep(0.0, bevel * 2.0, halfSize.y - local.y);
  float topVeil = mix(1.0 - vertical, topEdge, squeeze);
  color = mix(color, vec3(1.0), 0.05 * topVeil * (1.0 - tint.a));
  vec3 surface = mix(color, tint.rgb, tint.a);

  // 表面反射：法线由和折射同一套 bend/bevel 推出，所以反射带会随
  // 曲面轮廓一起变宽/收窄；中间平台 bend=0，fresnel=0，不会糊上一层白。
  float reflectionStrength = clamp(uReflect.x, 0.0, 1.0);
  if (reflectionStrength > 0.001) {
    float reflectionRange = clamp(uReflect.y, 0.0, 1.0);
    // 把 bend 稍微软化，让反射覆盖整个斜面而不只贴在最外一圈；
    // 形状仍由 squeeze/bevel 控制，不会和折射呈现两套曲面。
    float reflectBend = pow(
      clamp(bend, 0.0, 1.0),
      mix(1.0, 0.45, reflectionRange)
    );
    float slope = sqrt(reflectBend) * 2.8;
    vec3 surfaceNormal = normalize(vec3(normal * slope, 1.0));
    vec3 viewDirection = vec3(0.0, 0.0, 1.0);
    vec3 mirror = reflect(-viewDirection, surfaceNormal);
    // 主光压低一点：高光落在斜面肩部，而不是只擦过最外一圈。
    vec3 lightDirection = normalize(vec3(uBarLight.zw, 0.55));
    vec3 halfDirection = normalize(viewDirection + lightDirection);
    float fresnel = pow(1.0 - clamp(surfaceNormal.z, 0.0, 1.0), 1.5);
    float specularTight = pow(
      max(dot(surfaceNormal, halfDirection), 0.0),
      22.0
    );
    float specularSoft = pow(
      max(dot(surfaceNormal, halfDirection), 0.0),
      5.0
    );
    vec3 reflectedEnvironment = environment(mirror);
    float reflectWidth = bevel * mix(0.9, 2.0, reflectionRange);
    float reflectMask = 1.0 -
        smoothstep(0.0, max(reflectWidth, 0.5), inset);
    float weight = reflectionStrength * fresnel;
    surface = mix(
      surface,
      reflectedEnvironment,
      clamp(weight * 0.70, 0.0, 0.70)
    );
    surface += vec3(1.0) *
        (specularTight * 1.10 + specularSoft * 0.22) * weight;
    // 非常克制的内部环境反射：只在曲面带内加一点冷调亮度，不覆盖平台。
    surface += reflectedEnvironment * (0.05 * reflectionStrength * reflectMask);
  }

  // 主光方向统一用底栏的灯光，镜片也共用，避免镜片高光跟着内部参数乱跑。
  vec2 lightDir = normalize(uBarLight.zw + vec2(1e-5));
  float facing = clamp(dot(normal, lightDir), 0.0, 1.0);
  float rimBand = 1.0 - smoothstep(0.0, max(light.y, 0.5), inset);
  // 反射越强，越少依赖原来那圈均匀的白色描边；让方向性的反射接管边缘。
  float legacyHighlight = mix(1.0, 0.62, reflectionStrength);
  float rim = light.x * rimBand * pow(facing, 2.2) * legacyHighlight;
  float hairline = exp(-pow(inset / 0.7, 2.0)) *
      (0.05 + 0.40 * pow(facing, 1.2)) * legacyHighlight;
  float topSurface = clamp(
    (halfSize.y - local.y) / max(halfSize.y, 1.0),
    0.0,
    1.0
  );
  float topShape = mix(topSurface, topEdge, squeeze);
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
