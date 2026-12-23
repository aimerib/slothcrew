// ---------------------------------------------------------------------------
// world.glsl: what the little planets are made of, and what hangs round them.
// ---------------------------------------------------------------------------

#define W_FELT 20.0
#define W_STITCH 21.0
#define W_PIN 22.0      // pin heads: 22.0 to 22.9, the fraction picks the colour
#define W_STEEL 23.0
#define W_GRASS 24.0
#define W_BARK 30.0
#define W_LEAF 31.0     // 31.0 rust, 31.3 gold, 31.6 green
#define W_THREAD 40.0
#define W_STAR 41.0
#define W_MOON 42.0
#define W_COTTON 43.0
#define W_CORD 44.0     // dark thread, for things hung close to a lamp

// ---- felt patchwork -------------------------------------------------------

// Patches on a sphere. Returns distance to the nearest seam (x), patch id (y),
// and how far along the seam we are (z), for the stitches.
vec3 patches(vec3 dir, float scale) {
  vec3 x = dir * scale, n = floor(x), f = x - n;
  float d1 = 9.0, d2 = 9.0, id = 0.0;
  vec3 a = vec3(0), b = vec3(0);
  for (int k = ZERO - 1; k <= 1; k++)
  for (int j = -1; j <= 1; j++)
  for (int i = -1; i <= 1; i++) {
    vec3 g = vec3(float(i), float(j), float(k));
    vec4 o = cellRnd(n + g);
    vec3 r = g + 0.15 + 0.7 * o.xyz - f;
    float d = dot(r, r);
    if (d < d1) { d2 = d1; b = a; d1 = d; a = r; id = o.w; }
    else if (d < d2) { d2 = d; b = r; }
  }
  vec3 across = normalize(b - a);
  float seam = dot(0.5 * (a + b), across);
  vec3 along = normalize(cross(across, dir));
  return vec3(seam / scale, id, -dot(0.5 * (a + b), along) / scale);
}

// A felt ball sewn from offcuts. `p` is relative to its centre.
vec2 feltPlanet(vec3 p, float R, float scale, float lumps) {
  float r = length(p), d = r - R;
  if (d > 0.35 + lumps) return vec2(d - lumps - 0.02, W_FELT);
  vec3 dir = p / max(r, 1e-4);
  d -= (fbm(dir * 2.6 + 3.0, 2) - 0.5) * 2.0 * lumps;
  if (d > 0.09) return vec2(d - 0.03, W_FELT);
  vec3 s = patches(dir, scale);
  s.xz *= R;
  // each patch is a little stuffed, and the seams pull in
  d += 0.030 * exp(-s.x * 26.0) - 0.012;
  d -= (noise(p * 38.0) - 0.5) * 0.006;
  vec2 o = vec2(d * 0.85, W_FELT);
  // thick cream stitches hop across the seam
  if (s.x < 0.09) {
    float cell = 0.108, u = (fract(s.z / cell) - 0.5) * cell;
    float t = length(vec2(u - s.x * 0.20, d - 0.0130 + s.x * s.x * 11.0)) - 0.0072;
    t = max(t, s.x - 0.042);
    if (t * 0.7 < o.x) o = vec2(t * 0.7, W_STITCH);
  }
  return o;
}

vec3 feltColor(vec3 p, vec3 dir, float scale, vec3 c1, vec3 c2, vec3 c3) {
  vec3 s = patches(dir, scale);
  float k = fract(s.y * 7.13);
  vec3 c = k < 0.42 ? c1 : (k < 0.76 ? c2 : c3);
  c *= 0.86 + 0.28 * fract(s.y * 31.7);
  // flecks of other wool caught in the felt
  float fl = noise(p * 95.0), fl2 = noise(p * 60.0 + 9.0);
  c = mix(c, c * 1.5 + 0.01, smoothstep(0.68, 0.86, fl) * 0.6);
  c = mix(c, c * 0.45, smoothstep(0.70, 0.88, fl2) * 0.5);
  return c * mix(0.62, 1.0, smoothstep(0.0, 0.05, s.x));
}

// ---- dressmaker's pins, standing in for flowers ----------------------------

// p in the pin's own frame, y up, origin where it enters the felt
vec2 pin(vec3 p, float h, float r, float tone) {
  vec2 o = vec2(sdSphere(p - vec3(0, h, 0), r), W_PIN + tone * 0.9);
  float s = sdCapsule(p, vec3(0, -0.05, 0), vec3(0, h, 0), 0.0045);
  return s < o.x ? vec2(s, W_STEEL) : o;
}

// ---- crooked trees ----------------------------------------------------------

// Trees are built from limbs: tapering curves pressed together. Each keeps track
// of the nearest one so the carved grooves can follow it round and along.
struct Limb { float d; vec3 dir; vec3 off; float r; float along; };
Limb limbs() { return Limb(1e3, vec3(0, 1, 0), vec3(0), 0.1, 0.0); }

