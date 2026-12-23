// Chapter VII. The narrator's own planet. The lamp was left on, and has now been bent
// over to light a portrait: the sloth is sitting for his picture, and sitting very well.
//@ exposure = 1.0
//@ power = 1.18
//@ sat = 1.22
//@ bloom = 0.09
//@ vignette = 0.45
//@ print 0 = the  the  the  the | American Typewriter | bold
//@ print 2 = FIRST WORDS | Baskerville | bold
//@ print 3 = PATIENCE | Baskerville | bold
//@ print 4 = home | SignPainter
//@ print 5 = 2 steps | SignPainter
//@ print 6 = 2 years | SignPainter
#include "../props/sloth.glsl"
#include "../props/lantern.glsl"
#include "../props/world.glsl"
#include "../props/desk.glsl"

uniform float uPortrait;     // 1: the tall crop for phones

#define NLIGHTS 8
#define HAZE

#define M_TURF 70.0
#define M_PATH 71.0      // where the pile has worn away and the backing shows
#define M_FIELD 72.0     // the vegetable bed
#define M_SHEET 73.0
#define M_PRINT 74.0
#define M_PEG 75.0
#define M_ROPE 76.0
#define M_SIGN 77.0      // .5 the board that points left
#define M_VELVET 78.0    // the cloth the photographer hides under
#define M_BOOT 79.0      // .5 the soles
#define M_MOTH 80.0      // .5 those that live in brighter light

// ---- where everything stands ----------------------------------------------------------

const float PR = 1.55;
const vec3 PC = vec3(0.0, -PR, 0.0);          // the top of the planet is y = 0

// A direction on the planet: degrees to the right of the top, degrees round to the front.
// Written out, so that the fixed ones cost nothing.
#define spot(right, front) vec3(sin(radians(right)), cos(radians(right)) * cos(radians(front)), cos(radians(right)) * sin(radians(front)))

// Whatever stands somewhere keeps four marks: its foot and size, then its three axes.
#define DESK 40
#define LENS 44
#define HIM 48
#define CHAIR 52
#define SHEET 56
#define SIGN 60
#define BOOKS 64
#define CAN 68
void stand(int i, vec3 foot, vec3 up, float face, float size) {
  up = normalize(up); face = radians(face);
  vec3 z = vec3(sin(face), 0, cos(face)); z = normalize(z - up * dot(z, up));
  SETMARK(i, vec4(foot, size));
  SETMARK(i + 1, vec4(cross(up, z), 0)); SETMARK(i + 2, vec4(up, 0)); SETMARK(i + 3, vec4(z, 0));
}
#define AXES(i) mat3(MARK(i + 1).xyz, MARK(i + 2).xyz, MARK(i + 3).xyz)
#define INTO(i, p) (((p) - MARK(i).xyz) * AXES(i) / MARK(i).w)
#define OUTOF(i, q) (MARK(i).xyz + AXES(i) * (q) * MARK(i).w)
// Can a thing that reaches this far from its foot be nearer than d?
bool within(int i, vec3 p, float reach, float d) { p -= MARK(i).xyz; return dot(p, p) < sq(reach + max(d, 0.0)); }
// A prop from the desk, at the size it was given
#define PROP(i, call) { vec3 q = INTO(i, p); float k = MARK(i).w; vec2 s = vec2(r.x / k, r.y); s = call; r = vec2(s.x * k, s.y); }

const vec3 LAMP = vec3(-1.12, DESK_H, -0.15), ELBOW = vec3(0.95, 1.30, 0.0), WRIST = vec3(-0.12, 2.55, 0.94);
#define AIM MARK(72).xyz
#define LEG(i) MARK(73 + (i)).xyz        // where the camera's feet are
#define FANNED(a) vec2(sin(radians(a)), cos(radians(a)))
const vec2 FAN[3] = vec2[3](FANNED(-10.0), FANNED(110.0), FANNED(230.0));     // and which way they spread
#define SWAY(i) MARK(76 + (i))           // the prints on the line
#define BULB MARK(79).xyz
#define VALVE MARK(80).xyz
#define TOP(i) MARK(81 + (i)).xyz        // where the line is tied: left, right
#define BEAT (float(uFrame > 11 ? uFrame - 6 : uFrame) * TAU / 12.0)     // there and back; 12 to 14 blink
const vec3 LANTERN = vec3(0.02, 0.270, 0.56);

// The clothes line, in the sheet's frame
const vec3 LA = vec3(-1.28, 1.40, 0.0), LB = vec3(0.66, 1.50, 0.0);
const float SAG = 0.055;
float lineAt(float x) { float t = (x - LA.x) / (LB.x - LA.x); return mix(LA.y, LB.y, t) - 4.0 * SAG * t * (1.0 - t); }

void sceneInit() {
  const vec3 Y = vec3(0, 1, 0);
  vec3 u = spot(24.0, -8.0);
  stand(DESK, PC + u * (PR - 0.128), mix(u, Y, 0.2), -6.0, 0.42);
  u = spot(16.5, 23.0);
  stand(CHAIR, PC + u * (PR - 0.004), mix(u, Y, 0.2), -24.0, 0.42);
  u = spot(-15.0, -10.0);
  stand(SHEET, PC + u * PR, vec3(-0.05, 1.0, 0.0), 12.0, 1.0);
  u = spot(-13.0, 61.0);
  stand(SIGN, PC + u * PR, mix(u, Y, 0.65), 4.0, 1.0);
  u = spot(0.0, 68.0);
  stand(CAN, PC + u * PR, mix(u, Y, 0.62), -12.0, 1.0);

  // three books to sit on, and he sits on them
  u = spot(-14.0, 8.0);
  vec3 seat = PC + u * (PR + 0.012);
  stand(BOOKS, seat, vec3(-0.05, 1.0, 0.03), 3.0, 1.25);
  stand(HIM, OUTOF(BOOKS, vec3(0.045, BOOKS_H, 0.0)), vec3(-0.04, 1.0, 0.0), 40.0, 1.1);

  // the camera looks a little up at him; its feet find the ground where they can
  vec3 at = vec3(1.27, 0.35, 0.60), z = normalize(OUTOF(HIM, vec3(0.0, 0.62, 0.0)) - at - vec3(0, 0.18, 0));
  stand(LENS, at, vec3(-z.x * z.y, 1.0 - z.y * z.y, -z.z * z.y), degrees(atan(z.x, z.z)), 0.95);
  SETMARK(LENS, vec4(at - MARK(LENS + 2).xyz * 0.985 * 0.95, 0.95));
  for (int i = ZERO; i < 3; i++) SETMARK(73 + i, vec4(PC + normalize(at + vec3(0.36 * FAN[i].x, -0.9, 0.36 * FAN[i].y) - PC) * (PR - 0.02), 0));
  z = normalize(OUTOF(HIM, vec3(0.05, 0.54, 0.15)) - OUTOF(DESK, LAMP + WRIST));
  SETMARK(72, vec4(z * AXES(DESK), 0));
  SETMARK(79, vec4(OUTOF(DESK, LAMP + lampBulb(WRIST, AIM)), 0));
  SETMARK(80, vec4(OUTOF(DESK, vec3(0.36, DESK_H, 0.10) + rotY(MODEL_VALVE * 1.2, -0.16)), 0));
  SETMARK(81, vec4(OUTOF(SHEET, LA), 0));
  SETMARK(82, vec4(OUTOF(SHEET, LB), 0));

  // Everything on the line stirs; he does not. The prints have turned their backs to the lamp,
  // which would only just graze them.
  for (int i = ZERO; i < 3; i++) {
    float t = float(i);
    SETMARK(76 + i, vec4(0.10 * sin(BEAT - t * 0.8) + 0.05, 0.05 * sin(BEAT * 2.0 + t * 2.1), 0.56 + 0.10 * sin(t * 2.6 + 0.4) + 0.08 * sin(BEAT + t), 0));
  }

  Sloth s = slothRest();
  s.hip = vec3(0.0, 0.150, -0.030); s.chest = vec3(0.0, 0.390, -0.040); s.head = vec3(0.0, 0.692, 0.022);
  s.headAng = vec3(-0.09, 0.10, 0.03);
  s.handL = vec3(0.075, 0.190, 0.275); s.poleHL = vec3(0.65, -0.70, -0.55);
  s.clawHL = vec3(-1.0, -0.20, 0.25); s.wideHL = vec3(0.1, -0.3, -1.0);
  s.handR = vec3(-0.060, 0.215, 0.270); s.poleHR = vec3(-0.65, -0.70, -0.55);
  s.clawHR = vec3(1.0, -0.25, 0.25); s.wideHR = vec3(0.1, 0.3, 1.0);
  s.footL = vec3(0.105, -0.155, 0.250); s.poleFL = vec3(0.25, 0.7, 1.0);
  s.clawFL = vec3(0.10, -0.10, 1.0); s.wideFL = vec3(-1.0, 0.0, 0.1);
  s.footR = vec3(-0.100, -0.155, 0.255); s.poleFR = vec3(-0.25, 0.7, 1.0);
  s.clawFR = vec3(-0.08, -0.10, 1.0); s.wideFR = vec3(-1.0, 0.0, -0.1);
  s.gaze = vec2(0.25, 0.05); s.smile = 0.25; s.wind = 0.0;
  s.lid = uFrame == 13 ? 1.0 : (uFrame == 12 || uFrame == 14 ? 0.62 : 0.24);
  slothRig(s);
}

