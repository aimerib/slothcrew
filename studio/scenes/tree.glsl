// Chapter VI, the heart. A tree whose leaves are words, a river, and the moon crossing it.
//@ exposure = 1.0
//@ power = 1.18
//@ sat = 1.20
//@ bloom = 0.09
//@ vignette = 0.45
//@ print 0 = inti | American Typewriter
//@ print 1 = killa | American Typewriter
//@ print 2 = intillama | American Typewriter
//@ print 3 = yaku | American Typewriter
//@ print 4 = wayra | American Typewriter
//@ print 5 = puncha | American Typewriter
//@ print 6 = ñan | American Typewriter
//@ print 7 = kushi | American Typewriter
//@ print 8 = shimi | American Typewriter
//@ print 9 = willana | American Typewriter
//@ print 10 = ñ | American Typewriter
//@ print 11 = a | American Typewriter
//@ print 12 = n | American Typewriter
#include "../props/sloth.glsl"
#include "../props/lantern.glsl"
#include "../props/world.glsl"
#include "../props/kapok.glsl"

uniform float uPortrait;     // 1: the 4:5 crop for phones
// Two more for the game behind the door, where the moon has gone missing.
uniform float uSunk;          // how far the moon is down: 1 it has not risen, 0 it is in its place
uniform float uKilla;        // where the leaf is: 0 in his hand, 1 on the tree and he has not seen it, 2 not there yet

#define NLIGHTS 8
#define HAZE

#define UP vec3(uPortrait > 0.5 ? 0.22 : 0.62, 1.06, -5.0)
#define MOON (UP - vec3(0, 3.9 * uSunk, 0))
const float MOONR = 1.57;
#define EYE vec3(uPortrait > 0.5 ? 1.06 : -0.22, 4.05, 11.06)
const vec3 LAMP = vec3(1.71, 2.585, 0.10);     // where the lantern's ring hangs

// Twelve frames there and back; 12 to 14 are 6 to 8 again, with a slow blink.
#define BEAT (float(uFrame > 11 ? uFrame - 6 : uFrame) * TAU / 12.0)
#define SWAY MARK(88)      // lantern: cos, sin; scarf: how far it blows, how much it turns
#define FLOW MARK(89).xy   // where the water is in its round

#define T_BED 80.0
#define T_WATER 11.0    // clear, like the lamp's chimney; told apart by where it is
#define T_SCARF 81.0
#define T_FLY 82.0
#define T_KEY 83.0      // typewriter keys, for stepping stones
#define T_POD 84.0
#define T_REED 85.0
#define T_STICK 86.0
#define NTUFT 10

// ---- him ----------------------------------------------------------------------------

// He hangs from the limb the way sloths do, belly to the sky. In his own space y runs
// from his hips to his head (left in the picture), z is up and x is away from us.
const vec3 HANG = vec3(1.30, 2.225, 0.12);
const float YAW = 0.08, ROLL = -0.15;
vec3 hung(vec3 p) { p = rotX(rotY(p - HANG, YAW), ROLL); return vec3(-p.z, -p.x, p.y); }
vec3 unhung(vec3 v) { return rotY(rotX(vec3(-v.y, v.z, -v.x), -ROLL), -YAW); }

// His scarf. It hangs down, whichever way up he is.
vec2 scarf(vec3 p, vec2 r) {
  vec3 q = p - vec3(0.0, 0.575, -0.045);
  if (length(q + vec3(0.05, 0.0, 0.15)) - 0.36 > r.x) return r;
  vec3 e = vec3(q.x, q.y * 0.98 + q.z * 0.196, q.z * 0.98 - q.y * 0.196);
  float d = 1e3;
  for (int i = ZERO; i < 2; i++) {
    float s = float(i);
    vec3 k = e - vec3(0.004 - s * 0.012, 0.022 - s * 0.050, 0.004);
    k = rotZ(rotX(k, 0.10 - s * 0.16), mix(0.10, -0.14, s));
    float R = 0.112 + s * 0.010, tr = 0.042;
    vec2 c = vec2(length(k.xz) - R, k.y);
    float t = length(c * vec2(1.0, 0.92)) - tr;
    if (t < 0.03) t -= knit(vec2(atan(k.z, k.x) * R / 0.0205, atan(c.y, c.x) * tr / 0.0190 + s * 0.4)) * 0.0085 - 0.002;
    d = smin(d, t, 0.008);
  }
  // the tail falls past his shoulder and turns a little as it goes
  float a = -(q.z + 0.02);
  vec3 k = vec3(q.y - 0.055 + SWAY.z * a * a - 0.020 * sin(a * 15.0), q.z + 0.02, q.x + 0.150 - 0.05 * a + 0.016 * sin(a * 19.0));
  k.xz = rot(SWAY.w * a - 0.35) * k.xz;
  k.z += k.x * k.x * 2.2;
  float tail = sdRoundBox(k + vec3(0, 0.165, 0), vec3(0.043, 0.180, 0.013), 0.012);
  if (tail < 0.03) tail -= knit(vec2(k.x / 0.0205 + 0.5, k.y / 0.0190)) * 0.0075 * step(abs(k.x), 0.039) - 0.002;
  vec3 e2 = k + vec3(0, 0.347, 0);
  if (e2.y < 0.05) {
    float n = clamp(floor(e2.x / 0.0145 + 0.5), -2.0, 2.0);
    e2.x -= n * 0.0145 + sin(e2.y * 60.0 + n * 2.0) * 0.0025;
    tail = min(tail, sdCapsule(e2, vec3(0, 0.025, 0), vec3(0, -0.040 - 0.008 * sin(n * 3.7), 0), 0.0058));
  }
  d = smin(d, tail * 0.7, 0.012);
  return d < r.x ? vec2(d, T_SCARF) : r;
}

