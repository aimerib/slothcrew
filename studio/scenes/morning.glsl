// Chapter IX. Morning. He has left the lantern, and at noon he will still be leaving.
//@ exposure = 1.0
//@ power = 1.18
//@ sat = 1.22
//@ bloom = 0.09
//@ vignette = 0.45
//@ print 2 = FIRST WORDS | Baskerville | bold
//@ print 3 = PATIENCE | Baskerville | bold
//@ print 4 = the  the  the  end | American Typewriter | bold
//@ print 5 = the  the  the  morning | American Typewriter | bold
#include "../props/sloth.glsl"
#include "../props/lantern.glsl"
#include "../props/world.glsl"
#include "../props/home.glsl"
#include "../props/desk.glsl"

uniform float uPortrait;     // 1: the tall crop for phones
uniform float uWord;         // what the small model said last. 0: end, 1: morning

#define NLIGHTS 6
#define NEAR 0.50      // paper is thin, and the light is low: look closely at shadows for longer

#define M_WOOL 70.0       // the red bow
#define M_SHEET 71.0      // the letter paper
#define M_ENVELOPE 72.0   // .5 its lining, a scrap of last night
#define M_PEN 73.0        // .25 gold
#define M_LID 74.0
#define M_SUN 75.0
#define M_MATCH 76.0      // .5 its head
#define M_WIRE 77.0
#define M_CLOUD 78.0
#define STEAM 12.0        // one of the two ids that stop no light
#define M_SNAIL 80.0      // .5 its house
#define FAR_HIM 90.0      // the sloth's own ids, and his planet's, a long way off
#define FAR_HOME 100.0

// The desk top is y = 0. Nobody weighs on the lamp now, so its arm has come up a little.
const vec3 DESK = vec3(-1.12, -DESK_H, 0.0);
const vec3 LAMP = vec3(-1.20, 0.0, -0.24), ELBOW = vec3(-0.30, 1.55, 0.0), WRIST = vec3(1.38, 1.50, 0.42);
const vec3 AIM = vec3(-0.34, -1.0, 0.16);
const vec3 MODEL = vec3(0.13, BOOKS_H, 0.05), SLOT = vec3(-0.016, BOOKS_H + 0.085, -0.017);
const float TURN = 0.62;
vec3 bar(float x) { return LAMP + mix(ELBOW, WRIST, (x - LAMP.x - ELBOW.x) / (WRIST.x - ELBOW.x)); }

const vec3 SUN = vec3(-1.440, -0.482, -5.2);
const float SUNR = 0.60;
#define LAST_STAR (uPortrait > 0.5 ? vec3(1.040, 0.480, -3.0) : vec3(1.156, 1.296, -3.0))

#define EYE (uPortrait > 0.5 ? vec3(-0.53, 2.0, 6.1) : vec3(0.115, 2.0, 6.1))

// Where the lantern hangs, and how far it has swung
#define KNOT MARK(40).xyz
#define SWAY MARK(41)
const float DROP = 0.085;      // from the arm to its ring
vec3 lamped(vec3 p) { p -= KNOT; p.xy = mat2(SWAY.x, -SWAY.y, SWAY.y, SWAY.x) * p.xy; p.y += DROP; return p; }

// ---- the colour of the morning ------------------------------------------------------------

// Painter's units: these run past 255, because the sun does. q is the angle across and the
// height, sun is where the sun stands.
vec3 dawn(vec2 q, float sun) {
  float h = (q.y + 0.254) / 0.244, w = q.x - sun;
  vec3 c = mix(vec3(470, 278, 134), vec3(385, 204, 128), smoothstep(0.02, 0.22, h));
  c = mix(c, vec3(272, 144, 128), smoothstep(0.18, 0.48, h));
  c = mix(c, vec3(168, 114, 142), smoothstep(0.42, 0.72, h));
  c = mix(c, vec3(94, 102, 142), smoothstep(0.64, 1.05, h));
  // the far side of the sky has not heard yet
  vec3 d = mix(vec3(93, 73, 90), vec3(84, 70, 96), smoothstep(0.0, 0.28, h));
  d = mix(d, vec3(62, 62, 90), smoothstep(0.22, 0.60, h));
  d = mix(d, vec3(41, 46, 72), smoothstep(0.50, 1.05, h));
  // long thin clouds, still pink underneath
  float wisp = smoothstep(0.50, 0.72, fbm(vec3(q.x * 2.6, q.y * 30.0 + q.x * 3.0, 9.0), 3)) * smoothstep(0.02, 0.25, h) * smoothstep(1.05, 0.55, h);
  d += vec3(20, 5, 4) * wisp;
  c += vec3(34, 10, -12) * wisp;
  vec2 e = vec2(w / (w > 0.0 ? 0.260 : 0.46), (h - 0.12) / 2.0);
  c = mix(d, c, smoothstep(1.0, 0.04, length(e)));
  // below the clouds it is night until further notice
  c = mix(c, vec3(150, 106, 124), smoothstep(0.0, -0.22, h) * smoothstep(0.30, 0.0, w));
  c = mix(c, vec3(50, 46, 68), smoothstep(-0.16, -0.62, h));
  // and round the sun it is already day
  vec2 g = vec2(w, q.y + 0.215) / vec2(0.100, 0.075);
  return c + vec3(90, 66, 30) * exp(-dot(g, g));
}

vec2 across(vec3 v) { return vec2(atan(v.x, -v.z), v.y); }
float sunAt() { return across(normalize(SUN - EYE)).x; }

