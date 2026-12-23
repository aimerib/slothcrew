// Chapter III. Choir practice, which nobody asked for, on a ball of wool.
//@ exposure = 1.0
//@ power = 1.18
//@ sat = 1.22
//@ bloom = 0.09
//@ vignette = 0.45
//@ print 0 = You’re | American Typewriter | bold
//@ print 1 = late. | American Typewriter | bold
//@ print 2 = a sloth | Bradley Hand | bold
//@ print 3 = who is | Bradley Hand | bold
//@ print 4 = early | Bradley Hand | bold
//@ print 5 = CARDMAKER | American Typewriter | bold
#include "../props/sloth.glsl"
#include "../props/lantern.glsl"
#include "../props/world.glsl"
#include "../props/birds.glsl"

uniform float uPortrait;     // 1: the tall crop for phones

#define NLIGHTS 6
#define HAZE

const vec3 SEAT = vec3(0.02, -0.03, 0.05);
const float YAW = 1.36;                       // he has his side to us, the better to see the card
#define LAMP MARK(80).xyz

vec3 toHim(vec3 w) { return rotY(w, -YAW); }  // a direction in the room, from where he sits
vec3 seated(vec3 p) { return toHim(p - SEAT); }

// He is not convinced, and one eyebrow has come down to say so
float gDoubt;
vec3 doubt(vec3 p) {
  vec3 h = slothHead(p);
  gDoubt = exp(-sq((h.y - 0.080) / (h.y > 0.080 ? 0.028 : 0.045))) * smoothstep(0.08, 0.15, h.z) * smoothstep(0.015, 0.045, h.x) * smoothstep(0.19, 0.14, h.x);
  return p + SL_headM[1] * (0.010 + 0.45 * (0.09 - h.x)) * gDoubt;
}

vec3 along(vec3 a, vec3 b, vec3 c, float t) { return mix(mix(a, b, t), mix(b, c, t), t); }
vec3 dirAt(float x, float z) { return normalize(vec3(x, sqrt(BALLR * BALLR - x * x - z * z), z)); }