// ---- the planet and its river -----------------------------------------------------------

const vec3 ORB = vec3(1.80, 0.0, -0.20);       // the middle of it, at the level of the water
const float FLAT = 1.75, EDGE = 1.25;

// A ball somebody sat on: flat enough on top for water to lie still.
float orb(vec3 p) {
  p -= ORB;
  float u = max(length(p.xz) - FLAT, 0.0), v = p.y + EDGE;
  return length(vec2(u, v > 0.0 ? v : v * 0.7)) - EDGE;
}

// The river comes in over the edge of the world, under the moon, goes round the tree and
// leaves at the front. x and z of the middle of it, and half its width.
const vec3 RIVER[7] = vec3[7](vec3(1.02, -3.40, 0.72), vec3(0.94, -1.70, 0.68), vec3(0.62, -0.60, 0.62), vec3(0.74, 0.40, 0.50),
  vec3(1.42, 0.98, 0.38), vec3(2.90, 1.20, 0.33), vec3(4.80, 0.95, 0.33));

// Distance from the waterline: more than 0 on dry land.
float shore(vec2 q) {
  float s = 1e3;
  for (int i = ZERO; i < 6; i++) {
    vec3 a = RIVER[i], b = RIVER[i + 1];
    float h = sat(dot(q - a.xy, b.xy - a.xy) / dot(b.xy - a.xy, b.xy - a.xy));
    s = smin(s, length(q - mix(a.xy, b.xy, h)) - mix(a.z, b.z, h), 0.10);
  }
  return s + (noise2(q * 3.1 + 4.0) - 0.5) * 0.16 + (noise2(q * 9.0) - 0.5) * 0.04;
}

float rise(float s) { return mix(-0.15, 0.045, smoothstep(-0.13, 0.06, s)) + 0.26 * smoothstep(0.0, 1.5, s); }

// The height of the ground at x, z
float land(vec2 q) {
  float u = min(max(length(q - ORB.xz) - FLAT, 0.0), EDGE * 0.98);
  return sqrt(EDGE * EDGE - u * u) - EDGE + rise(shore(q));
}

// Cellophane, pulled tight at the back and crinkled where it turns. It shimmers under
// the moon and lies still in front, so the loop can be laid over the picture.
float ripples(vec2 q) {
  vec2 f = FLOW * smoothstep(0.95, 0.50, q.y) * smoothstep(1.75, 1.35, q.x);
  float n = noise(vec3(q.x * 1.6 + f.x, q.y * 5.0, 1.0 + f.y)) + 0.5 * noise(vec3(q.x * 4.0 + 3.0 - f.x, q.y * 11.0, 2.0 + f.y));
  return mix(0.009, 0.021, smoothstep(-2.0, 0.4, q.y)) * (n - 0.75);
}

const float QUILT = 2.7;
vec3 quilt(vec3 p, out float R) { p -= ORB - vec3(0, 1.9, 0); R = length(p); return patches(rotY(p / R, 2.35), QUILT) * vec3(R, 1.0, R); }