// The same, laid on with a brush: every stroke is one colour, taken from its own middle.
vec3 brushed(vec2 q, float sun) {
  float sweep = fbm(vec3(q.x * 2.2 + q.y * 1.4, q.y * 7.0, 1.0), 4) - 0.5;
  vec3 c = dawn(q + vec2(0.0, sweep * 0.05), sun);
  for (int k = 0; k < 3; k++) {
    float s = float(k), L = 0.150 - 0.035 * s, H = 0.0210 - 0.0045 * s;
    vec2 u = q + vec2(0.0, 0.030 * sin(q.x * 4.0 + 1.0) + sweep * 0.05);
    for (int j = -1; j <= 1; j++) {
      float row = floor(u.y / H) + float(j), slide = hash11(row * 1.7 + s * 31.0) * 7.0;
      float col = floor(u.x / L + slide);
      vec4 h = cellRnd(vec3(col, row, s + 21.0));
      vec2 mid = vec2((col + 0.5 - slide) * L, (row + 0.5) * H);
      vec2 f = (u - mid) / vec2(L, H);
      f.y += (h.x - 0.5) * 0.5 + (h.y - 0.5) * 0.4 * f.x;
      float hair = noise(vec3(u.x * 13.0 + h.z * 9.0, (u.y + h.w) * 520.0, s)), rough = noise(vec3(u * vec2(60.0, 200.0), s + 3.0));
      float on = smoothstep(0.62, 0.38, abs(f.y) + 0.16 * rough) * smoothstep(0.56, 0.40, abs(f.x) + 0.20 * hair) * smoothstep(0.10, 0.45, hair + 0.35 * h.z);
      vec3 paint = dawn(vec2(mix(mid.x, q.x, 0.6), mid.y + (h.w - 0.5) * 0.050), sun) * (0.93 + 0.14 * h.z);
      c = mix(c, paint, on * (0.35 + 0.45 * h.y));
    }
  }
  return c;
}

// ---- a long way off ------------------------------------------------------------------

// The wire leaves the lamp and goes from match to match, all the way to his tree.
#define TIE MARK(45).xyz
const vec3 BEHIND = vec3(-0.052, 1.08, -2.9), SAG = vec3(-0.742, 0.268, -2.75);
const vec3 FIRST = vec3(-1.514, 0.155, -2.30);
const int NMATCH = 6;
#define MATCH(i) MARK(50 + (i))      // its top, and its size
#define HOME MARK(56).xyz
const float TINY = 0.070;

vec3 bez(vec3 a, vec3 b, vec3 c, float t) { return mix(mix(a, b, t), mix(b, c, t), t); }

// He is 0.3 of the size he was, and has let go of nothing.
const float SMALL = 0.30, HIS_TURN = 2.79;
const vec3 HOLD = vec3(-0.15, 1.245, 0.06);      // where the wire goes through his right hand
#define GRIP MARK(42).xyz
vec3 his(vec3 p) { return rotY(p - GRIP, HIS_TURN) / SMALL + HOLD; }

vec2 faraway(vec3 p, vec2 r) {
  // the sun: a plate of beaten brass on a thread
  vec3 q = p - SUN;
  float d = length(q) - SUNR - 0.05;
  if (d < r.x) {
    if (d > 0.2) r = vec2(d, M_SUN);
    else {
      float a = atan(q.y, q.x), R = length(q.xy);
      d = max(R - SUNR - 0.008 * sin(a * 5.0 + 1.0) - 0.004 * sin(a * 13.0), abs(q.z) - 0.012);
      d = max(d, 0.016 - length(q.xy - vec2(0.0, SUNR - 0.045))) * 0.8;
      if (d < r.x) r = vec2(d, M_SUN);
    }
  }
  d = thread(p, SUN + vec3(0, SUNR - 0.05, 0.016), 6.0, 0.0075);
  if (d < r.x) r = vec2(d, M_WIRE);
  // the wire
  d = min(sdCapsule(p, TIE, BEHIND, 0.0045), sdBezier(p, BEHIND, SAG, FIRST, 0.0060, 0.0060));
  q = p - TIE;
  d = min(d, length(vec2(length(q.yz) - 0.029, abs(q.x + 0.004 * q.y / 0.03) - 0.006)) - 0.0055);
  if (d < r.x) r = vec2(d, M_WIRE);
  for (int i = ZERO; i < NMATCH; i++) {
    vec3 k = p - MATCH(i).xyz;
    float h = MATCH(i).w, b = sdCapsule(k, vec3(0), vec3(0, -1.4 * h, 0), h * 0.18);
    if (b > r.x) continue;
    if (b > 0.2) { r = vec2(b, M_MATCH); continue; }
    k = rotZ(k, 0.06 * sin(float(i) * 2.4 + 1.0));
    put(r, sdBox(k + vec3(0, 0.7 * h, 0), vec3(0.024, 0.7, 0.024) * h), M_MATCH, k / h);
    d = sdEllipsoid(k, vec3(0.046, 0.075, 0.046) * h);
    if (d < r.x) r = vec2(d, M_MATCH + 0.5);
  }
  for (int i = ZERO; i < NMATCH; i++) {
    vec3 A = MATCH(i).xyz, B = i < NMATCH - 1 ? MATCH(i + 1).xyz : HOME + vec3(0.02, 0.16, 0.0);
    d = sdBezier(p, A, mix(A, B, 0.5) - vec3(0, 0.13 * length(B - A), 0), B, 0.0060, 0.0050);
    if (d < r.x) r = vec2(d, M_WIRE);
  }
  // home
  d = length(p - HOME) - 0.25;
  if (d < r.x) {
    if (d > 0.1) r = vec2(d, FAR_HOME + W_FELT);
    else {
      vec2 o = home((p - HOME) / TINY + PLANET);
      if (o.x * TINY < r.x) r = vec2(o.x * TINY, FAR_HOME + o.y);
    }
  }
  // the last star; somebody forgot to take it in
  d = star(rotZ(rotY(p - LAST_STAR, 0.35), 0.12), 0.062);
  if (d < r.x) r = vec2(d, W_STAR);
  d = thread(p, LAST_STAR + vec3(0, 0.05, 0), 6.0, 0.0045);
  if (d < r.x) r = vec2(d, W_CORD);
  return r;
}

