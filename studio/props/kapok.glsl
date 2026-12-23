// ---------------------------------------------------------------------------
// kapok.glsl: the tree whose leaves are words. A trunk with fins like the folds
// of a dress, limbs in tiers, and paper leaves. Needs world.glsl.
// kapokInit() poses the leaves; kapok() is the shape, kapokMat() the surface.
// Material ids used: 50 to 69. MARK slots used: 40 to 69 (words), 80 to 87 (fins).
// ---------------------------------------------------------------------------

#define K_BARK 50.0
#define K_SLIP 51.0     // small leaves: 51.0, 51.25, 51.5 cream to green
#define K_WORD 60.0     // the printed ones: 60 + slot

const vec2 FOOT = vec2(2.94, -0.60);     // where the trunk stands, in x and z

// ---- the trunk ----------------------------------------------------------------

// angle round the trunk (0 is right, 90 towards us), reach, height, a number of its own
const int NFIN = 8;
const vec4 FIN[8] = vec4[8](
  vec4(187.0, 1.34, 2.55, 0.3), vec4(152.0, 1.05, 1.95, 1.9), vec4(118.0, 1.12, 2.45, 3.1), vec4(84.0, 0.95, 1.80, 4.4),
  vec4(50.0, 1.15, 2.30, 4.0), vec4(8.0, 1.30, 2.50, 5.2), vec4(-48.0, 1.00, 1.70, 0.8), vec4(-128.0, 1.05, 1.90, 2.2));

vec2 spine(float y) { return FOOT + vec2(0.10 * sin(y * 0.8 + 0.4) - 0.04, 0.09 * sin(y * 1.1)); }

vec2 trunk(vec3 p, vec2 r) {
  vec2 q = p.xz - spine(p.y);
  float rho = length(q), y = max(p.y - 0.02, 0.0), T = sat(1.0 - y / 2.6), T5 = sq(T * T) * T;
  float b = (rho - max(0.50, 0.38 + 1.34 * (0.50 * T * T + 0.46 * T5 * T))) / sqrt(1.0 + sq(0.52 * (T + 2.8 * T5)));
  if (b > r.x) return r;
  if (b > 0.16) return vec2(b, K_BARK);
  float a = atan(q.y, q.x), R = 0.345 + 0.035 * sin(a * 3.0 + p.y * 0.7) + 0.05 * smoothstep(1.8, 0.2, y);
  float d = rho - R, d1 = d, d2 = 1e3, fold = a * 2.6, deep = 0.024;
  for (int i = ZERO; i < NFIN; i++) {
    vec4 F = FIN[i], c = MARK(80 + i);
    float t = sat(1.0 - y / F.z);
    if (t <= 0.0) continue;
    float u = dot(q, c.xy), v = q.y * c.x - q.x * c.y, t2 = t * t, t5 = t2 * t2 * t;
    if (abs(v) - 0.32 > d + 0.2 || u < -0.3) continue;
    float B = 0.20 + F.y * (0.50 * t2 + 0.45 * t5 * t) + 0.02 * sin(y * 8.0 + F.w), k = sat(u / B);
    // the folds swing as they run out
    v -= (0.15 * sin(u * 3.2 + F.w) + 0.05 * sin(y * 3.0 + F.w * 2.0)) * k;
    float th = mix(0.100, 0.034, k) + 0.018 * smoothstep(0.80, 1.0, k);
    float steep = 1.0 / sqrt(1.0 + sq(F.y / F.z * (t + 2.7 * t5)));
    float e = smax(abs(v) - th, max((u - B) * steep, -u - 0.05), 0.06);
    if (e < d1) { d2 = d1; d1 = e; fold = k * 8.5 + F.w * 5.0; deep = 0.020; } else d2 = min(d2, e);
    d = smin(d, e, 0.03 + 0.17 * sat(t * 2.5));
  }
  if (d < 0.05) {
    vec3 s = vec3(fold * 1.7, a, p.y * 1.3);
    float n = noise(s + 3.0) * 0.65 + noise(s * vec3(2.6, 1.0, 1.9) + 9.0) * 0.35, calm = smoothstep(0.0, 0.07, d2 - d1);
    gGroove = mix(0.45, smoothstep(0.0, 0.42, abs(n - 0.5) * 2.0 + noise(s * vec3(5.0, 3.0, 9.0)) * 0.12), calm);
    d += (1.0 - gGroove) * deep * calm;
  }
  d *= 0.72;
  return d < r.x ? vec2(d, K_BARK) : r;
}

