#version 300 es
// clean.glsl: takes the grain down before developing. Each pixel is averaged with
// others whose neighbourhoods look the same, where "the same" is judged against
// how noisy the film was measured to be there. Wool survives; speckle does not.
precision highp float;
precision highp sampler2D;

in vec2 vUv;
layout(location = 0) out vec4 oCol;
layout(location = 1) out vec4 oVar;

uniform sampler2D uCol;
uniform sampler2D uVar;
uniform sampler2D uAlb;
uniform sampler2D uNrm;
uniform int uStep;
uniform float uK;
uniform float uCount;
uniform float uHalfCount;
uniform int uMode;      // 0 measure, 1 smooth the measurement, 2 filter, 3 undo

vec3 squash(vec3 c) { return c / (1.0 + max(c.r, max(c.g, c.b))); }
vec3 unsquash(vec3 c) { return c / max(1.0 - max(c.r, max(c.g, c.b)), 1e-3); }

ivec2 lim;
ivec2 cl(ivec2 p) { return clamp(p, ivec2(0), lim); }

void main() {
  ivec2 p = ivec2(gl_FragCoord.xy);
  lim = textureSize(uCol, 0) - 1;

  if (uMode == 0) {
    vec4 s = texelFetch(uCol, p, 0), h = texelFetch(uVar, p, 0);
    vec3 a = squash(max(h.rgb, 0.0) / uHalfCount), b = squash(max(s.rgb - h.rgb, 0.0) / (uCount - uHalfCount));
    vec3 c = squash(max(s.rgb, 0.0) / uCount);
    // Fireflies: nothing may be far brighter than everything around it.
    vec3 hi = vec3(0);
    for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) if (x != 0 || y != 0)
      hi = max(hi, squash(texelFetch(uCol, cl(p + ivec2(x, y)), 0).rgb / uCount));
    c = min(c, hi * 1.25 + 0.004);
    oCol = vec4(c, s.a / uCount);
    oVar = vec4((a - b) * (a - b) * 0.25, 1.0);
    return;
  }
  if (uMode == 1) {
    vec3 v = vec3(0); float n = 0.0;
    for (int y = -3; y <= 3; y++) for (int x = -3; x <= 3; x++) {
      float g = exp(-float(x * x + y * y) / 7.0);
      v += texelFetch(uVar, cl(p + ivec2(x, y)), 0).rgb * g; n += g;
    }
    oCol = texelFetch(uCol, p, 0);
    oVar = vec4(v / n, 1.0);
    return;
  }
  if (uMode == 3) {
    vec4 c = texelFetch(uCol, p, 0);
    oCol = vec4(unsquash(c.rgb), c.a);
    oVar = vec4(0);
    return;
  }

  vec3 cp[9], vp[9];
  for (int i = 0; i < 9; i++) {
    ivec2 o = ivec2(i % 3 - 1, i / 3 - 1);
    cp[i] = texelFetch(uCol, cl(p + o), 0).rgb;
    vp[i] = texelFetch(uVar, cl(p + o), 0).rgb;
  }
  vec4 al = texelFetch(uAlb, p, 0), nl = texelFetch(uNrm, p, 0);
  vec3 a0 = sqrt(max(al.rgb / al.a, 0.0)), n0 = nl.rgb / nl.a;

  const float ker[3] = float[3](0.375, 0.25, 0.0625);
  vec4 c = vec4(0);
  vec3 v = vec3(0);
  float n = 0.0;
  for (int y = -2; y <= 2; y++) for (int x = -2; x <= 2; x++) {
    ivec2 q = p + ivec2(x, y) * uStep;
    if (any(lessThan(q, ivec2(0))) || any(greaterThan(q, lim))) continue;
    float d = 0.0;
    for (int i = 0; i < 9; i++) {
      ivec2 o = ivec2(i % 3 - 1, i / 3 - 1);
      vec3 cq = texelFetch(uCol, cl(q + o), 0).rgb, vq = texelFetch(uVar, cl(q + o), 0).rgb;
      vec3 e = cp[i] - cq;
      d += dot((e * e - (vp[i] + min(vp[i], vq))) / (3e-7 + uK * uK * (vp[i] + vq)), vec3(1.0 / 3.0));
    }
    float w = exp(-max(d / 9.0, 0.0)) * ker[abs(x)] * ker[abs(y)];
    vec4 aq = texelFetch(uAlb, q, 0), nq = texelFetch(uNrm, q, 0);
    vec3 da = a0 - sqrt(max(aq.rgb / aq.a, 0.0)), dn = n0 - nq.rgb / nq.a;
    w *= exp(-dot(da, da) / 0.018 - dot(dn, dn) / 0.35);
    c += texelFetch(uCol, q, 0) * w;
    v += texelFetch(uVar, q, 0).rgb * w * w;
    n += w;
  }
  oCol = n > 0.0 ? c / n : texelFetch(uCol, p, 0);
  oVar = vec4(n > 0.0 ? v / (n * n) : vp[4], 1.0);
}