// His scarf, the loose end of it, trailing down his back
const vec3 NAPE = vec3(-0.03, 0.625, -0.13), OVER = vec3(-0.20, 0.585, -0.25);
float tail(vec3 p) {
  const vec3 A = NAPE, B = OVER;
  vec3 C = MARK(43).xyz;
  if (length(p - B) > 0.55) return length(p - B) - 0.40;
  float d = sdBezier(p, A, B, C, 0.0, 0.0);
  vec3 t = normalize(mix(B - A, C - B, gH)), side = normalize(cross(t, vec3(0.15, 0.0, 1.0)));
  float w = dot(gOff, side), h = length(gOff - side * w);
  float end = gH > 0.999 ? dot(p - C, t) : 0.0;
  d = max(max(abs(w) - 0.046, h - 0.011), end) - 0.007;
  return d < 0.03 ? d - knit(vec2(w / 0.0205 + 0.5, gH * 24.0)) * 0.0075 + 0.002 : d;
}

// It left after he did.
vec2 snail(vec3 p, vec2 r) {
  p = (p - MARK(44).xyz) / 0.050;
  float b = length(p - vec3(0, 0.6, 0)) - 1.5;
  if (b * 0.050 > r.x) return r;
  p.x = -p.x;
  p = rotZ(p, 0.22);
  float d = sdCone(p, vec3(-0.85, 0.09, 0), vec3(0.55, 0.16, 0), 0.05, 0.17);
  d = smin(d, sdCone(p, vec3(0.55, 0.18, 0), vec3(0.92, 0.60, 0), 0.16, 0.13), 0.12);
  vec3 h = vec3(p.xy, abs(p.z));
  d = min(d, min(sdCapsule(h, vec3(0.92, 0.62, 0.04), vec3(1.10, 1.06, 0.18), 0.040), sdSphere(h - vec3(1.10, 1.08, 0.18), 0.075)));
  if (d * 0.045 < r.x) r = vec2(d * 0.045, M_SNAIL);
  vec3 q = p - vec3(-0.12, 0.66, 0);
  d = sdEllipsoid(q, vec3(0.56, 0.54, 0.34)) - 0.05 * sin(length(q.xy) * 22.0 - atan(q.y, q.x));
  if (d * 0.040 < r.x) r = vec2(d * 0.040, M_SNAIL + 0.5);
  return r;
}

vec2 clouds(vec3 p, vec2 r) {
  for (int i = ZERO; i < 4; i++) {
    float s = float(i), z = -3.55 + 1.12 * s, y = -1.06 - 0.05 * s;
    float b = length(vec2(p.y - y, (p.z - z) * 0.8)) - 0.42;
    if (i == 2) b = min(b, max(p.y + 1.20, abs(p.z + 1.9) - 0.6));
    if (b > r.x) continue;
    if (b > 0.3) { r = vec2(b, M_CLOUD); continue; }
    float d = 1e3, n = floor(p.x / 0.44);
    for (int k = -1; k <= 1; k++) {
      vec4 h = cellRnd(vec3(n + float(k), s, 7.0));
      vec3 c = vec3((n + float(k) + 0.25 + 0.5 * h.x) * 0.44, y - 0.10 + 0.16 * h.y, z + (h.z - 0.5) * 0.3);
      d = smin(d, sdEllipsoid(p - c, vec3(0.30, 0.17 + 0.12 * h.w, 0.24)), 0.13);
    }
    if (i == 2) d = smin(d, max(p.y + 1.34, abs(p.z + 1.9) - 0.5), 0.25);      // and no daylight between them
    d = (d - (fbm(p * 5.0 + s * 9.0, 3) - 0.5) * 0.12) * 0.8;
    if (d < r.x) r = vec2(d, M_CLOUD);
  }
  return r;
}

// ---- on the desk ------------------------------------------------------------------------

// What the small model said, read towards the slot it came out of
const int NLAST = 4;
const vec2 LAST[9] = vec2[9](vec2(0, 0), vec2(-0.100, -0.005), vec2(-0.175, 0.045), vec2(-0.250, 0.095), vec2(-0.350, 0.060),
  vec2(-0.450, 0.025), vec2(-0.520, 0.060), vec2(-0.560, 0.082), vec2(-0.600, 0.090));
vec2 lastWords(vec3 p, vec2 r, float lift) {
  float b = sdBox(p - vec3(-0.34, -lift * 0.5, 0.04), vec3(0.37, 0.05 + lift * 0.5, 0.12));
  if (b > r.x) return r;
  if (b > 0.12) return vec2(b, D_TAPE);
  float best = 1e3, s = 0.0, at = 0.0, side = 1.0;
  for (int i = ZERO; i < NLAST; i++) {
    vec2 A = LAST[i * 2], B = LAST[i * 2 + 1], C = LAST[i * 2 + 2];
    float d = sdBezier(vec3(p.x, p.z, 0), vec3(A, 0), vec3(B, 0), vec3(C, 0), 0.0, 0.0);
    float len = 0.5 * (length(B - A) + length(C - B) + length(C - A));
    if (d < best) {
      best = d; at = s + gH * len;
      vec2 t = mix(B - A, C - B, gH);
      side = sign(t.y * gOff.x - t.x * gOff.y);
    }
    s += len;
  }
  float y = p.y + lift - mix(TAPE_W - 0.004, lift, smoothstep(0.30, 0.0, at));
  float d = max(best - 0.0012, (abs(y) - TAPE_W) * 0.9);
  put(r, d * 0.85, D_TAPE, vec3(-at, y, side));
  return r;
}

// Letter paper with nothing on it yet. It was rolled up for a long time and remembers.
vec2 sheet(vec3 p, vec2 r) {
  float b = sdBox(p - vec3(0, 0.09, 0.04), vec3(0.19, 0.11, 0.22));
  if (b > r.x) return r;
  if (b > 0.1) return vec2(b, M_SHEET);
  float R = 0.134 + 0.07 * p.x;                      // it leaves the desk at z = 0 and goes round
  const float LONG = 0.215;
  float lift = 0.030 * sq(smoothstep(0.02, 0.26, 0.8 * p.z - 0.7 * p.x));
  vec2 u = vec2(p.z, p.y - 0.002 - lift);
  float d = length(vec2(max(u.x - 0.225, max(-u.x, 0.0)), u.y)), s = u.x;
  vec2 k = u - vec2(0.0, R);
  float a = clamp(atan(-k.x, -k.y), 0.0, LONG / R);
  float e = length(k - R * vec2(-sin(a), -cos(a)));
  if (e < d) { d = e; s = -a * R; }
  put(r, max(d - 0.0012, abs(p.x) - 0.165) * 0.85, M_SHEET, vec3(p.x, s, p.y));
  return r;
}