// ---- the limbs ------------------------------------------------------------------

// The limbs come in groups, each in its own box; far from a box only the box counts.
bool near(vec3 p, vec3 mid, vec3 half_, inout float far) {
  float b = sdBox(p - mid, half_);
  if (b < 0.22) return true;
  far = min(far, b);
  return false;
}

vec2 boughs(vec3 p, vec2 r) {
  float far = sdBox(p - vec3(1.75, 3.15, 0.25), vec3(2.95, 1.15, 2.60));
  if (far > r.x) return r;
  if (far > 0.4) return vec2(far, K_BARK);
  far = r.x;
  Limb L = limbs();
  // the one he lives on
  if (near(p, vec3(0.98, 2.56, -0.18), vec3(2.05, 0.58, 0.55), far)) {
    limb(L, p, vec3(2.92, 2.05, -0.58), vec3(2.25, 2.95, -0.17), vec3(1.45, 2.78, -0.04), 0.230, 0.105, 0.05, 0.0);
    limb(L, p, vec3(1.45, 2.78, -0.04), vec3(0.55, 2.59, 0.10), vec3(-0.30, 2.90, 0.03), 0.105, 0.058, 0.03, 1.7);
    limb(L, p, vec3(-0.30, 2.90, 0.03), vec3(-0.58, 3.02, 0.00), vec3(-0.74, 2.90, -0.02), 0.058, 0.014, 0.02, 3.5);
    limb(L, p, vec3(0.44, 2.72, 0.06), vec3(0.22, 2.84, 0.12), vec3(0.30, 3.02, 0.14), 0.026, 0.008, 0.03, 3.0);
    // a stub, the right height for a lantern
    limb(L, p, vec3(1.73, 2.74, -0.05), vec3(1.72, 2.565, 0.01), vec3(1.71, 2.574, 0.17), 0.030, 0.0095, 0.03, 6.0);
  }
  // the tiers above
  if (near(p, vec3(1.02, 3.48, -0.82), vec3(2.08, 0.52, 0.30), far)) {
    limb(L, p, vec3(2.98, 3.00, -0.62), vec3(2.30, 3.95, -0.95), vec3(1.30, 3.78, -1.00), 0.200, 0.085, 0.05, 0.0);
    limb(L, p, vec3(1.30, 3.78, -1.00), vec3(0.40, 3.62, -1.05), vec3(-0.62, 3.98, -0.92), 0.085, 0.025, 0.03, 2.0);
  }
  if (near(p, vec3(2.42, 3.56, 0.42), vec3(0.62, 0.46, 1.02), far))
    limb(L, p, vec3(2.95, 3.20, -0.50), vec3(2.70, 4.00, 0.50), vec3(1.90, 3.92, 1.40), 0.140, 0.045, 0.05, 5.0);
  if (near(p, vec3(3.80, 3.02, -0.32), vec3(0.88, 0.44, 0.34), far))
    limb(L, p, vec3(3.00, 2.70, -0.55), vec3(3.60, 3.45, -0.35), vec3(4.60, 3.35, -0.10), 0.170, 0.060, 0.05, 7.0);
  if (near(p, vec3(1.88, 3.15, -1.48), vec3(1.02, 0.36, 0.80), far))
    limb(L, p, vec3(2.85, 2.90, -0.75), vec3(2.20, 3.55, -1.70), vec3(0.90, 3.30, -2.20), 0.120, 0.030, 0.05, 9.0);
  // the end of a bough close to the lens
  if (near(p, vec3(3.00, 3.42, 2.58), vec3(0.80, 0.30, 0.16), far)) {
    limb(L, p, vec3(3.75, 3.66, 2.45), vec3(2.95, 3.68, 2.60), vec3(2.29, 3.238, 2.70), 0.034, 0.008, 0.02, 0.0);
    limb(L, p, vec3(3.05, 3.52, 2.58), vec3(2.85, 3.34, 2.66), vec3(2.80, 3.16, 2.68), 0.016, 0.007, 0.02, 1.0);
  }
  float d = min(bark(L), far);
  return d < r.x ? vec2(d, K_BARK) : r;
}

// ---- paper leaves -------------------------------------------------------------------