vec2 planet(vec3 p, vec2 r) {
  float o = orb(p);
  if (o - 0.40 > r.x) return r;
  if (o > 0.60) return vec2(o - 0.40, W_FELT);
  float s = shore(p.xz), d = (o - rise(s)) * 0.66;
  if (s < -0.05) { if (d < r.x) r = vec2(d, T_BED); }
  else if (d > 0.050) { if (d - 0.026 < r.x) r = vec2(d - 0.026, W_FELT); }
  else {
    // felt offcuts, stuffed a little and sewn together, like the cover's
    float R;
    vec3 k = quilt(p, R);
    d += (0.026 * exp(-k.x * 26.0) - 0.010 - (noise(p * 38.0) - 0.5) * 0.006) * smoothstep(-0.05, 0.02, s);
    if (d * 0.9 < r.x) r = vec2(d * 0.9, W_FELT);
    if (k.x < 0.08 && s > 0.06) {
      float u = (fract(k.z / 0.094) - 0.5) * 0.094;
      float t = max(length(vec2(u - k.x * 0.2, d * 1.2 - 0.012 + k.x * k.x * 11.0)) - 0.0064, k.x - 0.036) * 0.7;
      if (t < r.x) r = vec2(t, W_STITCH);
    }
    // and a blanket stitch along the water, so the river cannot fray
    if (abs(s - 0.02) < 0.09) {
      vec2 a = p.xz - FOOT;
      float u = (fract(atan(a.y, a.x) * (length(a) > 2.0 ? 2.9 : 1.5) / 0.088) - 0.5) * 0.088;
      float t = max(length(vec2(u, d * 1.2 - 0.008)) - 0.0068, abs(s - 0.022) - 0.034) * 0.6;
      if (t < r.x) r = vec2(t, W_STITCH);
    }
  }
  if (gShadow < 0.5) {
    d = o - ripples(p.xz);
    if (d < r.x) r = vec2(d * 0.9, T_WATER);
  }
  return r;
}

// ---- along the banks ----------------------------------------------------------------------

// Reeds: pipe cleaners and paper blades. x, z, how far the clump spreads, a number.
const vec4 CLUMP[4] = vec4[4](vec4(0.06, -1.62, 0.34, 1.0), vec4(1.76, -1.72, 0.30, 2.0), vec4(-0.60, 0.42, 0.15, 3.0), vec4(3.95, -1.10, 0.36, 4.0));

vec2 reeds(vec3 p, vec2 r) {
  for (int i = ZERO; i < 4; i++) {
    vec4 C = CLUMP[i];
    float b = max(length(p.xz - C.xy) - C.z - 0.16, p.y - 0.92);
    if (b > r.x) continue;
    if (b > 0.12) { r = vec2(b, T_REED); continue; }
    for (int k = 0; k < 9; k++) {
      vec4 h = cellRnd(vec3(float(k), C.w, 23.0));
      float H = 0.34 + 0.50 * h.z;
      vec3 q = p - vec3(C.x + (h.x - 0.5) * 2.0 * C.z, -0.12, C.y + (h.y - 0.5) * C.z);
      float t = sat(q.y / H), lean = (h.w - 0.5) * 0.7 + 0.06;
      q.x -= lean * t * t * H;
      float ends = max(q.y - H, -q.y);
      if (k < 4) {
        float d = max(length(q.xz) - 0.0055, ends) * 0.8;
        if (d < r.x) r = vec2(d, T_REED);
        q.y -= H * 0.90;
        q.y -= clamp(q.y, -0.052, 0.052);
        d = (length(q) - 0.0185) * 0.8;
        if (d < r.x) r = vec2(d, T_REED + 0.50);
      } else {
        q.xz = rot(h.x * 3.0) * q.xz;
        float d = max(max(abs(q.x) - 0.017 * (1.0 - t * t), abs(q.z) - 0.0030), ends) * 0.8;
        if (d < r.x) r = vec2(d, T_REED + 0.25);
      }
    }
  }
  return r;
}

// Tufts of clipped felt, MARK(70 + i): where, and a number
vec2 tufts(vec3 p, vec2 r) {
  if (p.y - 0.50 > r.x) return r;
  for (int i = ZERO; i < NTUFT; i++) {
    vec4 T = MARK(70 + i);
    vec3 q = p - T.xyz;
    float b = length(q) - 0.20;
    if (b > r.x) continue;
    if (b > 0.10) { r = vec2(b, W_GRASS); continue; }
    for (int k = 0; k < 6; k++) {
      vec4 h = cellRnd(vec3(float(k), T.w, 17.0));
      float H = 0.09 + 0.09 * h.z;
      vec3 u = q - vec3((h.x - 0.5) * 0.09, -0.02, (h.y - 0.5) * 0.06);
      float t = sat(u.y / H);
      u.xz -= vec2(h.x - 0.5, h.w - 0.5) * 0.17 * t * t;
      float d = max(length(u.xz) - mix(0.0105, 0.0028, t), max(u.y - H, -u.y)) * 0.8;
      if (d < r.x) r = vec2(d, W_GRASS);
    }
  }
  return r;
}

// Dressmaker's pins for flowers, as at home. MARK(90 + i): where, and how tall
#define NPIN 6
vec2 pins(vec3 p, vec2 r) {
  if (p.y - 0.50 > r.x) return r;
  for (int i = ZERO; i < NPIN; i++) {
    vec4 P = MARK(90 + i);
    vec3 q = p - P.xyz;
    if (length(q) - P.w - 0.05 > r.x) continue;
    float k = float(i);
    q.xy = rot(0.22 * sin(k * 2.4)) * q.xy;
    vec2 o = pin(q, P.w, 0.021 + 0.004 * sin(k * 4.0), i == 2 ? 0.35 : (i % 2 == 0 ? 0.10 : 0.80));
    if (o.x < r.x) r = o;
  }
  return r;
}

