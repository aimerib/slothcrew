// There is no page here. A rather bald planet, a sign that says nothing, and somebody
// who has gone to look on the other side.
//@ exposure = 1.0
//@ power = 1.18
//@ sat = 1.22
//@ bloom = 0.10
//@ vignette = 0.45
#include "../props/sloth.glsl"
#include "../props/world.glsl"

uniform float uPortrait;     // 1: the tall crop for phones

#define NLIGHTS 6

// Everything idles in twelve frames. Frames 12 to 14 are 6 to 8 over again, and a claw taps.
#define BEAT (float(uFrame > 11 ? uFrame - 6 : uFrame) * TAU / 12.0)
#define TAP (uFrame > 11 ? (uFrame == 13 ? 1.0 : 0.45) : 0.0)

#define N_WOOL 50.0     // the planet
#define N_CANVAS 51.0   // where the wool has worn off
#define N_PATCH 52.0
#define N_YARN 53.0
#define N_POST 54.0
#define N_BOARD 55.0
#define N_PAPER 56.0
#define N_SCARF 57.0
#define N_CLAW 58.0
#define N_FUR 59.0

const vec3 PLANET = vec3(0.80, -1.02, 0.0);
const float PR = 1.16;

Cam camera() {
  if (uPortrait > 0.5) return Cam(vec3(0.80, 0.55, 8.2), vec3(0.80, -0.20, 0.0), 20.0, 0.040, 7.7, 0.0, vec2(0));
  return Cam(vec3(0.0, 0.62, 8.2), vec3(0.0, -0.05, 0.0), 16.5, 0.040, 7.7, 0.0, vec2(0));
}

// ---- who went where -----------------------------------------------------------------

// Marks: 40 to 61 where his feet went, 62 to 83 which way they pointed. Then two places
// of four marks each, a spot and three axes: 84 the edge where he went over, 88 the sign.
#define NSTEP 22
const vec3 SIGN = normalize(vec3(-0.44, 0.80, 0.42));

vec3 curve(vec3 a, vec3 b, vec3 c, float t) { return normalize(mix(mix(a, b, t), mix(b, c, t), t)); }

// Up to the sign, a long look at it, and then over the top.
vec3 walk(float t) {
  const vec3 A = vec3(0.36, -0.66, 0.70), B = vec3(-0.30, 0.02, 1.15), C = vec3(-0.32, 0.67, 0.64);
  const vec3 D = vec3(-0.10, 0.84, 0.64), E = vec3(0.23, 0.96, -0.10);
  return t < 1.0 ? curve(A, B, C, t) : curve(C, D, E, t - 1.0);
}

vec3 into(int i, vec3 p) { p -= MARK(i).xyz; return vec3(dot(p, MARK(i + 1).xyz), dot(p, MARK(i + 2).xyz), dot(p, MARK(i + 3).xyz)); }
vec3 outOf(int i, vec3 v) { return MARK(i).xyz + MARK(i + 1).xyz * v.x + MARK(i + 2).xyz * v.y + MARK(i + 3).xyz * v.z; }
#define PLACE(i, foot, M) SETMARK(i, vec4(foot, 0)); SETMARK(i + 1, vec4(M[0], 0)); SETMARK(i + 2, vec4(M[1], 0)); SETMARK(i + 3, vec4(M[2], 0));

void sceneInit() {
  for (int i = 0; i < NSTEP; i++) {
    float side = (i & 1) == 0 ? 1.0 : -1.0;
    vec3 c, f;
    if (i == 11 || i == 12) { c = walk(1.0); f = normalize(SIGN - c); }
    else {
      float t = i < 11 ? (float(i) + 0.15) / 11.9 : 1.0 + (float(i) - 11.7) / 9.6;
      c = walk(t); f = normalize(walk(t + 0.01) - walk(t - 0.01));
    }
    f = normalize(f - c * dot(f, c));
    vec3 s = cross(f, c);
    c = normalize(c + s * side * 0.040);
    f = normalize(f + s * side * 0.14);
    SETMARK(40 + i, vec4(c, 0));
    SETMARK(62 + i, vec4(f, 0));
  }
  // The edge is wherever the lens says it is: y is up out of the wool, z comes towards us.
  vec3 d = camera().ro - PLANET;
  float far = length(d), k = PR / far;
  d /= far;
  vec3 up = vec3(0.21, 0.98, 0.0);
  up = normalize(up - d * dot(up, d));
  up = up * sqrt(1.0 - k * k) + d * k;
  vec3 z = normalize(d - up * dot(d, up));
  mat3 M = mat3(cross(up, z), up, z);
  PLACE(84, PLANET + up * PR, M)
  up = normalize(vec3(-0.20, 1.0, 0.06));
  vec3 x = normalize(vec3(1.0, 0.0, 0.16) - up * dot(up, vec3(1.0, 0.0, 0.16)));
  M = mat3(x, up, cross(x, up));
  PLACE(88, PLANET + SIGN * PR, M)
}

