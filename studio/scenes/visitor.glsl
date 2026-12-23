// Chapter I. Night, the narrator's desk, and somebody hanging from the lamp.
//@ exposure = 1.0
//@ power = 1.18
//@ sat = 1.22
//@ bloom = 0.09
//@ vignette = 0.45
//@ print 0 = the  the  the  the | American Typewriter | bold
//@ print 1 = hello | Bradley Hand | bold
//@ print 2 = FIRST WORDS | Baskerville | bold
//@ print 3 = PATIENCE | Baskerville | bold
#include "../props/sloth.glsl"
#include "../props/lantern.glsl"
#include "../props/world.glsl"
#include "../props/desk.glsl"

uniform float uPortrait;     // 1: the tall crop for phones

#define NLIGHTS 7
#define HAZE
#define V_SCARF 70.0

// The desk top is y = 0.
const vec3 DESK = vec3(-1.12, -DESK_H, 0.0);
const vec3 LAMP = vec3(-1.20, 0.0, -0.24), ELBOW = vec3(-0.30, 1.55, 0.0), WRIST = vec3(1.38, 1.43, 0.42);
const vec3 AIM = vec3(-0.34, -1.0, 0.16);
// The small model stands on the books, turned towards him; its tape starts at SLOT.
const vec3 MODEL = vec3(0.13, BOOKS_H, 0.05), SLOT = vec3(-0.022, BOOKS_H + 0.085, 0.0);
const float TURN = 0.52;

// The middle of the lamp's upper arm at x
vec3 bar(float x) { return LAMP + mix(ELBOW, WRIST, (x - LAMP.x - ELBOW.x) / (WRIST.x - ELBOW.x)); }

// He hangs along the lamp's arm: his head points right and a little down, his belly up.
const float SLOPE = 0.55;
vec3 hisDir(vec3 v) { float c = cos(SLOPE), s = sin(SLOPE); return vec3(v.z, c * v.x - s * v.y, s * v.x + c * v.y); }
vec3 outDir(vec3 v) { float c = cos(SLOPE), s = sin(SLOPE); return vec3(c * v.y + s * v.z, -s * v.y + c * v.z, v.x); }
const vec3 HANG = vec3(-1.06, 1.05, -0.12);
vec3 his(vec3 p) { return hisDir(p - HANG); }

// Where the lantern's ring hangs, and how far it has swung
#define HOOK MARK(40).xyz
#define SWAY MARK(45)
vec3 lamped(vec3 p) { p -= HOOK; p.xy = mat2(SWAY.x, -SWAY.y, SWAY.y, SWAY.x) * p.xy; return p; }

// The turn of a head that looks along f with its crown towards u
vec3 looking(vec3 f, vec3 u) {
  f = normalize(f);
  float a = asin(clamp(-f.y, -1.0, 1.0)), b = atan(f.x, f.z);
  mat3 M = mat3(cos(b), 0, -sin(b), 0, 1, 0, sin(b), 0, cos(b)) * mat3(1, 0, 0, 0, cos(a), sin(a), 0, -sin(a), cos(a));
  vec3 v = u * M;
  return vec3(a, b, atan(-v.x, v.y));
}

const vec3 HAND = vec3(-0.50, 0.54, 0.31);     // the one that holds the lantern