// Three typewriter keys to cross by. They spell the word for a path.
vec4 key(int i) { return i == 0 ? vec4(0.34, 0.035, 0.20, 0.14) : (i == 1 ? vec4(0.70, 0.045, 0.06, -0.10) : vec4(1.06, 0.030, 0.13, 0.06)); }
vec3 onKey(vec3 p, int i) { vec4 K = key(i); return rotX(rotZ(p - K.xyz, K.w), 0.46 - K.w); }

vec2 keys(vec3 p, vec2 r) {
  if (sdBox(p - vec3(0.70, 0.02, 0.13), vec3(0.50, 0.08, 0.20)) > r.x) return r;
  for (int i = ZERO; i < 3; i++) {
    vec3 q = onKey(p, i);
    float d = sdRoundCylinder(q, 0.098, 0.012, 0.006);
    if (d < r.x) r = vec2(d, T_KEY + 0.25 * float(i));
    d = min(sdTorus(q - vec3(0, 0.010, 0), 0.105, 0.0095), max(length(p.xz - key(i).xz) - 0.020, max(p.y - 0.02, -0.16 - p.y)));
    if (d < r.x) r = vec2(d, W_STEEL);
  }
  return r;
}

// Half a seed pod makes a boat. A coffee stirrer makes a paddle.
vec3 afloat(vec3 p) { return rotZ(rotY(p - vec3(-0.20, 0.075, -0.42), 0.30), -0.16); }

vec2 canoe(vec3 p, vec2 r) {
  vec3 q = afloat(p);
  float b = sdBox(q, vec3(0.31, 0.12, 0.10));
  if (b > r.x) return r;
  if (b > 0.12) return vec2(b, T_POD);
  // both ends turn up
  vec3 u = q;
  float e = u.x / 0.29;
  u.y -= 0.075 * e * e * abs(e);
  float w = 0.072 * sqrt(max(1.0 - e * e * abs(e), 0.0)) + 0.002, a = atan(u.z, -u.y);
  float d = length(u.yz * vec2(0.95, 1.0)) - w - 0.0035 * abs(sin(a * 9.0 + u.x * 3.0));
  float shell = max(max(d, -d - 0.013), u.y - 0.012) * 0.7;
  shell = max(shell, abs(u.x) - 0.288);
  if (shell < r.x) r = vec2(shell, T_POD);
  // the thwart, and the paddle across it
  d = max(sdCapsule(u, vec3(0.05, 0.004, -0.07), vec3(0.05, 0.004, 0.07), 0.0062), d);
  vec3 v = rotZ(rotY(q - vec3(-0.06, 0.055, 0.045), -0.28), 0.24);
  d = min(d, sdBox(v, vec3(0.17, 0.0028, 0.0125)) - 0.0015);
  d = min(d, max(length((v - vec3(0.17, 0, 0)).xz) - 0.026, abs(v.y) - 0.0040));
  return d < r.x ? vec2(d, T_STICK) : r;
}

// ---- everything in its place ---------------------------------------------------------------