vec4 bounds() { return vec4(0.80, -0.6, 0.0, 2.3); }
vec4 hero() { return vec4(0.85, 0.12, 0.10, 0.95); }

// Where each claw goes in
vec3 tip(float k) { return vec3(-0.006 + k * 0.094, -0.047, 0.280 - 0.024 * abs(k)); }

// ---- the planet -----------------------------------------------------------------------

const vec3 PATCH = normalize(vec3(-0.50, 0.26, 0.82));
vec3 sewing(vec3 p) { return standAt(p, vec3(0), PATCH, 0.42); }

// How far outside the patch, how far along its nearest side, and which side that is
vec3 onPatch(vec2 q) {
  q += 0.007 * sin(q.yx * 19.0 + 1.0);     // cut by eye
  vec2 s = abs(q) - vec2(0.138, 0.114);
  bool side = s.x > s.y;
  return vec3(sdBox2(q, vec2(0.114, 0.090)) - 0.024, side ? q.y : q.x, (side ? 2.0 : 0.0) + step(0.0, side ? q.x : q.y));
}

// 1 where the wool has gone. Not out by the edge, where the weave would only shimmer.
float bare(vec3 dir) {
  float thin = fbm(dir * 3.4 + 4.0, 3) - 0.6 * smoothstep(0.82, 0.90, abs(dir.x) - 0.25 * min(dir.y, 0.0));
  return smoothstep(0.635, 0.675, thin + (noise(dir * 34.0) - 0.5) * 0.10 + (noise(dir * 90.0) - 0.5) * 0.06);
}

// Plain weave, over one and under one
float weave(vec3 q) {
  vec2 u = vec2(q.x + q.z * 0.5, q.y - q.z * 0.4) * 95.0, f = abs(fract(u) - 0.5) * 2.0;
  float over = mod(floor(u.x) + floor(u.y), 2.0);
  return mix(1.0 - f.x * f.x, 1.0 - f.y * f.y, over);
}
float gWorn, gPress;    // what bald() found out about the wool here

vec2 bald(vec3 p, vec2 r) {
  vec3 q = p - PLANET;
  float l = length(q), d = l - PR;
  if (d > 0.30) return d - 0.06 < r.x ? vec2(d - 0.06, N_WOOL) : r;
  vec3 dir = q / l;
  d -= (fbm(dir * 2.4 + 8.0, 2) - 0.5) * 0.05;
  if (d > 0.10) return d - 0.03 < r.x ? vec2(d - 0.03, N_WOOL) : r;

  // he walks slowly, so they are deep
  gPress = 0.0;
  for (int i = ZERO; i < NSTEP; i++) {
    vec3 c = MARK(40 + i).xyz;
    if (dot(dir, c) < 0.9935) continue;
    vec3 f = MARK(62 + i).xyz;
    vec2 u = vec2(dot(dir, cross(f, c)), dot(dir, f)) * PR;
    float pad = length(u / vec2(0.036, 0.048));
    float press = smoothstep(1.15, 0.60, pad);
    d += 0.021 * press - 0.005 * exp(-sq((pad - 1.38) / 0.22));
    for (int k = -1; k <= 1; k++) {
      vec2 e = u - vec2(float(k) * 0.027, 0.078 - 0.010 * abs(float(k)));
      float prick = smoothstep(0.013, 0.005, length(e * vec2(1.0, 0.50)));
      d += 0.017 * prick;
      press = max(press, prick);
    }
    gPress = max(gPress, press);
  }
  // it gives where he holds on, and heaps up round the post
  vec3 e = into(84, p);
  if (dot(e, e) < 0.16) for (int i = ZERO; i < 3; i++) { vec3 t = e - tip(float(i) - 1.0); d += 0.016 * exp(-dot(t, t) / 0.0006); }
  d -= 0.034 * exp(-max(length(q - SIGN * PR) - 0.045, 0.0) * 26.0);
  gWorn = bare(dir);
  d += gWorn * 0.010 - (noise(q * 38.0) - 0.5) * 0.007 * (1.0 - gWorn);
  vec2 o = vec2(d, gWorn > 0.5 ? N_CANVAS : N_WOOL);

  // one patch, sewn on by somebody in no hurry, who has not finished
  vec3 w = sewing(q);
  if (dot(w.xz, w.xz) < 0.09 && w.y > 0.0) {
    vec3 on = onPatch(w.xz);
    if (on.x < 0.01) o = vec2(d - 0.013 * smoothstep(0.006, -0.010, on.x) - gWorn * 0.010, on.x < 0.0 ? N_PATCH : N_WOOL);
    float cell = 0.060, n = floor(on.y / cell), h = cellRnd(vec3(n, on.z, 5.0)).x;
    if (abs(n + 0.5) < 2.0 && !(on.z == 2.0 && n < -0.5)) {
      float u = (fract(on.y / cell) - 0.5) * cell + on.x * (h - 0.3) * 0.7;
      float t = max(length(vec2(u, d - 0.012 + on.x * on.x * 11.0)) - 0.0075, abs(on.x) - 0.024 - 0.012 * h);
      if (t * 0.7 < o.x) o = vec2(t * 0.7, N_YARN);
    }
  }
  o.x *= 0.85;
  return o.x < r.x ? o : r;
}

