// ---------------------------------------------------------------------------
// lamps.glsl: the first planet. One street of slate setts, a kerb of spent
// matches, and three lamps that were clearly not bought together.
// Needs world.glsl and lantern.glsl, and the uniforms uLit and uPortrait.
// Material ids used: 50 to 66.
// ---------------------------------------------------------------------------

#define M_IRON 50.0     // painted cast iron; 50.5 is the red of the valve
#define M_STEEL 51.0
#define M_BRASS 52.0
#define M_WOOD 53.0
#define M_YARN 54.0     // 54.0 to 54.9, the fraction picks the colour
#define M_ENAMEL 55.0
#define M_SLATE 56.0
#define M_GROUT 57.0
#define M_MOSS 58.0
#define M_MATCH 59.0
#define M_PHOS 60.0     // match heads
#define M_CARD 61.0
#define M_WEED 62.0
#define M_BUTTON 63.0   // tone in the fraction
#define M_TIN 64.0      // painted tin, tone in the fraction
#define M_PUFF 65.0
#define M_BOX 66.0      // the matchbox: 66.0 its sleeve, 66.5 its tray

// ---- frames ---------------------------------------------------------------

// Something that stands: its foot and size, then its own x, y and z. Worked out
// once in sceneInit() and read back by inside() and outside().
void stand(int i, vec3 foot, vec3 up, float turn, float size) {
  up = normalize(up);
  vec3 x = normalize(vec3(1, 0, 0) - up * up.x), f = cross(x, up) * cos(turn) + x * sin(turn);
  SETMARK(i, vec4(foot, size)); SETMARK(i + 1, vec4(cross(up, f), 0));
  SETMARK(i + 2, vec4(up, 0)); SETMARK(i + 3, vec4(f, 0));
}
#define FRAME(i) mat3(MARK(i + 1).xyz, MARK(i + 2).xyz, MARK(i + 3).xyz)
vec3 inside(int i, vec3 p) { return (p - MARK(i).xyz) * FRAME(i) / MARK(i).w; }
vec3 outside(int i, vec3 q) { return MARK(i).xyz + FRAME(i) * q * MARK(i).w; }

// ---- the planet and its street ----------------------------------------------

const vec3 PL = vec3(1.36, -1.95, -0.25);
const float PLR = 1.95;
// The street comes towards us on the right and tips a little our way.
const float YAW = 0.45, TIP = 0.35;
const vec3 ALONG = vec3(cos(YAW), 0.0, sin(YAW)), ACROSS = vec3(-sin(YAW), 0.0, cos(YAW));
const mat3 STREET = mat3(ALONG, ACROSS * sin(TIP) + vec3(0, cos(TIP), 0), ACROSS * cos(TIP) - vec3(0, sin(TIP), 0));
// It was built in forced perspective: the far end is narrower and so are its stones.
const float TAPER = 0.70, HALF = 0.20;

// A direction on the planet, from angles along and across the street
vec3 onStreet(float along, float across) {
  return STREET * vec3(sin(along) * cos(across), cos(along) * cos(across), sin(across));
}

// Street coordinates: along, across, and how many real units one of them is worth here
vec3 street(vec3 dir) {
  vec3 q = dir * STREET;
  float e = exp(-TAPER * atan(q.x, q.y)), m = TAPER * atanh(clamp(q.z, -0.97, 0.97));
  return vec3(-e * cos(m) / TAPER, e * sin(m) / TAPER, PLR * sqrt(1.0 - min(q.z * q.z, 0.94)) / e);
}

// There is a coat button where the manhole should be.
const vec2 HOLE = vec2(-1.170, 0.020);      // in street coordinates

vec4 gBit;      // which stone or match we are on
float gLong;    // how far along it, -1 to 1

float setts(vec3 w, float y) {
  const vec2 P = vec2(0.054, 0.0585);
  float d = 1e3, m = w.z;
  w.x += 0.55 * w.y * w.y;                 // the rows sag a little
  float i0 = floor(w.x / P.x - 0.5);
  for (int a = ZERO; a < 2; a++) {
    float i = i0 + float(a), row = cellRnd(vec3(i, 3.0, 60.0)).x;
    float j0 = floor(w.y / P.y + row - 0.5);
    for (int b = 0; b < 2; b++) {
      float j = j0 + float(b);
      vec4 h = cellRnd(vec3(i, j, 61.0));
      vec2 c = (vec2(i, j - row) + 0.5 + (h.xy - 0.5) * 0.18) * P;
      float wide = min((0.40 + 0.07 * h.x) * P.y, HALF - 0.002 - abs(c.y));      // cut to fit along the kerb
      if (wide < 0.007 || length(c - HOLE) * m < 0.165) continue;
      vec3 q = vec3(w.x - c.x, 0.0, w.y - c.y) * m;
      q.y = y - (0.004 + 0.007 * h.z) * m - dot(q.xz, vec2(h.w, h.y) - 0.5) * 0.26;
      float s = sdRoundBox(rotY(q, (h.w - 0.5) * 0.3), vec3((0.40 + 0.06 * h.w) * P.x, 0.014, wide) * m, min(0.0125, wide * 0.6) * m);
      if (s < d) { d = s; gBit = h; }
    }
  }
  return d;
}

// Every match here was struck trying to light one of the lamps.
vec2 kerb(vec3 w, float y, vec2 r) {
  const float P = 0.172;
  float side = w.y < 0.0 ? 7.0 : 9.0, i0 = floor(w.x / P - 0.5), m = w.z;
  for (int a = ZERO; a < 2; a++) {
    float i = i0 + float(a);
    vec4 h = cellRnd(vec3(i, side, 62.0));
    vec3 q = vec3((w.x - (i + 0.5) * P) * m, y - 0.0085 * m, (abs(w.y) - HALF - 0.010) * m);
    q = rotZ(rotY(q, (h.x - 0.5) * 0.09), (h.y - 0.5) * 0.05);
    if (h.z > 0.5) q.x = -q.x;
    // the burnt end shrinks and curls
    float L = P * 0.470 * m, t = q.x / L, T = min(m, 2.15), burnt = h.w < 0.55 ? smoothstep(0.40, 1.0, t) : 0.0;
    q.yz -= vec2(0.010, (h.y - 0.5) * 0.020) * burnt * burnt * T;
    float d = sdBox(q, vec3(L, vec2(0.0072 * T) * (1.0 - 0.35 * burnt))) - 0.0015;
    float k = sdEllipsoid(q - vec3(L - 0.004 * T, 0, 0), vec3(0.0185, 0.0128, 0.0128) * T * (1.0 - 0.18 * burnt)) - (noise(q * 60.0) - 0.5) * 0.006 * burnt;
    if (d * 0.9 < r.x) { r = vec2(d * 0.9, M_MATCH); gBit = h; gLong = t; }
    if (k * 0.9 < r.x) { r = vec2(k * 0.9, M_PHOS); gBit = h; }
  }
  return r;
}