void sceneInit() {
  kapokInit();
  float beat = BEAT, breath = sin(beat);
  SETMARK(88, vec4(cos(0.022 * sin(beat - 0.6)), sin(0.022 * sin(beat - 0.6)), 0.85 + 0.20 * sin(beat - 0.5), 2.1 + 0.5 * sin(beat - 1.0)));
  SETMARK(89, vec4(0.34 * cos(beat), 0.34 * sin(beat), 0, 0));
  const vec2 G[10] = vec2[10](vec2(-0.42, -0.95), vec2(-0.30, 0.18), vec2(0.02, 1.00), vec2(1.62, 0.30), vec2(2.05, 0.62), vec2(1.52, -1.10),
    vec2(2.62, 0.52), vec2(3.45, 0.55), vec2(2.20, -1.75), vec2(4.10, -0.05));
  const vec3 F[6] = vec3[6](vec3(-0.14, 0.36, 0.11), vec3(-0.02, 0.74, 0.08), vec3(2.62, 0.70, 0.11), vec3(1.86, -0.62, 0.13), vec3(1.70, -1.30, 0.10), vec3(3.07, 0.60, 0.12));
  for (int i = 0; i < NPIN; i++) SETMARK(90 + i, vec4(F[i].x, land(F[i].xy), F[i].y, F[i].z));
  for (int i = 0; i < NTUFT; i++) SETMARK(70 + i, vec4(G[i].x, land(G[i]), G[i].y, float(i)));

  Sloth s = slothRest();
  s.hip = vec3(0.0, 0.24, 0.11); s.chest = vec3(0.0, 0.46, -0.07 - 0.006 * breath); s.head = vec3(0.0, 0.81, 0.006 * sin(beat - 0.6));
  s.footR = vec3(-0.092, 0.06, 0.52); s.poleFR = vec3(-0.8, -1.0, 0.0);
  s.clawFR = vec3(0.12, 0.0, 1.0); s.wideFR = vec3(0.0, -1.0, 0.0);
  s.footL = vec3(0.151, 0.24, 0.49); s.poleFL = vec3(1.0, -0.6, 0.0);
  s.clawFL = vec3(-0.12, 0.0, 1.0); s.wideFL = vec3(0.0, 1.0, 0.0);
  s.handR = vec3(-0.147, 0.44, 0.477); s.poleHR = vec3(-1.0, -0.5, 0.0);
  s.clawHR = vec3(0.12, 0.0, 1.0); s.wideHR = vec3(0.0, -1.0, 0.0);
  s.handL = vec3(0.04, 1.09, -0.22 + 0.009 * sin(beat - 0.8)); s.poleHL = vec3(0.1, 0.0, -1.0);
  s.clawHL = vec3(-0.1, 1.0, 0.12); s.wideHL = vec3(0.8, 0.0, 0.6);
  if (uKilla > 0.5) {     // nothing to hold, so it hangs
    s.handL = vec3(0.05, 0.80 + 0.010 * sin(beat - 0.8), -0.52); s.poleHL = vec3(0.1, -1.0, -0.4);
    s.clawHL = vec3(-0.05, 0.16 + 0.05 * sin(beat - 1.1), -1.0); s.wideHL = vec3(0.6, 0.8, 0.0);
  }
  s.lid = uFrame == 13 ? 1.0 : (uFrame > 11 ? 0.66 : 0.30); s.gaze = vec2(-0.70, 0.12); s.curl = 0.85; s.smile = 0.6;
  slothRig(s);
  // His head is the right way up even though the rest of him is not.
  vec3 f = normalize(vec3(-0.47, 0.88, 0.05 + 0.02 * sin(beat - 0.6))), up = normalize(vec3(0.05, -0.10, 1.0)), sd = normalize(cross(up, f));
  SETMARK(3, vec4(sd, s.gaze.x)); SETMARK(4, vec4(cross(f, sd), s.gaze.y)); SETMARK(5, vec4(f, 0));
  SETMARK(27, vec4(vec3(50.0), 0));     // his scarf is hung separately

  // which word goes where: stalk, direction in the picture, turn, roll, length, half width
  vec3 away = vec3(0, 6.0 * uPortrait, 0);     // two of them would be cut in half by the tall frame
  hangWord(0, vec3(1.93, 2.63, 0.26), -62.0, 8.0, 0.0, 0.42, 0.088);            // inti, by the lantern
  hangWord(1, HANG + unhung(s.handL + vec3(-0.02, 0.11, -0.02)), 190.0 + 1.6 * sin(beat - 1.2), 0.0, 10.0 + 5.0 * sin(beat - 1.6), 0.52, 0.090);   // killa, in his hand
  if (uKilla > 0.5) hangWord(1, vec3(0.25, 2.66 + 6.0 * step(1.5, uKilla), 0.14), 203.0 + 1.2 * sin(beat - 1.2), 0.0, 8.0 + 4.0 * sin(beat - 1.6), 0.52, 0.090);
  hangWord(2, vec3(0.31, 3.03, 0.14), 5.0, -8.0, 8.0, 0.80, 0.092);             // intillama, over his head
  hangWord(3, vec3(1.06, 0.062 + 0.005 * breath, -0.86), 176.0 + 0.8 * breath, 0.0, -30.0 + 2.0 * sin(beat - 0.9), 0.54, 0.112);   // yaku, on the water
  hangWord(4, vec3(-0.73, 2.905, -0.02) + away, 200.0, -20.0, 14.0, 0.44, 0.085);   // wayra, where the wind gets at it
  hangWord(5, vec3(1.55, 3.62, -0.42), 214.0, 10.0, 8.0, 0.54, 0.095);          // puncha
  hangWord(6, vec3(2.10, 0.205, 0.36), 187.0, 0.0, -20.0, 0.42, 0.095);         // ñan, come down by the roots
  hangWord(7, vec3(0.10, 3.60, -0.60), 199.0, 12.0, -6.0, 0.50, 0.090);         // kushi
  hangWord(8, vec3(2.80, 3.17, 2.68) + away, 236.0, 8.0, -8.0, 0.52, 0.098);    // shimi
  hangWord(9, vec3(2.286, 3.236, 2.70), 198.0, 6.0, 6.0, 0.62, 0.098);          // willana
}

vec3 lamped(vec3 p) { p -= LAMP; p.xy = mat2(SWAY.x, -SWAY.y, SWAY.y, SWAY.x) * p.xy; return p; }

// ---- hung from the flies ----------------------------------------------------------------