// ---- the sign -------------------------------------------------------------------------

// One nail has given up, so the board has swung round and points where he went.
vec3 board(vec3 q) { return rotY(rotZ(q - vec3(0.0, 0.690, 0.040), -0.40) - vec3(0.030, 0.0, 0.0), -0.04); }

float woodgrain(vec3 p) {
  p.y += (noise(vec3(p.x * 2.0, p.y * 6.0, 3.0)) - 0.5) * 0.04;
  return noise(vec3(p.x * 3.0, p.y * 70.0, p.z * 70.0)) * 0.6 + noise(vec3(p.x * 7.0, p.y * 150.0, p.z * 150.0)) * 0.4;
}

vec2 signpost(vec3 p, vec2 r) {
  vec3 q = into(88, p);
  if (length(q - vec3(0.03, 0.42, 0.0)) - 0.62 > r.x) return r;
  vec3 k = q; k.x += 0.014 * sin(q.y * 5.0 + 0.6);
  float d = sdRoundBox(k - vec3(0.0, 0.36, 0.0), vec3(0.032 - 0.008 * q.y, 0.50, 0.026), 0.008);
  d = max(d, dot(k - vec3(0.0, 0.850, 0.0), normalize(vec3(-0.5, 1.0, 0.0))));
  if (d < 0.03) d -= (woodgrain(k.yxz) - 0.5) * 0.007;
  if (d * 0.9 < r.x) r = vec2(d * 0.9, N_POST);

  // an arrow, more or less, sawn from a plank
  vec3 b = board(q);
  float cut = max(abs(b.y + 0.004 * sin(b.x * 13.0)) - 0.116, (b.x + abs(b.y) * 0.85 - 0.350) * 0.76);
  cut = max(cut, -b.x - 0.285 + 0.014 * noise(vec3(b.y * 40.0, 1.0, 1.0)) + 0.10 * abs(b.y));
  d = extrude(cut + 0.004, b.z, 0.013) - 0.004;
  if (d < 0.03) d -= (woodgrain(b) - 0.5) * 0.006;
  if (d * 0.9 < r.x) r = vec2(d * 0.9, N_BOARD);
  // nails: one for the board, two for what used to be on it
  for (int i = ZERO; i < 3; i++) {
    vec2 at = i == 0 ? vec2(-0.030, 0.004) : (i == 1 ? vec2(-0.205, 0.080) : vec2(0.150, 0.074));
    d = sdEllipsoid(b - vec3(at, 0.021), vec3(0.0095, 0.0095, 0.006));
    if (d < r.x) r = vec2(d, W_STEEL);
  }
  // the page has gone. The corner has not.
  vec3 e = b - vec3(-0.205, 0.080, 0.0);
  float torn = max(max(-e.x - 0.022, e.y - 0.020), (e.x - e.y * 1.25 - 0.074 + 0.020 * noise(vec3(e.x * 50.0 + e.y * 30.0, 2.0, 2.0))) * 0.62);
  float lift = 0.0195 + 3.2 * sq(max(e.x - e.y * 1.25, 0.0));
  d = max(torn, abs(e.z - lift) - 0.0026) * 0.75;
  return d < r.x ? vec2(d, N_PAPER) : r;
}