vec4 bounds() { return vec4(-0.15, -0.35, 0.0, 3.15); }
vec4 hero() { return vec4(-0.10, 0.62, 0.10, 0.95); }

// ---- the planet -------------------------------------------------------------------------

// The footpath: once round, and home again. x: how far off it we are, y: how far along.
const vec3 WA = normalize(vec3(0.10, 0.70, -0.72)), WB = normalize(cross(WA, vec3(1, 0, 0))), WC = cross(WB, WA);
vec2 way(vec3 dir) {
  float a = atan(dot(dir, WB), dot(dir, WC));
  return vec2(asin(clamp(dot(dir, WA), -1.0, 1.0)) - 0.050 * sin(a * 3.0 + 1.0) - 0.022 * sin(a * 7.0), a) * PR;
}
// Below zero where feet have been: along the path, and from the chair down to it
float trodden(vec3 dir) {
  if (abs(dot(dir, WA)) > 0.26 && dot(dir, spot(15.0, 37.0)) < 0.93) return 0.15;      // nowhere near
  float d = abs(way(dir).x) - 0.098, e = sdCone(dir, spot(17.0, 28.0), spot(13.0, 46.0), 0.080, 0.050) * PR;
  return smin(d, e, 0.16) - 0.034 * (noise(dir * 14.0) - 0.5) - 0.018 * (noise(dir * 45.0) - 0.5);
}

// The vegetable bed lies a little askew: how far along it, how far across
const vec3 BED = spot(29.0, 63.0), BX = normalize(vec3(BED.z, 0, -BED.x)), BY = cross(BED, BX);
const vec3 ALONG = cos(0.24) * BX + sin(0.24) * BY, ACROSS = cos(0.24) * BY - sin(0.24) * BX;
vec2 bed(vec3 dir) { return vec2(dot(dir, ALONG), dot(dir, ACROSS)) * PR; }

// The ground before anything grows on it, dug level under the books
float soil(vec3 p) {
  float d = length(p - PC) - PR;
  if (d > 0.4) return d - 0.05;
  if (!within(BOOKS, p, 0.60, d)) return d;
  return smin(d, sdRoundCylinder(INTO(BOOKS, p) * MARK(BOOKS).w + vec3(0, 0.102, 0), 0.42, 0.10, 0.03), 0.08);
}

const float PATCH = 1.55, FURROW = 0.046;
vec3 quilt(vec3 dir) { return patches(rotY(rotX(dir, 5.815), 2.094), PATCH); }
vec2 ground(vec3 p, vec2 r) {
  float d = soil(p);
  if (d - 0.05 > r.x) return r;
  if (d > 0.12) return vec2(d - 0.05, M_TURF);
  vec3 dir = normalize(p - PC);
  d -= 0.030 * (fbm(dir * 2.6 + 3.0, 2) - 0.5);

  // a vegetable bed, stuffed and sewn on
  vec2 f = bed(dir);
  float edge = 1.0;
  if (dot(dir, BED) > 0.96) edge = length(max(abs(f + 0.014 * vec2(sin(f.y * 13.0), sin(f.x * 9.0 + 1.0))) - vec2(0.17, 0.085), 0.0)) - 0.075;
  if (edge < 0.0) {
    float pile = d - 0.004 - 0.026 * smoothstep(0.0, -0.05, edge) * (0.45 + 0.55 * sqrt(abs(cos(f.y * PI / FURROW)))) - 0.012 * noise(p * 70.0);
    vec2 o = vec2(pile * 0.7, M_FIELD);
    return o.x < r.x ? o : r;
  }

  float on = trodden(dir), grown = smoothstep(-0.01, 0.05, min(on, edge));
  // the turf was laid in pieces
  vec3 s = quilt(dir) * vec3(PR, 1.0, PR);
  float turf = d - (0.022 * noise(p * 21.0) + 0.012 * noise(p * 47.0)) * grown - 0.012 * exp(-sq((on - 0.030) / 0.030)) + 0.026 * exp(-s.x * 28.0) * grown;
  vec2 o = vec2(mix(d + 0.014, turf, smoothstep(-0.012, 0.012, on)) * 0.8, on < 0.0 ? M_PATH : M_TURF);
  if (s.x < 0.07 && min(on, edge) > 0.02) {
    float cell = 0.100, u = (fract(s.z / cell) - 0.5) * cell;
    float t = max(length(vec2(u - s.x * 0.25, d - 0.026 + s.x * s.x * 11.0)) - 0.0062, s.x - 0.040);
    if (t * 0.7 < o.x) o = vec2(t * 0.7, W_STITCH);
  }
  return o.x < r.x ? o : r;
}