vec2 planet(vec3 p, vec2 r) {
  vec3 q = p - PL;
  float l = length(q), y = l - PLR;
  if (y - 0.09 > r.x) return r;
  if (y > 0.18) return vec2(y - 0.09, M_MOSS);
  vec3 dir = q / l, w = street(dir);
  float edge = (abs(w.y) - HALF) * w.z;        // how far outside the kerb
  float damp = fbm(dir * 7.0 + 2.0, 3), lump = noise(p * 24.0) - 0.5;
  float d, id = M_GROUT;
  if (edge < 0.03) {
    d = y + 0.006 - 0.016 * smoothstep(0.46, 0.66, damp) - lump * 0.006;
    if (damp > 0.52) id = M_MOSS;
    float s = setts(w, y);
    s -= (noise(p * 30.0) - 0.5) * 0.006;
    if (s < d) { d = s; id = M_SLATE; }
  } else {
    vec3 s = patches(dir, 8.5);
    float up = 0.016 + 0.018 * fract(s.y * 7.7), rim = s.x * PLR;
    d = y - 0.004 - 0.052 * smoothstep(0.44, 0.74, damp) * smoothstep(0.03, 0.12, edge) - lump * 0.016;
    id = M_MOSS;
    float slab = y - up * smoothstep(0.006, 0.040, rim) + (noise(p * 14.0) - 0.5) * 0.010;
    if (slab < d) { d = slab; id = M_SLATE; gBit = vec4(s.y, fract(s.y * 17.0), fract(s.y * 31.0), fract(s.y * 53.0)); }
  }
  if (d * 0.72 < r.x) r = vec2(d * 0.72, id);
  if (abs(edge) < 0.16) r = kerb(w, y, r);
  vec3 b = vec3(w.xy - HOLE, 0.0) * w.z;
  if (length(b.xy) < 0.30) {
    float R = length(b.xy);
    vec2 h = abs(rot(0.5) * b.xy) - 0.030;
    d = sdRoundCylinder(vec3(b.x, y - 0.012, b.y), 0.138, 0.020, 0.008);
    d = smax(d, -max(R - 0.098, 0.020 - y), 0.010);          // dished in the middle
    d = max(d, 0.0165 - length(h));
    if (d * 0.9 < r.x) r = vec2(d * 0.9, M_BUTTON + 0.4);
    // sewn on, like any other button
    h = rot(0.5 + PI * 0.25) * b.xy;
    d = max(min(sdBox2(h, vec2(0.0425, 0.0055)), sdBox2(h, vec2(0.0055, 0.0425))), abs(y - 0.026) - 0.005) * 0.8;
    if (d < r.x) r = vec2(d, W_STITCH);
  }
  return r;
}

// ---- hardware ------------------------------------------------------------------

float hexagon(vec2 p, float r) {
  const vec3 k = vec3(-0.866025, 0.5, 0.57735);
  p = abs(p);
  p -= 2.0 * min(dot(k.xy, p), 0.0) * k.xy;
  p -= vec2(clamp(p.x, -k.z * r, k.z * r), r);
  return length(p) * sign(p.y);
}

// A nut with its corners taken off, lying flat; r across the flats, h half its height
float nut(vec3 p, float r, float h) {
  return max(extrude(hexagon(p.xz, r), p.y, h), (length(p.xz) - r * 1.10 - (h - abs(p.y)) * 1.7) * 0.5);
}

// Fold a ring of n things on to one of them, x pointing outwards. Leaves its number in gNth.
float gNth;
vec2 ringOf(vec2 p, float n) {
  gNth = floor(atan(p.y, p.x) / (TAU / n) + 0.5);
  return rot(gNth * TAU / n) * p;
}

// A cotton reel standing at the origin: wooden ends, wound with thread
vec2 reel(vec3 p, float R, float h, float tone) {
  p.y -= h * 0.5;
  float ay = abs(p.y), l = length(p.xz);
  float end = sdRoundCylinder(vec3(p.x, ay - h * 0.435, p.z), R, h * 0.065, 0.006);
  end = smin(end, sdFrustum(vec3(p.x, ay - h * 0.33, p.z), h * 0.05, R * 0.70, R * 0.97), 0.006);
  vec2 r = vec2(end, M_WOOD);
  float a = atan(p.z, p.x);
  float wind = l - R * 0.80 - 0.0028 * cos(p.y * TAU / 0.0115 + a) - 0.004 * noise(vec3(p.y * 26.0, a, tone * 40.0));
  wind = max(wind, ay - h * 0.37) * 0.8;
  if (wind < r.x) r = vec2(wind, M_YARN + tone);
  return r;
}

vec3 gLabel;     // where we are on the last label we came past
#define READER (uPortrait > 0.5 ? 0.75 : 0.0)      // labels turn towards whoever is reading

// A luggage tag, hanging from the origin by a loop of string and facing z
vec2 tag(vec3 p, vec2 r) {
  if (length(p + vec3(0, 0.08, 0)) - 0.15 > r.x) return r;
  float s = sdBezier(p, vec3(0), vec3(0.018, -0.030, 0.004), vec3(0, -0.058, 0), 0.0022, 0.0022);
  s = min(s, sdBezier(p, vec3(0), vec3(-0.018, -0.030, 0.006), vec3(0, -0.058, 0), 0.0022, 0.0022));
  if (s < r.x) r = vec2(s, M_CARD + 0.5);
  p.y += 0.090;
  p.z += 0.9 * p.x * p.x;                          // it has been damp
  float d = sdBox2(p.xy, vec2(0.112, 0.043));
  d = max(d, (abs(p.x) + abs(p.y) - 0.135) * 0.707);
  d = max(d, 0.0065 - length(p.xy - vec2(0, 0.032)));
  d = extrude(d, p.z, 0.0028) * 0.9;
  return d < r.x ? vec2(d, M_CARD) : r;
}

float gUp, gFlame;    // how far up a flame we are, 0 to 1
float flame(vec3 p, float h, float k) {
  p.x -= 0.12 * h * sin(float(uFrame) * TAU / 6.0 + k * 2.4) * smoothstep(0.1, 1.0, p.y / h);
  float y = p.y / h + 0.32;
  gUp = sat(y);
  float d = length(p.xz) - 0.34 * h * sqrt(sat(y)) * (1.0 - smoothstep(0.25, 1.0, y));
  return max(d * 0.65, max(-0.32 * h - p.y, p.y - 0.68 * h));
}

