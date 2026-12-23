// ---------------------------------------------------------------------------
// birds.glsl: a planet of wound wool, the five birds who practise on it, and
// Cardmaker, who does not sing. Needs sloth.glsl and world.glsl. The scene
// orders the lettering: 0 and 1 on the cards, 2 to 4 on the ticket, 5 on the press.
// Material ids used: 50 to 88. Marks used: 40 to 79 for the birds, 81 to 91.
// ---------------------------------------------------------------------------

#define B_BODY 50.0     // the birds come in fives: 50 thrasher, 51 mockingbird,
#define B_WING 55.0     // 52 catbird, 53 magpie, 54 jackdaw, and so on up
#define B_TAIL 60.0
#define B_BEAK 65.0
#define B_EYE 70.0
#define B_WIRE 75.0
#define B_SEW 76.0      // stitches
#define B_STEEL 77.0    // a thimble, a key
#define B_BOW 78.0
#define B_BRASS 79.0    // a key, a horn, a bell, a coin
#define B_SCRAP 80.0    // a piece of somebody's scarf
#define B_STRING 81.0
#define B_WOOL 82.0
#define B_NEEDLE 83.0
#define B_WOOD 84.0
#define B_METAL 85.0    // the press's brasswork
#define B_CARD 86.0     // the one he was given
#define B_NEXT 87.0     // the one coming out
#define B_SLIP 88.0     // what was asked for

// ---- the planet ------------------------------------------------------------------

const vec3 BALL = vec3(0.0, -1.28, 0.0);
const float BALLR = 1.28;
const float YARN = 0.034;       // half the thickness of the wool
const float LAY = 0.070;        // from one strand to the next

// Each winding: the line it is wound round, and how many strands lie either side of its middle.
// Later ones lie on top of earlier ones.
const int NWIND = 12;
const vec4 WIND[12] = vec4[12](
  vec4(-0.469, 0.676, -0.568, 60.0), vec4(-0.576, 0.345, -0.741, 5.0), vec4(0.029, 0.443, -0.896, 5.0),
  vec4(-0.135, 0.915, -0.381, 4.0), vec4(0.568, 0.281, -0.773, 4.0), vec4(-0.952, 0.229, 0.204, 4.0),
  vec4(0.678, 0.734, 0.031, 4.0), vec4(-0.101, 0.693, -0.714, 3.0), vec4(0.300, 0.424, -0.854, 3.0),
  vec4(-0.609, 0.782, 0.130, 3.0), vec4(-0.943, 0.094, -0.318, 2.0), vec4(-0.758, 0.556, -0.340, 0.0));
const float DYE[12] = float[12](0.0, 2.0, 1.0, 0.0, 1.0, 2.0, 1.0, 0.0, 2.0, 0.0, 1.0, 2.0);   // plum, rust, oatmeal

// Where heavy things have pressed a hollow: direction and depth
const int NDENT = 3;
const vec4 DENT[3] = vec4[3](vec4(0.014, 0.999, 0.036, 0.055), vec4(0.406, 0.774, 0.484, 0.030), vec4(0.695, 0.674, 0.250, 0.030));

vec4 gStrand;       // which winding, which strand, how far off its middle, how deep in its grooves
float wool(vec3 p) {
  vec3 q = p - BALL;
  float r = length(q);
  if (r > BALLR + 0.40) return r - BALLR - 0.26;
  vec3 dir = q / max(r, 1e-4);
  float R = BALLR - 0.15;
  for (int i = ZERO; i < NDENT; i++) { vec3 e = dir - DENT[i].xyz; R -= DENT[i].w * exp(-dot(e, e) * 34.0); }
  float best = 1e3;
  vec4 s = vec4(0);
  for (int i = ZERO; i < NWIND; i++) {
    vec4 W = WIND[i];
    float x = asin(clamp(dot(dir, W.xyz), -1.0, 1.0)) * BALLR;
    x += 0.030 * sin(dot(dir, W.yzx) * 4.6 + float(i) * 2.1);
    float k = clamp(floor(x / LAY + 0.5), -W.w, W.w);
    vec2 c = vec2(x - k * LAY, r - R - 0.008 * sin(k * 7.3 + float(i) * 3.1));
    float d = length(c) - YARN;
    if (d < best) { best = d; s = vec4(float(i), k, c); }
    R += 1.45 * YARN * smoothstep(0.07, -0.07, abs(x) - (W.w + 0.5) * LAY);
  }
  if (best < 0.03) {
    // three plies, twisted
    vec3 a = WIND[int(s.x)].xyz, b = normalize(cross(a, vec3(0.31, 0.30, -0.90))), c = cross(a, b);
    float along = atan(dot(dir, c), dot(dir, b)) * BALLR;
    float ply = abs(cos(1.5 * atan(s.z, s.w) + along * 23.0 + s.y * 1.7 + 1.2 * sin(along * 5.0 + s.y)));
    best += (1.0 - ply) * 0.0050 - 0.0015 - 0.0030 * sin(along * 9.0 + s.y * 4.1);
    s.w = ply;
  }
  gStrand = s;
  return best * 0.78;
}

// Where the wool is, going out from the middle of the ball
vec3 onWool(vec3 dir) {
  float t = BALLR + 0.35;
  for (int i = ZERO; i < 60; i++) t -= wool(BALL + dir * t);
  return BALL + dir * t;
}

// ---- the perches ------------------------------------------------------------------

// A limb, but only if it is near enough to matter
void twig(inout Limb L, vec3 p, vec3 a, vec3 b, vec3 c, float r1, float r2, float k, float from) {
  float bow = length(b - 0.5 * (a + c)) * 0.5;
  if (sdCapsule(p, a, c, r1 + bow) > L.d + k) return;
  limb(L, p, a, b, c, r1, r2, k, from);
}

const vec3 ARCH0 = vec3(-0.48, 0.94, -0.24), ARCH1 = vec3(-0.50, 1.33, -0.21), ARCH2 = vec3(-0.04, 1.310, -0.13);
const vec3 ARCH3 = vec3(0.44, 1.289, -0.05), ARCH4 = vec3(0.82, 0.96, 0.05);
const vec3 SIDE0 = vec3(-0.52, 0.22, -0.34), SIDE1 = vec3(-0.56, 0.46, -0.06), SIDE2 = vec3(-0.88, 0.40, 0.16);