// One leaf of felt, from the stem outwards along x
float sprout(vec3 q) {
  vec2 f = vec2(q.x - 0.030, abs(q.z));
  return max(length(f + vec2(0, 0.0170)) - 0.0325, abs(q.y + 4.0 * q.x * q.x - 5.0 * q.z * q.z) - 0.0026) * 0.75;
}
// Pins for flowers: how tall, which colour, and where
const vec2 PIN[10] = vec2[10](vec2(0.17, 0.35), vec2(0.13, 0.10), vec2(0.09, 0.62), vec2(0.12, 0.80), vec2(0.09, 0.10),
  vec2(0.10, 0.62), vec2(0.11, 0.10), vec2(0.16, 0.10), vec2(0.11, 0.62), vec2(0.11, 0.35));
const vec3 PINS[10] = vec3[10](spot(-40.0, -3.0), spot(-36.0, 26.0), spot(-30.0, 32.0), spot(-34.0, 62.0), spot(-29.0, 69.0),
  spot(1.0, 54.0), spot(40.0, 45.0), spot(59.0, 9.0), spot(63.0, 24.0), spot(20.0, 76.0));
// Tufts the shears have missed
const vec3 TUFTS[9] = vec3[9](spot(-36.0, -4.0), spot(-46.0, 14.0), spot(-49.0, 9.0), spot(-24.0, 33.0), spot(30.0, 34.0),
  spot(60.0, 12.0), spot(65.0, 26.0), spot(36.0, 2.0), spot(-55.0, 40.0));

// Something has come up, and there is a can to water it from
vec2 garden(vec3 p, vec2 r) {
  float high = length(p - PC) - PR;
  if (high > 0.35) { put(r, high - 0.27, W_GRASS, p); return r; }     // nothing grows up here
  const vec3 S[7] = vec3[7](vec3(-0.135, 0.046, 1.15), vec3(-0.015, 0.046, 0.8), vec3(0.120, 0.046, 1.3), vec3(-0.070, 0.0, 0.7), vec3(0.055, -0.004, 0.9), vec3(-0.150, -0.050, 0.9), vec3(0.150, -0.046, 1.1));
  if (length(p - PC - BED * PR) - 0.38 < r.x) {
    for (int i = ZERO; i < 8; i++) {
      vec2 f = i < 7 ? S[i].xy : vec2(-0.225, 0.030);
      vec3 up = normalize(BED + (ALONG * f.x + ACROSS * f.y) / PR), foot = PC + up * (PR + 0.016);
      float b = length(p - foot - up * 0.04) - 0.105;
      if (b > r.x) continue;
      if (b > 0.10) { r = vec2(b, W_LEAF); continue; }
      if (i == 7) {
        // what it will be, if it is anything
        vec3 q = standAt(p, foot, normalize(vec3(-0.15, 1.0, 0.25)), 0.25);
        put(r, sdCapsule(q, vec3(0, -0.03, 0), vec3(0, 0.080, 0), 0.0050), M_PEG, q);
        q = rotZ(q - vec3(0.002, 0.092, 0.006), 0.10);
        put(r, sdRoundBox(q, vec3(0.034, 0.026, 0.0020), 0.0015) * 0.9, M_PRINT, vec3(q.xy, 3.0));
        continue;
      }
      vec3 q = standAt(p, foot, normalize(up + vec3(0, 0.5, 0)), float(i) * 1.9 + 0.4) / S[i].z;
      float d = sdBezier(q, vec3(0, -0.03, 0), vec3(0.006, 0.015, 0), vec3(0, 0.040, 0), 0.0060, 0.0045);
      d = min(d, sprout(rotZ(vec3(abs(q.x), q.y - 0.026, q.z), -0.45)));
      d = min(d, sprout(rotZ(vec3(abs(q.z), q.y - 0.038, q.x), -0.65) / 0.62) * 0.62) * S[i].z;
      if (d < r.x) r = vec2(d, W_LEAF + 0.6);
    }
  }
  for (int i = ZERO; i < 10; i++) {
    vec3 up = PINS[i], q = p - PC - up * (PR + 0.09);
    if (dot(q, q) > sq(r.x + 0.14)) continue;
    vec2 o = pin(standAt(p, PC + up * (PR + 0.01), normalize(up + vec3(0.14, 0.1, 0.08) * sin(float(i) * 2.4)), 0.0), PIN[i].x, 0.024 + 0.006 * sin(float(i) * 4.0), PIN[i].y);
    if (o.x < r.x) r = o;
  }
  for (int i = ZERO; i < 9; i++) {
    vec3 up = TUFTS[i], q = p - PC - up * (PR + 0.012);
    if (dot(q, q) > sq(r.x + 0.16)) continue;
    float n = float(i + 1);
    q = standAt(q, vec3(0), normalize(up + vec3(0, 0.25, 0)), n) / 0.72;
    for (int k = 0; k < 5; k++) {
      vec4 h = cellRnd(vec3(float(k), n, 17.0));
      vec3 b = vec3((h.x - 0.5) * 0.07, 0.0, (h.y - 0.5) * 0.07);
      float d = 0.72 * sdBezier(q, b, b + vec3((h.x - 0.5) * 0.05, 0.08, 0), b + vec3((h.x - 0.5) * 0.22, 0.10 + 0.09 * h.z, (h.y - 0.5) * 0.18), 0.0125, 0.0035);
      if (d < r.x) r = vec2(d, W_GRASS);
    }
  }
  if (!within(CAN, p, 0.32, r.x)) return r;
  vec3 q = INTO(CAN, p);
  float b = length(q - vec3(0.0, 0.09, 0)) - 0.23;
  if (b > r.x) return r;
  if (b > 0.15) return vec2(b, D_MUG);
  float R = length(q.xz), y = q.y;
  float d = abs(sdFrustum(q - vec3(0, 0.072, 0), 0.070, 0.082, 0.066)) - 0.0035;
  d = max(d, y - 0.139 - 0.10 * q.x);
  d = min(d, length(vec2(R - 0.082, y - 0.006)) - 0.007);
  float spout = sdCone(q, vec3(0.060, 0.030, 0), vec3(0.176, 0.150, 0), 0.020, 0.011);
  vec3 rose = (q - vec3(0.186, 0.160, 0)) * frameY(normalize(vec3(0.116, 0.12, 0)));
  spout = min(spout, sdFrustum(rose, 0.014, 0.011, 0.030));
  spout = min(spout, sdCapsule(q, vec3(0.05, 0.128, 0), vec3(0.135, 0.108, 0), 0.0042));
  d = min(d, spout);
  vec3 h = q - vec3(-0.045, 0.125, 0);
  d = min(d, max(length(vec2(length(h.xy * vec2(1.0, 0.9)) - 0.072, h.z * 0.6)) - 0.0065, dot(h.xy, vec2(0.8, -0.6)) - 0.01));
  put(r, d * 0.85, D_MUG, vec3(q.x, R < 0.069 && y > 0.01 && y < 0.15 ? 0.25 : y * 1.42, q.z));   // blue inside
  return r;
}

