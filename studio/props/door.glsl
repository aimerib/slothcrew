// ---------------------------------------------------------------------------
// door.glsl: a small wooden door with nothing behind it but words.
// Local frame: the middle of the threshold is the origin, y up, the front faces
// +z, the hinges are on the +x side. About 1.3 tall. A book serves as the step.
// MARK(DOOR_AT).w is how far it stands open, in radians. Material ids used: 50 to
// 57, and 12.0 for what is behind the door, which glows and lets lamps through.
// ---------------------------------------------------------------------------

//@ print 0 = 5 | Bodoni 72 | bold
//@ print 1 = TAKE YOUR | American Typewriter | bold
//@ print 2 = TIME | American Typewriter | bold
//@ print 3 = You are on | American Typewriter
//@ print 4 = a very small | American Typewriter
//@ print 5 = planet. | American Typewriter
//@ print 6 = > look | American Typewriter
//@ print 7 = There is a | American Typewriter
//@ print 8 = door here. | American Typewriter
//@ print 9 = > go north | American Typewriter
//@ print 10 = It is dark. | American Typewriter
//@ print 11 = You have | American Typewriter
//@ print 12 = a lantern. | American Typewriter
//@ print 13 = > wait | American Typewriter
//@ print 14 = Time passes. | American Typewriter
//@ print 15 = NIGHTRUNNER | Bodoni 72 | bold

#define D_POST 50.0     // bare timber
#define D_LEAF 51.0     // painted planks
#define D_IRON 52.0
#define D_BRASS 53.0
#define D_PLATE 54.0    // enamel
#define D_CLOTH 55.0    // the book
#define D_PAGES 56.0
#define D_FLAG 57.0     // black card round the lamp house
#define D_WORDS 12.0

const float DW = 0.290, DH = 1.160;             // half the opening's width, and its height
const vec3 PIN = vec3(0.284, 0.0, 0.060);       // where the hinges turn
const float LEAFW = 0.556;

#ifndef DOOR_AT
#define DOOR_AT 40
#endif
#ifndef BEAT
#define BEAT (float(uFrame) * TAU / 12.0)
#endif
#define DOOR_TURN MARK(DOOR_AT).w
#ifndef DOOR_LIT
#define DOOR_LIT 1.0     // 0: somebody has taken the light
#endif

// The leaf's frame: hinge line at the origin, planks towards -x, front at z = 0
vec3 leafed(vec3 q) {
  float c = cos(DOOR_TURN), s = sin(DOOR_TURN);
  q -= PIN;
  return vec3(c * q.x - s * q.z, q.y, s * q.x + c * q.z);
}

// Grain of a board that runs along y
float grain(vec3 p, float seed) {
  p.x += (noise(vec3(p.x * 4.0, p.y * 1.7, seed)) - 0.5) * 0.05;
  return noise(vec3(p.x * 60.0, p.y * 2.6, p.z * 60.0 + seed * 9.0)) * 0.6
       + noise(vec3(p.x * 140.0, p.y * 6.0, p.z * 140.0 + seed)) * 0.4;
}

// Which plank we are on (x) and how far from its nearest edge (y)
vec2 plank(float x) {
  x = -x;
  if (x < 0.118) return vec2(0.0, min(x, 0.118 - x));
  if (x < 0.262) return vec2(1.0, min(x - 0.118, 0.262 - x));
  if (x < 0.398) return vec2(2.0, min(x - 0.262, 0.398 - x));
  return vec2(3.0, min(x - 0.398, LEAFW - x));
}