// ---- over the edge ----------------------------------------------------------------------

// The end of a scarf, which always arrives last. It leaves gKnit behind: how far across, how far along.
vec2 gKnit;
vec2 scarfEnd(vec3 e, vec2 r) {
  const vec3 A = vec3(0.19, -0.14, -0.22), B = vec3(0.27, 0.25, -0.10), C = vec3(0.61, 0.15, 0.03);
  if (length(e - vec3(0.38, 0.06, -0.08)) - 0.42 > r.x) return r;
  sdBezier(e, A, B, C, 0.0, 0.0);
  float t = gH;
  vec3 off = gOff, T = normalize(mix(B - A, C - B, t));
  vec3 W = normalize(mix(vec3(-1.0, 0.3, 0.3), vec3(-0.10, 1.0, 0.35), smoothstep(0.0, 0.8, t)));
  W = normalize(W - T * dot(W, T));
  vec3 N = cross(W, T);
  float wave = 0.034 * t * sin(t * 8.0 - BEAT);
  vec3 k = vec3(dot(off, W) - 0.034 * t * sin(t * 6.5 - BEAT + 0.9), dot(off, T), dot(off, N) - wave);
  gKnit = vec2(k.x, t * 0.66 + k.y);
  vec3 b = vec3(abs(k.x) - 0.047, abs(k.y), abs(k.z) - 0.005);
  float d = length(max(b, 0.0)) + min(max(b.x, b.z), 0.0) - 0.008;
  if (d < 0.03) d -= knit(vec2(k.x / 0.0225 + 0.5, gKnit.y / 0.0205)) * 0.0130 * step(abs(k.x), 0.046) - 0.003;
  // the fringe
  vec3 f = k;
  if (t > 0.9) {
    float n = clamp(floor(f.x / 0.0185 + 0.5), -2.0, 2.0);
    f.x -= n * 0.0185 + sin(f.y * 60.0 + n * 2.0) * 0.003;
    d = smin(d, sdCapsule(f, vec3(0.0, -0.01, 0.0), vec3(-0.006, 0.060 + 0.010 * sin(n * 2.7), 0.004 * n), 0.0065), 0.008);
  }
  d *= 0.72;
  return d < r.x ? vec2(d, N_SCARF) : r;
}

vec2 last(vec3 p, vec2 r) {
  vec3 e = into(84, p);
  if (length(e) - 0.90 > r.x) return r;
  // three claws, holding on, and a little of the knuckles they belong to
  for (int i = ZERO; i < 3; i++) {
    float k = float(i) - 1.0, tap = i == 0 ? TAP : 0.0;
    vec3 a = vec3(0.034 + k * 0.066, -0.005, -0.085), c = tip(k) + vec3(0.0, 0.075, -0.03) * tap;
    float d = sdBezier(e, a, vec3(0.026 + k * 0.088, 0.212 - 0.024 * abs(k) + 0.02 * tap, 0.030), c, 0.0275, 0.0045);
    if (d < r.x) r = vec2(d, N_CLAW);
  }
  float paw = sdEllipsoid(e - vec3(0.018, -0.008, -0.125), vec3(0.148, 0.092, 0.090));
  if (paw < 0.05) paw -= (comb(e, vec3(0.0, 0.6, 0.8), 34.0) - 0.42) * 0.026;
  if (paw < r.x) r = vec2(paw, N_FUR);
  return scarfEnd(e, r);
}

vec2 map(vec3 p) {
  vec2 r = bald(p, vec2(1e3, N_WOOL));
  r = signpost(p, r);
  r = last(p, r);
  // one pin
  vec3 q = standAt(p, PLANET + normalize(vec3(0.50, 0.56, 0.66)) * PR, normalize(vec3(0.62, 0.72, 0.42)), 0.0);
  if (length(q) - 0.25 < r.x) { vec2 o = pin(q, 0.150, 0.030, 0.60); if (o.x < r.x) r = o; }
  // the needle is where it was left
  q = sewing(p - PLANET) - vec3(-0.205, PR, -0.075);
  if (length(q) - 0.24 < r.x) {
    const vec3 EYE = vec3(-0.050, 0.092, -0.062);
    float d = sdCone(q, EYE * -0.4, EYE * 1.08, 0.0030, 0.0062);
    if (d < r.x) r = vec2(d, W_STEEL);
    d = sdBezier(q, vec3(0.085, 0.006, 0.035), vec3(-0.010, -0.055, 0.170), EYE, 0.0042, 0.0042);
    if (d < r.x) r = vec2(d, N_YARN);
  }
  // and all that is left of the grass
  q = p - PLANET - normalize(vec3(-0.07, 0.985, 0.17)) * PR;
  if (length(q) - 0.36 < r.x) {
    float d = sdBezier(q, vec3(0.0, -0.01, 0.0), vec3(-0.045, 0.28, 0.0), vec3(0.165, 0.250 + 0.010 * sin(BEAT + 1.0), 0.03), 0.0070, 0.0010);
    if (d < r.x) r = vec2(d, W_GRASS);
  }
  return r;
}

