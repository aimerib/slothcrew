// ---------------------------------------------------------------------------
// core.glsl: random numbers, noise, and the modelling tools.
// Everything on set is sculpted from these: distance fields, pressed together
// with smooth unions the way you would press clay.
// ---------------------------------------------------------------------------

#define PI 3.14159265359
#define TAU 6.28318530718
#define ZERO min(uFrame, 0)

// ---- random ---------------------------------------------------------------

uint gSeed;

uint pcg(uint v) {
  uint s = v * 747796405u + 2891336453u;
  uint w = ((s >> ((s >> 28u) + 4u)) ^ s) * 277803737u;
  return (w >> 22u) ^ w;
}

float rnd() {
  gSeed = gSeed * 747796405u + 2891336453u;
  uint w = ((gSeed >> ((gSeed >> 28u) + 4u)) ^ gSeed) * 277803737u;
  w = (w >> 22u) ^ w;
  return float(w >> 8u) * (1.0 / 16777216.0);
}

vec2 rnd2() { return vec2(rnd(), rnd()); }

// Low-discrepancy pairs for the first few decisions of every path.
uint gPixel;
vec2 ld2(uint dim) {
  uint h = pcg(gPixel ^ (dim * 0x9E3779B9u));
  uint k = pcg(h);
  vec2 o = vec2(float(h >> 8u), float(k >> 8u)) * (1.0 / 16777216.0);
  // Sample index split so the products stay exact in 32-bit floats.
  float n = float(uSample % 4096);
  return fract(o + vec2(fract(n * 0.7548776662), fract(n * 0.5698402910)));
}

// ---- hashes and noise -----------------------------------------------------

float hash11(float p) {
  p = fract(p * 0.1031);
  p *= p + 33.33;
  p *= p + p;
  return fract(p);
}

float hash21(vec2 p) {
  vec3 p3 = fract(vec3(p.xyx) * 0.1031);
  p3 += dot(p3, p3.yzx + 33.33);
  return fract((p3.x + p3.y) * p3.z);
}

vec2 hash22(vec2 p) {
  vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
  p3 += dot(p3, p3.yzx + 33.33);
  return fract((p3.xx + p3.yz) * p3.zy);
}

float hash31(vec3 p) {
  p = fract(p * 0.1031);
  p += dot(p, p.zyx + 31.32);
  return fract((p.x + p.y) * p.z);
}

vec3 hash33(vec3 p) {
  p = fract(p * vec3(0.1031, 0.1030, 0.0973));
  p += dot(p, p.yxz + 33.33);
  return fract((p.xxy + p.yxx) * p.zyx);
}

vec3 hash13(float p) {
  vec3 p3 = fract(vec3(p) * vec3(0.1031, 0.1030, 0.0973));
  p3 += dot(p3, p3.yzx + 33.33);
  return fract((p3.xxy + p3.yzz) * p3.zyx);
}

// Little tables of random numbers, made once in render.mjs. uNoise holds the four
// (x, y) corners of a cell in one texel, so smooth noise costs two reads.
uniform highp sampler3D uNoise;
uniform highp sampler3D uHash;
uniform highp sampler3D uFluff;

// Value noise, 0..1
float noise(vec3 x) {
  vec3 i = floor(x), f = x - i;
  f = f * f * (3.0 - 2.0 * f);
  i = (i + 0.5) / 64.0;
  vec4 c = mix(texture(uNoise, i), texture(uNoise, vec3(i.xy, i.z + 1.0 / 64.0)), f.z);
  vec2 d = mix(c.xz, c.yw, f.x);
  return mix(d.x, d.y, f.y);
}

float noise2(vec2 x) {
  vec2 i = floor(x), f = x - i;
  f = f * f * (3.0 - 2.0 * f);
  vec4 c = texture(uNoise, vec3((i + 0.5) / 64.0, 21.5 / 64.0));
  vec2 d = mix(c.xz, c.yw, f.x);
  return mix(d.x, d.y, f.y);
}

// Rough and quick, for things that are fluff anyway
float fluff(vec3 x) { return texture(uFluff, x / 64.0).r; }

// Four random numbers for a grid cell
vec4 cellRnd(vec3 i) { return texture(uHash, (i + 0.5) / 64.0); }

// Signed, centred on zero
float snoise(vec3 p) { return noise(p) * 2.0 - 1.0; }

const mat3 ROT3 = mat3(0.00, 0.80, 0.60, -0.80, 0.36, -0.48, -0.60, -0.48, 0.64);

float fbm(vec3 p, int oct) {
  float a = 0.5, s = 0.0, n = 0.0;
  for (int i = ZERO; i < oct; i++) {
    s += a * noise(p);
    n += a;
    p = ROT3 * p * 2.03;
    a *= 0.5;
  }
  return s / n;
}