// A slip of paper cut like a leaf. Stalk at the origin, pointing along +x, facing z.
float slip(vec3 p, float len, float wid, float bend, float twist) {
  float u = p.x / len, s = clamp(u, 0.0, 1.0);
  p.yz = rot(twist * (s - 0.4)) * p.yz;
  p.z += bend * p.x * u - abs(p.y) * 0.18;
  float w = wid * 2.745 * pow(s, 0.6) * pow(1.0 - s, 0.9);
  float d = max((abs(p.y) - w) * 0.8, max(-p.x, p.x - len));
  d = max(d, abs(p.z) - 0.0030);
  return min(d, max(length(p.yz) - 0.0045, max(-p.x - 0.03, p.x - len * 0.2))) * 0.85;
}

vec3 gLeaf;       // where on the nearest leaf we are: along (0 to 1), across, a number of its own

// Twigs, by the middle: x, y, z, length; and which way they point (0 right, 90 up) and turn
const int NSPRAY = 25;
const vec4 SPRAY[25] = vec4[25](
  vec4(1.89, 3.53, -0.85, 0.62), vec4(1.60, 3.54, -1.01, 0.55), vec4(1.12, 3.65, -0.89, 0.66), vec4(1.08, 3.47, -1.00, 0.58),
  vec4(0.62, 3.51, -1.08, 0.66), vec4(0.62, 3.48, -1.02, 0.50), vec4(0.08, 3.60, -0.98, 0.66), vec4(0.01, 3.53, -1.02, 0.54),
  vec4(-0.42, 3.67, -0.88, 0.62), vec4(-0.56, 3.71, -0.94, 0.48), vec4(-0.85, 4.01, -0.92, 0.46), vec4(2.43, 3.51, 0.45, 0.60),
  vec4(2.29, 3.62, 0.84, 0.55), vec4(1.78, 3.82, 1.27, 0.60), vec4(1.79, 3.67, 1.45, 0.55), vec4(3.69, 2.90, -0.41, 0.60),
  vec4(4.12, 3.14, -0.20, 0.62), vec4(4.23, 3.06, -0.22, 0.60), vec4(4.75, 3.19, -0.12, 0.60), vec4(1.96, 3.06, -1.51, 0.60),
  vec4(1.46, 3.23, -1.72, 0.62), vec4(1.26, 3.12, -2.03, 0.52), vec4(0.63, 3.20, -2.20, 0.58), vec4(-0.44, 2.76, 0.00, 0.40),
  vec4(-0.76, 2.70, -0.08, 0.42));
const vec2 TURN[25] = vec2[25](
  vec2(215.0, 10.0), vec2(250.0, -25.0), vec2(205.0, 20.0), vec2(262.0, 15.0), vec2(222.0, -15.0), vec2(275.0, 30.0), vec2(208.0, 5.0), vec2(250.0, -20.0), vec2(215.0, 20.0),
  vec2(246.0, 0.0), vec2(172.0, 0.0), vec2(230.0, 20.0), vec2(262.0, -10.0), vec2(200.0, 10.0), vec2(245.0, 25.0), vec2(300.0, 10.0), vec2(330.0, -20.0), vec2(280.0, 15.0),
  vec2(325.0, 0.0), vec2(235.0, 0.0), vec2(205.0, 15.0), vec2(250.0, -15.0), vec2(200.0, 0.0), vec2(283.0, 10.0), vec2(254.0, 0.0));

// A twig with leaves down both sides. q from its middle, x along it, z towards us.
float spray(vec3 q, float L, float seed) {
  q.x += 0.5 * L;
  q.y += 0.30 * q.x * (q.x - L);
  float d = sdCone(q, vec3(0), vec3(L * 0.92, 0, 0), 0.0110, 0.0040), gap = L * 0.115, side = q.y < 0.0 ? -1.0 : 1.0;
  float x = (q.x - abs(q.y) * 0.85) / gap - (side > 0.0 ? 1.0 : 2.0), k = floor(x * 0.5 + 0.5);
  for (int i = ZERO; i < 2; i++) {
    float j = clamp((i == 0 ? k : k + (x * 0.5 > k ? 1.0 : -1.0)) * 2.0 + (side > 0.0 ? 1.0 : 2.0), 1.0, 8.0);
    vec4 h = cellRnd(vec3(j, seed, 5.0));
    vec3 u = q - vec3(j * gap, 0, 0);
    float a = j > 7.0 ? 0.0 : side * (0.62 + 0.45 * h.x), len = L * (0.40 + 0.16 * h.y) * (j > 6.0 ? 0.85 : 1.0);
    u.xy = rot(a) * u.xy;
    u.xz = rot(h.z - 0.5) * u.xz;
    u.yz = rot((h.w - 0.5) * 1.7) * u.yz;
    float e = slip(u, len, len * 0.165, 0.10 + 0.30 * h.x, 1.4 * h.y - 0.7);
    if (e < d) { d = e; gLeaf = vec3(u.x / len, u.y, h.x); }
  }
  return d;
}

