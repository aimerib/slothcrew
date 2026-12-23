// His portrait, for the postage stamp and the browser tab. The moon stands in for a halo.
//@ exposure = 0.98
//@ power = 1.12
//@ sat = 1.2
//@ bloom = 0.06
//@ vignette = 0.0
#include "../props/sloth.glsl"
#include "../props/world.glsl"

uniform float uTab;      // 1: closer, for the browser tab

#define NLIGHTS 4

const vec3 MOON = vec3(0.06, 0.93, -2.6);
const float MOONR = 0.66;

void sceneInit() {
  Sloth s = slothRest();
  s.headAng = vec3(-0.02, uTab > 0.5 ? 0.0 : -0.24, uTab > 0.5 ? 0.0 : 0.05);
  s.handL = vec3(0.30, 0.06, 0.02); s.handR = vec3(-0.30, 0.06, 0.02);
  s.lid = uTab > 0.5 ? 0.16 : 0.30; s.gaze = vec2(uTab > 0.5 ? 0.0 : 0.22, 0.02); s.wind = 0.2;
  slothRig(s);
}

vec4 bounds() { return vec4(0, 0.6, -0.9, 2.6); }
vec4 hero() { return vec4(0, 0.72, 0.04, 0.46); }

vec2 map(vec3 p) {
  vec2 r = slothMap(p);
  vec3 m = p - MOON;
  float d = length(m) - MOONR;
  if (d < r.x) r = vec2(d, W_MOON);
  return r;
}

float fuzz(float id) { return id < 10.0 ? slothFuzz(id) : 0.0; }

Mat material(vec3 p, inout vec3 n, float id) {
  if (id < 10.0) return slothMat(p, n, id);
  vec3 q = normalize(p - MOON);
  Mat m = newMat(rgb(226.0, 218.0, 198.0));
  vec3 v = voronoi(q * 2.3 + 1.7);
  m.emi = mix(rgb(255.0, 236.0, 200.0), rgb(196.0, 190.0, 190.0), smoothstep(0.42, 0.66, fbm(q * 1.9 + 5.0, 4))) * mix(1.0, 0.72, smoothstep(0.42, 0.20, v.x)) * vec3(0.80, 0.74, 0.62) * mix(0.72, 1.0, sat(n.z));
  m.spec = 0.0;
  return m;
}

Light getLight(int i) {
  // his lantern, just out of the picture
  if (i == 0) return Light(vec3(-0.75, 0.42, 1.15), 0.12, vec3(1.0, 0.58, 0.25) * 4.2, vec3(0), -1.0);
  if (i == 1) return Light(vec3(1.5, 1.9, -1.4), 0.5, vec3(0.50, 0.72, 1.0) * 16.0, vec3(0), -1.0);
  if (i == 2) return Light(vec3(1.6, 1.5, 2.2), 0.8, vec3(0.50, 0.56, 0.98) * 3.6, vec3(0), -1.0);
  return Light(vec3(-1.6, 1.8, -1.2), 0.5, vec3(1.0, 0.72, 0.5) * 7.0, vec3(0), -1.0);
}

vec3 sky(vec3 rd) {
  vec3 v = normalize(mix(gLook, rd, 0.2));
  return backdrop(v, rgb(24.0, 34.0, 78.0), rgb(44.0, 84.0, 124.0), rgb(110.0, 160.0, 150.0), -0.22, 0.34);
}
vec3 ambient(vec3 rd) { return mix(vec3(0.03, 0.045, 0.06), vec3(0.04, 0.05, 0.10), smoothstep(-0.4, 0.6, rd.y)); }

Cam camera() {
  if (uTab > 0.5) return Cam(vec3(0.0, 0.78, 3.0), vec3(0.0, 0.765, 0), 11.6, 0.0, 2.8, 0.0, vec2(0));
  return Cam(vec3(0.0, 0.74, 3.0), vec3(0.0, 0.715, 0), 16.0, 0.02, 2.75, 0.0, vec2(0));
}