// Cellular noise: x = distance to nearest point, y = to second nearest, z = cell id
vec3 voronoi(vec3 x) {
  vec3 n = floor(x), f = x - n;
  float d1 = 9.0, d2 = 9.0, id = 0.0;
  for (int k = ZERO - 1; k <= 1; k++)
  for (int j = -1; j <= 1; j++)
  for (int i = -1; i <= 1; i++) {
    vec3 g = vec3(float(i), float(j), float(k));
    vec4 o = cellRnd(n + g);
    vec3 r = g + o.xyz - f;
    float d = dot(r, r);
    if (d < d1) { d2 = d1; d1 = d; id = o.w; }
    else if (d < d2) d2 = d;
  }
  return vec3(sqrt(d1), sqrt(d2), id);
}

vec3 voronoi2(vec2 x) {
  vec2 n = floor(x), f = x - n;
  float d1 = 9.0, d2 = 9.0, id = 0.0;
  for (int j = ZERO - 1; j <= 1; j++)
  for (int i = -1; i <= 1; i++) {
    vec2 g = vec2(float(i), float(j));
    vec4 o = cellRnd(vec3(n + g, 5.0));
    vec2 r = g + o.xy - f;
    float d = dot(r, r);
    if (d < d1) { d2 = d1; d1 = d; id = o.w; }
    else if (d < d2) d2 = d;
  }
  return vec3(sqrt(d1), sqrt(d2), id);
}

// ---- transforms -----------------------------------------------------------

mat2 rot(float a) { float c = cos(a), s = sin(a); return mat2(c, -s, s, c); }
vec3 rotX(vec3 p, float a) { p.yz = rot(a) * p.yz; return p; }
vec3 rotY(vec3 p, float a) { p.xz = rot(a) * p.xz; return p; }
vec3 rotZ(vec3 p, float a) { p.xy = rot(a) * p.xy; return p; }

// Orthonormal frame with +y along n (for standing things on a planet)
mat3 frameY(vec3 n) {
  vec3 t = abs(n.y) < 0.99 ? vec3(0, 1, 0) : vec3(1, 0, 0);
  vec3 x = normalize(cross(t, n));
  vec3 z = cross(x, n);
  return mat3(x, n, z);
}

// Point on a unit planet at (longitude, latitude) in degrees; lon 0 faces +z
vec3 onSphere(float lon, float lat) {
  lon = radians(lon); lat = radians(lat);
  return vec3(cos(lat) * sin(lon), sin(lat), cos(lat) * cos(lon));
}

// World point into the local frame of something standing at `foot` with up `up`,
// turned by `spin` around its own axis.
vec3 standAt(vec3 p, vec3 foot, vec3 up, float spin) {
  vec3 q = (p - foot) * frameY(up);
  q.xz = rot(spin) * q.xz;
  return q;
}

// ---- primitives -----------------------------------------------------------

float sdSphere(vec3 p, float r) { return length(p) - r; }

float sdEllipsoid(vec3 p, vec3 r) {
  float k0 = length(p / r), k1 = length(p / (r * r));
  return k0 * (k0 - 1.0) / max(k1, 1e-5);
}

float sdBox(vec3 p, vec3 b) {
  vec3 q = abs(p) - b;
  return length(max(q, 0.0)) + min(max(q.x, max(q.y, q.z)), 0.0);
}

float sdRoundBox(vec3 p, vec3 b, float r) { return sdBox(p, b - r) - r; }

float sdBox2(vec2 p, vec2 b) {
  vec2 q = abs(p) - b;
  return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0);
}

float sdCapsule(vec3 p, vec3 a, vec3 b, float r) {
  vec3 pa = p - a, ba = b - a;
  float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
  return length(pa - ba * h) - r;
}

// Capsule whose radius goes from r1 at a to r2 at b
float sdCone(vec3 p, vec3 a, vec3 b, float r1, float r2) {
  vec3 pa = p - a, ba = b - a;
  float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
  return (length(pa - ba * h) - mix(r1, r2, h)) * 0.92;
}

// Same, and reports how far along we are in gH (for bark, stripes, cuffs)
float gH;
float sdConeH(vec3 p, vec3 a, vec3 b, float r1, float r2) {
  vec3 pa = p - a, ba = b - a;
  gH = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
  return (length(pa - ba * gH) - mix(r1, r2, gH)) * 0.92;
}

float sdCylinder(vec3 p, float r, float h) {
  vec2 d = abs(vec2(length(p.xz), p.y)) - vec2(r, h);
  return min(max(d.x, d.y), 0.0) + length(max(d, 0.0));
}

float sdRoundCylinder(vec3 p, float r, float h, float e) { return sdCylinder(p, r - e, h - e) - e; }