// Average contents 40. The other thirty-nine are the kerb.
// Lies on its back at the origin, x along its length, the tray pulled out to the right.
vec2 matchbox(vec3 p, vec2 r) {
  float b = sdBox(p - vec3(0.06, 0.03, 0), vec3(0.24, 0.05, 0.11));
  if (b > r.x) return r;
  if (b > 0.12) return vec2(b, M_BOX);
  p.y -= 0.036;
  vec3 h = vec3(0.150, 0.033, 0.094);
  p.y += 0.006 * smoothstep(0.06, 0.0, length(p.xz - vec2(-0.05, 0.03)));      // somebody has sat on it
  float d = max(abs(sdBox(p, h)) - 0.0035, abs(p.x) - h.x);
  vec2 o = vec2(d, M_BOX);
  vec3 q = p - vec3(0.105, -0.002, 0);
  d = max(sdBox(q, vec3(0.146, 0.027, 0.086)), -sdBox(q - vec3(0, 0.006, 0), vec3(0.141, 0.030, 0.081)));
  if (d < o.x) o = vec2(d, M_BOX + 0.5);
  // the last one
  q = rotY(q - vec3(0.045, -0.013, 0.012), 0.24);
  d = sdBox(q, vec3(0.074, 0.0050, 0.0050)) - 0.001;
  if (d < o.x) o = vec2(d, M_WOOD);
  d = sdEllipsoid(q - vec3(0.078, 0, 0), vec3(0.0135, 0.0095, 0.0095));
  if (d < o.x) o = vec2(d, M_BUTTON + 0.2);
  o.x *= 0.9;
  return o.x < r.x ? o : r;
}

// A tuft of grass that has found a crack
vec2 tuft(vec3 p, float seed, vec2 r) {
  float b = length(p - vec3(0, 0.06, 0)) - 0.13, d = 1e3;
  if (b > r.x) return r;
  if (b > 0.10) return vec2(b, W_GRASS);
  for (int i = ZERO; i < 6; i++) {
    vec4 h = cellRnd(vec3(float(i), seed, 72.0));
    float a = (float(i) + h.x) * TAU / 6.0, l = 0.075 + 0.085 * h.y;
    vec3 e = vec3(cos(a), 0.0, sin(a));
    d = min(d, sdBezier(p, e * 0.012 - vec3(0, 0.03, 0), e * 0.022 + vec3(0, l * 0.7, 0), e * l * (0.35 + 0.5 * h.z) + vec3(0, l, 0), 0.0065, 0.0010));
  }
  return d < r.x ? vec2(d, W_GRASS) : r;
}

// ---- one: implementation ----------------------------------------------------------
// A ship's light on a water pipe. Bolted down, mended once, and left open for good.

const vec3 MENDED = vec3(0.0, 0.82, 0.0);
vec3 upper(vec3 p) { return rotZ(p - MENDED, 0.075) + MENDED; }
const vec3 ONE_FLAME = vec3(0.0, 1.345, 0.0);
const vec3 VALVE = vec3(0.0, 0.60, 0.0);
const mat3 VALVE_IN = mat3(0.693, 0.0, 0.721, 0.036, 0.9987, -0.035, -0.720, 0.050, 0.692);   // z points out of the pipe

