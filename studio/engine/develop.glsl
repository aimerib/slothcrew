#version 300 es
// develop.glsl: the lab. Bloom, exposure, a filmic curve (AgX), and the grade.
precision highp float;
precision highp sampler2D;

in vec2 vUv;
out vec4 fragColor;

uniform sampler2D uImg;
uniform sampler2D uBloom0;
uniform sampler2D uBloom1;
uniform sampler2D uBloom2;
uniform sampler2D uBloom3;
uniform float uCount;      // samples in uImg
uniform float uExposure;
uniform float uBloomAmt;
uniform float uPower;      // contrast
uniform float uSat;
uniform float uVignette;
uniform vec3 uShadowTint;
uniform vec3 uLightTint;
uniform float uAlpha;      // 1: keep transparency
uniform vec2 uRes2;
uniform vec4 uFrameRect;   // where this crop sits in the full frame, 0..1

float hash(vec2 p) {
  vec3 p3 = fract(vec3(p.xyx) * 0.1031);
  p3 += dot(p3, p3.yzx + 33.33);
  return fract((p3.x + p3.y) * p3.z);
}

vec3 agxCurve(vec3 x) {
  vec3 x2 = x * x, x4 = x2 * x2;
  return 15.5 * x4 * x2 - 40.14 * x4 * x + 31.96 * x4 - 6.868 * x2 * x + 0.4298 * x2 + 0.1191 * x - 0.00232;
}

vec3 agx(vec3 v) {
  const mat3 m = mat3(0.842479062253094, 0.0423282422610123, 0.0423756549057051,
                      0.0784335999999992, 0.878468636469772, 0.0784336,
                      0.0792237451477643, 0.0791661274605434, 0.879142973793104);
  v = m * max(v, vec3(1e-10));
  v = clamp(log2(v), -12.47393, 4.026069);
  return agxCurve((v + 12.47393) / (4.026069 + 12.47393));
}

vec3 agxOut(vec3 v) {
  const mat3 m = mat3(1.19687900512017, -0.0528968517574562, -0.0529716355144438,
                      -0.0980208811401368, 1.15190312990417, -0.0980434501171241,
                      -0.0990297440797205, -0.0989611768448433, 1.15107367264116);
  return m * v;
}

void main() {
  vec4 raw = texture(uImg, vUv) / uCount;
  vec3 c = raw.rgb;
  vec3 b = texture(uBloom0, vUv).rgb * 0.30 + texture(uBloom1, vUv).rgb * 0.27
         + texture(uBloom2, vUv).rgb * 0.24 + texture(uBloom3, vUv).rgb * 0.19;
  c = mix(c, b / uCount, uBloomAmt);
  c *= uExposure;

  vec2 fuv = uFrameRect.xy + vUv * uFrameRect.zw;
  vec2 q = (fuv - 0.5) * 2.0;
  c *= mix(1.0, smoothstep(1.75, 0.35, length(q * vec2(0.9, 1.0))), uVignette);

  c = agx(c);
  float l = dot(c, vec3(0.2126, 0.7152, 0.0722));
  c *= mix(uShadowTint, uLightTint, smoothstep(0.05, 0.75, l));
  c = pow(max(c, vec3(0)), vec3(uPower));
  l = dot(c, vec3(0.2126, 0.7152, 0.0722));
  c = l + uSat * (c - l);
  c = clamp(agxOut(c), 0.0, 1.0);

  // A breath of dither so the night does not band.
  vec2 px = gl_FragCoord.xy;
  c += (hash(px) + hash(px + 17.3) - 1.0) / 255.0 * 0.6;
  fragColor = vec4(clamp(c, 0.0, 1.0), uAlpha > 0.5 ? clamp(raw.a, 0.0, 1.0) : 1.0);
}