// The envelope stands open, facing us
const vec2 EN = vec2(0.180, 0.235);      // half its width, its height
vec2 envelope(vec3 p, vec2 r) {
  float b = sdBox(p - vec3(0, 0.20, 0), vec3(0.20, 0.22, 0.07));
  if (b > r.x) return r;
  if (b > 0.1) return vec2(b, M_ENVELOPE);
  float fat = 0.010 * (1.0 - sq(p.x / EN.x)) * sat(p.y / EN.y * 3.0) * smoothstep(-0.02, 0.10, EN.y - p.y);
  // the far wall, going on up into the flap
  float bend = 0.55 * sq(max(p.y - EN.y, 0.0)) + 0.10 * max(p.y - EN.y, 0.0);
  float top = p.y < EN.y ? 0.0 : (p.y - EN.y) - 0.165 * (1.0 - abs(p.x) / EN.x);
  float d = max(max(abs(p.x) - EN.x, -p.y), max(top * 0.75, abs(p.z + 0.004 + fat * 0.4 + bend) - 0.0011));
  put(r, d * 0.85, M_ENVELOPE + 0.5, p);
  // the near wall, cut in a shallow V
  top = p.y - EN.y + 0.085 * (1.0 - abs(p.x) / EN.x) + 0.004;
  d = max(max(abs(p.x) - EN.x, -p.y), max(top * 0.9, abs(p.z - 0.003 - fat) - 0.0011));
  put(r, d * 0.85, M_ENVELOPE, p);
  return r;
}

vec2 pen(vec3 p, vec2 r) {
  float b = sdCapsule(p, vec3(-0.17, 0.0, 0), vec3(0.17, 0.0, 0), 0.03);
  if (b > r.x) return r;
  put(r, sdCone(p, vec3(-0.10, 0, 0), vec3(0.165, 0, 0), 0.0165, 0.0125), M_PEN, p);
  put(r, sdCone(p, vec3(-0.10, 0, 0), vec3(-0.135, 0, 0), 0.0125, 0.0090), M_PEN, p);
  vec3 q = p - vec3(-0.135, 0, 0);
  float t = sat(-q.x / 0.058), nib = max(abs(q.z) - 0.0125 * (1.0 - t) * (0.6 + 1.3 * t) - 0.0008, max(abs(q.y - 0.004 + 0.007 * t) - 0.0013, max(q.x, -0.058 - q.x)));
  put(r, nib * 0.8, M_PEN + 0.25, p);
  put(r, sdRoundCylinder((p + vec3(0.098, 0, 0)).yxz, 0.0182, 0.005, 0.002), M_PEN + 0.25, p);
  put(r, sdRoundCylinder((p - vec3(0.160, 0, 0)).yxz, 0.0142, 0.004, 0.002), M_PEN + 0.25, p);
  return r;
}

// The small model's eyelids
vec2 lids(vec3 p, vec2 r) {
  vec3 q = p - vec3(0, 0.168, 0);
  q.x += q.y * 0.06;
  vec3 u = rotX(q - vec3(0, 0.0, 0.087), 0.35);
  bool left = u.x > 0.0;
  float R = left ? 0.0615 : 0.0535;
  vec3 e = u - (left ? vec3(0.071, 0.040, 0) : vec3(-0.067, 0.036, 0));
  float d = max(abs(length(e + vec3(0, 0, 0.076)) - 0.1045) - 0.0022, length(e.xy) - R + 0.002);
  put(r, d * 0.9, M_LID, e / R);
  return r;
}

// It is tied on with red wool, in a bow, as one would tie a present
vec2 bow(vec3 p, vec2 r) {
  vec3 q = p - KNOT;
  float b = length(q) - 0.19;
  if (b > r.x) return r;
  if (b > 0.1) return vec2(b, M_WOOL);
  float d = length(vec2(length(q.yz) - 0.034, q.x - 0.006 * sin(q.y * 60.0))) - 0.0095;
  d = min(d, sdSphere(q - vec3(0, -0.012, 0.043), 0.017));
  vec3 h = vec3(abs(q.x), q.yz);
  float droop = q.x > 0.0 ? 0.0 : 0.018;
  d = min(d, sdBezier(h, vec3(0, -0.012, 0.043), vec3(0.075, 0.060 - droop, 0.060), vec3(0.108, -0.012 - droop, 0.056), 0.0085, 0.0085));
  d = min(d, sdBezier(h, vec3(0.108, -0.012 - droop, 0.056), vec3(0.092, -0.062 - droop, 0.052), vec3(0, -0.012, 0.043), 0.0085, 0.0085));
  d = min(d, sdBezier(q, vec3(0, -0.012, 0.046), vec3(0.030, -0.040, 0.075), vec3(0.052, -0.135, 0.066), 0.0085, 0.0075));
  d = min(d, sdBezier(q, vec3(0, -0.012, 0.046), vec3(-0.040, -0.030, 0.075), vec3(-0.046, -0.112, 0.070), 0.0085, 0.0075));
  vec3 k = lamped(p);
  d = min(d, sdCapsule(k, vec3(0, -0.010, 0), vec3(0, DROP - 0.03, 0.02), 0.0085));
  put(r, d, M_WOOL, q);
  return r;
}

const vec3 MUG = vec3(-1.30, 0.0, 0.10);