// The ones that have come down, on the grass and on the water: x, y, z, and a turn
const int NFALLEN = 7;
const vec4 FALLEN[7] = vec4[7](vec4(1.30, 0.030, -1.62, 2.7), vec4(0.20, 0.030, -1.12, 0.5), vec4(1.10, 0.030, 0.60, 3.5), vec4(2.30, 0.030, 1.14, 0.2),
  vec4(1.72, 0.105, -0.22, 0.4), vec4(2.72, 0.160, 0.42, 2.8), vec4(-0.28, 0.070, 0.72, 5.9));

vec2 crown(vec3 p, vec2 r) {
  vec3 leaf = vec3(0);
  for (int i = ZERO; i < NFALLEN; i++) {
    vec4 S = FALLEN[i];
    vec3 q = p - S.xyz;
    float b = length(q) - 0.17;
    if (b > r.x) continue;
    if (b > 0.10) { r = vec2(b, K_SLIP); continue; }
    q = rotX(vec3(q.x, -q.z, q.y), -0.42);
    q.xy = rot(S.w) * q.xy;
    q.x += 0.13;
    b = slip(q, 0.26, 0.046, 0.7, 0.5 * sin(S.w * 9.0));
    if (b < r.x) { leaf = vec3(q.x / 0.26, q.y, 0.3 * fract(S.w * 1.37)); r = vec2(b, K_SLIP); }
  }
  for (int i = ZERO; i < NSPRAY; i++) {
    vec4 S = SPRAY[i];
    vec3 q = p - S.xyz;
    float b = length(q) - S.w * 0.80;
    if (b > r.x) continue;
    if (b > 0.15) { r = vec2(b, K_SLIP); continue; }
    q = rotY(q, radians(TURN[i].y));
    q.xy = rot(radians(TURN[i].x)) * q.xy;
    gLeaf = vec3(-1);
    b = spray(q, S.w, float(i));
    if (b < r.x) { r = vec2(b, gLeaf.z < 0.0 ? K_BARK : K_SLIP + 0.25 * floor(gLeaf.z * 3.0)); leaf = gLeaf; }
  }
  gLeaf = leaf;
  return r;
}

// ---- the leaves one can read ----------------------------------------------------------

// Leaf i carries the word in print slot i. MARK(40 + 3 i) is the end of its stalk and its
// length, the next two the way it points (and its width) and the way it faces (and
// which way up the word goes).
#define NWORD 10
void hangWord(int i, vec3 stalk, float angle, float turn, float roll, float len, float wid) {
  angle = radians(angle);
  vec3 x = rotY(vec3(cos(angle), sin(angle), 0), -radians(turn)), z = rotY(vec3(0, 0, 1), -radians(turn));
  roll = radians(roll);
  z = z * cos(roll) + cross(x, z) * sin(roll);
  SETMARK(40 + 3 * i, vec4(stalk, len));
  SETMARK(41 + 3 * i, vec4(x, wid));
  SETMARK(42 + 3 * i, vec4(z, cos(angle) < 0.0 ? -1.0 : 1.0));
}

vec3 onWord(vec3 p, int i) {
  vec3 q = p - MARK(40 + 3 * i).xyz, x = MARK(41 + 3 * i).xyz, z = MARK(42 + 3 * i).xyz;
  return vec3(dot(q, x), dot(q, cross(z, x)), dot(q, z));
}

vec2 words(vec3 p, vec2 r) {
  for (int i = ZERO; i < NWORD; i++) {
    vec4 A = MARK(40 + 3 * i);
    float b = length(p - A.xyz) - A.w * 1.05;
    if (b > min(r.x, 0.6)) { if (b < r.x) r = vec2(b, K_WORD); continue; }
    vec4 X = MARK(41 + 3 * i);
    b = length(p - A.xyz - X.xyz * A.w * 0.5) - A.w * 0.56;
    if (b > r.x) continue;
    if (b > 0.15) { r = vec2(b, K_WORD); continue; }
    b = slip(onWord(p, i), A.w, X.w, 0.16, i % 2 == 0 ? 0.55 : -0.45);
    if (b < r.x) r = vec2(b, K_WORD + float(i));
  }
  return r;
}