vec2 doorLeaf(vec3 l, vec2 r) {
  const float H = DH - 0.052;
  float d = sdRoundBox(l - vec3(-LEAFW * 0.5, 0.034 + H * 0.5, -0.021), vec3(LEAFW * 0.5, H * 0.5, 0.021), 0.005);
  if (d > r.x + 0.08) return r;
  if (d < 0.04) {
    vec2 k = plank(l.x);
    d += 0.009 * smoothstep(0.007, 0.0, k.y) + 0.0025 * sin(k.x * 2.3 + 1.0);
    d -= (grain(l, k.x) - 0.5) * 0.004;
  }
  if (d < r.x) r = vec2(d, D_LEAF);

  // ledges and a brace on the inside, so it hangs true, more or less
  float led = min(sdRoundBox(l - vec3(-0.28, 0.20, -0.052), vec3(0.235, 0.042, 0.012), 0.004),
                  sdRoundBox(l - vec3(-0.28, 0.93, -0.052), vec3(0.235, 0.042, 0.012), 0.004));
  led = min(led, sdRoundBox(rotZ(l - vec3(-0.28, 0.565, -0.052), -0.60), vec3(0.036, 0.385, 0.011), 0.004));
  if (led < 0.02) led -= (grain(l.yxz, 7.0) - 0.5) * 0.003;
  if (led < r.x) r = vec2(led, D_POST);

  // iron straps
  for (int i = ZERO; i < 2; i++) {
    float y = i == 0 ? 0.205 : 0.915;
    vec3 s = l - vec3(0.0, y, 0.004);
    float t = sat(-s.x / 0.42);
    float st = sdBox(s - vec3(-0.205, 0, 0), vec3(0.215, mix(0.026, 0.013, t), 0.0035)) - 0.002;
    vec2 e = s.xy + vec2(0.432, 0.0);
    st = min(st, extrude((abs(e.x) * 0.55 + abs(e.y) - 0.024) * 0.8, s.z, 0.0035) - 0.002);
    st = min(st, sdCylinder(s - vec3(0.004, 0, 0.002), 0.0125, 0.040) - 0.002);
    st = min(st, sdEllipsoid(vec3(abs(abs(s.x + 0.20) - 0.09) - 0.045, s.y, s.z - 0.006), vec3(0.0095, 0.0095, 0.006)));
    if (st < r.x) r = vec2(st, D_IRON);
  }

  // the handle, on its plate
  vec3 h = l - vec3(-0.487, 0.560, 0.0);
  if (length(h) - 0.12 < r.x) {
    float pl = sdRoundBox(h - vec3(0, -0.022, 0.003), vec3(0.021, 0.074, 0.005), 0.004);
    float kn = sdCapsule(h - vec3(0, 0.014, 0), vec3(0), vec3(0, 0, 0.034), 0.0095);
    kn = smin(kn, sdEllipsoid(h - vec3(0, 0.014, 0.046), vec3(0.027, 0.027, 0.018)), 0.010);
    kn = min(kn, sdTorus((h - vec3(0, 0.014, 0.010)).xzy, 0.013, 0.004));
    float o = min(pl, kn);
    if (o < r.x) r = vec2(o, D_BRASS);
  }

  // a number, in enamel
  vec3 e = rotZ(l - vec3(-0.278, 0.760, 0.005), 0.05);
  float pl = (length(e.xy / vec2(0.058, 0.044)) - 1.0) * 0.042;
  pl = extrude(pl, e.z + dot(e.xy, e.xy) * 1.4, 0.0035) - 0.0015;
  return pl < r.x ? vec2(pl, D_PLATE) : r;
}

vec2 doorFrame(vec3 q, vec2 r) {
  for (int i = ZERO; i < 2; i++) {
    float s = i == 0 ? -1.0 : 1.0;
    vec3 k = q - vec3(s * (DW + 0.050) + 0.006 * sin(q.y * 2.6 + s), DH * 0.5, -0.020);
    float d = sdRoundBox(k, vec3(0.050, DH * 0.5 + 0.01, 0.080), 0.009);
    if (d < 0.03) d -= (grain(k, s) - 0.5) * 0.007;
    if (d < r.x) r = vec2(d, D_POST);
  }
  // a stop on the hinge side, so nobody can peep through the crack
  float d0 = sdRoundBox(q - vec3(DW - 0.012, DH * 0.5, -0.032), vec3(0.022, DH * 0.5, 0.044), 0.003);
  if (d0 < r.x) r = vec2(d0, D_POST);
  // the lintel was cut a little long, and nobody minded
  vec3 k = rotZ(q - vec3(0.012, DH + 0.054, -0.015), 0.020);
  float d = sdRoundBox(k, vec3(DW + 0.148, 0.054, 0.094), 0.010);
  if (d < 0.03) d -= (grain(k.yxz, 4.0) - 0.5) * 0.007;
  return d < r.x ? vec2(d, D_POST) : r;
}