// Steam. It is painted on a pane that lets everything through, and stops no light. The pane
// stands some way behind the mug, so that the lamp hides its edges.
#define PANE mix(EYE, MUG + vec3(0.0, 0.19, 0.0), 1.067)
Mat steam(vec2 u) {
  float y = u.y / 0.46, k = 0.0;
  for (int i = 0; i < 3; i++) {
    float s = float(i), x = (0.030 + 0.040 * y) * sin(y * (5.5 + s) + s * 2.3 + 0.6) * smoothstep(0.0, 0.3, y) + 0.018 * (s - 1.0);
    k += exp(-sq((u.x - x) / (0.007 + 0.026 * y))) * (0.35 + 0.65 * noise(vec3(u.x * 26.0, u.y * 13.0, s * 5.0)));
  }
  k = 0.42 * (1.0 - exp(-0.9 * k)) * smoothstep(0.0, 0.10, y) * smoothstep(1.0, 0.30, y) * smoothstep(0.128, 0.09, abs(u.x));
  Mat m = newMat(vec3(1.0 - 0.7 * k));
  m.glass = 1.0; m.thick = 0.002;
  m.emi = vec3(2.5, 1.55, 0.95) * k;
  return m;
}

void sceneInit() {
  float beat = float(uFrame) * TAU / 12.0;
  SETMARK(40, vec4(bar(-0.93), 0));
  SETMARK(45, vec4(bar(uPortrait > 0.5 ? -0.105 : 0.100), 0));   // where the wire looks straight from here
  // On a phone he lives nearer by, or one would not see where he is going.
  SETMARK(50, vec4(FIRST, 0.80));
  if (uPortrait > 0.5) {
    SETMARK(51, vec4(-1.778, -0.170, -3.60, 0.50)); SETMARK(52, vec4(-1.956, -0.374, -4.40, 0.40)); SETMARK(53, vec4(-2.073, -0.486, -4.80, 0.32));
    SETMARK(54, vec4(-2.154, -0.547, -5.00, 0.27)); SETMARK(55, vec4(-2.225, -0.593, -5.15, 0.23)); SETMARK(56, vec4(-2.384, -0.666, -5.30, 0));
  } else {
    SETMARK(51, vec4(-2.208, -0.271, -3.60, 0.58)); SETMARK(52, vec4(-2.580, -0.526, -4.40, 0.44)); SETMARK(53, vec4(-2.801, -0.663, -4.80, 0.35));
    SETMARK(54, vec4(-2.933, -0.737, -5.00, 0.29)); SETMARK(55, vec4(-3.035, -0.794, -5.15, 0.24)); SETMARK(56, vec4(-3.218, -0.900, -5.30, 0));
  }
  float a = 0.03 * sin(beat);
  SETMARK(41, vec4(cos(a), sin(a), 0, 0));
  // Both hands are on the wire. The rest of him hangs, and swings a little.
  vec3 A = bez(BEHIND, SAG, FIRST, 0.60), B = bez(BEHIND, SAG, FIRST, 0.757);
  B = rotY(B - A, HIS_TURN) / SMALL + HOLD;
  SETMARK(42, vec4(A, 0));
  SETMARK(44, vec4(bez(BEHIND, SAG, FIRST, 0.905) + vec3(0, 0.006, 0), 0));
  float s1 = sin(beat - 0.5), s2 = sin(beat - 1.3);
  Sloth s = slothRest();
  s.hip = vec3(0.060 + 0.040 * s1, 0.275, -0.010); s.chest = vec3(-0.015 + 0.016 * s1, 0.485, 0.0); s.head = vec3(0.020 + 0.012 * s1, 0.765, 0.055);
  s.headAng = vec3(0.02, 1.72, -0.06);
  s.clawHR = vec3(0.0, 1.0, 0.0); s.wideHR = vec3(1.0, 0.0, 0.0);
  s.handR = HOLD + vec3(0.0, -0.080, 0.045); s.poleHR = vec3(-1.0, 0.0, -0.2);
  s.clawHL = vec3(0.45, 0.89, 0.0); s.wideHL = vec3(1.0, 0.0, 0.0);
  s.handL = B + vec3(-0.036, -0.071, 0.045); s.poleHL = vec3(0.3, -1.0, -0.2);
  s.footR = vec3(-0.070 + 0.070 * s2, -0.110, -0.030); s.poleFR = vec3(-0.4, 0.0, 1.0);
  s.clawFR = vec3(-0.10, -1.0, 0.45); s.wideFR = vec3(-1.0, 0.0, -0.1);
  s.footL = vec3(0.275 + 0.060 * s2, -0.010, 0.060); s.poleFL = vec3(1.0, 0.3, 0.8);
  s.clawFL = vec3(0.30, -0.9, 0.45); s.wideFL = vec3(-1.0, 0.0, 0.1);
  s.curl = 0.75;
  slothRig(s);
  // his scarf the other way round, and longer than it was
  SETMARK(28, vec4(-MARK(28).xyz, 0)); SETMARK(30, vec4(-MARK(30).xyz, 0));
  SETMARK(43, vec4(-0.285 + 0.06 * sin(beat - 1.8), 0.19, -0.24, 0));
}

vec4 bounds() { return vec4(-0.3, 0.0, -2.1, 4.7); }
vec4 hero() { return vec4(-0.55, 0.62, 0.05, 1.0); }

vec2 map(vec3 p) {
  vec2 r = desk(p - DESK, vec2(1e3, 0.0));
  put(r, sdBox(p - vec3(DESK.x, -0.056, 0.0), vec3(1.46, 0.030, 0.54)), D_WOOD + 0.5, p);      // dust in the cracks, or the sun gets in
  r = deskLamp(p - LAMP, r, ELBOW, WRIST, AIM);
  vec3 q = rotY(p - MODEL, TURN);
  r = smallModel(q, r, vec2(0.0, -0.6));
  if (length(q - vec3(0, 0.2, 0.1)) - 0.16 < r.x) r = lids(q, r);
  r = books(p - vec3(MODEL.x, 0.0, MODEL.z), r);
  r = lastWords(p - SLOT, r, SLOT.y);
  r = mug(rotY(p - MUG, 2.75), r);
  r = pencils(rotY(p - vec3(-1.575, 0.0, 0.02), 2.6), r);
  r = sheet(rotY(p - vec3(-0.655 - 0.04 * uPortrait, 0.0, 0.27), 0.56), r);
  r = pen(rotY(p - vec3(-0.71 - 0.04 * uPortrait, 0.019, 0.42), 0.40), r);
  r = envelope(rotX(rotY(p - vec3(-1.115, 0.0, 0.305), 0.10), -0.27), r);
  r = bow(p, r);
  float d;
  if (gShadow < 0.5) {
    vec3 k = abs(p - PANE - vec3(0, 0.23, 0)) - vec3(0.13, 0.23, 0.0008);
    d = max(k.z, max(k.x, k.y) * 100.0);
    if (d < r.x) r = vec2(d, STEAM);
  }
  vec2 s = lanternMap(lamped(p));
  if (s.x < r.x) r = s;
  q = his(p);
  s = slothMap(q);
  d = tail(q);
  if (d < s.x) s = vec2(d, S_SCARF + 0.5);
  if (s.x * SMALL < r.x) r = vec2(s.x * SMALL, FAR_HIM + s.y);
  r = snail(p, faraway(p, r));
  return clouds(p, r);
}