void sceneInit() {
  // twelve frames of practice: one long note, two squawks, a nod
  float beat = float(uFrame) * TAU / 12.0, sway = 0.5 - 0.5 * cos(beat), squawk = 0.5 - 0.5 * cos(beat * 2.0);

  Sloth s = slothRest();
  s.hip = vec3(0.0, 0.150, 0.0); s.chest = vec3(0.0, 0.365, -0.060); s.head = vec3(0.01, 0.652, -0.040);
  s.headAng = vec3(0.06, -0.72, 0.15);

  // the card, held as far off as he can get it, and a little towards the lens
  vec3 C = SEAT + rotY(vec3(0.0, 0.555, 0.485), YAW), n = normalize(vec3(-0.66, 0.08, 0.75));
  vec3 u = normalize(vec3(0.05, 1.0, 0.0)); u = normalize(u - n * dot(u, n));
  vec3 t = cross(u, n);
  SETMARK(85, vec4(C, 0)); SETMARK(86, vec4(t, 0)); SETMARK(87, vec4(u, 0));
  s.handR = seated(C + t * 0.146 - u * 0.196 + n * 0.088); s.poleHR = vec3(-0.5, -1.0, -0.2);
  s.clawHR = toHim(u); s.wideHR = toHim(t);
  s.handL = seated(C - t * 0.244 - u * 0.058 + n * 0.072); s.poleHL = vec3(0.8, -0.9, -0.2);
  s.clawHL = toHim(t); s.wideHL = toHim(-u);

  s.footL = vec3(0.080, 0.020, 0.335); s.poleFL = vec3(0.2, 1.0, 0.1); s.clawFL = vec3(0.05, 0.90, 0.35);
  s.footR = vec3(-0.270, -0.005, 0.300); s.poleFR = vec3(-0.3, 1.0, 0.2); s.clawFR = vec3(-0.35, 0.90, 0.20);
  s.wideFR = vec3(-0.80, 0.0, -0.60);
  s.gaze = vec2(1.0, -0.35); s.lid = 0.37; s.smile = -0.22; s.wind = 0.05; s.curl = 0.5;
  slothRig(s);

  // the lantern, for footlights
  vec3 g = onWool(dirAt(0.52, 0.62));
  SETMARK(80, vec4(g + vec3(0.0, 0.340, 0.0), 0));

  // thrasher, leading
  vec3 at = along(ARCH2, ARCH3, ARCH4, 0.60);
  perch(0, 0.96, at, ARCH4 - ARCH2, 0.039, 0.155, facing(-0.85, 0.55, 0.05), vec3(0.0, 0.165, 0.110), facing(-0.95, 0.50, 0.10), 1.0 - 0.75 * sway, -0.25, 0.25);
  // mockingbird, being him
  at = along(SIDE0, SIDE1, SIDE2, 0.62);
  perch(1, 0.88, at, SIDE2 - SIDE1, 0.036, 0.140, facing(1.05, 0.50, 0.0), vec3(0.0, 0.158, 0.105), facing(0.92, -0.08 - 0.30 * sway, 0.22), 0.0, 0.70, 0.0);
  SETMARK(89, vec4(BM(1, 0).xyz + vec3(0.205, 0.070, 0.090), 0)); SETMARK(90, vec4(t, 0)); SETMARK(91, vec4(u, 0));
  // catbird, on the nearest tree
  at = SEAT + rotY(SL_head + SL_headM * vec3(-0.02, 0.0, -0.02), YAW);
  perch(2, 0.74, at, vec3(0.4, 0.0, -0.9), 0.232, 0.135, facing(1.00, 0.35, 0.0), vec3(0.0, 0.155, 0.105), facing(1.05, 0.16, 0.0), 0.12, 0.30, 0.10);
  // magpie, minding
  vec3 d = dirAt(-0.72, 0.52), hill = normalize(vec3(0, 1, 0) - d * d.y);
  at = onWool(d);
  at += d * 0.5 * (dot(onWool(normalize(at + hill * 0.044 - BALL)), d) + dot(onWool(normalize(at - hill * 0.044 - BALL)), d) - 2.0 * dot(at, d));
  perch(3, 1.10, at + d * (0.012 - 0.30), hill, 0.30, 0.165, facing(0.72, 0.14, 0.0), vec3(0.0, 0.170, 0.105), facing(1.15, -0.20, 0.18), 0.0, 0.30, 0.0);
  // jackdaw, looking at you
  perch(4, 0.98, KNOB, vec3(1.0, 0.0, -0.5), 0.048, 0.150, facing(0.55, 0.50, 0.0), vec3(0.0, 0.150, 0.100), facing(0.12, 0.02, -0.14), 0.55 - 0.42 * squawk, -0.15, 0.05);

  SETMARK(83, vec4(onWool(dirAt(-0.27, 0.72)), 0));

  // the press, sinking in
  d = dirAt(uPortrait > 0.5 ? 0.82 : 0.89, 0.32);
  vec3 up = normalize(d + vec3(0.0, 0.70, 0.0)), px = normalize(cross(up, vec3(-0.25, 0.0, 1.0)));
  vec3 base = onWool(d) + up * 0.020;
  SETMARK(81, vec4(base, 0)); SETMARK(82, vec4(px, 0)); SETMARK(84, vec4(up, 0));
  SETMARK(88, vec4(base + mat3(px, up, cross(px, up)) * LEVER + vec3(0.0, -0.180, 0.012), 0));
}

vec4 bounds() { return vec4(0.0, 0.25, 0.0, 2.25); }
vec4 hero() { return vec4(0.20, 0.48, 0.20, 0.95); }

vec2 map(vec3 p) {
  vec2 r = vec2(wool(p), B_WOOL);
  vec2 s = slothMap(doubt(seated(p)));
  s.x *= 1.0 - 0.55 * smoothstep(0.0, 0.3, gDoubt);
  if (s.x < r.x) r = s;
  s = lanternMap(p - LAMP);
  if (s.x < r.x) r = s;
  r = branches(p, r);
  r = needle(p, r);
  r = choir(p, r);
  r = hoard(p, r);
  r = press(p, r);
  r = ticket(p, r);
  r = notes(p, r);
  return card(p, r);
}