vec2 branches(vec3 p, vec2 r) {
  float ball = length(p - vec3(-0.12, 0.66, -0.12)) - 1.16;
  if (ball > r.x) return r;
  Limb L = limbs();
  twig(L, p, vec3(-0.40, -0.36, -0.32), vec3(-0.62, 0.08, -0.40), vec3(-0.50, 0.50, -0.31), 0.112, 0.082, 0.05, 0.0);
  twig(L, p, vec3(-0.50, 0.50, -0.31), vec3(-0.434, 0.731, -0.26), ARCH0, 0.082, 0.070, 0.04, 0.866);
  twig(L, p, ARCH0, ARCH1, ARCH2, 0.070, 0.049, 0.05, 1.312);
  twig(L, p, ARCH2, ARCH3, ARCH4, 0.049, 0.029, 0.03, 1.870);
  twig(L, p, ARCH4, vec3(1.01, 0.795, 0.10), vec3(0.96, 0.67, 0.10), 0.029, 0.014, 0.01, 2.820);
  twig(L, p, vec3(0.96, 0.67, 0.10), vec3(0.930, 0.595, 0.10), vec3(0.865, 0.645, 0.10), 0.014, 0.006, 0.006, 3.15);
  twig(L, p, SIDE0, SIDE1, SIDE2, 0.050, 0.027, 0.06, 1.4);
  twig(L, p, SIDE2, vec3(-1.07, 0.365, 0.29), vec3(-1.13, 0.54, 0.28), 0.027, 0.008, 0.01, 2.04);
  twig(L, p, vec3(-0.48, 0.62, -0.29), vec3(-0.70, 0.84, -0.33), vec3(-0.64, 1.10, -0.37), 0.046, 0.019, 0.05, 1.0);
  twig(L, p, vec3(-0.64, 1.10, -0.37), vec3(-0.60, 1.27, -0.39), vec3(-0.75, 1.40, -0.39), 0.019, 0.006, 0.01, 1.52);
  twig(L, p, vec3(-0.30, 1.28, -0.17), vec3(-0.36, 1.44, -0.16), vec3(-0.22, 1.56, -0.14), 0.030, 0.007, 0.04, 1.7);
  float d = bark(L);
  if (d < r.x) r = vec2(d, W_BARK);
  // it broke once; somebody bound it up with red thread and it grew on
  vec3 a = vec3(0.690, 1.062, 0.017), u = vec3(0.775, 0.575, 0.0) * vec3(1, -1, 1) / 0.965, q = p - a;
  float t = dot(q, u);
  d = length(q - u * t) - 0.0375 - 0.0030 * abs(sin(t * 210.0 + 0.6 * atan(q.z, dot(q, vec3(u.y, -u.x, 0)))));
  d = max(d, max(-t, t - 0.098)) * 0.7;
  d = min(d, sdBezier(p, a + vec3(0.030, -0.060, 0.030), a + vec3(0.016, -0.100, 0.040), a + vec3(0.034, -0.140, 0.034), 0.0036, 0.0030));
  return d < r.x ? vec2(d, B_STRING) : r;
}

// A knitting needle, left in the ball by somebody who meant to come back
const vec3 KNOB = vec3(-0.90, 1.00, -0.08), POINT = vec3(-0.64, -0.44, 0.00);
vec2 needle(vec3 p, vec2 r) {
  float d = sdCapsule(p, POINT, KNOB, 0.023);
  d = min(d, sdSphere(p - KNOB, 0.050));
  vec3 u = normalize(KNOB - POINT);
  d = min(d, sdCapsule(p, KNOB - u * 0.072, KNOB - u * 0.054, 0.030));
  return d < r.x ? vec2(d, B_NEEDLE) : r;
}

// Songs, cut from sheet brass and hung up on threads: where each one is, and its size
const int NNOTE = 6;
const vec4 NOTE[6] = vec4[6](
  vec4(0.935, 0.492, 0.10, 1.00), vec4(-0.748, 1.236, -0.39, 1.00), vec4(-1.128, 0.415, 0.28, 0.95),
  vec4(0.225, 1.650, 0.02, 0.90), vec4(0.040, 1.670, -0.06, 1.05), vec4(-0.480, 1.610, -0.10, 0.85));
const float THREAD[6] = float[6](0.130, 0.160, 0.120, 1.2, 1.2, 1.2);      // how much thread there is above it

float quaver(vec2 p, float flag) {
  vec2 h = rot(-0.38) * (p + vec2(0.024, 0.118));
  float d = (length(h * vec2(1.0, 1.42)) - 0.030) * 0.75;
  d = min(d, sdBox2(p + vec2(0.0, 0.058), vec2(0.0036, 0.058)));
  vec2 f = p + vec2(0.0, 0.004);
  float t = sat(-f.y / 0.075);
  return min(d, max(abs(f.x - 0.040 * sqrt(t) * (1.25 - 0.62 * t * t)) - 0.0105 * (1.15 - t), max(f.y, -f.y - 0.078)) * 0.62 + flag);
}
// Two of them, holding hands
float pair(vec2 p) {
  p.y -= 0.16 * p.x;
  float d = min(quaver(p + vec2(0.040, 0.0), 1.0), quaver(p - vec2(0.040, 0.0), 1.0));
  return min(d, sdBox2(p + vec2(0.0, 0.010), vec2(0.0436, 0.010)));
}
vec2 notes(vec3 p, vec2 r) {
  for (int i = ZERO; i < NNOTE; i++) {
    vec4 N = NOTE[i];
    vec3 q = p - N.xyz;
    float d = sdCapsule(q, vec3(0), vec3(0, THREAD[i], 0), 0.0034);
    if (d < r.x) r = vec2(d, W_THREAD);
    float b = length(q + vec3(0, 0.07, 0)) - 0.12 * N.w;
    if (b > r.x) continue;
    if (b > 0.1) { r = vec2(b + 0.01, W_STAR); continue; }
    float k = float(i);
    q = rotY(rotZ(q, 0.10 * sin(k * 5.0)), 0.5 * sin(k * 2.6 + 0.6) + 0.35 * sin(float(uFrame) * TAU / 12.0) * step(2.5, k)) / N.w;
    d = (extrude(i == 4 ? pair(q.xy) : quaver(q.xy, 0.0), q.z, 0.0048) - 0.0016) * N.w;
    if (d < r.x) r = vec2(d, W_STAR);
  }
  return r;
}

const vec2 CARD = vec2(0.205, 0.150);      // half the size of the card he was given
const float MIME = 0.31;                   // and how much smaller the imitation is

// ---- a bird -----------------------------------------------------------------------

// Bird i keeps eight marks:
//   0 middle of the body, size      1 its left, beak open       2 its up, tail angle
//   3 head (from the body), wings   4 the head's left           5 the head's up
//   6 the perch, its thickness      7 the line the feet stand on
#define BM(i, k) MARK(40 + (i) * 8 + (k))

const vec4 BUILD[5] = vec4[5](       // how stout, how big a head, beak length, beak thickness
  vec4(0.94, 0.98, 0.125, 0.017), vec4(0.90, 1.00, 0.085, 0.015), vec4(1.02, 1.04, 0.075, 0.015),
  vec4(1.02, 0.98, 0.105, 0.022), vec4(1.10, 1.08, 0.080, 0.025));
const vec4 TAILS[5] = vec4[5](       // length, half width of a feather, spread, how much shorter the outer ones are
  vec4(0.27, 0.021, 0.10, 0.88), vec4(0.25, 0.020, 0.13, 0.90), vec4(0.19, 0.019, 0.10, 0.90),
  vec4(0.46, 0.024, 0.075, 0.66), vec4(0.15, 0.024, 0.15, 0.94));