// His walking boots. They have been all the way round.
vec2 boot(vec3 q, vec2 r) {
  float b = length(q - vec3(0, 0.065, 0.045)) - 0.115;
  if (b > r.x) return r;
  if (b > 0.1) return vec2(b, M_BOOT);
  float sole = max(sdCone(vec3(q.x, 0.0, q.z), vec3(0, 0, 0.0), vec3(0, 0, 0.100), 0.028, 0.034), abs(q.y - 0.007 - 0.4 * sq(max(q.z - 0.06, 0.0))) - 0.007) - 0.0015;
  put(r, sole * 0.9, M_BOOT + 0.5, q);
  float d = smin(sdEllipsoid(q - vec3(0, 0.030, 0.092), vec3(0.032, 0.027, 0.043)), sdCone(q, vec3(0, 0.032, 0.080), vec3(0, 0.074, 0.014), 0.026, 0.029), 0.02);
  d = smin(d, sdCone(q, vec3(0, 0.030, 0.0), vec3(0.006, 0.135, -0.010), 0.029, 0.034), 0.02);
  d = smax(d, q.y - 0.138 - 0.3 * q.z, 0.004);
  d = smax(d, -sdCone(q, vec3(0, 0.060, 0.0), vec3(0.006, 0.160, -0.011), 0.022, 0.031), 0.004);
  d = max(d, 0.010 - q.y) + 0.0022 * (noise(q * 55.0) - 0.5) * smoothstep(0.03, 0.08, q.y);
  put(r, d * 0.85, M_BOOT, q);
  vec3 l = vec3(abs(q.x), q.y, q.z);
  d = 1e3;
  for (int i = ZERO; i < 3; i++) {
    float t = float(i) * 0.024;
    d = min(d, sdCapsule(l, vec3(0.0, 0.066 + t * 1.15, 0.069 - t), vec3(0.021, 0.060 + t * 1.15, 0.054 - t), 0.0030));
  }
  d = min(d, sdBezier(q, vec3(0.010, 0.112, 0.030), vec3(0.055, 0.110, 0.060), vec3(0.050, 0.010, 0.075), 0.0026, 0.0022));
  put(r, d, M_ROPE, q);
  return r;
}
vec2 boots(vec3 p, vec2 r) {
  vec3 u = spot(9.5, 36.0), v = spot(14.0, 42.0);
  if (length(p - PC - spot(12.0, 39.0) * PR) - 0.28 > r.x) return r;
  r = boot(standAt(p, PC + u * (PR - 0.004), normalize(u + vec3(0, 0.25, 0)), 2.4), r);
  // the other one has fallen over, and shows why he stopped
  vec3 toe = normalize(cross(cross(v, vec3(1.0, 0.0, 0.35)), v)), up = normalize(v + 0.25 * cross(v, toe));
  return boot((p - PC - v * (PR + 0.024)) * mat3(-up, cross(up, toe), toe), r);
}

// ---- the sitting ------------------------------------------------------------------------

// A bed sheet, pegged to the line and brought forward under the books
vec2 sheet(vec3 p, vec3 q, vec2 r) {
  float b = sdBox(q - vec3(0.0, 0.55, 0.36), vec3(0.60, 0.98, 0.54));
  if (b > r.x) return r;
  if (b > 0.15) return vec2(b, M_SHEET);
  float hang = smoothstep(0.10, 1.2, q.y), x = q.x + 0.02 * sin(q.y * 3.0);
  float z = q.z + hang * (0.017 * sin(x * 9.4 + 0.6 * sin(q.y * 2.3)) + 0.010 * sin(x * 21.0 + q.y * 1.7 + 1.0));
  // it was kept folded, and has not forgotten
  z += 0.0045 * exp(-sq((abs(q.x - 0.01) - 0.185) / 0.010)) - 0.0045 * exp(-sq((abs(q.y - 0.72) - 0.30) / 0.010));
  float g = soil(p) - 0.020 - 0.010 * noise(q * vec3(9.0, 3.0, 9.0));
  float d = smin(z, g, 0.24);
  float slack = 0.018 * sq(sin((q.x + 0.50) * PI / 0.335));
  float side = abs(q.x) - 0.545 - 0.010 * sin(q.y * 6.0 + q.z * 9.0), top = q.y - lineAt(q.x) + 0.006 + slack, front = q.z - 0.80 - 0.02 * sin(q.x * 7.0);
  float hem = max(side, max(top, front));
  d = max(d - 0.0042 - 0.0022 * smoothstep(-0.024, -0.018, hem), -d - mix(0.004, 0.020, smoothstep(0.0, -0.07, hem)));
  d = smax(d, hem, 0.003) * 0.72;
  put(r, d, M_SHEET, vec3(q.x, q.y - q.z, hem));
  return r;
}

const float PEGS[7] = float[7](-1.105, -0.898, -0.691, -0.50, -0.165, 0.170, 0.505);
vec2 washing(vec3 q, vec2 r) {
  float b = sdBox(q - vec3(-0.31, 1.33, 0.0), vec3(1.02, 0.21, 0.13));
  if (b > r.x) return r;
  if (b > 0.12) return vec2(b, M_ROPE);
  float d = sdBezier(q, LA, vec3(0.5 * (LA.xy + LB.xy) - vec2(0, 2.0 * SAG), 0.0), LB, 0.0052, 0.0052);
  put(r, d, M_ROPE, q);
  for (int i = ZERO; i < 7; i++) {
    float x = PEGS[i];
    vec3 k = q - vec3(x, lineAt(x), 0.0);
    if (length(k + vec3(0, 0.10, 0)) - 0.17 > r.x) continue;
    if (i < 3) {
      // a print, still a little damp
      vec4 w = SWAY(i);
      vec3 l = rotZ(rotY(rotX(k + vec3(0, 0.008, 0), w.x), w.z), w.y) + vec3(0.0, 0.114, 0.0);
      l.z += 0.9 * l.x * l.x - 1.4 * sq(min(l.y + 0.03, 0.0));
      put(r, sdRoundBox(l, vec3(0.086, 0.110, 0.0024), 0.002) * 0.85, M_PRINT, vec3(l.xy, float(i)));
      k = rotX(k, w.x * 0.5);
    }
    k = rotZ(k, 0.25 * sin(float(i) * 2.3));
    k.y += 0.008;
    float slat = sdBox(vec3(k.x, k.y, abs(k.z) - 0.0075 - 0.05 * max(k.y, 0.0)), vec3(0.0075, 0.034, 0.0045)) - 0.001;
    put(r, slat, M_PEG, k);
    put(r, sdTorus(k.yxz - vec3(0.004, 0, 0), 0.0075, 0.0022), D_BRASS + 0.5, k);
  }
  return r;
}