// `from` is how far along the tree this piece starts. Give a piece the `from` plus
// length of the one it continues and the grooves run on without a join.
void limb(inout Limb L, vec3 p, vec3 a, vec3 b, vec3 c, float r1, float r2, float k, float from) {
  float d = sdBezier(p, a, b, c, r1, r2);
  if (d < L.d) {
    L.dir = normalize(mix(b - a, c - b, gH)); L.off = gOff; L.r = mix(r1, r2, gH);
    L.along = from + gH * length(c - a);
  }
  L.d = smin(L.d, d, k);
}

float gGroove = 0.0;    // 0 in the cuts, 1 on the ridges
float bark(Limb L) {
  if (L.d > 0.05) return L.d - 0.012;
  vec3 z = abs(L.dir.z) < 0.9 ? vec3(0, 0, 1) : vec3(1, 0, 0);
  vec3 s = normalize(cross(L.dir, z)); z = cross(s, L.dir);
  vec2 u = rot(L.along * 1.7) * vec2(dot(L.off, z), dot(L.off, s)) / max(length(L.off), 1e-4);
  float f = 1.5 + 14.0 * L.r;
  vec3 q = vec3(u * f, L.along * 2.6);
  float n = noise(q + 3.0) * 0.65 + noise(q * vec3(2.1, 2.1, 1.7) + 9.0) * 0.35;
  gGroove = smoothstep(0.0, 0.42, abs(n - 0.5) * 2.0 + noise(q * vec3(4.0, 4.0, 9.0)) * 0.12);
  return (L.d + (1.0 - gGroove) * min(L.r * 0.24, 0.024)) * 0.82;
}

// A felt leaf, in its own frame: stalk at the origin, pointing along -y, flat in xy
float leafShape(vec3 p, float len) {
  p.y = -p.y;
  float t = p.y / len, s = sat((t - 0.16) / 0.84);
  // folded along the rib, curling at the tip
  p.z += abs(p.x) * 0.42 - len * 0.34 * t * min(t, 1.2);
  float w = len * 0.27 * pow(max(sin(PI * pow(s, 0.70)), 0.0), 0.85) + 0.0012;
  float d = max((abs(p.x) - w) * 0.72, max(-p.y, p.y - len));
  d = max(d, abs(p.z) * 0.86 - 0.0032);
  return min(d, max(length(p.xz) - 0.0042 * (1.3 - t), max(-p.y, p.y - len * 0.92))) * 0.85;
}

// ---- hanging things ---------------------------------------------------------

// Pressed-brass star with a ridge down each arm; faces z.
float star(vec3 p, float R) {
  float d = sdStar5(p.xy, R, 0.46);
  float lift = R * 0.045 + max(-d, 0.0) * 0.62;
  float a = atan(p.x, p.y), k = PI / 5.0;
  a = abs(mod(a + k, 2.0 * k) - k) / k;
  lift *= mix(1.15, 0.72, a);
  return max(d, (abs(p.z) - lift) * 0.80);
}

float thread(vec3 p, vec3 a, float h, float r) {
  p -= a;
  return max(length(p.xz + vec2(sin(p.y * 0.7) * 0.01, 0.0)) - r, max(-p.y, p.y - h));
}

float cotton(vec3 p, float seed) {
  // a handful of wadding, pulled apart
  float d = 1e3;
  for (int i = ZERO; i < 5; i++) {
    vec4 h = cellRnd(vec3(float(i), seed, 3.0));
    vec3 c = (h.xyz - 0.5) * vec3(1.7, 0.42, 0.7) + vec3(0, (h.w - 0.5) * 0.12, 0);
    d = smin(d, sdEllipsoid(p - c, vec3(0.42 + 0.22 * h.w, 0.20 + 0.10 * h.x, 0.28)), 0.22);
  }
  return d - (fbm(p * 4.2 + seed, 3) - 0.5) * 0.20;
}

vec2 cloud(vec3 p, vec2 r, vec3 at, float size, float seed) {
  vec3 q = (p - at) / size;
  float ball = sdEllipsoid(q, vec3(1.55, 0.72, 0.85)) * size;
  if (ball > min(r.x, 0.4)) return ball + 0.02 < r.x ? vec2(ball + 0.02, W_COTTON) : r;
  float d = cotton(q, seed) * size * 0.8;
  return d < r.x ? vec2(d, W_COTTON) : r;
}

// ---- their surfaces -----------------------------------------------------------

float worldFuzz(float id) {
  if (id == W_FELT) return 0.013;
  if (id == W_STITCH) return 0.007;
  if (id >= W_LEAF && id < W_LEAF + 0.95) return 0.006;
  if (id == W_GRASS) return 0.008;
  if (id == W_COTTON) return 0.14;
  if (id == W_THREAD || id == W_CORD) return 0.002;
  return 0.0;
}

vec3 pinColor(float t) {
  if (t < 0.25) return rgb(240.0, 226.0, 204.0);
  if (t < 0.50) return rgb(228.0, 112.0, 84.0);
  if (t < 0.75) return rgb(238.0, 178.0, 66.0);
  return rgb(150.0, 186.0, 190.0);
}