// The book lies on its side with its spine to the visitor.
const float BOOKH = 0.066;     // half its thickness
vec3 booked(vec3 q) { return rotY(q - vec3(0.012, -BOOKH, 0.050), 0.045); }
vec2 doorStep(vec3 q, vec2 r) {
  vec3 b = booked(q);
  float ball = sdBox(b, vec3(0.53, 0.09, 0.33));
  if (ball > r.x) return r;
  vec2 c = vec2(b.z, b.y);
  // round back, boards, and the groove where they hinge
  float out2 = min(sdBox2(c + vec2(0.030, 0.0), vec2(0.250, BOOKH)), sdEllipsoid(vec3(c - vec2(0.216, 0.0), 0.0), vec3(0.052, BOOKH, 1.0)));
  float in2 = min(sdBox2(c + vec2(0.040, 0.0), vec2(0.250, BOOKH - 0.015)), sdEllipsoid(vec3(c - vec2(0.206, 0.0), 0.0), vec3(0.046, BOOKH - 0.015, 1.0)));
  float d = max(extrude(out2, b.x, 0.504) - 0.003, -in2);
  d += 0.008 * exp(-sq((b.z - 0.196) / 0.010)) * smoothstep(0.04, 0.06, abs(b.y));
  // raised bands across the back
  float band = abs(abs(b.x) - 0.375) - 0.045;
  if (b.z > 0.2) d -= 0.006 * smoothstep(0.012, 0.004, abs(band));
  d -= (noise(b * 95.0) - 0.5) * 0.0016;
  if (d < r.x) r = vec2(d, D_CLOTH);
  d = extrude(in2 + 0.001, b.x, 0.490);
  if (d < 0.02) d -= (noise(vec3(b.x * 3.0, b.y * 330.0, b.z * 3.0)) - 0.5) * 0.004;
  return d < r.x ? vec2(d, D_PAGES) : r;
}

// The lamp house: a black box behind the door, sheared so that the door always
// hides it from the camera. `seen` is the way the camera looks at the door.
float lampHouse(vec3 q, vec3 seen) {
  float back = -0.085 - q.z;
  vec3 k = q; k.xy -= seen.xy / seen.z * min(q.z + 0.085, 0.0);
  float hole = sdBox2(k.xy - vec2(0.0, DH * 0.5), vec2(DW + 0.018, DH * 0.5 + 0.014));
  float wall = max(abs(hole) - 0.006, max(-back, back - 0.42));
  return min(wall, max(abs(back - 0.42) - 0.006, hole)) * 0.8;
}

vec2 doorMap(vec3 q, vec3 seen) {
  float ball = sdBox(q - vec3(0.0, 0.58, 0.10), vec3(0.56, 0.76, 0.66));
  if (ball > 0.25) return vec2(ball, D_POST);
  vec2 r = vec2(1e3, D_POST);
  r = doorFrame(q, r);
  r = doorLeaf(leafed(q), r);
  r = doorStep(q, r);
  float d = lampHouse(q, seen);
  if (d < r.x) r = vec2(d, D_FLAG);
  if (gShadow < 0.5) {
    d = sdBox(q - vec3(0.0, DH * 0.5, -0.080), vec3(DW + 0.02, DH * 0.5 + 0.02, 0.002));
    if (d < r.x) r = vec2(d, D_WORDS);
  }
  return r;
}