float fuzz(float id) {
  if (id == N_WOOL || id == N_PATCH) return 0.013;
  if (id == N_CANVAS) return 0.003;
  if (id == N_YARN) return 0.006;
  if (id == N_SCARF) return 0.0085;
  if (id == N_FUR) return 0.032;
  return worldFuzz(id);
}

Mat material(vec3 p, inout vec3 n, float id) {
  if (id == N_WOOL || id == N_PATCH) {
    vec3 q = p - PLANET, dir = normalize(q);
    bald(p, vec2(1e3, 0));
    vec3 c = mix(rgb(120.0, 132.0, 84.0), rgb(163.0, 162.0, 108.0), fbm(dir * 5.0, 3)) * mix(1.0, 0.55, gPress);
    if (id == N_PATCH) c = mix(rgb(206.0, 146.0, 58.0), rgb(180.0, 122.0, 50.0), noise(q * 9.0));
    c = mix(c, c * 1.4 + 0.01, smoothstep(0.68, 0.86, noise(q * 95.0)) * 0.5);
    c = mix(c, c * 0.5, smoothstep(0.70, 0.88, noise(q * 60.0 + 9.0)) * 0.45);
    Mat m = newMat(c);
    m.spec = 0.0;
    return m;
  }
  if (id == N_CANVAS) {
    vec3 q = p - PLANET;
    bald(p, vec2(1e3, 0));
    Mat m = newMat(mix(rgb(88.0, 82.0, 56.0), rgb(178.0, 162.0, 118.0), weave(q)) * (0.8 + 0.4 * noise(q * 14.0)) * mix(1.0, 0.6, gPress));
    m.spec = 0.0;
    return m;
  }
  if (id == N_YARN) { Mat m = newMat(rgb(226.0, 202.0, 160.0) * (0.75 + 0.4 * noise(p * 150.0))); m.spec = 0.0; return m; }
  if (id == N_POST || id == N_BOARD) {
    vec3 q = into(88, p), b = board(q);
    bool isBoard = id == N_BOARD;
    vec3 u = isBoard ? b : q.yxz;
    float g = woodgrain(u), w = fbm(u * vec3(3.0, 14.0, 14.0) + 4.0, 3);
    vec3 c = mix(rgb(92.0, 66.0, 48.0), rgb(172.0, 132.0, 92.0), sat(g * 1.7 - 0.35)) * (0.6 + 0.8 * w);
    if (isBoard) {
      c = mix(c, rgb(186.0, 164.0, 132.0), 0.45);     // weathered
      // paler where something hung for a long time
      float was = sdBox2(b.xy - vec2(-0.027, -0.014), vec2(0.200, 0.090));
      c *= mix(0.85, 1.35, smoothstep(0.006, -0.006, was));
      c *= 1.0 - 0.85 * smoothstep(0.0075, 0.0055, length(b.xy - vec2(-0.026, -0.066)));     // where the other nail was
    }
    Mat m = newMat(c); m.rough = 0.7; m.spec = 0.025;
    return m;
  }
  if (id == N_PAPER) { Mat m = newMat(rgb(238.0, 226.0, 198.0) * (0.85 + 0.2 * noise(p * 80.0))); m.spec = 0.0; m.trans = 0.3; m.thick = 0.006; return m; }
  if (id == N_SCARF) {
    scarfEnd(into(84, p), vec2(1e3, 0));
    vec3 c = mix(rgb(184.0, 74.0, 48.0), rgb(142.0, 52.0, 40.0), noise(vec3(gKnit * 38.0, 1.0)) * 0.7);
    float stripe = smoothstep(0.015, 0.011, abs(gKnit.y - 0.520)) + smoothstep(0.015, 0.011, abs(gKnit.y - 0.572));
    c = mix(c, rgb(226.0, 168.0, 74.0), sat(stripe));
    Mat m = newMat(c); m.spec = 0.0; m.trans = 0.25; m.thick = 0.024;
    return m;
  }
  if (id == N_FUR) {
    Mat m = newMat(mix(rgb(96.0, 72.0, 54.0), rgb(178.0, 146.0, 108.0), sat(comb(into(84, p), vec3(0.0, 0.6, 0.8), 36.0) * 1.35 - 0.18)));
    m.spec = 0.0;
    return m;
  }
  if (id == N_CLAW) {
    Mat m = newMat(mix(rgb(226.0, 206.0, 168.0), rgb(150.0, 124.0, 92.0), noise(p * 40.0) * 0.55));
    m.rough = 0.55; m.spec = 0.03;
    return m;
  }
  return worldMat(p, n, id);
}