Mat worldMat(vec3 p, inout vec3 n, float id) {
  if (id == W_STITCH) { Mat m = newMat(rgb(226.0, 202.0, 160.0) * (0.75 + 0.4 * noise(p * 150.0))); m.spec = 0.0; return m; }
  if (id >= W_PIN && id < W_STEEL - 0.05) { Mat m = newMat(pinColor((id - W_PIN) / 0.9)); m.rough = 0.16; m.spec = 0.05; return m; }
  if (id == W_STEEL) { Mat m = newMat(rgb(190.0, 190.0, 196.0)); m.metal = 1.0; m.rough = 0.3; return m; }
  if (id == W_GRASS) { Mat m = newMat(mix(rgb(120.0, 138.0, 66.0), rgb(172.0, 164.0, 84.0), noise(p * 9.0))); m.spec = 0.0; m.trans = 0.25; m.thick = 0.02; return m; }
  if (id >= W_LEAF && id < W_LEAF + 0.95) {
    float k = (id - W_LEAF) / 0.3;
    vec3 c = k < 0.5 ? rgb(196.0, 88.0, 50.0) : (k < 1.5 ? rgb(226.0, 162.0, 66.0) : rgb(140.0, 148.0, 70.0));
    Mat m = newMat(c * (0.8 + 0.4 * noise(p * 60.0)));
    m.spec = 0.0; m.trans = 0.40; m.thick = 0.012;
    return m;
  }
  if (id == W_THREAD) { Mat m = newMat(rgb(214.0, 204.0, 186.0)); m.spec = 0.0; return m; }
  if (id == W_CORD) { Mat m = newMat(rgb(64.0, 66.0, 84.0)); m.spec = 0.0; return m; }
  if (id == W_STAR) {
    float wear = fbm(p * 15.0, 3), pits = noise(p * 120.0);
    Mat m = newMat(mix(rgb(238.0, 184.0, 98.0), rgb(150.0, 100.0, 52.0), smoothstep(0.42, 0.74, wear)));
    m.metal = 0.75; m.rough = 0.26 + 0.24 * wear;
    m.emi = rgb(255.0, 190.0, 96.0) * 0.07;
    n = normalize(n + (vec3(pits, noise(p * 120.0 + 7.0), noise(p * 120.0 + 13.0)) - 0.5) * 0.16);
    return m;
  }
  if (id == W_COTTON) { Mat m = newMat(rgb(226.0, 226.0, 234.0)); m.spec = 0.0; return m; }
  if (id == W_BARK) {
    // the caller runs its tree once more at p, so gGroove is fresh
    float b = fbm(p * 7.0, 3);
    vec3 c = mix(rgb(52.0, 36.0, 38.0), rgb(142.0, 110.0, 88.0), gGroove * (0.65 + 0.5 * b));
    c = mix(c, rgb(112.0, 92.0, 108.0), b * 0.28);
    c = mix(c, rgb(118.0, 132.0, 66.0), smoothstep(0.55, 0.72, fbm(p * 5.0 + 20.0, 3)) * smoothstep(0.0, 0.8, n.y) * 0.85);
    Mat m = newMat(c); m.rough = 0.62; m.spec = 0.035;
    return m;
  }
  Mat m = newMat(vec3(0.5));
  return m;
}

// ---- the painted backdrop -----------------------------------------------------

// Broad brush strokes on canvas, dark above, glowing towards the horizon.
vec3 backdrop(vec3 rd, vec3 top, vec3 mid, vec3 low, float horizon, float spread) {
  vec2 q = vec2(atan(rd.x, -rd.z), rd.y);
  float sweep = fbm(vec3(q.x * 2.2 + q.y * 1.4, q.y * 7.0, 1.0), 4) - 0.5;
  float fine = noise(vec3(q.x * 16.0 + sweep * 6.0, q.y * 120.0, 4.0)) - 0.5;
  float y = (q.y - horizon) / spread + sweep * 0.34 + fine * 0.035;
  vec3 c = mix(low, mid, smoothstep(0.0, 0.42, y));
  c = mix(c, top, smoothstep(0.30, 1.0, y));
  c = mix(c, low * 0.55, smoothstep(0.0, -0.6, y));
  return c * (1.0 + fine * 0.16 + sweep * 0.25);
}

// Small stars dabbed on with the corner of a brush
float dabs(vec3 rd, float scale, float chance, float size, float seed) {
  vec2 q = vec2(atan(rd.x, -rd.z), rd.y) * scale, n = floor(q), f = q - n;
  vec4 h = cellRnd(vec3(n, 11.0 + seed));
  if (h.w > chance) return 0.0;
  vec2 d = f - 0.2 - 0.6 * h.xy;
  float r = size * (0.35 + 0.9 * h.z * h.z);
  return smoothstep(r, r * 0.45, length(d) + (noise2(q * 9.0) - 0.5) * size * 0.35) * (0.35 + 0.65 * h.z);
}