// How much of a lamp at L, behind the door, gets out to p: through the doorway and
// past the leaf, both in the door's frame. Drawn with a ruler, not found by trying,
// which is why even a crack throws a clean line.
float getsOut(vec3 L, vec3 p, float rad) {
  if (p.z < 0.070) return 1.0;
  vec3 d = p - L;
  float s = (0.060 - L.z) / d.z, soft = rad * (1.0 - s) + 0.002;
  vec2 c = L.xy + d.xy * s;
  float a = smoothstep(-soft, soft, DW - abs(c.x)) * smoothstep(-soft, soft, DH - c.y);
  vec2 e = vec2(-cos(DOOR_TURN), sin(DOOR_TURN)) * LEAFW, o = PIN.xz - L.xz;
  float k = d.x * e.y - d.z * e.x, t = (o.x * e.y - o.y * e.x) / k, u = (o.x * d.z - o.y * d.x) / k, y = L.y + d.y * t;
  if (t > 0.0 && t < 0.995 && u > 0.0 && y > 0.034 && y < DH - 0.018) {
    soft = rad * (1.0 - t) / LEAFW + 0.003;
    a *= smoothstep(1.0 - soft, 1.0 + soft, u);
  }
  return a;
}

// ---- what is behind it ----------------------------------------------------------

const vec3 DOOR_LIGHT = vec3(1.0, 0.54, 0.20);

// One line of type, its left end at `at`, letters `size` tall
float type(int slot, vec2 p, vec2 at, float size) {
  p -= at; p.x -= inkWidth(slot, size) * 0.5;
  return ink(slot, p, size);
}

// p is measured on the doorway. It begins the way these games do. Then nobody types
// anything, and the same two lines go on, smaller and smaller, as far as you can see.
// `open` is how far the door has gone, 0 to 1.
vec3 words(vec2 p, float open) {
  const vec2 VP = vec2(-0.030, 0.150);      // where it all goes
  vec2 m = p - VP;
  float far = length(m * vec2(1.0, 0.62));
  vec3 c = rgb(16.0, 8.0, 12.0) + rgb(140.0, 58.0, 18.0) * exp(-far * 6.5) + rgb(255.0, 160.0, 74.0) * exp(-far * 22.0);
  // other people's games, hanging at every distance
  float scale = 0.20;
  for (int i = ZERO; i < 6; i++) {
    float near = float(i) / 5.0;
    vec2 q = m / scale + vec2(0.13 * float(i), 0.37 * float(i) + 0.12 * (1.0 - open));
    float row = floor(q.y / 0.21), h = hash11(row * 7.0 + float(i) * 53.0), x = q.x + h * 1.7, col = floor(x / 0.74);
    vec4 o = cellRnd(vec3(row + 32.0, col + 32.0, float(i) + 3.0));
    if (o.w < 0.34) {
      // the nearest are too near to be sharp
      vec2 u = vec2(x - (col + 0.1 + 0.3 * o.x) * 0.74, q.y - (row + 0.5) * 0.21) + (rnd2() + rnd2() - 1.0) * (0.008 + 0.034 * near * near);
      c += type(3 + int(o.z * 11.99), u, vec2(0.0), 0.070) * mix(vec3(1.0, 0.40, 0.11), vec3(1.0, 0.30, 0.06), near) * mix(0.75, 0.30, near) * (0.35 + 0.65 * o.y);
    }
    scale *= 1.46;
  }
  // this one
  float k = 1.0 + 0.08 * (1.0 - open);
  for (int i = ZERO; i < 40; i++) {
    int slot = i < 12 ? 3 + i : 13 + (i & 1);
    bool typed = slot == 6 || slot == 9 || slot == 13;
    if (typed) k *= 0.972;
    float size = 0.068 * k;
    vec2 u = vec2(m.x + 0.222 * k + 0.0030 * sin(BEAT + float(i) * 1.9), m.y - 0.905 * k + 0.0025 * sin(BEAT + float(i) * 2.7));
    if (abs(u.y) < size * 0.60) {
      vec3 ink3 = mix(vec3(1.0, 0.36, 0.08), vec3(1.0, 0.55, 0.19), k) * (typed ? 2.9 : 1.8) * (0.4 + 0.6 * k);
      c = mix(c, ink3, type(slot, u, vec2(0.0), size));
      break;
    }
    k *= 0.912;
  }
  return c;
}

// ---- surfaces -------------------------------------------------------------------