vec2 moon(vec3 p, vec2 r) {
  vec3 m = p - MOON;
  float d = length(m) - MOONR;
  if (d < r.x) {
    if (d < 0.2) {
      vec3 v = voronoi(normalize(m) * 2.3 + 1.7), w = voronoi(normalize(m) * 5.2 + 4.0);
      d += 0.076 * smoothstep(0.42, 0.18, v.x) - 0.027 * exp(-sq((v.x - 0.44) / 0.07));
      d += 0.027 * smoothstep(0.36, 0.18, w.x) - 0.012 * exp(-sq((w.x - 0.40) / 0.08));
      d *= 0.8;
    }
    if (d < r.x) r = vec2(d, W_MOON);
  }
  d = thread(p, MOON + vec3(0, MOONR, 0), 7.0, 0.008 - 0.0045 * uSunk);
  return d < r.x ? vec2(d, W_CORD) : r;
}

// Low cloud beyond the edge, where the river goes
vec2 mist(vec3 p, vec2 r) {
  r = cloud(p, r, vec3(-0.02, -0.62, -3.35), 0.62, 5.0);
  r = cloud(p, r, vec3(1.45, -0.70, -3.60), 0.66, 2.0);
  return cloud(p, r, vec3(2.75, -0.55, -3.30), 0.72, 9.0);
}

// A few brass stars, very high up
vec2 stars(vec3 p, vec2 r) {
  const vec4 AT[3] = vec4[3](vec4(-3.35, 3.42, -1.6, 0.070), vec4(-2.30, 3.66, -2.2, 0.055), vec4(-1.72, 3.20, -2.9, 0.048));
  for (int i = ZERO; i < 3; i++) {
    vec4 S = AT[i];
    vec3 q = p - S.xyz;
    float b = length(q.xz) - S.w;
    if (b > r.x) continue;
    if (b > 0.3) { r = vec2(b, W_THREAD); continue; }
    float d = thread(p, S.xyz + vec3(0, S.w * 0.98, 0), 4.0, 0.0034);
    if (d < r.x) r = vec2(d, W_THREAD);
    d = star(rotZ(rotY(q, float(i) * 0.6 - 0.5), 0.15 - 0.2 * float(i)), S.w);
    if (d < r.x) r = vec2(d, W_STAR);
  }
  return r;
}

// Fireflies: grain-of-wheat bulbs. The one in the folds of the roots is a real lamp; the
// others only warm what is close to them, mostly the paper they hide behind.
const int NFLY = 12;
const vec3 FLY[12] = vec3[12](vec3(2.33, 0.36, 0.05), vec3(0.70, 3.09, -0.10), vec3(2.63, 2.98, 2.52), vec3(-0.25, 3.42, -0.55),
  vec3(1.42, 3.34, -0.60), vec3(-0.72, 3.36, -0.62), vec3(0.36, 0.33, -1.10), vec3(-0.92, 2.86, -0.14), vec3(3.92, 2.72, -0.15),
  vec3(-0.46, 0.78, -0.30), vec3(1.97, 3.14, 2.54), vec3(2.00, 3.36, -0.70));

vec2 fireflies(vec3 p, vec2 r) {
  for (int i = ZERO; i < NFLY; i++) {
    float d = length(p - FLY[i]) - 0.013;
    if (d < r.x) r = vec2(d, T_FLY);
  }
  return r;
}

vec3 warmth(vec3 p, vec3 n, float through) {
  float g = 0.0;
  for (int i = 1; i < NFLY; i++) {
    vec3 d = FLY[i] - p;
    float d2 = dot(d, d), c = dot(n, d) / sqrt(d2);
    g += max(c, -c * through) / (d2 + 0.003);
  }
  return vec3(1.0, 0.66, 0.25) * 0.048 * g;
}

vec2 map(vec3 p) {
  vec2 r = kapok(p);
  r = planet(p, r);
  r = canoe(p, r);
  r = keys(p, r);
  r = reeds(p, r);
  r = tufts(p, r);
  r = pins(p, r);
  r = moon(p, r);
  r = mist(p, r);
  r = stars(p, r);
  if (gShadow < 0.5) r = fireflies(p, r);
  vec3 q = hung(p);
  vec2 s = slothMap(q);
  if (s.x < r.x) r = s;
  r = scarf(q, r);
  s = lanternMap(lamped(p));
  if (s.x < r.x) r = s;
  return r;
}

vec4 bounds() { return vec4(1.2, 1.7, -1.4, 5.7); }
vec4 hero() { return vec4(0.80, 2.42, 0.10, 1.0); }

float fuzz(float id) {
  if (id < 10.0) return slothFuzz(id);
  if (id == T_SCARF) return 0.0085;
  if (id == T_REED + 0.50) return 0.007;
  if (id == W_COTTON) return 0.075;     // small clouds, finer wool
  return worldFuzz(id);
}