vec2 lampOne(vec3 p, vec2 r) {
  float b = sdCapsule(p, vec3(0, 0.08, 0), vec3(-0.05, 1.55, 0), 0.28);
  if (b > r.x) return r;
  if (b > 0.12) return vec2(b, M_IRON);
  float l = length(p.xz), d;
  vec2 o = vec2(1e3, M_IRON);

  if (p.y < 0.52) {
    // a cement foot, because the planet is round and the lamp would not have it
    d = sdRoundCylinder(p - vec3(0, -0.130, 0), 0.225 + 0.012 * sin(atan(p.z, p.x) * 3.0), 0.135, 0.022) - (noise(p * 14.0) - 0.5) * 0.022 - (noise(p * 60.0) - 0.5) * 0.006;
    if (d * 0.8 < o.x) o = vec2(d * 0.8, M_GROUT + 0.4);
    // a machine nut for a foot, a flange, six bolts
    d = nut(p - vec3(0, 0.045, 0), 0.150, 0.050);
    if (d < o.x) o = vec2(d, M_STEEL);
    vec3 q = p; q.xz = ringOf(p.xz, 6.0);
    d = nut(q - vec3(0.098, 0.132, 0), 0.0165, 0.012);
    if (d < o.x) o = vec2(d, M_STEEL);
    d = sdRoundCylinder(p - vec3(0, 0.108, 0), 0.128, 0.014, 0.005);
    d = smin(d, sdFrustum(p - vec3(0, 0.215, 0), 0.10, 0.092, 0.052), 0.030);
    d = min(d, sdTorus(p - vec3(0, 0.318, 0), 0.058, 0.0125));
    d = min(d, sdTorus(p - vec3(0, 0.348, 0), 0.052, 0.0080));
    if (d < o.x) o = vec2(d, M_IRON);
  } else o.x = min(o.x, p.y - 0.38);

  // the pipe, fluted like something in a park
  float a = atan(p.z, p.x);
  d = max(l - 0.0470 - 0.0032 * cos(a * 9.0), max(0.30 - p.y, p.y - 0.80)) * 0.9;
  // where it broke, and the union that holds it
  vec3 u = upper(p);
  d = min(d, nut(p - vec3(0, 0.790, 0), 0.062, 0.026));
  d = min(d, nut(rotY(u, 0.4) - vec3(0, 0.852, 0), 0.056, 0.022));
  d = min(d, sdRoundCylinder(p - vec3(0, 0.825, 0), 0.052, 0.018, 0.004));
  d = min(d, sdCylinder(u - vec3(0, 1.00, 0), 0.0385, 0.17));
  if (d < o.x) o = vec2(d, M_IRON);

  // the valve
  vec3 v = (p - VALVE) * VALVE_IN;
  if (length(v - vec3(0, 0, 0.10)) - 0.17 < o.x) {
    d = sdCapsule(v, vec3(0), vec3(0, 0, 0.175), 0.0125);
    d = min(d, nut(v.xzy - vec3(0, 0.074, 0), 0.0255, 0.016));
    d = min(d, sdRoundCylinder(v.xzy - vec3(0, 0.052, 0), 0.034, 0.010, 0.004));
    if (d < o.x) o = vec2(d, M_BRASS);
    vec3 w = v - vec3(0, 0, 0.160);
    float R = length(w.xy);
    d = length(vec2(R - 0.108 - 0.003 * cos(atan(w.y, w.x) * 10.0), w.z)) - 0.0125;
    w.xy = ringOf(rot(0.4) * w.xy, 5.0);
    d = smin(d, sdCapsule(w, vec3(0.01, 0, -0.012), vec3(0.106, 0, 0), 0.0078), 0.010);
    d = smin(d, sdRoundCylinder((w + vec3(0, 0, 0.010)).xzy, 0.024, 0.011, 0.004), 0.008);
    if (d < o.x) o = vec2(d, M_IRON + 0.5);
  }

  // somebody has tied a label to it
  d = sdTorus(rotX(p - vec3(0, 0.745, 0.006), 0.16), 0.0535, 0.0030);
  if (d < o.x) o = vec2(d, M_CARD + 0.5);
  gLabel = rotZ(rotY(rotX(p - vec3(0.112, 0.742, 0.060), 0.16), -0.22 - READER), 0.09);
  o = tag(gLabel, o);
  d = sdCapsule(p, vec3(0.050, 0.742, 0.020), vec3(0.112, 0.742, 0.060), 0.0024);
  if (d < o.x) o = vec2(d, M_CARD + 0.5);

  // the head: a cup, a guard, a hat
  if (u.y > 1.02) {
    d = sdFrustum(u - vec3(0, 1.185, 0), 0.040, 0.040, 0.098) - 0.004;
    d = smin(d, sdTorus(u - vec3(0, 1.140, 0), 0.043, 0.010), 0.008);
    d = min(d, sdRoundCylinder(u - vec3(0, 1.238, 0), 0.128, 0.013, 0.005));
    vec3 q = u; q.xz = ringOf(u.xz, 6.0);
    float cage = sdCapsule(q, vec3(0.116, 1.24, 0), vec3(0.116, 1.50, 0), 0.0085);
    cage = min(cage, sdTorus(u - vec3(0, 1.325, 0), 0.119, 0.0072));
    cage = min(cage, sdTorus(u - vec3(0, 1.415, 0), 0.119, 0.0072));
    d = min(d, cage);
    float hat = sdFrustum(u - vec3(0, 1.550, 0), 0.045, 0.158, 0.060) - 0.004;
    hat = smin(hat, sdRoundCylinder(u - vec3(0, 1.502, 0), 0.176, 0.010, 0.005), 0.012);
    hat = min(hat, sdRoundCylinder(u - vec3(0, 1.615, 0), 0.050, 0.030, 0.004));
    hat = min(hat, sdFrustum(u - vec3(0, 1.652, 0), 0.018, 0.078, 0.026) - 0.004);
    d = min(d, hat);
    if (d < o.x) o = vec2(d, M_IRON);
    q.xz = ringOf(rot(0.52) * u.xz, 6.0);
    d = min(nut(q - vec3(0.112, 1.257, 0), 0.0125, 0.008), sdSphere(q - vec3(0.150, 1.514, 0), 0.0095));
    d = min(d, smin(sdSphere(u - vec3(0, 1.704, 0), 0.026), nut(u - vec3(0, 1.684, 0), 0.026, 0.012), 0.006));
    d = min(d, sdRoundCylinder(u - vec3(0, 1.262, 0), 0.034, 0.018, 0.004));
    if (d < o.x) o = vec2(d, M_BRASS);
    d = sdRoundBox(u - vec3(0, 1.292, 0), vec3(0.016, 0.018, 0.004), 0.002);
    if (d < o.x) o = vec2(d, L_WICK);
    if (gShadow < 0.5) {
      float g = max(abs(length(u.xz) - 0.080 - 0.014 * cos((u.y - 1.365) * 9.0)) - 0.0012, abs(u.y - 1.370) - 0.128) * 0.9;
      if (g < o.x) o = vec2(g, L_GLASS);
      if (uLit > 0.0) {
        float f = flame(u - ONE_FLAME, 0.125, 1.0);
        if (f < o.x) { o = vec2(f, L_FLAME); gFlame = gUp; }
      }
    }
  } else o.x = min(o.x, max(1.10 - u.y, 0.02));
  return o.x < r.x ? o : r;
}

// ---- two: research -------------------------------------------------------------------
// Thin, stooped and interested. It has found a dandelion.

const vec3 TWO_HEAD = vec3(-0.455, 1.440, 0.06), TWO_BULB = vec3(-0.462, 1.306, 0.066);
const vec3 LENS = vec3(-0.470, 0.500, 0.200);        // it faces us, so that we can look too
const vec3 WEED = vec3(-0.470, 0.0, 0.040), NOTE = vec3(-0.290, 0.0, 0.150);

// Two strands of wire, twisted
float twisted(vec3 p, vec3 a, vec3 b, vec3 c, float r) {
  float d = sdBezier(p, a, b, c, r, r);
  if (d > 0.03) return d - 0.004;
  vec3 dir = normalize(mix(b - a, c - b, gH)), s = normalize(cross(dir, vec3(0, 0, 1)));
  float ang = atan(gOff.z, dot(gOff, s)), along = gH * length(c - a);
  return (d - 0.0042 * cos(2.0 * ang + along * 95.0)) * 0.85;
}

// A wing nut, its axis along z
float wingnut(vec3 p, float s) {
  p /= s;
  float d = sdRoundCylinder(p.xzy, 0.018, 0.013, 0.003);
  vec3 q = vec3(abs(p.x) - 0.034, p.y, p.z - 0.012);
  return min(d, smin(d, sdEllipsoid(rotY(q, -0.35), vec3(0.021, 0.015, 0.006)), 0.012)) * s * 0.85;
}

float disc(vec3 p, vec3 up, float R, float h) {
  float y = dot(p, up);
  vec2 w = vec2(length(p - up * y) - R, abs(y) - h);
  return min(max(w.x, w.y), 0.0) + length(max(w, 0.0));
}

// A specimen label on a pin
vec2 note(vec3 p, vec2 r) {
  if (length(p - vec3(0, 0.10, 0)) - 0.16 > r.x) return r;
  vec2 o = pin(p, 0.205, 0.0165, 0.35);
  p.y -= 0.135; p.z += 0.012 * sin(p.x * 22.0) - 0.006;
  float d = extrude(sdBox2(p.xy, vec2(0.074, 0.036)), p.z, 0.0022) * 0.9;
  if (d < o.x) o = vec2(d, M_CARD + 0.2);
  return o.x < r.x ? o : r;
}