void sceneInit() {
  // Twelve frames there and back; his feet and one hand stay where they are.
  // Frames 12 to 14 are 6 to 8 again, with a blink in them.
  float beat = float(uFrame > 11 ? uFrame - 6 : uFrame) * TAU / 12.0, a = sin(beat), b = sin(beat - 0.5), c = sin(beat - 1.1);
  Sloth s = slothRest();
  float z = bar(-0.90).z;
  vec3 hip = vec3(-1.14 + 0.006 * a, 1.04 + 0.004 * b, z - 0.04), chest = vec3(-0.94 + 0.011 * a, 0.945 + 0.005 * c, z);
  vec3 head = vec3(-0.565 + 0.016 * b, 0.825 + 0.007 * c, z + 0.12);
  s.hip = his(hip); s.chest = his(chest); s.head = his(head);
  s.headAng = looking(hisDir(vec3(0.74, -0.36, 0.58)), hisDir(vec3(0.45 + 0.05 * c, 1.0, 0.0)));
  // two feet and a hand hook over the arm from the front
  vec3 up = hisDir(vec3(0.0, 1.0, -0.06)), row = hisDir(vec3(1.0, -0.07, 0.25)), under = vec3(0, -0.112, 0.082);
  s.footL = his(bar(-1.315) + under); s.poleFL = hisDir(vec3(0.3, 0.6, 1.0)); s.clawFL = up; s.wideFL = row;
  s.footR = his(bar(-1.137) + under); s.poleFR = hisDir(vec3(0.6, 0.5, -1.0)); s.clawFR = up; s.wideFR = row;
  s.handR = his(bar(-0.763) + under); s.poleHR = hisDir(vec3(-0.2, 0.2, -1.0)); s.clawHR = up; s.wideHR = row;
  vec3 hand = HAND + vec3(0.017 * b, 0.005 * c, 0.0), dir = normalize(vec3(0.35, -0.80, 0.40)), wide = vec3(1.0, 0.3, 0.0);
  s.handL = his(hand); s.poleHL = hisDir(vec3(-0.6, -1.0, 0.2)); s.clawHL = hisDir(dir); s.wideHL = hisDir(wide);
  s.curl = 0.8; s.gaze = vec2(0.60, -0.12); s.smile = 0.8;
  s.lid = uFrame == 13 ? 1.0 : (uFrame > 11 ? 0.42 : 0.17);
  slothRig(s);
  vec3 bend = cross(dir, normalize(wide - dir * dot(wide, dir)));
  SETMARK(40, vec4(hand + dir * 0.100 + bend * 0.036, 0));
  SETMARK(45, vec4(cos(0.075 * c), sin(0.075 * c), 0, 0));
  // His own scarf is cut for standing up in. Put it away; he wears the one below.
  SETMARK(27, vec4(s.chest, 0));
  SETMARK(28, vec4(60, 0, 0, 0)); SETMARK(29, vec4(0, 60, 0, 0)); SETMARK(30, vec4(0, 0, 60, 0));
  // where it goes round his neck, and the swing of its end
  vec3 n = normalize(head - chest), t = normalize(cross(n, vec3(0, 1, 0)));
  SETMARK(41, vec4(mix(chest, head, 0.44), 0.09 * sin(beat - 1.3)));
  SETMARK(42, vec4(n, 0)); SETMARK(43, vec4(t, 0)); SETMARK(44, vec4(cross(t, n), 0));
}

vec4 bounds() { return vec4(-0.1, 0.45, -0.4, 3.3); }
vec4 hero() { return vec4(-0.52, 0.80, 0.05, 0.92); }

// The scarf: twice round the neck, and one end that has noticed which way is down
#define NECK MARK(41).xyz
#define SWING MARK(41).w
vec2 scarf(vec3 p, vec2 r) {
  p -= NECK;
  float b = sdCapsule(p, vec3(0), vec3(0, -0.40, 0.24), 0.20);
  if (b > r.x) return r;
  if (b > 0.08) return vec2(b, V_SCARF);
  vec3 q = p * mat3(MARK(43).xyz, MARK(42).xyz, MARK(44).xyz);     // y along the neck, z up
  float d = 1e3;
  for (int i = ZERO; i < 2; i++) {
    float s = float(i);
    vec3 k = q - vec3(0.004, s * 0.062 - 0.030, -0.004);
    k = rotZ(rotX(k, 0.16 - s * 0.30), 0.10 - s * 0.22);
    float R = 0.126 - s * 0.006, tr = 0.045;
    vec2 c = vec2(length(k.xz) - R, k.y);
    float t = length(c * vec2(1.0, 0.92)) - tr;
    if (t < 0.03) t -= knit(vec2(atan(k.z, k.x) * R / 0.0215, atan(c.y, c.x) * tr / 0.0200 + s * 0.4)) * 0.0090 - 0.002;
    d = smin(d, t, 0.008);
  }
  // the loose end lies over his arm and hangs from there
  vec3 k = p - vec3(-0.035, -0.02, 0.150);
  float y = -k.y;
  k.x -= 0.008 * sin(y * 13.0) + SWING * y;
  k.z -= 0.155 * smoothstep(0.02, 0.24, y);
  k = rotY(k, 0.25 - 0.8 * y);
  const float LONG = 0.40;
  float w = 0.046 + 0.02 * y, e = sdRoundBox(k + vec3(0, LONG * 0.5, 0), vec3(w, LONG * 0.5, 0.014), 0.012);
  if (e < 0.03) e -= knit(vec2(k.x / 0.0215 + 0.5, k.y / 0.0200)) * 0.0080 * step(abs(k.x), w - 0.005) - 0.002;
  vec3 f = k + vec3(0, LONG, 0);
  if (f.y < 0.05) {
    float n = clamp(floor(f.x / 0.0175 + 0.5), -2.0, 2.0);
    f.x -= n * 0.0175 + sin(f.y * 60.0 + n * 2.0) * 0.003;
    e = smin(e, sdCapsule(f, vec3(0, 0.03, 0), vec3(0, -0.032 - 0.008 * sin(n * 3.7), 0), 0.0060), 0.010);
  }
  e *= 0.80;
  d = smin(d, e, 0.014) * 0.85;
  return d < r.x ? vec2(d, V_SCARF) : r;
}