// Two branches that were nearly straight
Limb poles(vec3 p) {
  Limb L = limbs();
  if (p.x < -0.8) {
    vec3 F = PC + spot(-50.0, 7.0) * (PR - 0.06), T = TOP(0), M = mix(F, T, 0.52) + vec3(0.055, 0, 0.02), K = mix(M, T, 0.42) + vec3(-0.014, 0, 0);
    limb(L, p, F, mix(F, M, 0.5) + vec3(0.045, 0, 0), M, 0.040, 0.029, 0.03, 0.0);
    limb(L, p, M, mix(M, T, 0.5) + vec3(-0.035, 0, 0), T + vec3(-0.030, 0.10, 0), 0.029, 0.017, 0.03, 0.9);
    limb(L, p, K, K + vec3(-0.060, 0.03, 0.02), K + vec3(-0.080, 0.10, 0.03), 0.014, 0.008, 0.02, 2.0);
  } else {
    vec3 F = PC + spot(3.5, -16.0) * (PR - 0.06), T = TOP(1), M = mix(F, T, 0.50) + vec3(0.035, 0, 0);
    limb(L, p, F, mix(F, M, 0.5) + vec3(0.050, 0, 0), M, 0.040, 0.030, 0.03, 0.0);
    limb(L, p, M, mix(M, T, 0.5) + vec3(-0.012, 0, 0), T + vec3(0.0, -0.045, 0), 0.030, 0.021, 0.03, 0.8);
    // the fork the line lies in
    limb(L, p, T + vec3(0.0, -0.06, 0), T + vec3(-0.010, -0.01, 0), T + vec3(-0.055, 0.060, 0.01), 0.019, 0.011, 0.02, 1.5);
    limb(L, p, T + vec3(0.0, -0.06, 0), T + vec3(0.020, -0.01, 0), T + vec3(0.050, 0.085, -0.01), 0.018, 0.010, 0.02, 1.5);
  }
  return L;
}

vec2 standing(vec3 p, vec2 r) {
  bool left = p.x < -0.8;
  float b = left ? sdCapsule(p, PC + spot(-50.0, 7.0) * PR, TOP(0), 0.13) : sdCapsule(p, vec3(0.10, 0.0, -0.42), TOP(1), 0.13);
  if (b < r.x) {
    float d = b > 0.12 ? b : bark(poles(p));
    if (d < r.x) r = vec2(d, W_BARK);
  }
  put(r, left ? 0.03 - p.x : p.x + 1.0, W_BARK, p);     // the other one is at least this far
  if (!left) return r;
  // the line goes round the pole and down to a peg in the ground
  vec3 T = TOP(0), G = PC + spot(-66.0, 14.0) * PR;
  float d = min(sdCapsule(p, T, G, 0.0045), length(vec2(length(p.xz - T.xz + vec2(0.012, 0)) - 0.022, abs(p.y - T.y) - 0.005)) - 0.0055);
  put(r, d, M_ROPE, p);
  put(r, sdCapsule(p, G + vec3(-0.018, 0.045, 0), G + vec3(0.03, -0.04, 0), 0.0095), M_PEG, p);
  return r;
}

// ---- the photographer, who has just gone to look for something --------------------------------

vec2 photographer(vec3 p, vec2 r) {
  vec3 q = INTO(LENS, p);
  float k = MARK(LENS).w, b = (length(q - vec3(0, 1.12, -0.02)) - 0.42) * k;
  if (b < r.x) {
    if (b > 0.2) r = vec2(b, D_WOOD);
    else {
      // the camera from the desk, without its legs
      vec2 s = vec2(r.x / k, r.y);
      vec3 was = gOn;
      vec2 h = tripod(vec3(q.x, max(q.y, 1.021), q.z), vec2(1e3, 0.0));
      if (q.y < 1.021) h.x = length(vec2(max(h.x, 0.0), 1.021 - q.y));
      if (h.x < s.x) s = h; else gOn = was;
      put(s, sdRoundBox(q - vec3(0, 1.013, 0.015), vec3(0.092, 0.012, 0.185), 0.004), D_WOOD + 0.25, q.zyx);
      put(s, sdRoundCylinder(q - vec3(0, 0.980, 0), 0.075, 0.020, 0.004), D_BRASS, q);
      // the cable release, hanging where he let go of it
      float d = sdBezier(q, vec3(0.055, 1.135, 0.160), vec3(0.220, 1.12, 0.160), vec3(0.185, 0.84, -0.010), 0.0060, 0.0060);
      put(s, min(d, sdEllipsoid(q - vec3(0.184, 0.800, -0.012), vec3(0.030, 0.044, 0.030))), D_LEATHER + 0.5, q);
      // black velvet over the back of it
      vec3 c = q - vec3(0.0, 1.368, -0.165);
      float fall = sat(-c.y / 0.52), a = atan(c.x, c.z), wave = sin(a * 6.0 + 1.0 + 1.3 * sin(a * 2.0)) * fall;
      d = sdBox2(c.xz, vec2(0.148 + 0.030 * fall, 0.058 + 0.055 * fall)) - 0.022 - 0.022 * wave;
      d = smax(d, smax(c.y + 0.6 * c.x * c.x, -c.y - 0.50 - 0.035 * wave, 0.02), 0.045);
      put(s, d * 0.75, M_VELVET, q);
      r = vec2(s.x * k, s.y);
    }
  }
  // legs of three lengths, because the ground falls away
  b = sdBox(p - vec3(1.15, -0.22, 0.60), vec3(0.23, 0.62, 0.34));
  if (b > r.x) return r;
  if (b > 0.15) return vec2(b, D_WOOD);
  for (int i = ZERO; i < 3; i++) {
    vec3 A = MARK(LENS).xyz + MARK(LENS + 2).xyz * 0.955 * k + 0.045 * vec3(FAN[i].x, 0, FAN[i].y), F = LEG(i);
    float L = length(F - A);
    if (sdCapsule(p, A, F, 0.045) > r.x) continue;
    vec3 l = along(p, A, F);
    float d = max(length(vec2(l.x, abs(l.z) - 0.019)) - 0.0110, max(-l.y, l.y - 0.56 * L));
    d = min(d, sdCone(l, vec3(0, 0.44 * L, 0), vec3(0, L - 0.05, 0), 0.0135, 0.0100));
    put(r, d, D_WOOD + 0.75, l.yxz);
    d = sdRoundBox(l - vec3(0, 0.555 * L, 0), vec3(0.019, 0.022, 0.034), 0.004);
    d = min(d, sdRoundCylinder((l - vec3(0.024, 0.555 * L, 0)).yxz, 0.013, 0.009, 0.003));
    d = min(d, sdCone(l, vec3(0, L - 0.075, 0), vec3(0, L, 0), 0.0125, 0.0040));
    d = min(d, sdRoundBox(l, vec3(0.018, 0.024, 0.034), 0.006));
    put(r, d, D_BRASS, l);
  }
  return r;
}

// ---- which way is home ----------------------------------------------------------------------

float board(vec3 p) {
  float y = abs(p.y);
  float d = max(max(y - 0.064, (y + p.x - 0.300) * 0.71), -(p.x + 0.255 - 0.35 * y));
  d += 0.006 * (noise(p * vec3(14.0, 60.0, 14.0)) - 0.5);
  return max(d, abs(p.z) - 0.0105) - 0.002;
}