// Chalk on the inside of the door. Somebody has been counting.
float tally(vec2 p) {
  p += (vec2(noise(vec3(p * 30.0, 1.0)), noise(vec3(p * 30.0, 6.0))) - 0.5) * 0.010;
  float d = 1.0;
  for (int g = ZERO; g < 5; g++) {
    vec2 q = p - vec2(-0.262 - 0.098 * float(g % 3), 0.812 - 0.110 * float(g / 3));
    for (int i = 0; i < (g == 4 ? 3 : 4); i++) d = min(d, abs(q.x - 0.016 * float(i)) + max(abs(q.y - 0.003 * float((i * 7 + g) % 3)) - 0.030, 0.0));
    if (g < 4) d = min(d, abs(dot(q - vec2(0.024, 0.0), normalize(vec2(0.62, 1.0)))) + max(abs(q.x - 0.024) - 0.034, 0.0));
  }
  return smoothstep(0.0042, 0.0022, d) * smoothstep(0.25, 0.55, noise(vec3(p * 160.0, 3.0)));
}

// Light squeezing out round the shut leaf: bright in the gap, gone a finger's width away.
// The door hangs a little crooked, so there is more of it at the bottom and by the handle.
float leak(vec3 q, float open) {
  float g = abs(sdBox2(q.xy - vec2(-0.006, DH * 0.5), vec2(DW - 0.012, DH * 0.5 - 0.010)));
  float much = mix(0.30, 1.0, smoothstep(0.24, -0.26, q.x)) * mix(1.0, 0.62, sat(q.y / DH)) + 0.5 * smoothstep(0.12, 0.0, q.y);
  return exp(-g * 130.0) * smoothstep(0.066, 0.040, q.z) * exp(-open * 10.0) * much * DOOR_LIT;
}

Mat timber(vec3 p, float seed, vec3 light, vec3 dark) {
  float g = grain(p, seed), b = fbm(vec3(p.x * 9.0, p.y * 2.0, p.z * 9.0 + seed), 3);
  Mat m = newMat(mix(dark, light, sat(g * 1.3 - 0.15)) * (0.65 + 0.7 * b));
  m.rough = 0.62; m.spec = 0.03;
  return m;
}

