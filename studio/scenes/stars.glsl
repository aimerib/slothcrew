// Brass stars, to hang in the margins of the quieter pages. Eight frames are eight
// different stars; the threads they hang by are drawn by the page. Shoot with --alpha.
//@ exposure = 1.15
//@ power = 1.12
//@ sat = 1.2
//@ bloom = 0.0
//@ vignette = 0.0
#include "../props/world.glsl"

#define NLIGHTS 3

void sceneInit() {}

vec4 bounds() { return vec4(0, 0, 0, 0.5); }
vec4 hero() { return vec4(0, 0, 0, 0.3); }

vec3 turned(vec3 p) {
  vec4 h = cellRnd(vec3(float(uFrame), 3.0, 5.0));
  p = rotZ(p, (h.x - 0.5) * 0.5);
  return rotY(p, (h.y - 0.5) * 1.5);
}

vec2 map(vec3 p) {
  float size = 0.13 + 0.035 * cellRnd(vec3(float(uFrame), 9.0, 1.0)).z;
  return vec2(star(turned(p + vec3(0, size - 0.2, 0)), size), W_STAR);
}
float fuzz(float id) { return 0.0; }
Mat material(vec3 p, inout vec3 n, float id) { return worldMat(p + float(uFrame) * 2.7, n, id); }

Light getLight(int i) {
  if (i == 0) return Light(vec3(-0.9, -0.9, 1.6), 0.4, vec3(1.0, 0.66, 0.34) * 7.0, vec3(0), -1.0);
  if (i == 1) return Light(vec3(1.2, 1.4, 1.2), 0.5, vec3(0.55, 0.70, 1.0) * 6.0, vec3(0), -1.0);
  return Light(vec3(-1.2, 1.5, -1.0), 0.5, vec3(0.8, 0.85, 1.0) * 9.0, vec3(0), -1.0);
}
vec3 sky(vec3 rd) { return vec3(0.0); }
vec3 ambient(vec3 rd) { return mix(vec3(0.10, 0.07, 0.04), vec3(0.06, 0.08, 0.14), rd.y * 0.5 + 0.5); }
Cam camera() { return Cam(vec3(0, 0, 4.0), vec3(0), 6.2, 0.0, 4.0, 0.0, vec2(0)); }
