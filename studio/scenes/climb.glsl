// The sloth on the thread under the site's header, going hand over hand to the right.
// Twelve frames move him one STRIDE; the page slides the sprite along to match, so his
// claws stay where they took hold. Shoot with --alpha.
//@ exposure = 1.25
//@ power = 1.12
//@ sat = 1.22
//@ bloom = 0.05
//@ vignette = 0.0
#include "../props/sloth.glsl"
#include "../props/lantern.glsl"

#define NLIGHTS 5

const float HANG = 0.345;                   // from his back to the thread
const vec3 AT = vec3(-0.47, -HANG, 0.0);
const vec3 LAMP = vec3(0.10, -HANG - 0.115, 0.055);  // off the end of his scarf
const float STRIDE = 0.36;

// He is posed standing, with his arms and legs held out in front of him, and then the
// whole of him is laid on his back: his up is our right, his front is our up.
vec3 his(vec3 p) { return p.zxy; }
vec3 ours(vec3 p) { return p.yzx; }

// Where a limb is in its step: how far along, and how far off the thread
vec2 pace(float phase) {
  float u = fract(float(uFrame) / 12.0 + phase), a = STRIDE * 0.375;
  if (u < 0.75) return vec2(mix(a, -a, u / 0.75), 0.0);
  float v = (u - 0.75) / 0.25;
  return vec2(mix(-a, a, v * v * (3.0 - 2.0 * v)), sin(PI * v));
}

#define SWING MARK(40)

void sceneInit() {
  float beat = float(uFrame) * TAU / 12.0, bob = 0.010 * sin(beat * 2.0);
  Sloth s = slothRest();
  s.hip = vec3(0, 0.25, 0.02 + bob); s.chest = vec3(0, 0.485, -0.02 - bob); s.head = vec3(0.045, 0.775, 0.06 + bob * 0.6);
  // looking at us, a little ahead, the right way up
  s.headAng = vec3(-0.42 + 0.05 * sin(beat), 1.40, 1.50 + 0.05 * sin(beat + 1.0));
  vec2 hl = pace(0.0), fr = pace(0.25), hr = pace(0.50), fl = pace(0.75);
  float reach = 0.235;
  s.handL = vec3(0.055, 0.70 + hl.x, reach - 0.13 * hl.y); s.handR = vec3(-0.055, 0.70 + hr.x, reach - 0.13 * hr.y);
  s.footL = vec3(0.055, 0.14 + fl.x * 0.9, reach + 0.030 - 0.10 * fl.y); s.footR = vec3(-0.055, 0.14 + fr.x * 0.9, reach + 0.030 - 0.10 * fr.y);
  s.poleHL = vec3(1.0, -0.4, -0.3); s.poleHR = vec3(-1.0, -0.4, -0.3);
  s.poleFL = vec3(1.0, 0.5, 0.2); s.poleFR = vec3(-1.0, 0.5, 0.2);
  s.clawHL = vec3(0, 0.1, 1); s.wideHL = vec3(0, 1, 0);
  s.clawHR = vec3(0, 0.1, 1); s.wideHR = vec3(0, -1, 0);
  s.clawFL = vec3(0, -0.1, 1); s.wideFL = vec3(0, 1, 0);
  s.clawFR = vec3(0, -0.1, 1); s.wideFR = vec3(0, -1, 0);
  s.curl = 0.85; s.lid = 0.30; s.gaze = vec2(0.25, 0.0); s.wind = 0.3 * sin(beat);
  slothRig(s);
  float a = 0.13 * sin(beat - 0.7);
  SETMARK(40, vec4(cos(a), sin(a), 0, 0));
}

vec4 bounds() { return vec4(0, -0.38, 0, 1.2); }
vec4 hero() { return vec4(0.05, -0.38, 0, 0.72); }

vec3 lamped(vec3 p) { p -= LAMP; p.xy = mat2(SWING.x, -SWING.y, SWING.y, SWING.x) * p.xy; return p; }

vec2 map(vec3 p) {
  vec2 r = slothMap(his(p - AT)), l = lanternMap(lamped(p));
  return l.x < r.x ? l : r;
}

float fuzz(float id) { return id < 10.0 ? slothFuzz(id) : 0.0; }

Mat material(vec3 p, inout vec3 n, float id) {
  if (id >= 10.0) return lanternMat(lamped(p), n, id);
  vec3 m = his(n);
  Mat r = slothMat(his(p - AT), m, id);
  n = ours(m);
  return r;
}

Light getLight(int i) {
  if (i == 0) {
    vec3 f = LANTERN_FLAME;
    f.xy = f.xy * mat2(SWING.x, -SWING.y, SWING.y, SWING.x);
    return Light(LAMP + f, 0.022, LANTERN_COLOR * 1.5, vec3(0), -1.0);
  }
  if (i == 1) return Light(vec3(1.4, 0.9, 2.6), 0.5, vec3(1.0, 0.78, 0.52) * 15.0, vec3(0), -1.0);
  if (i == 2) return Light(vec3(-1.6, 1.6, -1.6), 0.5, vec3(0.50, 0.68, 1.0) * 26.0, vec3(0), -1.0);
  if (i == 3) return Light(vec3(1.9, -1.4, -1.5), 0.5, vec3(0.40, 0.60, 1.0) * 12.0, vec3(0), -1.0);
  return Light(vec3(-2.2, -0.4, 2.4), 0.9, vec3(0.55, 0.62, 0.95) * 5.0, vec3(0), -1.0);
}

vec3 sky(vec3 rd) { return vec3(0.0); }
vec3 ambient(vec3 rd) { return mix(vec3(0.05, 0.05, 0.08), vec3(0.09, 0.10, 0.16), rd.y * 0.5 + 0.5); }

Cam camera() { return Cam(vec3(0.0, -0.47, 6.0), vec3(0.0, -0.47, 0.0), 11.0, 0.0, 6.0, 0.0, vec2(0)); }