float fuzz(float id) { return id < 10.0 ? slothFuzz(id) : (id < 50.0 ? worldFuzz(id) : birdFuzz(id)); }

Mat material(vec3 p, inout vec3 n, float id) {
  if (id < 10.0) {
    vec3 m = toHim(n);
    Mat r = slothMat(doubt(seated(p)), m, id);
    n = rotY(m, YAW);
    return r;
  }
  if (id < 20.0) return lanternMat(p - LAMP, n, id);
  if (id < 50.0) {
    if (id == W_BARK) branches(p, vec2(1e3, 0.0));
    return worldMat(p, n, id);
  }
  return birdMat(p, n, id);
}

// ---- light ----------------------------------------------------------------------------

Light getLight(int i) {
  if (i == 0) return Light(LAMP + LANTERN_FLAME, 0.022, LANTERN_COLOR * 1.8, vec3(0), -1.0);
  // cold, high, from behind
  if (i == 1) return Light(vec3(-2.0, 3.5, -3.5), 0.55, vec3(0.42, 0.68, 1.0) * 105.0, vec3(0), -2.0);
  if (i == 2) return Light(vec3(3.2, 2.6, -2.6), 0.55, vec3(0.42, 0.66, 1.0) * 46.0, vec3(0), -2.0);
  // the big blue silk over the set
  if (i == 3) return Light(vec3(-4.0, 3.4, 5.0), 1.6, vec3(0.42, 0.46, 0.90) * 17.0, vec3(0), -2.0);
  // a small gold card by the lens, so we can see what he is thinking
  if (i == 4) return Light(vec3(0.25, 0.70, 2.6), 0.30, vec3(1.0, 0.68, 0.40) * 2.0, vec3(0), -2.0);
  // and a narrow spot for the two things that matter: his face and what he is reading
  const vec3 SPOT = vec3(-0.95, 1.50, 3.90);
  return Light(SPOT, 0.12, vec3(1.0, 0.74, 0.48) * 30.0, normalize(vec3(0.30, 0.60, 0.15) - SPOT), 0.9940);
}

float haze(vec3 p) { return 0.030 + 0.05 * smoothstep(0.2, -1.2, p.y); }

vec3 sky(vec3 rd) {
  vec3 v = normalize(mix(gLook, rd, 0.2));
  vec3 c = backdrop(v, rgb(20.0, 22.0, 54.0), rgb(36.0, 60.0, 104.0), rgb(80.0, 142.0, 144.0), -0.27, 0.36);
  // fewer stars, and a darker canvas, on the side where the words go
  float wide = 1.0 - uPortrait, up = smoothstep(-0.22, -0.02, v.y), few = smoothstep(-0.03, 0.06, v.x) * wide;
  c += rgb(255.0, 226.0, 178.0) * up * (dabs(v, 24.0, 0.22 - 0.13 * few, 0.040, 0.0) * (1.0 - 0.45 * few) + dabs(v, 52.0, 0.12, 0.048, 7.0) * 0.45 * (1.0 - few));
  // somebody has left a light on behind the canvas
  vec2 g = (v.xy - vec2(mix(-0.020, -0.110, wide), -0.080)) * vec2(1.0, 1.10);
  c += rgb(110.0, 160.0, 178.0) * (0.36 * exp(-dot(g, g) * 46.0) + 0.40 * exp(-dot(g, g) * 250.0));
  return c * 0.62 * (1.0 - 0.22 * wide * smoothstep(0.0, 0.22, v.x));
}
vec3 ambient(vec3 rd) { return mix(vec3(0.020, 0.045, 0.060), vec3(0.018, 0.022, 0.060), smoothstep(-0.4, 0.6, rd.y)); }

Cam camera() {
  if (uPortrait > 0.5) return Cam(vec3(0.04, 1.55, 8.2), vec3(0.04, 0.47, 0.0), 22.4, 0.050, 8.2, 0.0, vec2(0));
  return Cam(vec3(1.06, 1.60, 8.2), vec3(1.06, 0.45, 0.0), 20.8, 0.050, 8.2, 0.0, vec2(0));
}
