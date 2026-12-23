// Puppet test: the sloth alone on a grey card.
//@ exposure = 1.0
//@ power = 1.2
//@ sat = 1.1
#include "../props/sloth.glsl"

uniform float uTurn;
uniform float uClose;
uniform float uLid;

#define NLIGHTS 3
#define M_FLOOR 50.0

void sceneInit() {
  Sloth s = slothRest();
  s.lid = uLid > 0.0 ? uLid : 0.28;
  slothRig(s);
}

vec4 bounds() { return vec4(0, 0.5, 0, 6.0); }
vec4 hero() { return vec4(0, 0.5, 0, 0.75); }

vec2 map(vec3 p) {
  vec2 r = slothMap(rotY(p, uTurn));
  float f = p.y + 0.0;
  if (f < r.x) r = vec2(f, M_FLOOR);
  return r;
}
float fuzz(float id) { return id < 20.0 ? slothFuzz(id) : 0.0; }
Mat material(vec3 p, inout vec3 n, float id) {
  if (id == M_FLOOR) return newMat(rgb(96.0, 100.0, 112.0));
  vec3 q = rotY(p, uTurn), m = rotY(n, uTurn);
  Mat r = slothMat(q, m, id);
  n = rotY(m, -uTurn);
  return r;
}
vec3 sky(vec3 rd) { return rgb(38.0, 44.0, 66.0); }
vec3 ambient(vec3 rd) { return mix(vec3(0.02, 0.025, 0.05), vec3(0.06, 0.08, 0.14), rd.y * 0.5 + 0.5); }

Light getLight(int i) {
  if (i == 0) return Light(vec3(1.9, 2.2, 2.4), 0.45, vec3(1.0, 0.72, 0.42) * 16.0, vec3(0), -1.0);
  if (i == 1) return Light(vec3(-2.0, 2.4, -2.0), 0.5, vec3(0.42, 0.62, 1.0) * 18.0, vec3(0), -1.0);
  return Light(vec3(-2.6, 1.2, 2.2), 0.9, vec3(0.45, 0.55, 0.9) * 3.0, vec3(0), -1.0);
}

Cam camera() {
  if (uClose > 0.5) return Cam(vec3(0.0, 0.88, 2.1), vec3(0, 0.80, 0), 24.0, 0.018, 1.85, 0.0, vec2(0));
  return Cam(vec3(0.0, 0.85, 3.4), vec3(0, 0.52, 0), 26.0, 0.015, 3.2, 0.0, vec2(0));
}