const float FRONT[5] = float[5](0.37, 0.33, 0.50, 0.35, 0.33);     // how far they stick out in front, horn included

// Columns: left, up, forward. Yaw turns towards +x, pitch lifts the beak, roll drops the right shoulder.
mat3 facing(float yaw, float pitch, float roll) {
  float cy = cos(yaw), sy = sin(yaw), cp = cos(pitch), sp = sin(pitch), cr = cos(roll), sr = sin(roll);
  vec3 z = vec3(sy * cp, sp, cy * cp), x = vec3(cy, 0.0, -sy), y = cross(z, x);
  return mat3(x * cr + y * sr, y * cr - x * sr, z);
}

// Puts bird i on a perch. `M` is how it holds itself, `H` how it holds its head (both in the
// world), `neck` where the head is from the body, `legs` how tall it stands.
void perch(int i, float size, vec3 at, vec3 along, float grip, float legs, mat3 M, vec3 neck, mat3 H,
           float open, float tail, float lift) {
  along = normalize(along);
  if (dot(along, M[0]) < 0.0) along = -along;
  vec3 up = normalize(vec3(0, 1, 0) - along * along.y);
  mat3 h = transpose(M) * H;
  SETMARK(40 + i * 8 + 0, vec4(at + up * grip + vec3(0, legs * size, 0), size));
  SETMARK(40 + i * 8 + 1, vec4(M[0], open));
  SETMARK(40 + i * 8 + 2, vec4(M[1], tail));
  SETMARK(40 + i * 8 + 3, vec4(neck, lift));
  SETMARK(40 + i * 8 + 4, vec4(h[0], 0));
  SETMARK(40 + i * 8 + 5, vec4(h[1], 0));
  SETMARK(40 + i * 8 + 6, vec4(at, grip));
  SETMARK(40 + i * 8 + 7, vec4(along, 0));
}

vec3 birdBody(vec3 p, int i) { vec3 X = BM(i, 1).xyz, Y = BM(i, 2).xyz; return (p - BM(i, 0).xyz) * mat3(X, Y, cross(X, Y)) / BM(i, 0).w; }
vec3 birdHead(vec3 q, int i) { vec3 X = BM(i, 4).xyz, Y = BM(i, 5).xyz; return (q - BM(i, 3).xyz) * mat3(X, Y, cross(X, Y)); }
// The wing's own space: hung from the shoulder, tip towards -z
vec3 birdWing(vec3 q, int i) {
  vec3 w = vec3(abs(q.x), q.yz) - vec3(0.090 * BUILD[i].x, 0.044, 0.058);
  w = rotZ(w, -BM(i, 3).w);
  return rotX(rotY(w, -0.20), 0.16);
}
vec3 birdTail(vec3 q, int i) { return rotX(q - vec3(0, 0.012, -0.165), BM(i, 2).w); }

float wingShape(vec3 w, out float layer) {
  w.y += 0.004 * abs(sin(w.z * 52.0));          // cut with the pinking shears
  float a = sdEllipsoid(w - vec3(-0.004, -0.022, -0.168), vec3(0.012, 0.034, 0.112));
  float b = sdEllipsoid(w - vec3(0.003, -0.022, -0.104), vec3(0.015, 0.054, 0.104));
  float c = sdEllipsoid(w - vec3(0.010, -0.012, -0.040), vec3(0.017, 0.056, 0.072));
  layer = c < min(a, b) ? 2.0 : (b < a ? 1.0 : 0.0);
  return min(a, min(b, c)) * 0.8;
}

float tailShape(vec3 t, vec4 T, out float feather) {
  float L = T.x, a = sdRoundBox(t - vec3(0, 0.005, -L * 0.5), vec3(T.y, 0.0060, L * 0.5), 0.0058);
  vec3 o = rotY(vec3(abs(t.x), t.yz), -T.z) - vec3(T.y * 1.15, -0.003, -L * 0.5 * T.w);
  float b = sdRoundBox(o, vec3(T.y, 0.0060, L * 0.5 * T.w), 0.0058);
  feather = a < b ? 0.0 : 1.0;
  return min(a, b) * 0.9;
}

// The two halves of the beak, as curves in the head's yz plane
void beakCurves(int i, float open, out vec2 u[3], out vec2 l[3]) {
  float a = open * 0.42, b = open * 0.58, L = BUILD[i].z, droop = i == 0 ? 0.20 : 0.06;
  vec2 o = vec2(-0.006, 0.058 * BUILD[i].y);
  u[0] = o + vec2(0.007, 0); u[1] = o + vec2(0.014 + L * 0.5 * sin(a), L * 0.55); u[2] = o + L * vec2(sin(a) - droop, cos(a));
  l[0] = o - vec2(0.007, 0); l[1] = o - vec2(0.008 + L * 0.5 * sin(b), -L * 0.45); l[2] = o - L * 0.92 * vec2(sin(b) + droop * 0.87, -cos(b));
}
float beakShape(vec3 h, int i, float open) {
  vec2 u[3], l[3];
  beakCurves(i, open, u, l);
  float r = BUILD[i].w;
  return min(sdBezier(h, vec3(0, u[0]), vec3(0, u[1]), vec3(0, u[2]), r, 0.0030), sdBezier(h, vec3(0, l[0]), vec3(0, l[1]), vec3(0, l[2]), r * 0.80, 0.0028));
}
float heightAt(vec2 c[3], float z) {
  float t = sat((z - c[0].y) / (c[2].y - c[0].y));
  return mix(mix(c[0].x, c[1].x, t), mix(c[1].x, c[2].x, t), t);
}
// 1 on the inside of an open beak
float mouth(vec3 h, int i, float open) {
  vec2 u[3], l[3];
  beakCurves(i, open, u, l);
  float r = 0.3 * BUILD[i].w * (1.0 - sat((h.z - u[0].y) / BUILD[i].z));
  return smoothstep(0.003, -0.002, max(h.y - heightAt(u, h.z), heightAt(l, h.z) - h.y) + r) * smoothstep(0.05, 0.12, open);
}

// The mockingbird has made himself a card like the sloth's
#define MIME_AT MARK(89).xyz
#define MIME_X MARK(90).xyz
#define MIME_Y MARK(91).xyz