// Truncated cone along y, radius r1 at -h and r2 at +h
float sdFrustum(vec3 p, float h, float r1, float r2) {
  vec2 q = vec2(length(p.xz), p.y);
  vec2 k1 = vec2(r2, h), k2 = vec2(r2 - r1, 2.0 * h);
  vec2 ca = vec2(q.x - min(q.x, (q.y < 0.0) ? r1 : r2), abs(q.y) - h);
  vec2 cb = q - k1 + k2 * clamp(dot(k1 - q, k2) / dot(k2, k2), 0.0, 1.0);
  float s = (cb.x < 0.0 && ca.y < 0.0) ? -1.0 : 1.0;
  return s * sqrt(min(dot(ca, ca), dot(cb, cb)));
}

float sdTorus(vec3 p, float R, float r) { return length(vec2(length(p.xz) - R, p.y)) - r; }

// Quadratic bezier tube, radius r1 to r2. Reports the parameter in gH and the
// way out from the centre line in gOff.
vec3 gOff;
float sdBezier(vec3 pos, vec3 A, vec3 B, vec3 C, float r1, float r2) {
  vec3 a = B - A, b = A - 2.0 * B + C, c = a * 2.0, d = A - pos;
  float kk = 1.0 / max(dot(b, b), 1e-6);
  float kx = kk * dot(a, b);
  float ky = kk * (2.0 * dot(a, a) + dot(d, b)) / 3.0;
  float kz = kk * dot(d, a);
  float p = ky - kx * kx, p3 = p * p * p;
  float q = kx * (2.0 * kx * kx - 3.0 * ky) + kz;
  float h = q * q + 4.0 * p3;
  float t;
  if (h >= 0.0) {
    h = sqrt(h);
    vec2 x = (vec2(h, -h) - q) / 2.0;
    vec2 uv = sign(x) * pow(abs(x), vec2(1.0 / 3.0));
    t = clamp(uv.x + uv.y - kx, 0.0, 1.0);
  } else {
    float z = sqrt(-p);
    float v = acos(clamp(q / (p * z * 2.0), -1.0, 1.0)) / 3.0;
    float m = cos(v), n = sin(v) * 1.732050808;
    vec2 tt = clamp(vec2(m + m, -n - m) * z - kx, 0.0, 1.0);
    vec3 d1 = d + (c + b * tt.x) * tt.x, d2 = d + (c + b * tt.y) * tt.y;
    t = dot(d1, d1) < dot(d2, d2) ? tt.x : tt.y;
  }
  gH = t;
  vec3 e = d + (c + b * t) * t;
  gOff = -e;
  return (length(e) - mix(r1, r2, t)) * 0.9;
}

// Five-pointed star in 2D, outer radius r, waist rf
float sdStar5(vec2 p, float r, float rf) {
  const vec2 k1 = vec2(0.809016994375, -0.587785252292);
  const vec2 k2 = vec2(-k1.x, k1.y);
  p.x = abs(p.x);
  p -= 2.0 * max(dot(k1, p), 0.0) * k1;
  p -= 2.0 * max(dot(k2, p), 0.0) * k2;
  p.x = abs(p.x);
  p.y -= r;
  vec2 ba = rf * vec2(-k1.y, k1.x) - vec2(0, 1);
  float h = clamp(dot(p, ba) / dot(ba, ba), 0.0, r);
  return length(p - ba * h) * sign(p.y * ba.x - p.x * ba.y);
}

// Extrude a 2D distance by half-height h
float extrude(float d2, float z, float h) {
  vec2 w = vec2(d2, abs(z) - h);
  return min(max(w.x, w.y), 0.0) + length(max(w, 0.0));
}

// ---- joining clay ---------------------------------------------------------

float smin(float a, float b, float k) {
  float h = max(k - abs(a - b), 0.0) / k;
  return min(a, b) - h * h * k * 0.25;
}

float smax(float a, float b, float k) { return -smin(-a, -b, k); }

// Smooth union that also returns the blend weight (0 = a, 1 = b)
vec2 sminW(float a, float b, float k) {
  float h = max(k - abs(a - b), 0.0) / k;
  float m = h * h * 0.5;
  float s = m * k * 0.5;
  return a < b ? vec2(a - s, m) : vec2(b - s, 1.0 - m);
}

float sq(float x) { return x * x; }
float sat(float x) { return clamp(x, 0.0, 1.0); }
float remap(float x, float a, float b, float c, float d) { return mix(c, d, clamp((x - a) / (b - a), 0.0, 1.0)); }

// Two-bone limb: where does the elbow go?
vec3 elbow(vec3 a, vec3 b, float l1, float l2, vec3 pole) {
  vec3 d = b - a;
  float L = min(length(d), (l1 + l2) * 0.999);
  vec3 dir = normalize(d);
  float x = (l1 * l1 - l2 * l2 + L * L) / (2.0 * L);
  float y = sqrt(max(l1 * l1 - x * x, 0.0));
  vec3 up = normalize(pole - dir * dot(pole, dir));
  return a + dir * x + up * y;
}

// sRGB hex-ish helper: colours are written the way a painter mixes them, in
// display space, and used in linear light.
vec3 rgb(float r, float g, float b) { return pow(vec3(r, g, b) / 255.0, vec3(2.2)); }