vec2 signpost(vec3 p, vec2 r) {
  vec3 q = INTO(SIGN, p);
  float b = sdBox(q - vec3(0, 0.36, 0.02), vec3(0.34, 0.46, 0.06));
  if (b > r.x) return r;
  if (b > 0.15) return vec2(b, M_SIGN);
  float d = sdBezier(q, vec3(0.02, -0.08, 0), vec3(-0.045, 0.35, -0.01), vec3(0.015, 0.80, 0), 0.027, 0.020);
  d += 0.004 * (noise(q * vec3(40.0, 9.0, 40.0)) - 0.5);
  put(r, d * 0.85, D_WOOD + 0.75, q.yxz);
  vec3 k = rotZ(q - vec3(0.035, 0.665, 0.030), 0.050), l = rotZ(q - vec3(-0.045, 0.505, 0.032), 0.065);
  l.x = -l.x;
  put(r, board(k) * 0.8, M_SIGN, k);
  put(r, board(l) * 0.8, M_SIGN + 0.5, l);
  d = min(min(sdSphere(k - vec3(-0.046, 0.044, 0.014), 0.0075), sdSphere(k - vec3(-0.026, -0.050, 0.014), 0.0075)), sdSphere(l - vec3(-0.032, 0.048, 0.014), 0.0075));
  put(r, d, D_BRASS + 0.5, q);
  return r;
}

// ---- in the air ------------------------------------------------------------------------------

const vec4 STARS[3] = vec4[3](vec4(-1.30, 1.72, -0.9, 0.062), vec4(0.965, 1.35, -0.8, 0.085), vec4(1.46, 1.64, -1.0, 0.060));
vec2 hung(vec3 p, vec2 r) {
  // the cloud is low down, and the stars are all at the back
  if (p.y > -0.9) put(r, p.y + 1.25, W_COTTON, p);
  else r = cloud(p, r, vec3(-2.15, -2.05, -1.05), 1.00, 3.0);
  if (p.z > -0.5) { put(r, p.z + 0.7, W_THREAD, p); return r; }
  for (int i = ZERO; i < 3; i++) {
    vec4 S = STARS[i];
    vec3 q = p - S.xyz;
    float b = length(q.xz) - S.w;
    if (b > r.x) continue;
    if (b > 0.3) { r = vec2(b, W_THREAD); continue; }
    vec4 h = cellRnd(vec3(float(i), 5.0, 2.0));
    float d = thread(p, S.xyz + vec3(0, S.w * 0.98, 0), 4.0, 0.0030);
    if (d < r.x) r = vec2(d, W_THREAD);
    d = star(rotZ(rotY(q, (h.x - 0.5) * 1.6), (h.z - 0.5) * 0.35), S.w);
    if (d < r.x) r = vec2(d, W_STAR);
  }
  return r;
}

// A paper moth: x across, y off whatever it sits on, z where it is headed
float wing(vec2 q, vec2 at, vec2 r, float a) { return length(rot(a) * (q - at) / r); }     // 1 at its edge
#define FORE(q) wing(q, vec2(0.031, 0.012), vec2(0.034, 0.0150), 0.50)
#define HIND(q) wing(q, vec2(0.020, -0.015), vec2(0.0175, 0.0205), 0.45)
vec2 moth(vec3 q, float lift, float tint, vec2 r) {
  float b = length(q) - 0.075;
  if (b > r.x) return r;
  if (b > 0.05) return vec2(b, M_MOTH);
  vec3 w = rotZ(vec3(abs(q.x), q.yz), -lift);
  float d = min((FORE(w.xz) - 1.0) * 0.0150, (HIND(w.xz) - 1.0) * 0.0175);
  put(r, max(d, abs(w.y) - 0.0016) * 0.7, M_MOTH + tint, vec3(w.x, 0.0, w.z));
  d = sdCone(q, vec3(0, 0.004, -0.027), vec3(0, 0.006, 0.017), 0.0045, 0.0072);
  d = min(d, sdBezier(vec3(abs(q.x), q.yz), vec3(0.002, 0.008, 0.020), vec3(0.006, 0.014, 0.034), vec3(0.017, 0.014, 0.040), 0.0011, 0.0009));
  put(r, d, M_MOTH + tint, vec3(0.0, 1.0, q.z));
  return r;
}
vec2 mothAt(vec3 p, vec3 at, vec3 Y, vec3 Z, float size, float lift, float tint, vec2 r) {
  if (length(p - at) - 0.075 * size > r.x) return r;
  Y = normalize(Y);
  vec3 X = normalize(cross(Y, Z));
  vec2 o = moth((p - at) * mat3(X, Y, cross(X, Y)) / size, lift, tint, vec2(r.x / size, r.y));
  return vec2(o.x * size, o.y);
}

// A lamp that is left on gets visitors.
vec2 moths(vec3 p, vec2 r) {
  float beat = BEAT;
  vec3 B = BULB;
  if (length(p - B - vec3(0, -0.16, 0.1)) - 0.36 < r.x) {
    vec3 A = B + vec3(0.075, -0.290 + 0.012 * sin(beat), 0.200), C = B + vec3(-0.090, -0.345 - 0.010 * sin(beat + 1.0), 0.110);
    r = mothAt(p, A, vec3(0.5, 0.55, 0.8), vec3(-0.6, 1.0, -0.2), 1.05, 0.30 + 0.45 * sin(beat * 3.0), 0.5, r);
    r = mothAt(p, C, vec3(-0.5, 0.45, 0.8), vec3(0.7, 1.0, 0.0), 1.20, 0.30 + 0.45 * sin(beat * 3.0 + 2.0), 0.5, r);
    float d = min(sdBezier(p, B + vec3(0.05, 0.02, 0.08), B + vec3(0.13, -0.06, 0.20), A, 0.0010, 0.0010), sdBezier(p, B + vec3(0.02, 0.02, 0.10), B + vec3(0.03, -0.12, 0.16), C, 0.0010, 0.0010));
    if (d < r.x) r = vec2(d, D_LEATHER);
  }
  return r;
}
// One of them has settled on whatever was keeping still.
vec2 settled(vec3 p, vec2 r) {
  const vec3 Y = normalize(vec3(-0.60, 0.75, 0.30));
  return mothAt(p, vec3(0.0, 0.69, 0.02) + Y * 0.292, Y, vec3(0.45, 1.0, -0.30), 1.32, 0.16 + 0.14 * sin(BEAT), 0.0, r);
}

// ---- all of it -----------------------------------------------------------------------------

vec2 onDesk(vec3 q, vec2 s) {
  if (q.y < DESK_H - 0.3) return s;
  vec3 m = rotY(q - vec3(0.36, DESK_H, 0.10), 0.16), c = q - vec3(1.02, DESK_H, 0.05);
  s.x /= 1.2;
  s = smallModel(m / 1.2, s, vec2(-0.5, 0.35));
  s.x *= 1.2;
  s = tape(m - MODEL_SLOT * 1.2, s, MODEL_SLOT.y * 1.2);
  s = book(rotY(c, -0.25), s, vec3(0.24, 0.035, 0.17), 0.75);
  return mug(rotY(c - vec3(0, 0.07, 0), 0.8), s);
}
vec2 workplace(vec3 p, vec2 r) {
  vec3 q = INTO(DESK, p);
  float k = MARK(DESK).w;
  vec2 s = vec2(r.x / k, r.y);
  float b = sdBox(q - vec3(-0.90, 2.25, 0.60), vec3(0.95, 1.70, 1.12));
  if (b < s.x) s = b > 0.25 ? vec2(b, D_ENAMEL) : deskLamp(q - LAMP, s, ELBOW, WRIST, AIM);
  b = sdBox(q - vec3(0.0, 0.88, 0.0), vec3(1.72, 0.94, 0.74));
  if (b < s.x) {
    if (b > 0.25) s = vec2(b, D_WOOD);
    else s = onDesk(q, desk(q, s));
  }
  return vec2(s.x * k, s.y);
}