// low is where the ground is under the dandelion, and under its label
vec2 lampTwo(vec3 p, vec2 low, vec2 r) {
  float b = sdBox(p - vec3(-0.22, 0.92, 0.08), vec3(0.44, 0.96, 0.20));
  if (b > r.x) return r;
  if (b > 0.12) return vec2(b, M_BRASS);
  vec2 o = reel(rotY(p + vec3(0, 0.012, 0), 0.8), 0.118, 0.185, 0.62);
  float d = sdRoundCylinder(p - vec3(0, 0.180, 0), 0.032, 0.014, 0.004);
  if (d < o.x) o = vec2(d, M_BRASS);

  // the stoop
  d = twisted(p, vec3(0, 0.12, 0), vec3(0.150, 0.80, -0.01), vec3(0.070, 1.32, 0), 0.0150);
  d = min(d, twisted(p, vec3(0.070, 1.32, 0), vec3(-0.022, 1.915, 0.02), vec3(-0.300, 1.745, 0.04), 0.0145));
  d = min(d, sdBezier(p, vec3(-0.300, 1.745, 0.04), vec3(-0.448, 1.655, 0.055), TWO_HEAD + vec3(0, 0.07, 0), 0.0150, 0.0110));

  // the arm with the lens: a clamp, two joints, a counterweight
  vec3 J0 = vec3(0.105, 0.700, 0.034), J1 = vec3(-0.130, 0.885, 0.100), J2 = LENS + vec3(0.112, 0.082, 0.0);
  d = min(d, sdCapsule(p, J0 + (J0 - J1) * 0.24, J1, 0.0078));
  d = min(d, sdCapsule(p, J1 + vec3(0, 0, 0.012), J2, 0.0072));
  vec3 q = p - LENS;
  float l = length(q.xy);
  d = min(d, length(vec2(l - 0.138, q.z)) - 0.0110);
  d = min(d, min(wingnut(p - J0 - vec3(0, 0, 0.026), 1.0), wingnut(rotZ(p - J1 - vec3(0, 0, 0.026), 0.9), 0.85)));
  if (d < o.x) o = vec2(d, M_BRASS);
  // the counterweight is a coat button
  q = p - J0 - (J0 - J1) * 0.24;
  d = sdRoundCylinder(q.xzy, 0.052, 0.010, 0.005);
  d = max(d, 0.0085 - length(abs(q.xy) - 0.0135));
  d = max(d, -(max(length(q.xy) - 0.038, 0.004 - q.z)));
  if (d < o.x) o = vec2(d, M_BUTTON + 0.3);

  // a thimble for a head
  q = rotZ(p - TWO_HEAD, -0.10);
  if (length(q) - 0.18 < o.x) {
    float R = length(q.xz), y = q.y;
    float prof = mix(0.103, 0.070, sat((y + 0.105) / 0.19));
    float cup = max(abs(sdFrustum(q, 0.095, 0.101, 0.068) - 0.012) - 0.0065, -y - 0.095);
    // dimples, in rows
    vec2 k = vec2(atan(q.z, q.x) * 3.82, (y + 0.02) / 0.0225);
    k.x += 0.5 * mod(floor(k.y), 2.0);
    float dent = smoothstep(0.42, 0.10, length(fract(k) - 0.5)) * smoothstep(-0.075, -0.050, y) * smoothstep(prof - 0.02, prof, R);
    cup = min(cup + dent * 0.0042, sdTorus(q + vec3(0, 0.097, 0), 0.108, 0.0080)) * 0.85;
    if (cup < o.x) o = vec2(cup, M_BRASS);
    d = sdRoundCylinder(q + vec3(0, 0.060, 0), 0.028, 0.030, 0.004);
    if (d < o.x) o = vec2(d, M_STEEL);
  }
  if (gShadow < 0.5) {
    d = length(p - TWO_BULB) - 0.046;
    if (d < o.x) o = vec2(d, uLit > 1.0 ? L_FLAME : L_GLASS);
  }

  // what it is reading, and what it sees: the lens holds a second, larger dandelion
  q = p - WEED - vec3(0, low.x, 0);
  d = sdBezier(q, vec3(0, -0.02, 0), vec3(0.050, 0.22, 0), vec3(0.0, 0.455 - low.x, 0.01), 0.0085, 0.0052);
  for (int i = ZERO; i < 5; i++) {
    float a = float(i) * 1.32 + 0.4;
    vec3 e = vec3(cos(a), 0.0, sin(a)), k = q - e * 0.060 - vec3(0, 0.030, 0);
    k = vec3(dot(k, e), k.y + 0.4 * sq(dot(k, e)) / 0.05 - 0.01, dot(k, vec3(-e.z, 0, e.x)));
    float t = k.x / 0.066;
    d = min(d, max(abs(k.y) - 0.0035, abs(k.z) - 0.021 * (1.0 - t * t) * (0.72 + 0.28 * cos(k.x * 240.0))) * 0.7);
  }
  q = p - LENS;
  d = min(d, max(sdCapsule(q, vec3(0.012, -0.16, -0.045), vec3(0.0, 0.0, -0.050), 0.0110), l - 0.128));
  if (d < o.x) o = vec2(d, M_WEED);
  if (l < 0.16) {
    // a clock of seeds, two rounds of them, on a small brown head
    d = sdSphere(q + vec3(0, 0, 0.045), 0.0175);
    if (d < o.x) o = vec2(d, M_WOOD);
    for (int i = ZERO; i < 2; i++) {
      float f = float(i);
      vec3 k = q; k.xy = ringOf(rot(f * 0.2) * q.xy, 17.0 - 6.0 * f);
      vec4 h = cellRnd(vec3(gNth + 40.0, f, 71.0));
      vec3 e = vec3((0.098 - 0.044 * f) * (0.90 + 0.18 * h.x), (h.y - 0.5) * 0.008, -0.040 + 0.030 * f), g = normalize(e + vec3(0, 0, 0.045));
      d = sdCapsule(k, vec3(0.010, 0, -0.040), e, 0.0012);
      if (d < o.x) o = vec2(d, M_CARD + 0.5);
      // each with its own small umbrella
      k -= e;
      float h1 = dot(k, g), r1 = length(k - g * h1);
      d = max(abs(h1 - r1 * 0.45) - 0.0022, r1 - 0.0135 + 0.003 * f) * 0.8;
      if (d < o.x) o = vec2(d, M_PUFF);
    }
  }
  gLabel = rotY(rotZ(p - NOTE - vec3(0, low.y, 0), -0.07), -0.15 - 0.5 * READER);
  o = note(gLabel, o);
  if (gShadow < 0.5) {
    d = max(abs(q.z - 0.010 + 0.9 * l * l) - 0.0010, l - 0.132) * 0.9;
    if (d < o.x) o = vec2(d, L_GLASS);
  }
  return o.x < r.x ? o : r;
}