vec2 kapok(vec3 p) {
  vec2 r = trunk(p, vec2(1e3, K_BARK));
  r = boughs(p, r);
  r = crown(p, r);
  return words(p, r);
}

void kapokInit() {
  for (int i = 0; i < NFIN; i++) { float a = radians(FIN[i].x); SETMARK(80 + i, vec4(cos(a), sin(a), 0, 0)); }
}

Mat kapokMat(vec3 p, inout vec3 n, float id) {
  if (id == K_BARK) {
    vec2 t = trunk(p, vec2(1e3, 0.0));
    float g = gGroove;
    if (boughs(p, t).x < t.x) g = gGroove;
    float b = fbm(p * 7.0, 3);
    vec3 c = mix(rgb(46.0, 42.0, 40.0), rgb(140.0, 124.0, 98.0), g * (0.65 + 0.5 * b));
    c *= 1.0 - 0.35 * smoothstep(0.66, 0.80, noise(p * vec3(22.0, 90.0, 22.0)));     // pores
    c = mix(c, rgb(104.0, 122.0, 74.0), smoothstep(0.50, 0.70, fbm(p * 4.0 + 20.0, 3)) * 0.6);
    // The bark is worn pale where he holds on. Somebody has been here every night.
    float x = p.x - 0.86, worn = smoothstep(0.52, 0.10, abs(x + 0.02 * sin(p.y * 40.0))) * smoothstep(2.60, 2.70, p.y) * step(p.y, 2.95) * step(abs(p.z), 0.25);
    float claw = abs(fract((x + (p.y - 2.7) * 0.35) / 0.024) - 0.5) * 0.024, bunch = noise(vec3(floor((x + (p.y - 2.7) * 0.35) / 0.096) * 3.1, 1.0, p.y * 3.0));
    c = mix(c, rgb(186.0, 160.0, 122.0), worn * (0.30 * b + 0.75 * smoothstep(0.0055, 0.0025, claw) * smoothstep(0.42, 0.62, bunch)));
    Mat m = newMat(c); m.rough = 0.62; m.spec = 0.035;
    return m;
  }
  vec3 c, ink3 = rgb(44.0, 36.0, 40.0);
  float wet = 0.0;     // how much ink
  if (id >= K_WORD) {
    int i = int(id - K_WORD + 0.5);
    vec4 A = MARK(40 + 3 * i);
    vec3 q = onWord(p, i);
    float up = MARK(42 + 3 * i).w, size = min(MARK(41 + 3 * i).w * 1.45, A.w * 0.62 / inkWidth(i, 1.0));
    wet = 0.94 * ink(i, vec2(q.x - A.w * 0.47, q.y) * up, size) * (0.72 + 0.40 * noise(p * 70.0));
    c = (i % 3) == 1 ? rgb(196.0, 204.0, 132.0) : rgb(244.0, 228.0, 192.0);
    float along = q.x / A.w, half_ = MARK(41 + 3 * i).w, vein = abs(fract((q.x - abs(q.y) * 0.8) / 0.062) - 0.5) * 0.062;
    c *= 0.84 + 0.22 * fbm(p * 14.0, 3) + 0.10 * noise(q * vec3(30.0, 160.0, 160.0));
    c *= 1.0 - 0.20 * smoothstep(0.0040, 0.0012, min(vein, abs(q.y))) * step(0.004, abs(along));
    float w = half_ * 2.745 * pow(sat(along), 0.6) * pow(sat(1.0 - along), 0.9);
    c = mix(c, c * rgb(214.0, 178.0, 128.0), smoothstep(0.022, 0.0, w - abs(q.y)) * 0.75);
  } else {
    crown(p, vec2(1e3, 0.0));
    float k = floor(gLeaf.z * 3.0), row = gLeaf.y / 0.020;
    c = k < 0.5 ? rgb(236.0, 222.0, 188.0) : (k < 1.5 ? rgb(184.0, 194.0, 126.0) : rgb(126.0, 154.0, 86.0));
    // lines of print too small to read
    float dash = smoothstep(0.34, 0.44, noise(vec3(gLeaf.x * 22.0, floor(row) * 7.0, gLeaf.z * 50.0)));
    wet = 0.55 * dash * smoothstep(0.34, 0.26, abs(fract(row) - 0.5)) * step(0.16, gLeaf.x) * step(gLeaf.x, 0.80);
    c *= 0.86 + 0.24 * noise(p * 50.0);
  }
  Mat m = newMat(mix(c, ink3, wet));
  m.spec = 0.0; m.trans = 0.45; m.thick = 0.012;
  return m;
}