// He comes first. Everything else can then tell at once whether it is too far away to matter.
vec2 map(vec3 p) {
  vec3 h = INTO(HIM, p);
  vec2 r = settled(h, slothMap(h));
  r.x *= MARK(HIM).w;
  r = ground(p, r);
  r = garden(p, r);
  r = boots(p, r);
  vec3 q = INTO(SHEET, p);
  r = sheet(p, q, r);
  r = washing(q, r);
  r = standing(p, r);
  r = signpost(p, r);
  r = photographer(p, r);
  r = workplace(p, r);
  r = moths(p, r);
  r = hung(p, r);
  if (within(BOOKS, p, 0.50, r.x)) PROP(BOOKS, books(q, s))
  PROP(CHAIR, chair(q, s))
  vec2 s = lanternMap(p - LANTERN);
  return s.x < r.x ? s : r;
}

float fuzz(float id) {
  if (id < 10.0) return slothFuzz(id);
  if (id == M_TURF) return 0.024;
  if (id == M_FIELD || id == M_VELVET) return 0.006;
  if (id < 50.0) return worldFuzz(id);
  return id < 70.0 ? deskFuzz(id) * 0.5 : 0.0;
}

Mat material(vec3 p, inout vec3 n, float id) {
  if (id < 10.0) {
    vec3 m = n * AXES(HIM);
    Mat o = slothMat(INTO(HIM, p), m, id);
    n = AXES(HIM) * m;
    if (id == S_EYE) {
      // the lamp, twice, very small
      vec3 h = slothHead(INTO(HIM, p));
      vec2 e = (h.xy - vec2(sign(h.x) * 0.083, 0.014)) / 0.043;
      float ring = length(e - vec2(0.18, 0.0));
      o.emi = rgb(200.0, 116.0, 50.0) * 0.16 * smoothstep(0.42, 0.52, ring) * smoothstep(0.80, 0.62, ring) * smoothstep(0.20, -0.50, e.y);
      o.emi += vec3(1.0, 0.86, 0.62) * 1.1 * smoothstep(0.15, 0.10, length(e - vec2(0.38, 0.14)));
    }
    return o;
  }
  if (id < 20.0 && length(p - LANTERN) < 0.45) return lanternMat(p - LANTERN, n, id);
  if (id == W_BARK) bark(poles(p));
  if (id >= 20.0 && id < 50.0) return worldMat(p, n, id);
  vec3 dir = normalize(p - PC);
  if (id == M_TURF) {
    float k = fract(quilt(dir).y * 33.03);
    vec3 c = k < 0.45 ? rgb(118.0, 142.0, 70.0) : (k < 0.75 ? rgb(74.0, 124.0, 104.0) : rgb(184.0, 156.0, 78.0));
    c *= (0.72 + 0.5 * noise(p * 26.0)) * (0.85 + 0.3 * fbm(dir * 5.0 + 7.0, 2));
    c = mix(c, rgb(206.0, 182.0, 104.0), smoothstep(0.76, 0.92, noise(p * 70.0)) * 0.45);
    Mat m = newMat(c); m.spec = 0.0;
    return m;
  }
  if (id == M_PATH) {
    // hessian: over one, under one
    vec2 w = way(dir), u = vec2(w.y * 0.72, w.x) / 0.0175 + 0.35 * (vec2(noise(p * 11.0), noise(p * 11.0 + 5.0)) - 0.5), c = fract(u) - 0.5;
    bool over = mod(floor(u.x) + floor(u.y), 2.0) > 0.5;
    if (!over) c = c.yx;
    float h = sqrt(max(1.0 - sq(c.y / 0.46), 0.0)) * (0.45 + 0.55 * cos(c.x * PI));
    vec3 col = mix(rgb(120.0, 86.0, 60.0), rgb(240.0, 210.0, 160.0), h * (0.65 + 0.5 * noise(vec3(floor(u) * 0.37, over ? 1.0 : 7.0))));
    Mat m = newMat(col * (0.80 + 0.35 * fbm(p * 7.0, 2))); m.spec = 0.0;
    return m;
  }
  if (id == M_FIELD) {
    float ridge = abs(cos(bed(dir).y * PI / FURROW));
    Mat m = newMat(mix(rgb(44.0, 36.0, 36.0), rgb(112.0, 88.0, 70.0), ridge * (0.35 + 0.8 * noise(p * 75.0))));
    m.spec = 0.0;
    return m;
  }
  map(p);
  vec3 q = gOn;
  if (id == M_SHEET) {
    vec3 c = rgb(206.0, 198.0, 194.0) * (0.88 + 0.18 * fbm(q * 5.0, 3));
    c *= 1.0 - 0.22 * smoothstep(0.0035, 0.0015, abs(q.z + 0.022)) * step(0.35, fract((abs(q.x) > 0.53 ? q.y : q.x) / 0.022));
    Mat m = newMat(c); m.spec = 0.0; m.trans = 0.22; m.thick = 0.011;
    return m;
  }
  if (id == M_PRINT) {
    // other planets, mostly
    vec2 e = q.xy - vec2(0.0, 0.006);
    float in_ = smoothstep(0.0008, -0.0008, sdBox2(e, vec2(0.072, 0.090))), t;
    if (q.z < 0.5) t = mix(0.70, 0.12, smoothstep(-0.002, 0.004, 0.036 - length(e + vec2(0.004, 0.014)))) + 0.5 * e.y;
    else if (q.z < 1.5) t = 0.22 + 0.5 * smoothstep(0.003, -0.003, length(e - vec2(0.018, 0.026)) - 0.017) + 0.12 * step(e.y, -0.030);
    else t = 0.55 + 4.0 * e.y;
    if (q.z > 2.5) {
      vec2 l = rot(0.6) * (vec2(abs(q.x), q.y + 0.002) - vec2(0.008, 0.002));
      float k = min(length(l * vec2(1.0, 2.1)) - 0.0085, max(abs(q.x) - 0.0012, abs(q.y + 0.010) - 0.010));
      Mat m = newMat(mix(rgb(238.0, 230.0, 208.0), rgb(66.0, 96.0, 58.0), smoothstep(0.0010, -0.0010, k))); m.spec = 0.01;
      return m;
    }
    vec3 c = mix(rgb(238.0, 232.0, 216.0), rgb(226.0, 214.0, 196.0) * sat(t + 0.10 * (noise(vec3(e * 90.0, q.z)) - 0.5)), in_);
    Mat m = newMat(c); m.rough = 0.35; m.spec = 0.035; m.trans = 0.12; m.thick = 0.007;
    return m;
  }
  if (id == M_PEG) return wooden(q.yxz * 1.7, n, 3.0, rgb(150.0, 108.0, 70.0), rgb(226.0, 188.0, 132.0), 0.6);
  if (id == M_ROPE) { Mat m = newMat(rgb(222.0, 200.0, 156.0) * (0.65 + 0.45 * noise(p * 170.0))); m.spec = 0.0; return m; }
  if (id == M_SIGN || id == M_SIGN + 0.5) {
    bool left = id > M_SIGN + 0.25;
    Mat m = wooden(q, n, left ? 31.0 : 29.0, rgb(150.0, 116.0, 80.0), rgb(236.0, 214.0, 170.0), 0.7);
    vec2 e = left ? vec2(-q.x, q.y) : q.xy;
    if (q.z > 0.0) {
      // white paint, then the words, then weather
      float worn = smoothstep(0.62, 0.72, fbm(q * vec3(9.0, 60.0, 9.0) + 4.0, 3) + 0.25 * smoothstep(0.045, 0.065, abs(q.y)));
      int far = left ? 6 : 5;
      float w = inkWidth(4, 0.110), v = inkWidth(far, 0.074), x = (left ? 0.018 : -0.018) - 0.5 * (w + v + 0.034);
      float k = max(ink(4, e - vec2(x + 0.5 * w, 0.004), 0.110), ink(far, e - vec2(x + w + 0.034 + 0.5 * v, -0.004), 0.074));
      m.alb = mix(mix(rgb(240.0, 228.0, 202.0), rgb(40.0, 32.0, 56.0), k), m.alb, worn);
    }
    return m;
  }
  if (id == M_VELVET) { Mat m = newMat(mix(rgb(44.0, 32.0, 50.0), rgb(86.0, 64.0, 90.0), 0.5 * noise(q * 210.0) + 0.5 * fbm(q * 14.0, 2))); m.spec = 0.0; return m; }
  if (id == M_BOOT) {
    float scuff = smoothstep(0.45, 0.75, fbm(q * 34.0, 3) + 0.35 * smoothstep(0.10, 0.14, q.z));
    Mat m = newMat(mix(rgb(108.0, 62.0, 40.0), rgb(176.0, 128.0, 88.0), scuff) * (0.8 + 0.3 * noise(q * 90.0)));
    m.rough = 0.42 + 0.35 * scuff; m.spec = 0.04;
    return m;
  }
  if (id == M_BOOT + 0.5) {
    // worn through, just there
    float hole = min(length((q.xz - vec2(0.004, 0.088)) * vec2(1.0, 0.8)) + 0.008 * (noise(q * 90.0) - 0.5) - 0.016, abs(q.z - 0.030) - 0.0016);
    return newMat(mix(rgb(176.0, 140.0, 104.0) * (0.7 + 0.4 * noise(q * 70.0)), rgb(30.0, 22.0, 24.0), smoothstep(0.001, -0.001, hole) * step(q.y, 0.008)));
  }
  if (id == M_MOTH || id == M_MOTH + 0.5) {
    float e = min(FORE(q.xz), HIND(q.xz));
    vec3 c = mix(rgb(238.0, 222.0, 184.0), rgb(150.0, 104.0, 74.0), smoothstep(0.76, 0.86, e) + 0.6 * smoothstep(0.10, 0.04, abs(e - 0.45)));
    if (q.y > 0.5) c = rgb(130.0, 92.0, 66.0) * (0.7 + 0.5 * noise(p * 300.0));
    Mat m = newMat(id > M_MOTH ? c * 0.24 : c); m.spec = 0.0; m.trans = 0.25; m.thick = 0.004;
    return m;
  }
  return deskMat(p, n, id);
}