vec2 bird(vec3 p, vec2 r, int i) {
  vec4 B = BM(i, 0), S = BUILD[i], T = TAILS[i];
  float s = B.w, k = float(i);
  float back = 0.165 + T.x, front = FRONT[i];
  vec3 Z = cross(BM(i, 1).xyz, BM(i, 2).xyz);
  float ball = length(p - B.xyz + Z * 0.5 * (back - front) * s) - (0.5 * (back + front) + 0.03) * s;
  if (ball > r.x) return r;
  if (ball > 0.12) return vec2(ball + 0.01, B_BODY + k);

  vec3 q = birdBody(p, i), h = birdHead(q, i), H = BM(i, 3).xyz;
  vec2 o = vec2(1e3, B_BODY + k);

  // a stuffed pear with a head sewn on
  float d = sdEllipsoid(q - vec3(0, -0.004, 0.030), vec3(0.106 * S.x, 0.112 * S.x, 0.136));
  d = smin(d, sdCone(q, vec3(0, 0.0, -0.05), vec3(0, 0.016, -0.200), 0.080 * S.x, 0.024), 0.07);
  d = smin(d, sdCone(q, vec3(0, 0.040, 0.055), H, 0.080, 0.060 * S.y), 0.05);
  d = smin(d, sdEllipsoid(h + vec3(0, 0, 0.004), vec3(0.074, 0.070, 0.080) * S.y), 0.025);
  if (d < 0.03) {
    d -= (noise(q * 30.0) - 0.5) * 0.0028;
    // the seam up the front, and the thread that closes it
    float g = atan(q.y + 0.02, q.z) * 0.125 + q.x * 0.35, c = 0.034;
    float hem = i == 3 ? 0.0 : smoothstep(0.090, 0.110, length(h)) * smoothstep(-0.02, 0.02, q.z);
    if (hem > 0.0) {
      d += 0.006 * exp(-sq(q.x / 0.007)) * hem;
      float t = length(vec2((fract(g / c) - 0.5) * c, d - 0.0012)) - 0.0036 * hem;
      t = max(t, abs(q.x) - 0.014);
      if (t < o.x) o = vec2(t, B_SEW);
    }
  }
  if (d < o.x) o = vec2(d, B_BODY + k);

  float part;
  d = wingShape(birdWing(q, i), part);
  if (d < o.x) o = vec2(d, B_WING + k);
  d = tailShape(birdTail(q, i), T, part);
  if (d < o.x) o = vec2(d, B_TAIL + k);
  if (length(h - vec3(0, 0, 0.10)) - 0.13 < o.x) {
    d = beakShape(h, i, BM(i, 1).w);
    if (d < o.x) o = vec2(d, B_BEAK + k);
  }
  vec3 e = vec3(abs(h.x), h.yz) - vec3(0.0600, 0.016, 0.040) * S.y;
  d = length(e) - 0.0185;
  if (d < o.x) o = vec2(d, B_EYE + k);
  o.x *= s;

  // wire legs, toes bent round whatever is there
  vec4 P = BM(i, 6);
  vec3 A = BM(i, 7).xyz, U = normalize(vec3(0, 1, 0) - A * A.y), F = cross(A, U), f = p - P.xyz;
  if (length(f - U * P.w) - 0.24 * s < o.x) {
    mat3 M = mat3(BM(i, 1).xyz, BM(i, 2).xyz, Z);
    bool mime = i == 1;          // he stands on one leg; the other has something to hold
    float apart = mime ? 0.010 * s : 0.040 * s;
    d = 1e3;
    for (int j = ZERO; j < 2; j++) {
      float e = float(j * 2 - 1);
      vec3 hip = B.xyz + M * vec3(e * 0.044, -0.080, -0.012) * s, foot = P.xyz + A * (mime ? apart : e * apart) + U * (P.w + 0.004);
      vec3 knee = mix(hip, foot, 0.42) - Z * 0.026 * s;
      if (mime && j == 0) { foot = MIME_AT - MIME_Y * 0.050; knee = mix(hip, foot, 0.5) - vec3(0, 0.024, 0); }
      d = min(d, min(sdCapsule(p, hip, knee, 0.0064), sdCapsule(p, knee, foot, 0.0056)));
    }
    float a = mime ? abs(dot(f, A) - apart) : abs(dot(f, A)) - apart, R = P.w + 0.003, b = dot(f, F), u = dot(f, U);
    float arc = atan(b, u) * R, len = 0.062 * s, w = 0.50 * max(arc, 0.0);
    float t = a - w * clamp(floor(a / max(w, 1e-3) + 0.5), -1.0, 1.0);
    float past = max(arc - len, -arc - 0.030 * s);
    d = min(d, (length(vec3(length(vec2(b, u)) - R, t, max(past, 0.0))) - mix(0.0054, 0.0030, sat(arc / len))) * 0.7);
    if (mime) {
      vec3 g = (p - MIME_AT) * mat3(MIME_X, MIME_Y, cross(MIME_X, MIME_Y));
      d = min(d, sdCapsule(vec3(abs(g.x), g.yz), vec3(0, -0.052, 0.001), vec3(0.014, -0.032, 0.009), 0.0042));
    }
    if (d < o.x) o = vec2(d, B_WIRE);
  }
  return o.x < r.x ? o : r;
}

// ---- things borrowed ---------------------------------------------------------------

// A small key hanging from its bow at the origin, teeth down
float key(vec3 p) {
  float d = length(vec2(length(p.xy + vec2(0, 0.020)) - 0.0165, p.z)) - 0.0046;
  d = min(d, sdCapsule(p, vec3(0, -0.036, 0), vec3(0, -0.115, 0), 0.0050));
  d = min(d, sdCapsule(p, vec3(0, -0.041, 0), vec3(0, -0.044, 0), 0.0085));
  d = min(d, sdBox(p - vec3(0.013, -0.100, 0), vec3(0.011, 0.0055, 0.0028)));
  return min(d, sdBox(p - vec3(0.010, -0.085, 0), vec3(0.008, 0.0045, 0.0028)));
}

// Hollow and turned, like a trumpet's bell; opens towards +z
float flare(vec3 p, float len, float mouth) {
  float t = sat(p.z / len), R = 0.0065 + mouth * t * t * t * t + 0.006 * t;
  return max(abs(length(p.xy) - R) - 0.0022, max(-p.z, p.z - len)) * 0.6;
}

// The bow tie's own space, pinned to the throat
vec3 bowTie(vec3 q) { return rotZ(rotX(q - vec3(0, 0.040, 0.176), -0.35), 0.14); }