// Brass stars on threads
const int NSTAR = 5;
const vec4 STARS[5] = vec4[5](
  vec4(-2.02, 1.22, -0.9, 0.095), vec4(-1.96, 0.49, -1.2, 0.073), vec4(0.00, 0.90, -1.2, 0.072),
  vec4(0.86, 1.58, -0.8, 0.085), vec4(2.36, 1.30, -1.2, 0.080));

vec2 stars(vec3 p, vec2 r) {
  for (int i = ZERO; i < NSTAR; i++) {
    vec4 S = STARS[i];
    vec3 q = p - S.xyz;
    float b = length(q.xz) - S.w;
    if (b > r.x) continue;
    if (b > 0.3) { r = vec2(b, W_THREAD); continue; }
    vec4 h = cellRnd(vec3(float(i), 4.0, 6.0));
    float d = thread(p, S.xyz + vec3(0, S.w * 0.98, 0), 6.0, 0.0024);
    if (d < r.x) r = vec2(d, W_THREAD);
    q = rotY(q, (h.x - 0.5) * 1.5);
    q = rotZ(q, (h.z - 0.5) * 0.35);
    d = star(q, S.w);
    if (d < r.x) r = vec2(d, W_STAR);
  }
  return r;
}

// The claws he was made with are for walking. These are long enough to hold on.
vec2 hooks(vec3 q, vec2 r) {
  #define HOLD(w, dir, wide) if (length(q - (w)) - 0.27 < r.x) { float c = claws(q, w, dir, wide, 0.225); if (c < r.x) r = vec2(c, S_CLAW); }
  HOLD(SL_footL, SL_clawFL, SL_wideFL)
  HOLD(SL_footR, SL_clawFR, SL_wideFR)
  HOLD(SL_handR, SL_clawHR, SL_wideHR)
  return r;
}

vec2 map(vec3 p) {
  vec2 r = slothMap(his(p));
  r = hooks(his(p), r);
  vec2 s = lanternMap(lamped(p));
  if (s.x < r.x) r = s;
  r = scarf(p, r);
  r = desk(p - DESK, r);
  r = deskLamp(p - LAMP, r, ELBOW, WRIST, AIM);
  r = smallModel(rotY(p - MODEL, TURN), r, vec2(-0.6, 0.75));
  r = books(p - vec3(MODEL.x, 0.0, MODEL.z), r);
  r = tape(p - SLOT, r, SLOT.y);
  r = card(rotY(p - vec3(-1.05, 0.0, 0.30), -0.35), r);
  r = mug(rotY(p - vec3(-0.95, 0.0, 0.10), 0.5), r);
  r = pencils(p - vec3(-1.45, 0.0, 0.08), r);
  r = crumple(p - vec3(-1.21, 0.0, 0.43), r, 3.0);
  r = tapeEnd(p - vec3(-0.46, 0.0, 0.625), r, 0.34);
  r = chair(rotY(p - vec3(uPortrait > 0.5 ? -2.3 : -1.64, -DESK_H, 1.00), 0.45), r);      // no room for it in the tall crop
  r = stars(p, r);
  return r;
}

float fuzz(float id) { return id == V_SCARF ? 0.0085 : (id < 10.0 ? slothFuzz(id) : (id < 50.0 ? worldFuzz(id) : deskFuzz(id))); }