float fuzz(float id) {
  if (id >= FAR_HOME) return 0.0;
  if (id == FAR_HIM + S_SCARF + 0.5) return 0.0085 * SMALL;
  if (id >= FAR_HIM) return slothFuzz(id - FAR_HIM) * SMALL;
  if (id == M_WOOL) return 0.004;
  if (id == M_CLOUD) return 0.085;
  return id < 50.0 ? worldFuzz(id) : deskFuzz(id);
}

// ---- what it is all made of ------------------------------------------------------------------

// Morning gets between us and far things.
void air(vec3 p, float k, inout Mat m) {
  m.alb *= 1.0 - k;
  m.emi += pow(dawn(across(normalize(p - EYE)), sunAt()) / 255.0, vec3(2.2)) * k;
}

// Beaten out with a round hammer, ring by ring
Mat brassSun(vec3 p) {
  vec2 u = (p.xy - SUN.xy) / SUNR, o = vec2(0);
  float R = length(u), a = atan(u.y, u.x), best = 9.0, glint = 0.0;
  const float W = 0.140;
  for (int j = -1; j <= 1; j++) {
    float k = floor(R / W) + float(j);
    if (k < 0.0) continue;
    float n = max(floor(6.2 * k + 0.5), 1.0), c = floor((a - k * 0.7) / TAU * n);
    for (int i = -1; i <= 1; i++) {
      float m = c + float(i);
      vec4 h = cellRnd(vec3(mod(m, n), k, 5.0));
      float t = (m + 0.5 + (h.x - 0.5) * 0.5) / n * TAU + k * 0.7, r = k < 0.5 ? 0.03 : (k + 0.5 + (h.y - 0.5) * 0.4) * W;
      vec2 q = u - r * vec2(cos(t), sin(t));
      if (length(q) < best) { best = length(q); o = q; glint = h.z - 0.5; }
    }
  }
  float lit = -dot(o, normalize(vec2(-0.55, 0.85))) / (0.55 * W) + glint * 0.8;
  float worn = fbm(vec3(u * 3.0, 4.0), 3) - 0.5;
  vec3 c = mix(vec3(445, 240, 84), vec3(585, 348, 130), smoothstep(-0.95, -0.05, lit + worn * 0.5));
  c = mix(c, vec3(700, 488, 222), smoothstep(0.10, 0.85, lit + worn * 0.5));
  c *= mix(1.10, 0.86, smoothstep(-0.9, 0.9, dot(u, vec2(0.55, -0.80)))) * (1.0 + 0.30 * worn);
  // the turned-up edge
  float edge = 0.5 + 0.5 * dot(u / max(R, 1e-3), normalize(vec2(-0.55, 0.85)));
  c = mix(c, vec3(310, 150, 60), smoothstep(0.935, 0.947, R) * smoothstep(0.968, 0.955, R));
  c = mix(c, mix(vec3(400, 205, 74), vec3(720, 520, 260), edge), smoothstep(0.955, 0.968, R));
  Mat m = newMat(vec3(0));
  m.emi = pow(c / 255.0, vec3(2.2));
  m.lamp = 1.0; m.spec = 0.0;
  return m;
}

vec3 sky(vec3 rd);

float gPane = 0.0;      // the last thing on the way was glass (1) or steam (2)
vec3 gAt;               // where the light is about to be asked for,
float gAsk = 0.0;       // and whether it is (1), or is not worth it (2)