vec2 borrowed(vec3 p, vec2 r) {
  // the thrasher sings in key
  vec3 q = birdBody(p, 0);
  float s = BM(0, 0).w;
  if ((length(q) - 0.33) * s < r.x) {
    vec3 K = vec3(0, -0.012, 0.176);
    vec3 X = BM(0, 1).xyz, Y = BM(0, 2).xyz;
    vec3 k = p - BM(0, 0).xyz - mat3(X, Y, cross(X, Y)) * K * s;
    k = rotY(k, 0.75) - vec3(0, 0.004, 0.006);
    float d = key(rotZ(k, 0.10) / 1.35) * 1.35;
    if (d < r.x) r = vec2(d, B_BRASS);
    float body = sdEllipsoid(q - vec3(0, -0.004, 0.030), vec3(0.106 * 0.94, 0.112 * 0.94, 0.136));
    d = smin(body, sdCone(q, vec3(0, 0.040, 0.055), BM(0, 3).xyz, 0.080, 0.060), 0.05);
    d = length(vec2(d - 0.004, dot(q, vec3(0, 0.80, 0.60)) - 0.100)) - 0.0042;
    if (d * s * 0.8 < r.x) r = vec2(d * s * 0.8, B_STRING);
  }
  // the mockingbird is doing the sloth
  q = birdBody(p, 1); s = BM(1, 0).w;
  if ((length(q - vec3(0, 0.08, 0.08)) - 0.17) * s < r.x) {
    vec3 a = vec3(0, 0.045, 0.060), n = normalize(BM(1, 3).xyz - a);
    vec3 k = q - mix(a, BM(1, 3).xyz, 0.50), x = vec3(1, 0, 0), z = cross(x, n);
    k = vec3(k.x, dot(k, n), dot(k, z));
    float R = length(k.xz), t = length(vec2(R - 0.066, k.y)) - 0.021;
    if (t < 0.02) t -= knit(vec2(atan(k.z, k.x) * 0.066 / 0.0125, atan(k.y, R - 0.066) * 0.021 / 0.0115)) * 0.0050 - 0.001;
    vec3 e = k - vec3(0.030, -0.052, 0.088);
    e = rotX(e, -0.35);
    float tail = sdRoundBox(e, vec3(0.022, 0.046, 0.0075), 0.007);
    if (tail < 0.02) tail -= knit(vec2(e.x / 0.0125 + 0.5, e.y / 0.0115)) * 0.0045 - 0.001;
    t = min(t, tail) * s * 0.85;
    if (t < r.x) r = vec2(t, B_SCRAP);
  }
  if (length(p - MIME_AT) - 0.085 < r.x) {
    vec3 k = (p - MIME_AT) * mat3(MIME_X, MIME_Y, cross(MIME_X, MIME_Y));
    float d = extrude(sdBox2(k.xy, CARD * MIME - 0.004) - 0.004, k.z - 1.6 * k.x * k.x, 0.0026) * 0.85;
    if (d < r.x) r = vec2(d, B_CARD);
  }
  // the catbird has a horn, and no idea of the hour
  q = birdHead(birdBody(p, 2), 2); s = BM(2, 0).w;
  if ((length(q - vec3(0, 0.01, 0.25)) - 0.17) * s < r.x) {
    vec3 k = rotX(q - vec3(0, -0.006, 0.118), 0.10) / 1.35;
    float d = flare(k - vec3(0, 0, 0.055), 0.135, 0.046);
    d = min(d, sdCapsule(k, vec3(0), vec3(0, 0, 0.060), 0.0065));
    d = min(d, sdCapsule(k, vec3(0), vec3(0, 0, 0.004), 0.0120));
    d = min(d, length(vec2(length(k.yz - vec2(-0.034, 0.075)) - 0.032, k.x - 0.008)) - 0.0060);
    d *= 1.35 * s;
    if (d < r.x) r = vec2(d, B_BRASS);
  }
  // the magpie came dressed
  q = bowTie(birdBody(p, 3)); s = BM(3, 0).w;
  if ((length(q) - 0.13) * s < r.x) {
    // two pinched fans and a knot
    float x = abs(q.x), z = q.z - 0.0050 * sin(q.y / max(x, 0.02) * 9.0) * smoothstep(0.0, 0.05, x) - 0.010 * smoothstep(0.02, 0.09, x);
    float d = max(max(x - 0.092 + 2.0 * q.y * q.y, (abs(q.y) - 0.010 - 0.52 * x) * 0.88), abs(z) - 0.0040);
    d = min(d, sdRoundBox(q, vec3(0.015, 0.018, 0.013), 0.006)) * s * 0.75;
    if (d < r.x) r = vec2(d, B_BOW);
  }
  // and the jackdaw is ready for anything
  q = birdHead(birdBody(p, 4), 4); s = BM(4, 0).w;
  if ((length(q - vec3(0, 0.09, 0)) - 0.10) * s < r.x) {
    vec3 k = rotX(rotZ(q - vec3(0.012, 0.094, -0.012), -0.22), 0.10);
    float d = sdFrustum(k, 0.036, 0.062, 0.047) - 0.002;
    d = smin(d, sdEllipsoid(k - vec3(0, 0.036, 0), vec3(0.047, 0.014, 0.047)), 0.008);
    // rows of dimples to hold a needle's head
    float a = atan(k.z, k.x), row = floor(k.y / 0.0125);
    vec2 c = vec2((fract(a * 13.0 / PI + row * 0.5) - 0.5) * 0.0135, (fract(k.y / 0.0125) - 0.5) * 0.0125);
    if (d < 0.02 && k.y > -0.018) d += 0.0030 * smoothstep(0.0046, 0.0015, length(c));
    d = min(d, sdTorus(k + vec3(0, 0.035, 0), 0.0625, 0.0040));
    if (d * s < r.x) r = vec2(d * s, B_STEEL);
  }
  return r;
}

vec2 choir(vec3 p, vec2 r) {
  for (int i = ZERO; i < 5; i++) r = bird(p, r, i);
  return borrowed(p, r);
}

// ---- the magpie's sounds -------------------------------------------------------------

#define HOARD MARK(83)
vec2 hoard(vec3 p, vec2 r) {
  vec3 q = p - HOARD.xyz;
  float ball = length(q - vec3(0.01, 0.08, 0)) - 0.27;
  if (ball > r.x) return r;
  if (ball > 0.08) return vec2(ball + 0.01, B_BRASS);
  // a bell, off somebody's shop door
  vec3 k = rotZ(rotX(q - vec3(0.014, 0.084, -0.024), -0.16), -0.16);
  float d = sdFrustum(k + vec3(0, 0.010, 0), 0.045, 0.058, 0.042) - 0.004;
  d = smin(d, sdEllipsoid(k - vec3(0, 0.036, 0), vec3(0.045, 0.026, 0.045)), 0.012);
  d = smin(d, sdFrustum(k + vec3(0, 0.068, 0), 0.010, 0.086, 0.064) - 0.003, 0.022);
  d = min(d, sdTorus(k + vec3(0, 0.040, 0), 0.0650, 0.0034));
  d = min(d, length(vec2(length(k.xy - vec2(0, 0.076)) - 0.0160, k.z)) - 0.0052);
  // a coin, leaning on it
  vec3 c = rotX(rotY(q - vec3(-0.112, 0.064, 0.044), -0.30), -0.30);
  float R = length(c.xy);
  float coin = sdCylinder(c.xzy, 0.072 - 0.0014 * abs(sin(atan(c.y, c.x) * 34.0)), 0.0055);
  if (coin < 0.01) coin += 0.0020 * smoothstep(0.0015, -0.0015, abs(R - 0.032) - 0.025) - 0.0020 * smoothstep(0.002, -0.002, sdStar5(c.xy, 0.042, 0.46));
  d = min(d, coin * 0.8);
  if (d < r.x) r = vec2(d, B_BRASS);
  // and a key to nothing in particular
  d = key(rotX(rotZ(q - vec3(0.090, 0.172, 0.062), 0.52), -0.36) / 1.6) * 1.6;
  return d < r.x ? vec2(d, B_STEEL) : r;
}