Mat doorMat(vec3 q, inout vec3 n, float id, float open) {
  if (id == D_WORDS) {
    Mat m = newMat(vec3(0));
    m.spec = 0.0;
    // shut in, the light crowds up against the door
    m.emi = (words(q.xy, open) + vec3(1.0, 0.62, 0.26) * 12.0 * exp(-open * 14.0)) * DOOR_LIT;
    return m;
  }
  vec3 l = leafed(q);
  if (id == D_LEAF) {
    vec2 k = plank(l.x);
    float g = grain(l, k.x), b = fbm(vec3(l.x * 14.0, l.y * 5.0, k.x * 3.0), 4);
    Mat m = timber(l, k.x, rgb(150.0, 112.0, 76.0), rgb(72.0, 48.0, 34.0));
    // old blue paint, worn off along the edges and where hands go
    float worn = b * 0.8 + g * 0.35 + 0.30 * smoothstep(0.018, 0.0, k.y) + 0.35 * smoothstep(0.17, 0.0, length(l.xy - vec2(-0.487, 0.55)))
               + 0.25 * smoothstep(0.16, 0.02, l.y);
    vec3 paint = mix(rgb(60.0, 98.0, 112.0), rgb(92.0, 136.0, 142.0), noise(vec3(l.x * 30.0, l.y * 3.0, k.x))) * (0.8 + 0.3 * fract(k.x * 0.37));
    float on = smoothstep(0.80, 0.72, worn) * step(-0.030, l.z);
    m.alb = mix(m.alb, paint, on); m.rough = mix(m.rough, 0.42, on); m.spec = 0.04;
    m.alb *= smoothstep(0.0, 0.006, k.y) * 0.8 + 0.2;
    if (l.z < -0.03) m.alb = mix(m.alb, rgb(226.0, 222.0, 210.0), 0.8 * tally(l.xy));
    m.emi = DOOR_LIGHT * 7.0 * leak(q, open) * step(l.z, -0.004);
    return m;
  }
  if (id == D_POST) {
    Mat m = timber(q.y > DH ? q.yxz : q, floor(q.x * 3.0), rgb(146.0, 108.0, 74.0), rgb(58.0, 40.0, 32.0));
    m.emi = DOOR_LIGHT * 7.0 * leak(q, open);
    return m;
  }
  if (id == D_IRON) {
    float w = fbm(l * 26.0, 3);
    Mat m = newMat(mix(rgb(54.0, 56.0, 66.0), rgb(86.0, 52.0, 38.0), smoothstep(0.58, 0.80, w)));
    m.metal = 0.55; m.rough = 0.38 + 0.3 * w; m.spec = 0.05;
    return m;
  }
  if (id == D_BRASS) {
    float w = fbm(l * 40.0, 3);
    Mat m = newMat(mix(rgb(232.0, 176.0, 94.0), rgb(120.0, 80.0, 42.0), smoothstep(0.42, 0.72, w)));
    m.metal = 1.0; m.rough = 0.22 + 0.25 * w;
    // the keyhole
    vec2 h = l.xy - vec2(-0.487, 0.512);
    float hole = min(length(h) - 0.0062, max(abs(h.x) - 0.0022 + h.y * 0.12, abs(h.y + 0.010) - 0.011));
    if (hole < 0.0 && l.z < 0.012) { m = newMat(vec3(0)); m.spec = 0.0; m.emi = DOOR_LIGHT * 9.0 * exp(-open * 14.0) * DOOR_LIT; }
    return m;
  }
  if (id == D_PLATE) {
    vec3 e = rotZ(l - vec3(-0.278, 0.760, 0.005), 0.05);
    float edge = length(e.xy / vec2(0.058, 0.044));
    Mat m = newMat(rgb(236.0, 228.0, 208.0));
    float blue = max(ink(0, e.xy - vec2(0.0, 0.001), 0.068), smoothstep(0.80, 0.84, edge) * smoothstep(0.95, 0.91, edge));
    m.alb = mix(m.alb, rgb(30.0, 46.0, 92.0), blue);
    float chip = noise(e * 60.0) + 0.45 * smoothstep(0.75, 1.05, edge);
    m.alb = mix(m.alb, rgb(84.0, 46.0, 30.0), smoothstep(0.92, 0.98, chip));
    m.rough = 0.17; m.spec = 0.06;
    return m;
  }
  if (id == D_CLOTH) {
    vec3 b = booked(q);
    float weave = noise(b * vec3(260.0, 260.0, 40.0)) * 0.5 + noise(b * vec3(40.0, 260.0, 260.0)) * 0.5;
    float rub = smoothstep(0.44, 0.505, abs(b.x)) + smoothstep(0.80, 1.0, abs(b.y) / BOOKH) * smoothstep(0.16, 0.26, b.z);
    Mat m = newMat(mix(rgb(30.0, 54.0, 48.0), rgb(126.0, 112.0, 80.0), sat(rub * noise(b * 26.0) * 1.3)) * (0.7 + 0.5 * weave));
    m.spec = 0.03; m.rough = 0.62;
    // gilt on the back: the title, and a line either side of the bands
    if (b.z > 0.2) {
      float line = abs(abs(abs(b.x) - 0.375) - 0.045);
      float gilt = max(ink(15, b.xy - vec2(0.0, 0.002), 0.082), smoothstep(0.0030, 0.0015, abs(line - 0.016)));
      gilt *= smoothstep(0.74, 0.60, noise(b * 70.0));
      m.alb = mix(m.alb, rgb(240.0, 188.0, 96.0), gilt); m.metal = gilt; m.rough = mix(m.rough, 0.34, gilt);
    }
    return m;
  }
  if (id == D_PAGES) {
    float y = noise(vec3(q.x * 3.0, q.y * 330.0, q.z * 3.0));
    Mat m = newMat(mix(rgb(158.0, 126.0, 84.0), rgb(238.0, 218.0, 178.0), y));
    m.spec = 0.0;
    return m;
  }
  Mat m = newMat(vec3(0.002));   // the lamp house
  m.spec = 0.0;
  return m;
}