Mat material(vec3 p, inout vec3 n, float id) {
  gPane = GHOST(id) ? 1.0 : 0.0;
  gAt = p; gAsk = 1.0 - gPane;
  if (id == STEAM && p.x < -1.0 && p.y < 0.8) { gPane = 2.0; return steam((p - PANE).xy); }
  if (id >= FAR_HOME) {
    Mat m = homeMat((p - HOME) / TINY + PLANET, n, id - FAR_HOME);
    m.alb *= 0.6;
    air(p, 0.12, m);
    return m;
  }
  if (id >= FAR_HIM) {
    vec3 k = rotY(n, HIS_TURN), q = his(p);
    Mat m;
    if (id == FAR_HIM + S_SCARF + 0.5) {
      sdBezier(q, NAPE, OVER, MARK(43).xyz, 0.0, 0.0);
      float stripe = smoothstep(0.035, 0.025, abs(gH - 0.76)) + smoothstep(0.035, 0.025, abs(gH - 0.90));
      m = newMat(mix(rgb(190.0, 66.0, 46.0), rgb(226.0, 168.0, 74.0), stripe));
      m.spec = 0.0;
    } else m = slothMat(q, k, id - FAR_HIM);
    n = rotY(k, -HIS_TURN);
    if (id == FAR_HIM + S_CLAW) { m.alb *= 0.10; m.spec = 0.0; }
    if (id >= FAR_HIM + S_SCARF && id < FAR_HIM + S_BROW) m.emi += m.alb * 0.5;
    if (id == FAR_HIM + S_FACE) m.emi += m.alb * vec3(0.55, 0.42, 0.34);
    air(p, 0.05, m);
    return m;
  }
  if (id >= 10.0 && id < 20.0) return lanternMat(lamped(p), n, id);
  if (id < 50.0) {
    Mat m = worldMat(p, n, id);
    if (id == W_STAR) { m.alb *= 0.45; m.rough = 0.5; }
    return m;
  }
  if (id == M_SUN) return brassSun(p);
  if (id == M_CLOUD) {
    float w = across(normalize(p - EYE)).x - sunAt();
    Mat m = newMat(mix(rgb(226.0, 214.0, 220.0), rgb(62.0, 58.0, 82.0), smoothstep(0.04, 0.22, w)));
    m.spec = 0.0;
    air(p, 0.35, m);
    return m;
  }
  if (id == M_SNAIL) { Mat m = newMat(rgb(150.0, 112.0, 84.0)); air(p, 0.04, m); return m; }
  if (id == M_SNAIL + 0.5) {
    vec3 q = p - MARK(44).xyz;
    Mat m = newMat(mix(rgb(178.0, 84.0, 52.0), rgb(228.0, 176.0, 104.0), smoothstep(-0.3, 0.3, sin(length(q.xy) * 440.0 + 2.0))));
    air(p, 0.04, m);
    return m;
  }
  if (id == M_WIRE) { Mat m = newMat(rgb(120.0, 84.0, 72.0)); m.spec = 0.0; air(p, clamp((-1.5 - p.z) * 0.06, 0.0, 0.5), m); return m; }
  map(p);
  vec3 on = gOn;
  if (id == M_MATCH || id == M_MATCH + 0.5) {
    Mat m = newMat(id == M_MATCH ? rgb(206.0, 160.0, 108.0) : rgb(196.0, 52.0, 40.0));
    m.spec = 0.0;
    air(p, clamp((-1.5 - p.z) * 0.07, 0.0, 0.5), m);
    if (id == M_MATCH) {
      float mist = smoothstep(-0.75, -1.35, on.y);      // what it stands in
      m.alb *= 1.0 - mist;
      m.emi = mix(m.emi, sky(gLook), mist);
    }
    return m;
  }
  if (id == M_WOOL) {
    Mat m = newMat(mix(rgb(196.0, 62.0, 44.0), rgb(140.0, 40.0, 36.0), noise(on * vec3(160.0, 90.0, 160.0))));
    m.spec = 0.0;
    return m;
  }
  if (id == M_SHEET) {
    Mat m = paperish(rgb(250.0, 240.0, 216.0) * (0.93 + 0.09 * fbm(on * 26.0, 3)));
    m.trans = 0.45;
    return m;
  }
  if (id == M_ENVELOPE) {
    // where the three folds meet
    float x = abs(on.x) / EN.x, seam = abs(on.y - EN.y * 0.62 * (1.0 - x) - 0.004);
    vec3 c = rgb(246.0, 220.0, 174.0) * (0.90 + 0.14 * fbm(on * 22.0, 3));
    c *= mix(0.60, 1.0, smoothstep(0.0, 0.004, seam));
    // the sun is on its back, and comes through two walls as a glow
    gAsk = 2.0;
    Mat m = paperish(c); m.trans = 0.20;
    m.emi = c * vec3(0.150, 0.082, 0.040) * (0.55 + 0.75 * on.y / EN.y);
    return m;
  }
  if (id == M_ENVELOPE + 0.5) {
    Mat m = paperish(rgb(232.0, 210.0, 170.0));
    // last night, cut to size
    float edge = on.y < EN.y ? 1.0 : 0.165 * (1.0 - abs(on.x) / EN.x) - (on.y - EN.y);
    if (n.z > 0.0 && edge > 0.016) {
      vec2 u = on.xy / 0.040, c = floor(u);
      vec4 h = cellRnd(vec3(c, 3.0));
      float st = sdStar5(rot(h.w * 3.0) * (u - c - 0.3 - 0.4 * h.xy), 0.10 + 0.20 * h.z * h.z, 0.46);
      m.alb = mix(rgb(30.0, 44.0, 92.0), rgb(48.0, 82.0, 116.0), noise(on * vec3(30.0, 90.0, 1.0)));
      m.alb = mix(m.alb, rgb(244.0, 196.0, 104.0), smoothstep(0.04, -0.02, st) * step(h.w, 0.8));
      m.trans = 0.15;
    }
    return m;
  }
  if (id == M_PEN) { Mat m = newMat(mix(rgb(24.0, 74.0, 84.0), rgb(60.0, 128.0, 128.0), noise(on * vec3(30.0, 90.0, 90.0)))); m.rough = 0.16; m.spec = 0.05; return m; }
  if (id == M_PEN + 0.25) return metal(on, n, rgb(246.0, 192.0, 100.0), rgb(170.0, 118.0, 60.0));
  if (id == M_LID) {
    // closed: one line, turned down in the middle, and three lashes
    vec2 e = on.xy;
    vec3 c = rgb(248.0, 206.0, 150.0) * (0.92 + 0.10 * noise(on * 9.0));
    float line = abs(e.y + 0.34 - 0.62 * e.x * e.x) / sqrt(1.0 + sq(1.24 * e.x)) - 0.055;
    line = max(line, abs(e.x) - 0.74);
    for (int i = -1; i <= 1; i++) {
      float x = float(i) * 0.46;
      vec2 a = vec2(x, -0.34 + 0.62 * x * x), b = a + vec2(float(i) * 0.12, -0.24);
      line = min(line, sdCapsule(vec3(e, 0), vec3(a, 0), vec3(b, 0), 0.040));
    }
    c = mix(c, rgb(70.0, 42.0, 36.0), smoothstep(0.02, -0.02, line));
    Mat m = newMat(c); m.spec = 0.0;
    m.emi = c * vec3(0.085, 0.050, 0.028);
    return m;
  }
  if (id == D_BULB) { Mat m = newMat(rgb(120.0, 116.0, 110.0)); m.rough = 0.1; m.spec = 0.06; return m; }
  Mat m = deskMat(p, n, id);
  if (id == D_ENAMEL + 0.5) m.emi = vec3(0);
  if (id == D_VALVE + 0.5) m.emi = vec3(1.0, 0.30, 0.07) * 1.6;
  if (id == D_TAPE) {
    int word = uWord > 0.5 ? 5 : 4;
    float SIZE = word == 5 ? 0.062 : 0.070;      // the longer one has to clear the letter paper
    float k = ink(word, vec2(on.x + 0.028 + 0.5 * inkWidth(word, SIZE), on.y - 0.004), SIZE);
    m.alb = mix(m.alb, rgb(48.0, 36.0, 44.0), k * (on.z > 0.0 ? 0.92 : 0.14));
  }
  return m;
}