// ---- Cardmaker ----------------------------------------------------------------------

#define PRESS_AT MARK(81).xyz
#define PRESS_X MARK(82).xyz
#define PRESS_Y MARK(84).xyz
const vec3 LEVER = vec3(0.130, 0.640, 0.050);      // the end you pull
vec3 pressed(vec3 p) { return (p - PRESS_AT) * mat3(PRESS_X, PRESS_Y, cross(PRESS_X, PRESS_Y)); }

vec2 press(vec3 w, vec2 r) {
  float ball = length(w - PRESS_AT - PRESS_Y * 0.28) - 0.44;
  if (ball > r.x) return r;
  if (ball > 0.10) return vec2(ball + 0.01, B_WOOD);
  vec3 p = pressed(w);
  vec2 o = vec2(1e3, B_WOOD);
  // plank, bed with its slot, platen, and a beam that has started to bow
  float d = sdRoundBox(p - vec3(0, 0.022, 0), vec3(0.190, 0.022, 0.140), 0.008);
  float bed = sdRoundBox(p - vec3(0, 0.084, -0.004), vec3(0.150, 0.043, 0.106), 0.007);
  bed = max(bed, -sdBox(p - vec3(0, 0.100, 0.10), vec3(0.100, 0.0085, 0.06)));
  d = min(d, bed);
  d = min(d, sdRoundBox(p - vec3(0, 0.178, 0), vec3(0.106, 0.017, 0.086), 0.005));
  d = min(d, sdRoundBox(p - vec3(0, 0.300 - 0.9 * p.x * p.x, 0), vec3(0.166, 0.031, 0.044), 0.010) * 0.95);
  o.x = d;
  // brass: columns, screw, collars, the lips of the slot
  vec3 c = vec3(abs(p.x) - 0.130, p.yz);
  d = sdCylinder(c - vec3(0, 0.215, 0), 0.0125, 0.110);
  d = min(d, sdRoundCylinder(c - vec3(0, 0.135, 0), 0.021, 0.009, 0.003));
  d = min(d, sdRoundCylinder(c - vec3(0, 0.322, 0), 0.019, 0.010, 0.003));
  float turn = atan(p.z, p.x);
  d = min(d, max((length(p.xz) - 0.0185 - 0.0025 * abs(fract(p.y / 0.017 + turn / TAU) * 2.0 - 1.0)) * 0.8, abs(p.y - 0.285) - 0.095));
  d = min(d, sdRoundCylinder(p - vec3(0, 0.206, 0), 0.034, 0.012, 0.004));
  d = min(d, sdRoundCylinder(p - vec3(0, 0.378, 0), 0.033, 0.019, 0.006));
  float lip = sdRoundBox(p - vec3(0, 0.100, 0.103), vec3(0.116, 0.021, 0.0045), 0.003);
  d = min(d, max(lip, -sdBox(p - vec3(0, 0.100, 0.10), vec3(0.100, 0.0085, 0.06))));
  // the lever
  vec3 a = vec3(0.0, 0.378, 0.0), b = LEVER;
  d = min(d, sdCone(p, a, b, 0.0130, 0.0085));
  if (d < o.x) o = vec2(d, B_METAL);
  d = sdEllipsoid(p - b - vec3(0.004, 0.014, 0.004), vec3(0.030, 0.034, 0.030));
  if (d < o.x) o = vec2(d, B_WOOD);
  // the next card, coming
  vec3 k = p - vec3(0, 0.100, 0.10);
  k.y += 0.7 * sq(max(k.z, 0.0));
  d = sdRoundBox(k - vec3(0, 0, 0.060), vec3(0.092, 0.0032, 0.100), 0.0028) * 0.8;
  if (d < o.x) o = vec2(d, B_NEXT);
  return o.x < r.x ? o : r;
}

// What it was asked for, on a ticket tied to the lever
#define TICKET MARK(88).xyz
vec3 onTicket(vec3 p) { vec3 q = rotZ(rotY(p - TICKET, 0.16), -0.07); q.z -= 1.1 * q.x * q.x - 0.5 * q.x * q.y; return q; }
vec2 ticket(vec3 p, vec2 r) {
  float ball = length(p - TICKET) - 0.21;
  if (ball > r.x) return r;
  vec3 q = onTicket(p);
  vec2 e = abs(q.xy) - vec2(0.088, 0.070);
  float d = max(max(e.x, e.y), dot(vec2(abs(q.x), q.y), vec2(0.707)) - 0.092);      // corners cut at the top
  d = max(d, 0.0085 - length(q.xy - vec2(0, 0.054)));
  d = extrude(d, q.z, 0.0028) * 0.9;
  if (d < r.x) r = vec2(d, B_SLIP);
  d = sdCapsule(p, TICKET + vec3(0.003, 0.054, 0.0), TICKET + vec3(0, 0.180, -0.012), 0.0026);
  return d < r.x ? vec2(d, B_STRING) : r;
}

// ---- the card he was given -------------------------------------------------------------

#define CARD_AT MARK(85).xyz
#define CARD_X MARK(86).xyz
#define CARD_Y MARK(87).xyz
vec3 onCard(vec3 p) {
  vec3 q = (p - CARD_AT) * mat3(CARD_X, CARD_Y, cross(CARD_X, CARD_Y));
  q.z -= 0.55 * q.x * q.x - 0.35 * q.x * q.y;      // it has been held a while
  return q;
}
vec2 card(vec3 p, vec2 r) {
  float ball = length(p - CARD_AT) - 0.27;
  if (ball > r.x) return r;
  vec3 q = onCard(p);
  float d = extrude(sdBox2(q.xy, CARD - 0.014) - 0.014, q.z, 0.0032) * 0.9;
  return d < r.x ? vec2(d, B_CARD) : r;
}

// ---- their surfaces ----------------------------------------------------------------------

float birdFuzz(float id) {
  if (id < B_WING) return 0.0085;
  if (id < B_TAIL) return 0.0050;
  if (id < B_BEAK) return 0.0040;
  if (id == B_WOOL) return 0.0140;
  if (id == B_SCRAP) return 0.0060;
  if (id == B_STRING || id == B_SEW) return 0.0020;
  return 0.0;
}

const vec3 RINGS[5] = vec3[5](       // the colour round each pupil
  vec3(232.0, 176.0, 66.0), vec3(206.0, 190.0, 150.0), vec3(120.0, 84.0, 66.0), vec3(196.0, 120.0, 62.0), vec3(226.0, 222.0, 206.0));

vec3 feltFlecks(vec3 c, vec3 p) {
  c = mix(c, c * 1.5 + 0.012, smoothstep(0.66, 0.86, noise(p * 120.0)) * 0.55);
  return mix(c, c * 0.5, smoothstep(0.70, 0.88, noise(p * 80.0 + 9.0)) * 0.45);
}