// ---- light ----------------------------------------------------------------------------

const vec3 CANDLE = vec3(1.0, 0.50, 0.17);
const vec3 GLOW = vec3(0.05, 0.24, -0.44);     // the lantern, on the far side, from the edge

Light getLight(int i) {
  if (i == 0) return Light(outOf(84, GLOW), 0.030, CANDLE * (9.0 + 0.4 * sin(BEAT * 3.0)), vec3(0), -2.0);
  // starlight round the edges
  if (i == 1) return Light(vec3(-3.4, 2.2, -3.4), 0.55, vec3(0.42, 0.68, 1.0) * 90.0, vec3(0), -2.0);
  if (i == 2) return Light(vec3(4.2, 1.2, -3.2), 0.5, vec3(0.42, 0.68, 1.0) * 20.0, vec3(0), -2.0);
  // the big blue silk
  if (i == 3) return Light(vec3(-3.6, 3.4, 4.6), 1.6, vec3(0.42, 0.46, 0.90) * 9.5, vec3(0), -2.0);
  // low and from the side, to find the footprints
  if (i == 4) return Light(vec3(-3.0, 0.4, 2.0), 0.35, vec3(0.56, 0.66, 1.0) * 6.5, vec3(0), -2.0);
  // a gold lamp for the sign and the edge; it lets the rest go
  const vec3 AT = vec3(-0.35, 1.4, 3.8), TO = vec3(0.65, 0.36, 0.40);
  return Light(AT, 0.40, vec3(1.0, 0.70, 0.42) * 11.0, normalize(TO - AT), 0.925);
}

vec3 sky(vec3 rd) {
  vec3 v = normalize(mix(gLook, rd, 0.2));
  vec3 c = backdrop(v, rgb(18.0, 20.0, 52.0), rgb(34.0, 57.0, 102.0), rgb(73.0, 130.0, 134.0), -0.235, 0.34);
  // the glow it leaves on the canvas
  vec3 at = normalize(outOf(84, vec3(0.05, 0.0, -0.46)) - camera().ro);
  float a = acos(clamp(dot(gLook, at), -1.0, 1.0));
  vec2 u = normalize(gLook.xy - at.xy + 1e-5);
  c += CANDLE * (0.70 * exp(-a / 0.022) + 0.21 * exp(-a / 0.060) * smoothstep(0.23, 0.04, a)) * (0.85 + 0.3 * noise(vec3(u * 5.0, a * 40.0)));
  // a few far stars
  vec2 e = vec2(atan(v.x, -v.z), v.y);
  const vec3 S[7] = vec3[7](vec3(-0.176, 0.010, 1.0), vec3(-0.226, -0.062, 0.45), vec3(-0.030, 0.050, 0.5), vec3(0.066, 0.042, 0.7), vec3(0.134, 0.012, 0.45), vec3(0.196, 0.038, 1.0), vec3(0.226, -0.040, 0.6));
  for (int i = ZERO; i < 7; i++) {
    float R = 0.0009 + 0.0007 * S[i].z, d = length(e - S[i].xy);
    c += rgb(255.0, 226.0, 178.0) * S[i].z * (smoothstep(R, R * 0.4, d) + 0.04 * exp(-d * 420.0));
  }
  return c * 0.62;
}
vec3 ambient(vec3 rd) { return mix(vec3(0.020, 0.045, 0.060), vec3(0.018, 0.022, 0.060), smoothstep(-0.4, 0.6, rd.y)); }