Mat material(vec3 p, inout vec3 n, float id) {
  if (id < 10.0) { vec3 m = hung(n + HANG); Mat r = slothMat(hung(p), m, id); n = unhung(m); return r; }
  if (id == T_WATER && p.y < 1.0) { Mat m = newMat(vec3(0.86, 0.95, 0.94)); m.glass = 1.0; m.thick = 0.01; return m; }
  if (id < 20.0) return lanternMat(lamped(p), n, id);
  if (id >= K_BARK && id < 80.0) { Mat m = kapokMat(p, n, id); m.emi = m.alb * warmth(p, n, m.trans * 1.4); return m; }
  if (id == T_FLY) { Mat m = newMat(vec3(0)); m.emi = vec3(1.0, 0.52, 0.12) * 6.0; m.lamp = 1.0; m.spec = 0.0; return m; }
  if (id == T_SCARF) {
    vec3 c = mix(rgb(184.0, 74.0, 48.0), rgb(142.0, 52.0, 40.0), noise(p * 38.0) * 0.7);
    // two mustard stripes near the end, because someone cared
    float a = 0.045 - 0.02 - hung(p).z;
    c = mix(c, rgb(226.0, 168.0, 74.0), sat(smoothstep(0.012, 0.009, abs(a - 0.262)) + smoothstep(0.012, 0.009, abs(a - 0.302))));
    Mat m = newMat(c); m.spec = 0.0;
    return m;
  }
  if (id == T_BED) {
    // pebbles under the water, clearer towards the edge
    vec3 v = voronoi2(p.xz * 9.0);
    float edge = smoothstep(-0.45, -0.05, shore(p.xz));
    Mat m = newMat(mix(rgb(9.0, 26.0, 33.0), mix(rgb(40.0, 72.0, 70.0), rgb(116.0, 128.0, 104.0), fract(v.z * 7.0)), edge * smoothstep(0.02, 0.12, v.y - v.x)));
    m.spec = 0.0;
    return m;
  }
  if (id == W_FELT) {
    float R;
    vec3 s = quilt(p, R);
    float k = fract(s.y * 7.13);
    vec3 c = k < 0.44 ? rgb(84.0, 116.0, 66.0) : (k < 0.84 ? rgb(52.0, 102.0, 96.0) : rgb(132.0, 118.0, 66.0));
    c *= 0.86 + 0.28 * fract(s.y * 31.7);
    c = mix(c, c * 1.5 + 0.01, smoothstep(0.68, 0.86, noise(p * 95.0)) * 0.6);
    c = mix(c, c * 0.45, smoothstep(0.70, 0.88, noise(p * 60.0 + 9.0)) * 0.5);
    c *= mix(0.62, 1.0, smoothstep(0.0, 0.05, s.x)) * mix(0.55, 1.0, smoothstep(-0.02, 0.08, shore(p.xz)));
    Mat m = newMat(c); m.spec = 0.0;
    return m;
  }
  if (id >= T_KEY && id < T_KEY + 0.9) {
    int i = int((id - T_KEY) * 4.0 + 0.5);
    vec3 q = onKey(p, i);
    Mat m = newMat(mix(rgb(26.0, 25.0, 30.0), rgb(244.0, 232.0, 206.0), ink(10 + i, vec2(q.x, -q.z - (i == 0 ? 0.012 : 0.0)), 0.180) * step(0.0, q.y)));
    m.rough = 0.36; m.spec = 0.03;
    return m;
  }
  if (id == T_POD) {
    vec3 q = afloat(p);
    float in_ = smoothstep(0.069, 0.060, length(q.yz - vec2(0.075 * pow(abs(q.x) / 0.29, 3.0), 0.0)));
    Mat m = newMat(mix(rgb(112.0, 74.0, 46.0), rgb(218.0, 188.0, 136.0), in_) * (0.75 + 0.5 * noise(q * vec3(20.0, 90.0, 90.0))));
    m.rough = 0.5; m.spec = 0.03;
    return m;
  }
  if (id == T_STICK) { Mat m = newMat(rgb(222.0, 188.0, 134.0) * (0.8 + 0.35 * noise(p * vec3(14.0, 160.0, 160.0)))); m.spec = 0.02; return m; }
  if (id >= T_REED && id < T_REED + 0.9) {
    float part = id - T_REED;     // 0 the stem, 0.25 a blade, 0.5 the brown head
    Mat m = newMat(part < 0.1 ? rgb(136.0, 138.0, 88.0) : (part < 0.4 ? rgb(112.0, 140.0, 84.0) : rgb(92.0, 58.0, 38.0) * (0.7 + 0.6 * noise(p * 120.0))));
    m.spec = 0.0;
    if (part > 0.1 && part < 0.4) { m.trans = 0.35; m.thick = 0.008; }
    return m;
  }
  if (id == W_MOON) {
    vec3 q = normalize(p - MOON);
    float mare = fbm(q * 1.9 + 5.0, 4), fib = noise(p * vec3(18.0, 54.0, 18.0));
    vec3 v = voronoi(q * 2.3 + 1.7);
    Mat m = newMat(rgb(60.0, 58.0, 54.0));
    vec3 c = mix(rgb(255.0, 240.0, 208.0), rgb(172.0, 176.0, 188.0), smoothstep(0.42, 0.66, mare));
    c *= mix(1.0, 0.72, smoothstep(0.40, 0.20, v.x)) * (0.9 + 0.2 * fib);
    m.emi = c * vec3(1.36, 1.29, 1.15) * mix(0.55, 1.0, sat(n.z * 1.1)) * (0.80 + 0.34 * dot(n, vec3(-0.50, 0.62, 0.60)));
    m.spec = 0.0;
    // the water is generous with it
    if (dot(normalize(p - EYE), gLook) < 0.9990) m.emi *= vec3(2.1, 2.0, 1.7);
    return m;
  }
  return worldMat(p, n, id);
}