vec3 birdColor(vec3 p, int i, int part) {
  vec3 q = birdBody(p, i), h = birdHead(q, i);
  float head = smoothstep(0.110, 0.085, length(h));
  vec3 u = normalize(q - vec3(0, 0, 0.02));
  float front = dot(u, normalize(vec3(0, -0.62, 0.78)));      // 1 on the breast, -1 on the back
  float feather, layer;
  if (part == 1) wingShape(birdWing(q, i), layer);
  if (part == 2) tailShape(birdTail(q, i), TAILS[i], feather);
  vec3 w = birdWing(q, i);

  if (i == 0) {
    // rust, with a speckled shirt front
    vec3 rust = rgb(176.0, 86.0, 44.0), cream = rgb(238.0, 220.0, 184.0);
    if (part == 1) return mix(rust, rust * 0.55, layer < 0.5 ? 0.8 : 0.0) + (layer > 1.5 ? cream * 0.10 : vec3(0));
    if (part == 2) return rust * (feather < 0.5 ? 0.95 : 0.72);
    float shirt = smoothstep(0.02, 0.16, front + 0.05 * snoise(q * 30.0)) * (1.0 - 0.75 * head * smoothstep(-0.02, 0.01, h.y));
    vec3 c = mix(rust, cream, shirt);
    vec3 v = voronoi2(vec2(q.x * 40.0, (q.y - q.z * 0.6) * 26.0));
    float dab = smoothstep(0.36, 0.24, v.x) * smoothstep(0.15, 0.5, v.z + 0.35);
    return mix(c, rgb(78.0, 40.0, 26.0), dab * shirt * (1.0 - head * 0.7));
  }
  if (i == 1) {
    vec3 grey = rgb(128.0, 130.0, 140.0), pale = rgb(224.0, 220.0, 212.0);
    if (part == 1) {
      vec3 c = layer > 1.5 ? grey : rgb(74.0, 76.0, 88.0);
      // two pale bars
      c = mix(c, pale, smoothstep(0.009, 0.006, abs(w.z + 0.098 + w.y * 0.35)));
      return mix(c, pale, smoothstep(0.012, 0.008, abs(w.z + 0.168 + w.y * 0.35)) * step(layer, 1.5));
    }
    if (part == 2) return feather < 0.5 ? rgb(70.0, 72.0, 84.0) : pale;
    return mix(grey, pale, smoothstep(-0.05, 0.22, front) * (1.0 - 0.6 * head));
  }
  if (i == 2) {
    vec3 slate = rgb(118.0, 132.0, 156.0), black = rgb(38.0, 38.0, 48.0);
    if (part == 1) return slate * (layer < 0.5 ? 0.62 : (layer < 1.5 ? 0.82 : 1.0));
    if (part == 2) return black * 1.4;
    vec3 c = mix(slate, rgb(156.0, 70.0, 42.0), smoothstep(0.03, 0.06, -q.z - 0.02) * smoothstep(-0.2, 0.1, -u.y));
    return mix(c, black, head * smoothstep(0.018, 0.030, h.y + 0.10 * h.z));
  }
  if (i == 3) {
    vec3 black = rgb(44.0, 44.0, 56.0), white = rgb(240.0, 234.0, 220.0);
    if (part == 1) return layer > 1.5 ? white : (layer > 0.5 ? rgb(40.0, 66.0, 116.0) : black);
    if (part == 2) return feather < 0.5 ? rgb(30.0, 78.0, 84.0) : rgb(38.0, 58.0, 92.0);
    float belly = smoothstep(0.02, -0.02, q.y + 0.35 * q.z - 0.010) * smoothstep(-0.16, -0.10, q.z);
    return mix(black, white, belly * (1.0 - head));
  }
  vec3 coal = rgb(66.0, 66.0, 78.0);
  if (part == 1) return coal * (layer < 0.5 ? 0.60 : (layer < 1.5 ? 0.78 : 0.95));
  if (part == 2) return coal * 0.7;
  // made from an old suit, with a grey hood
  float nape = head * smoothstep(0.022, -0.012, h.z) + smoothstep(0.03, 0.07, q.y) * (1.0 - head) * smoothstep(0.02, 0.06, q.z) * 0.6;
  vec3 c = mix(coal * 0.86, rgb(152.0, 152.0, 164.0), sat(nape));
  return c * (1.0 + 0.55 * smoothstep(0.0028, 0.0012, abs(fract(q.x / 0.030) - 0.5) * 0.030) * (1.0 - head));
}

vec3 woolColor(vec3 p) {
  wool(p);
  float dye = DYE[int(gStrand.x)];
  vec3 c = dye < 0.5 ? rgb(140.0, 94.0, 102.0) : (dye < 1.5 ? rgb(152.0, 94.0, 70.0) : rgb(204.0, 184.0, 150.0));
  float h = fract(sin(gStrand.y * 12.7 + gStrand.x * 41.3) * 43.7);
  c *= 0.82 + 0.34 * h;
  // dyed in the fleece, so no two fibres agree
  c = mix(c, c * 1.45 + 0.012, smoothstep(0.52, 0.86, noise(p * 90.0)) * 0.6);
  c = mix(c, c * 0.62, smoothstep(0.60, 0.88, noise(p * 64.0 + 5.0)) * 0.5);
  return c * mix(0.66, 1.0, smoothstep(0.05, 0.60, gStrand.w));
}

Mat wornBrass(vec3 p, inout vec3 n, float k) {
  float wear = fbm(p * 30.0, 3), pits = noise(p * 150.0);
  vec3 c = mix(rgb(236.0, 182.0, 98.0), rgb(136.0, 92.0, 50.0), smoothstep(0.40, 0.74, wear));
  Mat m = newMat(c * k);
  m.metal = 0.80; m.rough = 0.26 + 0.24 * wear;
  n = normalize(n + (vec3(pits, noise(p * 150.0 + 7.0), noise(p * 150.0 + 13.0)) - 0.5) * 0.14);
  return m;
}

// Printed paper: `c` is the paper and what is on it
Mat paper(vec3 p, vec3 c, float glow) {
  Mat m = newMat(c * (0.92 + 0.12 * noise(p * 60.0)));
  m.emi = m.alb * vec3(1.0, 0.86, 0.66) * glow;       // it holds on to the light
  m.trans = 0.30; m.thick = 0.009; m.spec = 0.02;
  return m;
}
const vec3 INK = vec3(0.019, 0.009, 0.013), RED = vec3(0.389, 0.045, 0.021);