// ---- light ----------------------------------------------------------------------------------

// The tracer follows one lamp at a time, mostly the strongest, whether or not it can be seen
// from there. The sun is so strong that its shadows would hardly ever hear of another lamp,
// and come out grainy. So a lamp is taken away where the desk or the clouds hide all of it.
float hidden(vec3 from) {
  if (gAsk < 0.5) return 1.0;
  if (gAsk > 1.5) return 0.0;
  vec3 k = 1.0 / (from - gAt), a = (vec3(DESK.x, -0.20, 0.0) - gAt) * k, b = abs(vec3(1.42, 0.16, 0.50) * k);
  if (max(max(a.x - b.x, a.y - b.y), max(a.z - b.z, 0.0)) < min(a.x + b.x, min(a.y + b.y, a.z + b.z))) return 0.0;
  for (int i = ZERO; i < 4; i++) {
    float t = (-3.55 + 1.12 * float(i) - gAt.z) * k.z;
    if (t > 0.0 && t < 1.0 && mix(gAt.y, from.y, t) < -1.14 - 0.05 * float(i)) return 0.0;
  }
  return 1.0;
}

Light getLight(int i) {
  const vec3 LOW = vec3(-4.4, 3.1, -13.4);      // the sun, as low as it goes
  if (i == 0) return Light(LOW, 0.60, vec3(1.0, 0.62, 0.30) * 3600.0 * hidden(LOW), vec3(0), -1.0);
  if (i == 1) {
    vec3 at = KNOT + vec3(0.0, LANTERN_FLAME.y - DROP, 0.0);
    return Light(at, 0.022, LANTERN_COLOR * 2.4 * hidden(at), vec3(0), -1.0);
  }
  // the same sun, on what is near it
  if (i == 2) return Light(SUN + vec3(0, 0.05, 0.05), SUNR * 1.05, vec3(1.0, 0.66, 0.34) * 6.0, vec3(0), -1.0);
  // what is left of the night, from the other side of the room
  if (i == 3) return Light(vec3(-4.0, 3.4, 5.0), 1.6, vec3(0.40, 0.48, 0.90) * 31.0, vec3(0), -1.0);
  if (i == 4) return Light(vec3(0.0, 1.30, 3.4), 0.30, vec3(1.0, 0.66, 0.46) * 3.4, vec3(0), -1.0);
  gAsk = 0.0;
  return Light(vec3(4.0, 3.0, -2.5), 0.8, vec3(0.70, 0.50, 0.75) * 24.0, vec3(0), -1.0);
}

vec3 sky(vec3 rd) {
  vec2 q = across(normalize(mix(gLook, rd, 0.2)));
  float sun = sunAt();
  vec3 c = brushed(q, sun);
  // flats of painted cloud, one behind the other
  for (int i = 0; i < 3; i++) {
    float s = float(i), L = 0.062 + 0.012 * s, base = -0.268 - 0.016 * s, top = -9.0, n = floor(q.x / L);
    for (int k = -1; k <= 1; k++) {
      vec4 h = cellRnd(vec3(n + float(k), s, 13.0));
      float x = q.x - (n + float(k) + 0.3 + 0.4 * h.x) * L, R = L * (0.45 + 0.35 * h.y);
      if (abs(x) < R) top = max(top, base - 0.006 + 0.014 * h.z + sqrt(R * R - x * x) * 0.34);
    }
    top += (noise(vec3(q.x * 160.0, s, 1.0)) - 0.5) * 0.0024;
    float under = top - q.y;
    if (under > -0.001) {
      float dull = smoothstep(0.10, 0.30, q.x - sun);
      vec3 body = dawn(vec2(q.x, -0.20), sun) * mix(vec3(0.56, 0.52, 0.68), vec3(0.80, 0.80, 0.86), dull);
      vec3 rim = dawn(vec2(q.x, -0.25), sun) * mix(vec3(1.10, 1.06, 0.96), vec3(1.0), dull);
      body *= 0.92 + 0.16 * noise(vec3(q.x * 30.0, q.y * 190.0, s));
      vec3 k = mix(rim, body, smoothstep(0.0, 0.012, under));
      k = mix(k, dawn(q - vec2(0.0, 0.010), sun), smoothstep(0.006, 0.042, under));
      c = mix(c, k, smoothstep(-0.001, 0.001, under));
    }
  }
  vec3 o = pow(max(c, 0.0) / 255.0, vec3(2.2));
  // the lantern in the damp air
  vec2 f = q - across(normalize(KNOT + vec3(0, LANTERN_FLAME.y - DROP, 0) - EYE));
  return o + vec3(1.0, 0.50, 0.18) * 0.22 * exp(-dot(f, f) / 0.0012);
}

vec3 ambient(vec3 rd) {
  if (gPane > 0.5) return sky(gPane > 1.5 ? gLook : rd);
  vec3 east = vec3(0.42, 0.20, 0.14), west = vec3(0.035, 0.045, 0.10), up = vec3(0.10, 0.10, 0.17);
  vec3 c = mix(west, east, smoothstep(-0.3, 1.0, dot(rd, normalize(vec3(-0.25, 0.0, -1.0)))));
  return mix(c, up, smoothstep(0.1, 0.9, rd.y)) * smoothstep(-0.6, 0.1, rd.y);
}

Cam camera() {
  if (uPortrait > 0.5) return Cam(EYE, vec3(-0.53, 0.46, 0.0), 28.0, 0.008, 7.4, 0.0, vec2(0));
  return Cam(EYE, vec3(0.115, 0.66, 0.0), 23.6, 0.008, 7.4, 0.0, vec2(0));
}