// ---- three: education -------------------------------------------------------------------
// Low and wide. Two people have already taken one home.

const vec3 THREE_FLAME = vec3(0.0, 0.900, 0.0);
const float HOOKS = 7.0;
const vec2 ASKEW = vec2(-0.05, 0.26);      // how its hat sits

// One of the little ones, hanging from the origin
vec2 little(vec3 p, float tone, float lit) {
  float l = length(p.xz);
  vec2 o = vec2(sdRoundCylinder(p + vec3(0, 0.150, 0), 0.0370, 0.0110, 0.003), M_TIN + tone);
  float d = sdFrustum(p + vec3(0, 0.068, 0), 0.0100, 0.0390, 0.0140) - 0.002;
  d = min(d, sdRoundCylinder(p + vec3(0, 0.054, 0), 0.0110, 0.0080, 0.002));
  if (d < o.x) o = vec2(d, M_TIN + tone);
  vec3 q = p; q.xz = ringOf(p.xz, 3.0);
  d = sdCapsule(q, vec3(0.0325, -0.076, 0), vec3(0.0325, -0.142, 0), 0.0022);
  q = p + vec3(0, 0.040, 0);
  d = min(d, max(length(vec2(length(q.xy * vec2(1.0, 0.86)) - 0.034, q.z)) - 0.0024, -q.y - 0.024));
  if (d < o.x) o = vec2(d, M_BRASS);
  if (gShadow < 0.5) {
    d = max(abs(l - 0.0275) - 0.0010, abs(p.y + 0.110) - 0.032) * 0.9;
    if (d < o.x) o = vec2(d, L_GLASS);
    if (lit > 0.0) { d = flame(p + vec3(0, 0.116, 0), 0.040, tone * 9.0); if (d < o.x) { o = vec2(d, L_FLAME); gFlame = gUp; } }
  }
  return o;
}

vec3 rulerAt(vec3 p) { return rotZ(rotX(rotY(p - vec3(-0.06, 0.0, 0.335), 0.10) - vec3(0, 0.268, -0.062), -0.14), 0.040); }

vec2 lampThree(vec3 p, vec2 r) {
  float b = sdCylinder(p - vec3(0, 0.64, 0), 0.52, 0.68);
  if (b > r.x) return r;
  if (b > 0.12) return vec2(b, M_ENAMEL);
  float d, l = length(p.xz);
  vec2 o = vec2(1e3, M_WOOD), k;

  // three reels, each from a different sewing box
  if (l - 0.15 < o.x && p.y < 0.75) {
    k = reel(p + vec3(0, 0.012, 0), 0.142, 0.200, 0.10); if (k.x < o.x) o = k;
    k = reel(rotY(p - vec3(0.010, 0.186, 0.004), 1.0), 0.118, 0.165, 0.35); if (k.x < o.x) o = k;
    k = reel(rotZ(p - vec3(-0.004, 0.350, 0.0), 0.04), 0.100, 0.150, 0.85); if (k.x < o.x) o = k;
  } else o.x = min(o.x, max(l - 0.15, p.y - 0.52));

  // rod, burner, and the wires that carry the shade
  d = sdCapsule(p, vec3(0, 0.48, 0), vec3(0, 0.80, 0), 0.0135);
  d = min(d, sdSphere(p - vec3(0, 0.525, 0), 0.032));
  d = min(d, sdRoundCylinder(p - vec3(0, 0.812, 0), 0.052, 0.016, 0.006));
  d = min(d, sdRoundCylinder(p - vec3(0, 0.842, 0), 0.026, 0.018, 0.004));
  vec3 q = p; q.xz = ringOf(rot(0.5) * p.xz, 3.0);
  d = min(d, sdBezier(q, vec3(0.045, 0.810, 0), vec3(0.150, 0.930, 0), vec3(0.030, 1.150, 0), 0.0062, 0.0055));
  if (d < o.x) o = vec2(d, M_BRASS);
  if (gShadow < 0.5) {
    d = max(abs(length((p - vec3(0, 0.905, 0)) * vec3(1.0, 0.9, 1.0)) - 0.078) - 0.0012, abs(p.y - 0.920) - 0.068) * 0.9;
    if (d < o.x) o = vec2(d, L_GLASS);
    if (uLit > 2.0) { d = flame(p - THREE_FLAME, 0.100, 3.0); if (d < o.x) { o = vec2(d, L_FLAME); gFlame = gUp; } }
  }

  // a wide enamel shade, knocked about at the edge
  float turn = atan(p.z, p.x), rim = 0.430 + 0.006 * sin(turn * 3.0 + 1.0);
  vec3 c = p - vec3(0, 1.005 + ASKEW.x * p.x + ASKEW.y * p.z + 0.012 * sin(turn * 2.0) * l, 0);
  float y = c.y - 0.120 * (1.0 - pow(sat(l / rim), 2.1)) - 0.040 * smoothstep(0.10, 0.02, l);
  d = max(abs(y) * 0.80 - 0.0065, l - rim);
  d = min(d, sdTorus(c + vec3(0, 0.003, 0), rim, 0.0110)) * 0.9;
  if (d < o.x) o = vec2(d, M_ENAMEL);
  d = smin(sdSphere(c - vec3(0, 0.205, 0), 0.030), sdRoundCylinder(c - vec3(0, 0.168, 0), 0.038, 0.010, 0.004), 0.01);
  if (d < o.x) o = vec2(d, M_BUTTON + 0.1);

  // seven hooks: one holds the label, two are empty, the rest have a lantern each
  if (p.y < 1.20) {
    q = p; q.xz = ringOf(rot(0.30) * p.xz, HOOKS); q.x -= rim - 0.030;
    float n = mod(gNth + HOOKS, HOOKS);
    vec4 h = cellRnd(vec3(n, 4.0, 70.0));
    float a = gNth * TAU / HOOKS + 0.30, top = 1.0 + rim * dot(ASKEW, vec2(cos(a), sin(a)));
    float drop = top - 0.045 - 0.045 * h.x;
    d = sdCapsule(q, vec3(0, top, 0), vec3(0, drop + 0.012, 0), 0.0034);
    d = min(d, max(length(vec2(length(q.xy - vec2(0.008, drop + 0.010)) - 0.0095, q.z)) - 0.0034, q.y - drop - 0.012));
    if (d < o.x) o = vec2(d, M_BRASS);
    if (n == 1.0) { gLabel = rotY(rotY(q - vec3(0.008, drop + 0.002, 0), -a), 0.16); o = tag(gLabel, o); }
    else if (n != 2.0 && n != 5.0) {
      float s = 0.88 + 0.34 * h.y;
      k = little(rotY(rotZ((q - vec3(0.008, drop + 0.002, 0)) / s, (h.z - 0.5) * 0.14), h.w * 6.0), h.w * 0.9, step(2.5, uLit));
      k.x *= s * 0.95;
      if (k.x < o.x) o = k;
    }
  } else o.x = min(o.x, p.y - 1.12);

  // the bench: a lolly stick on two reels, and a school ruler to lean on
  q = rotY(p - vec3(-0.06, 0.0, 0.335), 0.10);
  if (sdBox(q - vec3(0, 0.16, -0.02), vec3(0.32, 0.17, 0.10)) < o.x) {
    vec3 k3 = rotZ(q - vec3(0, 0.160, 0.010), 0.030);
    k3.x = abs(k3.x) - min(abs(k3.x), 0.235);
    d = sdRoundCylinder(k3, 0.056, 0.0085, 0.003);
    if (d < o.x) o = vec2(d, M_WOOD);
    d = sdRoundBox(rulerAt(p), vec3(0.262, 0.036, 0.0055), 0.002);
    if (d < o.x) o = vec2(d, M_WOOD + 0.4);
    k3 = q; k3.x = abs(k3.x + 0.005) - 0.190;
    d = sdBezier(k3, vec3(0, 0.150, -0.030), vec3(0, 0.185, -0.062), vec3(0, 0.305, -0.078), 0.0065, 0.0055);
    if (d < o.x) o = vec2(d, M_BRASS);
    k = reel(q - vec3(-0.195, -0.015, 0.005), 0.046, 0.168, 0.62); if (k.x < o.x) o = k;
    k = reel(q - vec3(0.195, -0.015, 0.008), 0.050, 0.170, 0.20); if (k.x < o.x) o = k;
  }
  return o.x < r.x ? o : r;
}