Mat birdMat(vec3 p, inout vec3 n, float id) {
  if (id < B_BEAK) {
    int k = int(id - B_BODY + 0.5);
    Mat m = newMat(feltFlecks(birdColor(p, k % 5, k / 5), p));
    m.spec = 0.0;
    return m;
  }
  if (id < B_EYE) {
    int i = int(id - B_BEAK + 0.5);
    vec3 h = birdHead(birdBody(p, i), i);
    // horn outside, coral inside
    vec3 c = i < 2 ? rgb(92.0, 76.0, 68.0) : rgb(58.0, 56.0, 64.0);
    Mat m = newMat(mix(c, rgb(216.0, 104.0, 74.0), mouth(h, i, BM(i, 1).w)));
    m.rough = 0.42; m.spec = 0.045;
    return m;
  }
  if (id < B_WIRE) {
    int i = int(id - B_EYE + 0.5);
    vec3 h = birdHead(birdBody(p, i), i), e = vec3(abs(h.x), h.yz) - vec3(0.0600, 0.016, 0.040) * BUILD[i].y;
    float a = acos(clamp(dot(normalize(e), normalize(vec3(0.80, 0.05, 0.62))), -1.0, 1.0));
    Mat m = newMat(mix(rgb(10.0, 8.0, 10.0), rgb(RINGS[i].x, RINGS[i].y, RINGS[i].z), smoothstep(0.46, 0.54, a)));
    m.rough = 0.06; m.spec = 0.05;
    return m;
  }
  if (id == B_WIRE) { Mat m = newMat(rgb(120.0, 104.0, 96.0)); m.metal = 0.8; m.rough = 0.40; return m; }
  if (id == B_SEW) { Mat m = newMat(rgb(226.0, 204.0, 166.0)); m.spec = 0.0; return m; }
  if (id == B_STEEL) {
    float wear = fbm(p * 40.0, 3);
    Mat m = newMat(mix(rgb(214.0, 214.0, 222.0), rgb(140.0, 136.0, 140.0), wear));
    m.metal = 1.0; m.rough = 0.24 + 0.22 * wear;
    return m;
  }
  if (id == B_BOW) {
    // folded from a page of somebody's sheet music
    vec3 k = bowTie(birdBody(p, 3));
    float g = 0.0115, staff = smoothstep(0.0020, 0.0008, abs(fract(k.y / g) - 0.5) * g) * step(abs(k.y), 2.5 * g);
    float bar = floor(k.x / 0.024), note = smoothstep(0.0062, 0.0048, length(vec2((fract(k.x / 0.024) - 0.5) * 0.020, k.y - 0.020 * sin(bar * 2.3))));
    Mat m = newMat(mix(rgb(246.0, 234.0, 208.0), rgb(48.0, 40.0, 50.0), max(staff * 0.55, note * step(0.018, abs(k.x)))));
    m.trans = 0.3; m.thick = 0.012; m.spec = 0.0;
    return m;
  }
  if (id == B_BRASS) return wornBrass(p, n, 1.0);
  if (id == B_SCRAP) {
    vec3 q = birdBody(p, 1);
    vec3 c = mix(rgb(184.0, 74.0, 48.0), rgb(142.0, 52.0, 40.0), noise(q * 60.0) * 0.7);
    Mat m = newMat(c); m.spec = 0.0;
    return m;
  }
  if (id == B_STRING) { Mat m = newMat(rgb(186.0, 58.0, 44.0)); m.spec = 0.0; return m; }
  if (id == B_WOOL) { Mat m = newMat(woolColor(p)); m.spec = 0.0; return m; }
  if (id == B_NEEDLE) {
    float wear = fbm(p * vec3(26.0, 9.0, 26.0), 3);
    Mat m = newMat(mix(rgb(214.0, 166.0, 100.0), rgb(168.0, 116.0, 62.0), wear));      // bamboo
    if (length(p - KNOB) < 0.056) m.alb = rgb(172.0, 58.0, 44.0);
    m.rough = 0.28; m.spec = 0.05;
    return m;
  }
  if (id == B_WOOD) {
    vec3 q = pressed(p);
    float ring = fbm(q * vec3(6.0, 60.0, 34.0) + 3.0, 3), fine = noise(q * vec3(20.0, 260.0, 200.0));
    vec3 c = mix(rgb(150.0, 92.0, 52.0), rgb(92.0, 50.0, 30.0), smoothstep(0.35, 0.68, ring));
    c *= 0.85 + 0.25 * fine;
    if (q.y > 0.50) c = rgb(150.0, 48.0, 36.0) * (0.8 + 0.4 * noise(q * 50.0));     // the knob, painted
    // a name, painted on the beam by hand and mostly worn off
    if (q.z > 0.030) c = mix(c, rgb(232.0, 208.0, 160.0), ink(5, vec2(q.x, q.y - 0.300 + 0.9 * q.x * q.x), 0.032) * smoothstep(0.95, 0.60, noise(q * 80.0)));
    Mat m = newMat(c);
    m.rough = 0.44; m.spec = 0.04;
    return m;
  }
  if (id == B_METAL) return wornBrass(p, n, 0.95);
  vec3 cream = rgb(246.0, 232.0, 204.0);
  if (id == B_CARD) {
    bool his = length(p - CARD_AT) < 0.28;
    vec3 q = his ? onCard(p) : (p - MIME_AT) * mat3(MIME_X, MIME_Y, cross(MIME_X, MIME_Y)) / MIME;
    if (q.z > 0.0) {
      vec2 e = CARD - abs(q.xy);
      cream = mix(cream, RED, smoothstep(0.0030, 0.0018, abs(min(e.x, e.y) - 0.018)) * 0.8);
      cream = mix(cream, INK, sat(ink(0, q.xy - vec2(0.004, 0.050), 0.094) + ink(1, q.xy + vec2(0.009, 0.036), 0.094)) * 0.95);
    }
    return paper(p, cream, his ? 0.13 : 0.07);
  }
  if (id == B_NEXT) {
    // the end of the next one: a border, and lines too small to read from here
    vec3 q = pressed(p) - vec3(0, 0.100, 0.145);
    float n = floor(q.z / 0.018), line = smoothstep(0.0040, 0.0028, abs(fract(q.z / 0.018) - 0.5) * 0.018);
    line *= step(abs(q.x + 0.01 * sin(n * 2.0)), 0.058) * step(q.z, 0.078) * step(0.30, noise(vec3(q.x * 130.0, n * 7.0, 1.0)));
    cream = mix(cream, RED, smoothstep(0.0024, 0.0012, abs(min(0.092 - abs(q.x), 0.110 - q.z) - 0.012)) * 0.7);
    return paper(p, mix(cream, INK, line * 0.75), 0.07);
  }
  if (id == B_SLIP) {
    vec3 q = onTicket(p), c = rgb(232.0, 206.0, 160.0);
    float word = ink(2, q.xy - vec2(0.0, 0.021), 0.043) + ink(3, q.xy + vec2(0.004, 0.012), 0.043) + ink(4, q.xy + vec2(-0.002, 0.045), 0.043);
    c = mix(c, rgb(48.0, 46.0, 88.0), sat(word) * 0.95);
    return paper(p, mix(c, RED, smoothstep(0.0165, 0.0150, length(q.xy - vec2(0, 0.054))) * 0.8), 0.05);
  }
  return newMat(vec3(0.5));
}