Mat material(vec3 p, inout vec3 n, float id) {
  if (id < 10.0) { vec3 m = hisDir(n); Mat o = slothMat(his(p), m, id); n = outDir(m); return o; }
  if (id < 20.0) return lanternMat(lamped(p), n, id);
  if (id == W_THREAD) { Mat m = worldMat(p, n, id); m.alb *= 0.28; return m; }
  if (id < 50.0) return worldMat(p, n, id);
  if (id == V_SCARF) {
    vec3 q = p - NECK;
    vec3 c = mix(rgb(184.0, 74.0, 48.0), rgb(142.0, 52.0, 40.0), noise(q * 38.0) * 0.7);
    float s = -q.y;
    c = mix(c, rgb(226.0, 168.0, 74.0), smoothstep(0.013, 0.010, min(abs(s - 0.335), abs(s - 0.380))));
    Mat m = newMat(c); m.spec = 0.0;
    return m;
  }
  map(p);
  return deskMat(p, n, id);
}

#define EYE (uPortrait > 0.5 ? vec3(-0.50, 1.22, 6.0) : vec3(0.115, 1.22, 6.0))
#define BULB (LAMP + lampBulb(WRIST, AIM))
Light getLight(int i) {
  // the desk lamp, and what he brought
  if (i == 0) return Light(BULB, 0.058, vec3(1.0, 0.57, 0.25) * 12.0, normalize(AIM), 0.28);
  if (i == 1) return Light(HOOK + vec3(-LANTERN_FLAME.y * SWAY.y, LANTERN_FLAME.y * SWAY.x, 0.0), 0.042, LANTERN_COLOR * 1.55, vec3(0), -1.0);
  // moonlight along his back
  if (i == 2) return Light(vec3(-2.7, 4.8, -5.2), 0.90, vec3(0.42, 0.68, 1.0) * 380.0, vec3(0), -2.0);
  // the big blue silk over the set
  if (i == 3) return Light(vec3(-4.0, 3.4, 5.0), 1.6, vec3(0.40, 0.48, 0.90) * 18.0, vec3(0), -2.0);
  // a small gold card by the lens
  if (i == 4) return Light(vec3(0.0, 1.10, 3.2), 0.30, vec3(1.0, 0.68, 0.40) * 1.6, vec3(0), -2.0);
  // the last green light in the west, along the other side of him
  if (i == 5) return Light(vec3(-5.2, 0.7, -3.4), 0.70, vec3(0.26, 0.76, 0.90) * 170.0, vec3(0), -2.0);
  // and the valve: hardly a light at all, but he has it in his eyes
  return Light(MODEL + rotY(MODEL_VALVE, -TURN), 0.036, vec3(1.0, 0.56, 0.24) * 0.24, vec3(0), -2.0);
}

// A little smoke round the lantern. The lamp's beam is painted on the canvas, see sky().
float haze(vec3 p) { return 0.022 * smoothstep(0.60, 0.0, length(p - HOOK - LANTERN_FLAME)); }

vec3 sky(vec3 rd) {
  vec3 v = normalize(mix(gLook, rd, 0.2));
  vec3 c = backdrop(v, rgb(27.0, 27.0, 55.0), rgb(43.0, 64.0, 101.0), rgb(77.0, 130.0, 125.0), -0.29, 0.40);
  float up = smoothstep(-0.20, 0.02, v.y);
  c += rgb(255.0, 226.0, 178.0) * up * (dabs(v, 24.0, 0.26, 0.040, 3.0) + dabs(v, 52.0, 0.16, 0.048, 9.0) * 0.45);
  // the lamp's beam
  vec3 q = EYE + v * ((BULB.z - EYE.z) / v.z) - BULB;
  float far = length(q.xy);
  c += rgb(255.0, 184.0, 112.0) * 0.070 * smoothstep(0.20, 0.62, dot(q.xy / far, normalize(AIM.xy))) * exp(-far * 1.1) / (far + 0.12);
  return c * 0.62;
}
vec3 ambient(vec3 rd) { return mix(vec3(0.020, 0.045, 0.060), vec3(0.018, 0.022, 0.060), smoothstep(-0.4, 0.6, rd.y)); }

Cam camera() {
  if (uPortrait > 0.5) return Cam(EYE, vec3(-0.50, 0.645, 0.0), 25.8, 0.03, 5.95, 0.0, vec2(0));
  return Cam(EYE, vec3(0.115, 0.62, 0.0), 23.2, 0.03, 5.95, 0.0, vec2(0));
}