// ---- light ----------------------------------------------------------------------------------

Light getLight(int i) {
  // the desk lamp, on portrait duty
  if (i == 0) return Light(BULB, 0.026, vec3(1.0, 0.57, 0.25) * 9.0, AXES(DESK) * AIM, 0.36);
  if (i == 1) return Light(LANTERN + LANTERN_FLAME, 0.022, LANTERN_COLOR * 1.9, vec3(0), -1.0);
  // moonlight round the edges
  if (i == 2) return Light(vec3(-2.6, 4.2, -3.4), 0.55, vec3(0.42, 0.68, 1.0) * 74.0, vec3(0), -2.0);
  if (i == 3) return Light(vec3(4.0, 2.4, -2.8), 0.5, vec3(0.44, 0.72, 1.0) * 66.0, vec3(0), -2.0);
  // the big blue silk over the set
  if (i == 4) return Light(vec3(-4.0, 3.4, 5.0), 1.6, vec3(0.42, 0.48, 0.90) * 22.0, vec3(0), -2.0);
  // what the lamp would do for his face if it could reach
  if (i == 5) return Light(vec3(0.34, 1.16, 1.16), 0.12, vec3(1.0, 0.66, 0.36) * 1.25, vec3(0), -2.0);
  // the small model, still thinking
  if (i == 6) return Light(VALVE, 0.018, vec3(1.0, 0.56, 0.24) * 0.11, vec3(0), -2.0);
  // a gold card by the lens
  return Light(vec3(0.5, 1.0, 4.4), 0.40, vec3(1.0, 0.72, 0.46) * 6.4, vec3(0), -2.0);
}

Cam camera() {
  // looking down a little, so the path can be seen to go round
  vec3 back = 9.2 * vec3(0.0, sin(0.227), cos(0.227)), at = vec3(0.02 * uPortrait, -0.04, 0.0);
  if (uPortrait > 0.5) return Cam(at + back, at, 27.4, 0.035, 9.05, 0.0, vec2(0));
  return Cam(at + back, at, 24.4, 0.035, 9.05, 0.0, vec2(0.64, 0.0));
}

// Breath and dust, thickest where the lamp has been cooking it
float haze(vec3 p) { return 0.020 + 0.05 * smoothstep(-0.2, -2.2, p.y) + 0.050 * exp(-2.4 * length(p - BULB)); }

vec3 sky(vec3 rd) {
  vec3 v = normalize(mix(gLook, rd, 0.2));
  vec3 c = backdrop(v, rgb(20.0, 22.0, 54.0), rgb(36.0, 60.0, 104.0), rgb(80.0, 142.0, 144.0), -0.455, 0.42);
  float up = smoothstep(-0.36, -0.14, v.y);
  c += rgb(255.0, 226.0, 178.0) * up * (dabs(v, 24.0, 0.26, 0.040, 0.0) + dabs(v, 52.0, 0.16, 0.048, 7.0) * 0.45);
  // the lamp has been on for so long that the sky has got used to it
  float m = acos(clamp(dot(v, normalize(vec3(0.72, 0.55, 0.0) - camera().ro)), -1.0, 1.0));
  c *= vec3(1.0) + vec3(1.15, 1.0, 0.8) * exp(-sq(m / 0.095));
  return c * 0.62;
}
vec3 ambient(vec3 rd) { return mix(vec3(0.020, 0.045, 0.060), vec3(0.018, 0.022, 0.060), smoothstep(-0.4, 0.6, rd.y)); }