// ---- their surfaces -----------------------------------------------------------------------

float lampsFuzz(float id) {
  if (id == M_MOSS) return 0.020;
  if (id == M_PUFF) return 0.005;
  if (id >= M_YARN && id < M_YARN + 0.95) return 0.0035;
  return 0.0;
}

vec3 yarn(float t) {
  if (t < 0.15) return rgb(222.0, 166.0, 66.0);
  if (t < 0.30) return rgb(196.0, 96.0, 62.0);
  if (t < 0.50) return rgb(66.0, 132.0, 126.0);
  if (t < 0.75) return rgb(206.0, 196.0, 168.0);
  return rgb(196.0, 128.0, 122.0);
}

// p is in the frame of whichever lamp it belongs to; q is the place on a label, if it is one
Mat lampsMat(vec3 p, inout vec3 n, float id, vec3 q) {
  vec3 grit = vec3(noise(p * 130.0), noise(p * 130.0 + 7.0), noise(p * 130.0 + 13.0)) - 0.5;
  if (id == M_SLATE) {
    planet(p, vec2(1e3, 0.0));
    vec3 c = gBit.x < 0.40 ? rgb(84.0, 98.0, 118.0) : (gBit.x < 0.68 ? rgb(98.0, 92.0, 116.0) : (gBit.x < 0.88 ? rgb(86.0, 108.0, 104.0) : rgb(136.0, 110.0, 94.0)));
    c *= 0.62 + 0.55 * gBit.y + 0.30 * (noise(p * vec3(38.0, 70.0, 38.0)) - 0.5);
    Mat m = newMat(c);
    m.rough = 0.24 + 0.24 * noise(p * 26.0); m.spec = 0.075;       // it has rained
    n = normalize(n + grit * 0.22);
    return m;
  }
  if (id > M_GROUT + 0.2 && id < M_GROUT + 0.6) {
    Mat m = newMat(rgb(146.0, 142.0, 138.0) * (0.62 + 0.5 * fbm(p * 22.0, 3)));
    m.spec = 0.02; m.rough = 0.8;
    return m;
  }
  if (id == M_GROUT) { Mat m = newMat(rgb(104.0, 98.0, 92.0) * (0.55 + 0.5 * noise(p * 70.0))); m.spec = 0.01; return m; }
  if (id == M_MOSS) { Mat m = newMat(mix(rgb(58.0, 82.0, 46.0), rgb(118.0, 126.0, 62.0), noise(p * 13.0) * 0.7 + 0.3 * noise(p * 60.0))); m.spec = 0.0; return m; }
  if (id == M_MATCH || id == M_PHOS) {
    planet(p, vec2(1e3, 0.0));
    float spent = step(gBit.w, 0.55);
    Mat m;
    if (id == M_PHOS) { m = newMat(mix(rgb(182.0, 62.0, 44.0), rgb(74.0, 66.0, 68.0) * (0.6 + 0.8 * noise(p * 70.0)), spent)); m.rough = 0.8; return m; }
    vec3 c = rgb(232.0, 202.0, 152.0) * (0.74 + 0.4 * noise(p * vec3(50.0, 150.0, 150.0)));
    float burnt = spent * smoothstep(0.55, 0.78, gLong + (noise(p * 40.0) - 0.5) * 0.30 - gBit.x * 0.25 + 0.10);
    c = mix(c, c * vec3(0.62, 0.42, 0.28), spent * smoothstep(0.05, 0.45, gLong) * 0.8);
    m = newMat(mix(c, rgb(56.0, 47.0, 46.0), burnt)); m.spec = 0.01;
    return m;
  }
  if (id >= M_YARN && id < M_YARN + 0.95) { Mat m = newMat(yarn(id - M_YARN) * (0.72 + 0.4 * noise(p * 90.0))); m.spec = 0.02; m.rough = 0.6; return m; }
  if (id >= M_WOOD && id < M_WOOD + 0.95) {
    float g = noise(p * vec3(18.0, 90.0, 60.0));
    vec3 c = mix(rgb(204.0, 160.0, 104.0), rgb(150.0, 102.0, 62.0), g);
    if (id > M_WOOD + 0.2) {
      // a school ruler: long ticks, short ticks, and the numbers a child would lean on
      vec3 b = rulerAt(p);
      float u = b.x / 0.0174 + 3.0, long5 = mod(floor(u), 5.0) == 0.0 ? 1.0 : 0.0;
      float tick = smoothstep(0.22, 0.14, abs(fract(u) - 0.5)) * step(mix(0.026, 0.016, long5), b.y);
      c = mix(rgb(236.0, 196.0, 112.0) * (0.8 + 0.3 * g), rgb(52.0, 40.0, 40.0), sat(tick * 0.85 + ink(3, b.xy + vec2(0, 0.012), 0.034) * 0.9));
    }
    Mat m = newMat(c); m.rough = 0.5; m.spec = 0.03;
    return m;
  }
  if (id == M_BRASS) return lanternMat(p, n, L_BRASS);
  if (id == M_STEEL) {
    float w = fbm(p * 24.0, 3);
    Mat m = newMat(mix(rgb(176.0, 174.0, 172.0), rgb(116.0, 74.0, 50.0), smoothstep(0.52, 0.72, w)));
    m.metal = 1.0 - smoothstep(0.52, 0.72, w); m.rough = 0.30 + 0.3 * w;
    n = normalize(n + grit * 0.14);
    return m;
  }
  if (id >= M_IRON && id < M_IRON + 0.95) {
    float w = fbm(p * 15.0 + 3.0, 4), chip = smoothstep(0.58, 0.62, w);
    vec3 paint = id > M_IRON + 0.25 ? rgb(150.0, 58.0, 42.0) : rgb(48.0, 74.0, 76.0);
    vec3 c = mix(paint * (0.8 + 0.4 * noise(p * 9.0)), mix(rgb(56.0, 50.0, 50.0), rgb(132.0, 74.0, 44.0), noise(p * 40.0)), chip);
    // years of soot, wherever the flame can see
    vec3 u = upper(p), un = rotZ(n, 0.075);
    float soot = smoothstep(1.225, 1.245, u.y) * smoothstep(1.525, 1.500, u.y) * smoothstep(0.17, 0.12, length(u.xz));
    soot *= max(smoothstep(0.35, -0.20, dot(un.xz, normalize(u.xz))) * (1.0 - abs(un.y)), abs(un.y));
    c = mix(c, vec3(0.012, 0.010, 0.010), soot * 0.94);
    Mat m = newMat(c); m.rough = mix(0.36, 0.7, chip); m.spec = mix(0.06, 0.03, chip) * (1.0 - 0.8 * soot);
    n = normalize(n + grit * 0.16);
    return m;
  }
  if (id == M_ENAMEL) {
    bool under = n.y < 0.0;
    float w = fbm(p * 11.0, 4), l = length(p.xz);
    float chip = smoothstep(0.70, 0.715, w + 0.16 * smoothstep(0.34, 0.43, l));
    vec3 c = under ? rgb(220.0, 206.0, 174.0) : rgb(64.0, 122.0, 116.0) * (0.85 + 0.3 * noise(p * 7.0));
    c = mix(c, rgb(34.0, 44.0, 66.0), smoothstep(0.418, 0.424, l));      // the dark line enamel always has
    c = mix(c, rgb(66.0, 48.0, 42.0), chip);
    Mat m = newMat(c); m.rough = mix(0.22, 0.7, chip); m.spec = 0.05;
    return m;
  }
  if (id >= M_BUTTON && id < M_TIN - 0.05) { Mat m = newMat(yarn(id - M_BUTTON) * (0.8 + 0.3 * noise(p * 30.0))); m.rough = 0.2; m.spec = 0.05; return m; }
  if (id >= M_TIN && id < M_TIN + 0.95) {
    float chip = smoothstep(0.62, 0.66, fbm(p * 50.0, 3));
    Mat m = newMat(mix(yarn(id - M_TIN), rgb(90.0, 66.0, 54.0), chip)); m.rough = 0.34; m.spec = 0.05;
    return m;
  }
  if (id == M_WEED) { Mat m = newMat(rgb(112.0, 138.0, 62.0) * (0.8 + 0.4 * noise(p * 80.0))); m.spec = 0.02; m.trans = 0.3; m.thick = 0.01; return m; }
  if (id >= M_BOX) {
    // p is in the matchbox's own frame
    if (id > M_BOX + 0.2) { Mat m = newMat(rgb(120.0, 134.0, 142.0) * (0.8 + 0.3 * noise(p * 60.0))); m.spec = 0.0; return m; }
    vec3 c;
    if (n.y > 0.5) {
      vec2 e = vec2(p.x, -p.z);
      float edge = -sdBox2(e, vec2(0.150, 0.094)), worn = noise(p * 40.0) * 0.6 + noise(p * 130.0) * 0.4;
      c = mix(rgb(178.0, 62.0, 44.0), rgb(240.0, 218.0, 168.0), smoothstep(0.012, 0.0135, edge) - smoothstep(0.017, 0.0185, edge) + smoothstep(0.0205, 0.022, edge));
      c = mix(c, rgb(178.0, 62.0, 44.0), ink(4, e - vec2(0, 0.014), 0.046));
      c = mix(c, rgb(40.0, 44.0, 74.0), ink(5, e + vec2(0, 0.040), 0.0165));
      c = mix(c, rgb(206.0, 190.0, 160.0), smoothstep(0.62, 0.72, worn + 0.25 * smoothstep(0.02, 0.0, edge)) * 0.8);
    } else c = mix(rgb(92.0, 58.0, 52.0), rgb(150.0, 112.0, 96.0), smoothstep(0.55, 0.75, noise(vec3(p.x * 26.0, p.y * 240.0, p.z * 26.0))));      // struck forty times
    Mat m = newMat(c); m.spec = 0.02; m.rough = 0.6;
    return m;
  }
  if (id == M_PUFF) { Mat m = newMat(rgb(238.0, 236.0, 230.0)); m.spec = 0.0; return m; }
  if (id > M_CARD + 0.4) { Mat m = newMat(rgb(222.0, 210.0, 184.0)); m.spec = 0.0; return m; }     // string
  // card, and what it says on it; q is where we are on the label
  float k = id > M_CARD + 0.1 ? ink(1, q.xy - vec2(0.0, 0.135), 0.052) : ink(q.z < 0.0 ? 0 : 2, q.xy + vec2(0, 0.094), 0.036);
  Mat m = newMat(mix(rgb(240.0, 222.0, 184.0) * (0.86 + 0.2 * noise(p * 26.0)), rgb(44.0, 36.0, 48.0), k * 0.92));
  m.spec = 0.01; m.trans = 0.2; m.thick = 0.007;
  return m;
}