// ---- light ----------------------------------------------------------------------------

Light getLight(int i) {
  // the lantern, turned low
  if (i == 0) return Light(LAMP + LANTERN_FLAME.y * vec3(-SWAY.y, SWAY.x, 0), 0.022, LANTERN_COLOR * 1.25, vec3(0), -1.0);
  // the moon, and the light it throws forward over the water
  float risen = smoothstep(0.85, 0.15, uSunk);
  if (i == 1) return Light(MOON, MOONR * 1.02, vec3(0.86, 0.92, 1.0) * 9.0 * risen, vec3(0), -2.0);
  if (i == 2) return Light(vec3(0.45, 2.2, -3.1), 0.7, vec3(0.56, 0.80, 1.0) * 28.0 * risen, vec3(0), -2.0);
  // the big blue silk over the set
  if (i == 3) return Light(vec3(-4.6, 4.2, 6.0), 1.8, vec3(0.38, 0.48, 0.92) * 18.0, vec3(0), -2.0);
  // the moon again, coming back up off the river under him
  if (i == 4) return Light(vec3(0.15, 0.45, 1.6), 0.40, vec3(1.0, 0.86, 0.62) * 7.0 * risen, vec3(0.30, 0.74, -0.60), 0.80);
  // a small gold card by the lens
  if (i == 5) return Light(vec3(-1.5, 2.6, 2.5), 0.30, vec3(1.0, 0.72, 0.44) * 6.5, vec3(0), -2.0);
  // a cold edge down the far side of the trunk
  if (i == 6) return Light(vec3(6.4, 2.6, -2.4), 1.1, vec3(0.30, 0.50, 1.0) * 26.0, vec3(0), -2.0);
  // and one firefly
  return Light(FLY[0], 0.016, vec3(1.0, 0.62, 0.24) * 0.70, vec3(0), -1.0);
}

float haze(vec3 p) { return 0.010; }     // enough for the lantern to have a glow

vec3 sky(vec3 rd) {
  vec3 v = normalize(mix(gLook, rd, 0.2));
  vec3 c = backdrop(v, rgb(17.0, 21.0, 56.0), rgb(26.0, 58.0, 98.0), rgb(68.0, 128.0, 124.0), -0.34, 0.44);
  float up = smoothstep(-0.20, 0.0, v.y);
  c += rgb(255.0, 226.0, 178.0) * up * (dabs(v, 24.0, 0.20, 0.040, 0.0) + dabs(v, 52.0, 0.14, 0.048, 7.0) * 0.45);
  // the glow the moon leaves on the canvas all round, and mist where the river comes in
  vec3 at = normalize(MOON - EYE), w = v - normalize(UP - EYE);
  float m = max(acos(clamp(dot(v, at), -1.0, 1.0)) - 0.090, 0.0);
  c += rgb(136.0, 186.0, 200.0) * (0.44 * exp(-m * 27.0) + 0.07 * exp(-m * 6.0));
  c += rgb(164.0, 200.0, 200.0) * 0.50 * exp(-sq((w.y + 0.101) / 0.024) - sq((w.x - 0.015) / 0.080)) * (0.30 + 1.3 * noise(vec3(w.x * 24.0, w.y * 150.0, 3.0)));
  return c * 0.53;
}
vec3 ambient(vec3 rd) { return mix(vec3(0.020, 0.050, 0.055), vec3(0.016, 0.024, 0.055), smoothstep(-0.4, 0.6, rd.y)); }

Cam camera() {
  if (uPortrait > 0.5) return Cam(EYE, vec3(1.06, 1.74, 0.0), 24.6, 0.035, 11.1, 0.0, vec2(0));
  return Cam(EYE, vec3(-0.22, 1.72, 0.0), 24.0, 0.035, 11.1, 0.0, vec2(0));
}
