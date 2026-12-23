// ---------------------------------------------------------------------------
// post.glsl: the last planet, which is a parcel, and everything that came by post:
// a mailbox, too many letters, paper planes. Needs world.glsl and the lettering
// ordered below. Material ids used: 50 to 63.
// ---------------------------------------------------------------------------
//@ print 0 = BY SLOTH | American Typewriter | bold
//@ print 1 = NO HURRY | American Typewriter | bold
//@ print 2 = SOMEDAY | American Typewriter | bold
//@ print 3 = WHOEVER | Rockwell | bold
//@ print 4 = COMES BY | Rockwell | bold
//@ print 5 = 1 EVENING | Copperplate | bold
//@ print 6 = 5 MINUTES | Copperplate | bold
//@ print 7 = ONE HOUR | Copperplate | bold
//@ print 8 = ALL AUTUMN | Copperplate | bold
//@ print 15 = THIS WAY UP | DIN Condensed | bold

#define P_KRAFT 50.0
#define P_STAMP 51.0      // 51 + i / 32
#define P_TAPE 52.0
#define P_TWINE 53.0
#define P_ENAMEL 54.0
#define P_FLAG 55.0
#define P_TIMBER 56.0
#define P_PENCIL 57.0
#define P_ENVELOPE 58.0   // 58 + i / 32, up to 60
#define P_LETTER 60.0
#define P_PLANE 61.0
#define P_WAX 62.0
#define P_WIRE 63.0

const vec3 PARCEL = vec3(1.05, -1.62, 0.0);
const float PARCELR = 1.30;

// Several things here lie where they fell. Their turns were worked out beforehand and
// kept as quaternions; this takes a direction from the world into such a frame.
vec3 turnBy(vec3 v, vec4 q) { return v + 2.0 * cross(q.xyz, cross(q.xyz, v) + q.w * v); }

// Two things are planted in the parcel: the post, and a pencil for want of a lamp post.
// Both give a frame with the wood along y.
const vec3 POSTFOOT = vec3(1.03, -0.42, -0.18), POSTTOP = vec3(1.19, 0.665, -0.22);
vec3 alongPost(vec3 p) {
  const vec3 ax = normalize(POSTTOP - POSTFOOT), side = normalize(cross(ax, vec3(0.35, 0, 1)));
  p -= POSTFOOT;
  vec3 q = vec3(dot(p, side), dot(p, ax), dot(p, cross(side, ax)));
  q.x += 0.016 * sin(q.y * 3.4);
  return q;
}

const vec3 PENFOOT = vec3(0.32, -0.74, 0.41), PENTOP = vec3(0.140, 0.335, 0.45);

vec3 alongPencil(vec3 p) {
  const vec3 ax = normalize(PENTOP - PENFOOT), side = normalize(cross(ax, vec3(0.2, 0, 1)));
  p -= PENTOP;
  return vec3(dot(p, side), dot(p, ax), dot(p, cross(side, ax)));
}

// ---- the parcel -------------------------------------------------------------

// What is stuck to the paper, x to the right, y up, z out: four stamps, the postmark,
// the knot, a piece of tape.
const vec4 STUCK[8] = vec4[8](
  vec4(0.369, -0.189, -0.105, 0.904), vec4(0.368, -0.249, -0.060, 0.894), vec4(0.287, -0.196, -0.037, 0.937), vec4(0.244, -0.309, -0.140, 0.909),
  vec4(0.316, -0.067, 0.067, 0.944), vec4(0.429, -0.030, -0.051, 0.901), vec4(0.449, -0.162, -0.815, 0.328), vec4(0.166, -0.477, -0.853, 0.129));
const vec2 STAMPS = vec2(0.092, 0.114);

vec3 stuck(vec3 q, int i) {
  vec3 s = turnBy(q, STUCK[i]);
  s.xy *= PARCELR / max(s.z, 0.4);
  return s;
}

// Paper that has been round the world. Each fold is a straight crease that runs until
// another one stops it; near the post the sheet was gathered up in a fist.
// Leaves in gFold how close we are to a crease that has been rubbed pale.
const int NFOLD = 7;
const vec4 FOLD[7] = vec4[7](
  vec4(0.62, 0.55, 0.56, 1.35), vec4(-0.75, 0.42, 0.51, 1.75), vec4(0.20, -0.71, 0.67, 1.55), vec4(0.93, -0.22, 0.29, 2.30),
  vec4(-0.33, 0.88, 0.34, 2.90), vec4(-0.51, -0.36, 0.78, 3.70), vec4(0.48, 0.10, -0.87, 4.60));
float gFold;
float crumple(vec3 dir) {
  vec3 w = dir + 0.09 * vec3(noise(dir * 3.1), noise(dir * 3.1 + 9.0), noise(dir * 3.1 + 17.0));
  float h = 0.045;
  gFold = 0.0;
  for (int i = ZERO; i < NFOLD; i++) {
    float f = FOLD[i].w, u = dot(w, FOLD[i].xyz) * f + float(i) * 0.37, t = abs(fract(u) - 0.5);
    float amp = smoothstep(0.25, 0.70, noise(dir * 2.4 + float(i) * 5.0));
    h -= t * amp * 0.105 / f;
    gFold = max(gFold, amp * smoothstep(0.011, 0.002, t / f) * smoothstep(0.35, 0.65, noise(dir * 7.0 + float(i) * 3.0)));
  }
  float a = atan(dir.x, dir.z), far = acos(clamp(dir.y, -1.0, 1.0));
  float pleat = abs(fract(a * 2.55 + 0.5 * noise(vec3(a * 2.0, far * 2.0, 5.0))) - 0.5) - 0.5;
  return h + pleat * 0.10 * smoothstep(0.03, 0.22, far) * exp(-far * 2.0);
}

// Paper pushed aside by something coming through it: a torn lip, and the pull around it.
// `e` runs outwards from the middle of the hole.
float torn(vec2 e, float r) {
  float l = length(e), a = atan(e.y, e.x);
  float flap = noise(vec3(cos(a) * 2.2, sin(a) * 2.2, r * 90.0));
  return (0.010 + 0.030 * flap) * exp(-sq((l - r - 0.010 * flap) / 0.011)) - 0.022 * exp(-sq(l / (r * 1.7)));
}

// a stamp's outline, bitten all round by the perforating wheel
float perforated(vec2 p) {
  vec2 e = abs(p) - STAMPS;
  float d = max(e.x, e.y), u = e.x > e.y ? p.y : p.x;
  return max(d, 0.0042 - length(vec2((fract(u / 0.0135) - 0.5) * 0.0135, d)));
}

vec2 parcel(vec3 p, vec2 r) {
  vec3 q = p - PARCEL;
  float l = length(q), d = l - PARCELR;
  if (d - 0.05 > r.x) return r;
  if (d > 0.14) return vec2(d - 0.05, P_KRAFT);
  vec3 dir = q / l;

  // two turns of twine, and the way it holds the paper down
  vec3 k = turnBy(q, STUCK[5]);
  const vec2 A = vec2(0.16, 0.987), B = vec2(0.899, 0.438);
  vec2 off = vec2(dot(k.xy, vec2(A.y, -A.x)), dot(k.xy, vec2(B.y, -B.x)));
  vec2 on = vec2(atan(dot(k.xy, A), k.z), atan(dot(k.xy, B), k.z)) * PARCELR;
  off += 0.006 * vec2(sin(on.x * 5.0), sin(on.y * 4.0));
  float near = min(abs(off.x), abs(off.y));
  float puck = abs(off.x) < abs(off.y) ? on.x : on.y;
  float loose = smoothstep(0.012, 0.12, near), bulge = crumple(dir) + torn(alongPencil(p).xz, 0.060) + torn(alongPost(p).xz, 0.092);
  d -= mix(-0.008, bulge, loose) - 0.016 * exp(-near / 0.10) * (noise(vec3(puck * 20.0, near * 5.0, 3.0)) - 0.5);
  // where the sheet overlaps itself, and the tape that is meant to hold it
  vec3 t = stuck(q, 6);
  d -= 0.0065 * smoothstep(-0.0015, 0.0015, t.x + 0.02 * sin(t.y * 5.0)) * smoothstep(0.1, 0.5, t.z);
  vec2 o = vec2(d * 0.80, P_KRAFT);
  if (d < 0.05 && t.z > 0.5) {
    float e = max(abs(t.x) - 0.155 - 0.0035 * abs(fract(t.y / 0.011) - 0.5) * 2.0, abs(t.y) - 0.046);
    e = max(e, (t.x + t.y * 1.5 - 0.128 + 0.020 * noise2(t.xy * 70.0)) * 0.55);
    float curl = 2.2 * sq(max(t.x + t.y * 0.9 - 0.060, 0.0));
    e = max(e * 0.9, abs(d - 0.0030 - curl) - 0.0018) * 0.8;
    if (e < o.x) o = vec2(e, P_TAPE);
  }
  if (d < 0.10) {
    vec2 rad = vec2(length(vec2(dot(k.xy, A), k.z)), length(vec2(dot(k.xy, B), k.z))) - PARCELR - vec2(0.004, 0.012);
    for (int i = 0; i < 2; i++) {
      vec2 c = vec2(off[i], rad[i]);
      float t = length(c) - 0.0130 + 0.0030 * abs(sin(atan(c.y, c.x) * 1.5 + on[i] * 95.0));
      if (t * 0.8 < o.x) o = vec2(t * 0.8, P_TWINE);
    }
  }
  if (d < 0.06) {
    for (int i = ZERO; i < 4; i++) {
      vec3 s = stuck(q, i);
      if (s.z < 0.0) continue;
      float e = perforated(s.xy);
      if (e > 0.05) continue;
      // one corner of each has had enough of being a stamp
      vec2 c = s.xy * vec2(i == 1 || i == 2 ? 1.0 : -1.0, i < 2 ? 1.0 : -1.0) / STAMPS;
      float curl = 0.030 * sq(max(c.x + c.y - 1.15, 0.0));
      e = max(e * 0.9, abs(d - 0.0045 - curl) - 0.0022) * 0.8;
      if (e < o.x) o = vec2(e, P_STAMP + float(i) / 32.0);
    }
  }
  return o.x < r.x ? o : r;
}

// The bow, in the knot's own frame
vec2 bow(vec3 p, vec2 r) {
  vec3 q = turnBy(p - PARCEL, STUCK[5]) - vec3(0, 0, PARCELR + 0.012);
  float b = length(q) - 0.27;
  if (b > r.x) return r;
  if (b > 0.1) return vec2(b, P_TWINE);
  float d = sdEllipsoid(q - vec3(0.0, 0.0, 0.012), vec3(0.030, 0.024, 0.022));
  d = min(d, sdBezier(q, vec3(0.0, 0.0, 0.015), vec3(-0.15, 0.10, 0.075), vec3(-0.19, 0.01, 0.020), 0.011, 0.011));
  d = min(d, sdBezier(q, vec3(-0.19, 0.01, 0.020), vec3(-0.19, -0.05, 0.004), vec3(0.0, 0.0, 0.010), 0.011, 0.011));
  d = min(d, sdBezier(q, vec3(0.0, 0.0, 0.015), vec3(0.16, 0.07, 0.085), vec3(0.17, -0.03, 0.022), 0.011, 0.011));
  d = min(d, sdBezier(q, vec3(0.17, -0.03, 0.022), vec3(0.14, -0.09, 0.002), vec3(0.0, 0.0, 0.010), 0.011, 0.011));
  d = min(d, sdBezier(q, vec3(0.0, 0.0, 0.010), vec3(-0.05, -0.05, 0.030), vec3(-0.075, -0.19, -0.004), 0.011, 0.012));
  d = min(d, sdBezier(q, vec3(0.0, 0.0, 0.010), vec3(0.04, -0.07, 0.034), vec3(0.055, -0.165, 0.004), 0.011, 0.013));
  d += 0.0028 * sin((q.x + q.y * 1.4 + q.z) * 230.0);
  d *= 0.75;
  return d < r.x ? vec2(d, P_TWINE) : r;
}

// ---- the mailbox --------------------------------------------------------------

const vec3 BOXZ = normalize(vec3(0.66, -0.11, 0.75));                 // the way the door looks
const vec3 BOXX = normalize(cross(vec3(0.14, 1.0, -0.02), BOXZ));
const vec3 BOXY = cross(BOXZ, BOXX);
const float BOXW = 0.185, BOXH = 0.215, BOXL = 0.37;                  // half width, height of the straight wall, half length

vec3 inBox(vec3 p) { p -= POSTTOP; return vec3(dot(p, BOXX), dot(p, BOXY), dot(p, BOXZ) - 0.03); }

// the loaf-shaped end, seen from the front
float loaf(vec2 p) {
  p.y -= BOXH;
  return p.y > 0.0 ? length(p) - BOXW : max(abs(p.x) - BOXW, -(p.y + BOXH));
}

vec2 mailbox(vec3 p, vec2 r) {
  float ball = length(p - vec3(1.38, 0.42, 0.05)) - 1.02;
  if (ball > r.x) return r;
  if (ball > 0.2) return vec2(ball, P_TIMBER);
  // the post, and the bit of plank it holds the box up with
  vec3 q = alongPost(p);
  float d = sdRoundBox(q - vec3(0, 0.545, 0), vec3(0.054, 0.545, 0.050), 0.012);
  vec3 b = inBox(p);
  d = min(d, sdRoundBox(b - vec3(0.0, -0.019, -0.03), vec3(0.115, 0.016, 0.21), 0.006));
  if (d < 0.03) d -= 0.005 * noise(vec3(q.x * 60.0, q.y * 5.0, q.z * 60.0)) + 0.003 * noise(q * vec3(20.0, 3.0, 20.0));
  if (d < r.x) r = vec2(d * 0.9, P_TIMBER);

  float e = loaf(b.xy) + 0.007 * (noise(b * 7.0) - 0.5);                          // knocked about
  e -= 0.006 * exp(-sq((abs(b.z) - 0.295) / 0.013));
  float skin = max(abs(e) - 0.0045, abs(b.z) - BOXL);
  skin = min(skin, max(e, abs(b.z + BOXL) - 0.006));
  skin = min(skin, length(vec2(e, abs(b.z) - BOXL)) - 0.0105);
  // the door hangs open like a tongue
  vec3 k = b - vec3(0, 0.0, BOXL + 0.014);
  k = vec3(k.x, dot(k.yz, vec2(-0.565, 0.825)), dot(k.yz, vec2(0.825, 0.565)));
  k.z += 0.10 * k.x * k.x;
  float f = loaf(k.xy);
  skin = min(skin, min(max(f, abs(k.z) - 0.0045), length(vec2(f, k.z)) - 0.0085));
  skin = min(skin, sdRoundBox(k - vec3(0, BOXH + BOXW + 0.012, 0.012), vec3(0.030, 0.020, 0.004), 0.004));
  skin *= 0.92;
  if (skin < r.x) r = vec2(skin, P_ENAMEL);

  // the flag is up
  vec3 g = b - vec3(-BOXW - 0.012, 0.16, 0.255);
  g.yz = mat2(0.995, 0.0998, -0.0998, 0.995) * g.yz;
  d = sdRoundBox(g - vec3(0, 0.165, 0), vec3(0.0045, 0.185, 0.013), 0.003);
  d = min(d, sdRoundBox(g - vec3(0, 0.305, -0.078), vec3(0.0045, 0.050, 0.088), 0.003));
  d = min(d, sdRoundCylinder(g.yxz, 0.021, 0.010, 0.005));
  if (d < r.x) r = vec2(d, P_FLAG);
  return r;
}

// ---- envelopes ------------------------------------------------------------------

const int NENV = 45;
// where each one came to rest, and what kind it is
const vec4 ENV[45] = vec4[45](
  vec4(1.600, 0.470, 0.238, 1.000), vec4(1.494, 0.572, 0.239, 0.000), vec4(1.591, 0.596, 0.130, 2.000), vec4(1.616, 0.420, 0.325, 3.000),
  vec4(1.633, 0.529, 0.218, 0.000), vec4(1.475, 0.690, 0.166, 1.000), vec4(1.541, 0.717, 0.084, 0.000), vec4(1.561, 0.659, 0.193, 2.000),
  vec4(1.569, 0.568, 0.307, 0.000), vec4(1.450, 0.789, 0.107, 3.000), vec4(1.516, 0.816, 0.039, 1.000), vec4(1.531, 0.804, 0.134, 0.000),
  vec4(1.498, 0.897, 0.035, 2.000), vec4(1.439, 0.931, 0.053, 0.000), vec4(1.689, 0.500, 0.299, 1.000), vec4(1.859, 0.354, 0.330, 1.000),
  vec4(1.899, 0.120, 0.343, 2.000), vec4(1.874, -0.142, 0.338, 3.000), vec4(1.561, -0.433, 0.141, 0.000), vec4(1.682, -0.486, 0.241, 1.000),
  vec4(1.821, -0.573, 0.099, 0.000), vec4(1.541, -0.474, 0.421, 2.000), vec4(1.762, -0.598, 0.462, 3.000), vec4(1.923, -0.672, 0.341, 0.000),
  vec4(1.521, -0.426, 0.301, 1.000), vec4(1.662, -0.617, 0.622, 2.000), vec4(1.863, -0.727, 0.582, 0.000), vec4(1.501, -0.494, 0.562, 0.000),
  vec4(1.703, -0.483, 0.301, 1.000), vec4(1.600, -0.389, 0.260, 0.000), vec4(1.782, -0.524, 0.341, 3.000), vec4(1.652, -0.435, 0.442, 2.000),
  vec4(1.822, -0.575, 0.462, 0.000), vec4(1.599, -0.326, 0.360, 1.000), vec4(1.724, -0.397, 0.402, 0.000), vec4(2.004, -0.809, 0.461, 2.000),
  vec4(1.659, -0.298, 0.320, 0.000), vec4(1.762, -0.331, 0.277, 2.000), vec4(1.629, -0.282, 0.420, 0.000), vec4(1.722, -0.482, 0.504, 3.000),
  vec4(1.679, -0.242, 0.361, 1.000), vec4(1.740, -0.192, 0.381, 0.000), vec4(0.930, 0.520, 0.170, 2.000), vec4(1.301, -0.501, 0.662, 0.000),
  vec4(2.063, -0.800, 0.120, 2.000));
const vec4 ENVT[45] = vec4[45](
  vec4(0.104, -0.505, -0.562, 0.647), vec4(-0.315, -0.829, 0.449, -0.106), vec4(0.349, -0.446, -0.169, 0.807), vec4(0.240, -0.425, -0.322, 0.812),
  vec4(-0.178, -0.821, 0.443, -0.314), vec4(0.212, -0.477, -0.473, 0.710), vec4(-0.158, -0.565, -0.762, 0.276), vec4(-0.884, -0.137, 0.300, 0.332),
  vec4(-0.254, -0.342, -0.904, 0.020), vec4(0.427, -0.361, -0.331, 0.760), vec4(-0.050, -0.721, 0.642, -0.256), vec4(-0.080, -0.387, -0.802, 0.448),
  vec4(-0.810, 0.311, 0.281, -0.409), vec4(-0.175, 0.539, -0.803, 0.185), vec4(0.221, -0.495, -0.097, 0.835), vec4(-0.488, -0.079, -0.147, 0.857),
  vec4(0.354, 0.292, 0.254, 0.851), vec4(-0.300, -0.123, -0.361, 0.874), vec4(0.596, -0.263, -0.039, 0.758), vec4(-0.708, -0.280, 0.495, 0.418),
  vec4(0.240, -0.740, -0.491, 0.393), vec4(-0.254, -0.728, 0.635, 0.044), vec4(0.508, -0.243, 0.044, 0.825), vec4(-0.747, -0.116, 0.571, 0.319),
  vec4(0.334, -0.545, -0.595, 0.487), vec4(-0.859, -0.157, 0.285, 0.394), vec4(-0.073, -0.484, -0.678, 0.549), vec4(-0.771, -0.359, 0.318, 0.419),
  vec4(0.553, -0.290, 0.148, 0.767), vec4(-0.550, -0.420, 0.491, 0.529), vec4(-0.095, -0.635, -0.693, 0.329), vec4(-0.758, -0.464, 0.447, 0.096),
  vec4(0.393, -0.295, -0.109, 0.864), vec4(-0.542, -0.393, 0.225, 0.708), vec4(0.036, -0.544, -0.220, 0.809), vec4(-0.777, 0.103, 0.497, 0.373),
  vec4(0.343, -0.662, -0.658, 0.108), vec4(-0.307, 0.106, 0.786, 0.526), vec4(0.670, 0.022, -0.231, 0.705), vec4(-0.949, -0.174, 0.255, 0.060),
  vec4(0.215, -0.616, -0.758, -0.021), vec4(-0.740, -0.285, 0.251, 0.555), vec4(0.421, -0.315, -0.277, 0.804), vec4(0.158, -0.515, -0.753, 0.379),
  vec4(-0.719, -0.189, 0.608, 0.278));

vec2 envSize(int i) { return vec2(0.100, 0.068) + vec2(0.014, 0.010) * fract(float(i) * vec2(0.618, 0.377)); }

vec2 lot(vec3 p, vec2 r, vec4 ball, int from, int to) {
  float b = length(p - ball.xyz) - ball.w;
  if (b > r.x) return r;
  if (b > 0.15) return vec2(b, P_ENVELOPE);
  for (int i = from; i < to; i++) {
    b = length(p - ENV[i].xyz) - 0.140;
    if (b > r.x) continue;
    if (b > 0.1) { r = vec2(b, P_ENVELOPE); continue; }
    vec3 q = turnBy(p - ENV[i].xyz, ENVT[i]);
    vec2 s = envSize(i);
    // more in the middle than at the edges
    float fat = 0.0020 + 0.0026 * sat(1.0 - dot(q.xy / s, q.xy / s));
    float d = sdRoundBox(q, vec3(s, fat + 0.001), 0.001) * 0.95;
    if (d < r.x) r = vec2(d, P_ENVELOPE + float(i) / 32.0);
    float kind = ENV[i].w;
    if (kind == 0.0 || kind == 3.0) {
      d = sdEllipsoid(q - vec3(0.002, -0.012, 0.005), vec3(0.0175, 0.0165, 0.0060)) - 0.0012 * noise(q * 160.0);
      if (d < r.x) r = vec2(d * 0.9, P_WAX);
    }
  }
  return r;
}

// Stuffed in the mouth of the box, on their way down, in a heap, on somebody's head, and gone astray
vec2 envelopes(vec3 p, vec2 r) {
  r = lot(p, r, vec4(1.47, 0.60, 0.19, 0.50), 0, 15);
  r = lot(p, r, vec4(1.75, -0.05, 0.48, 0.45), 15, 18);
  r = lot(p, r, vec4(1.70, -0.52, 0.36, 0.55), 18, 42);
  r = lot(p, r, vec4(0.93, 0.52, 0.17, 0.16), 42, 43);
  return lot(p, r, vec4(1.68, -0.62, 0.40, 0.65), 43, 45);
}

// ---- paper planes ------------------------------------------------------------------

float dot2(vec3 v) { return dot(v, v); }
float sheet(vec3 p, vec3 a, vec3 b, vec3 c, float th) {
  vec3 ba = b - a, pa = p - a, cb = c - b, pb = p - b, ac = a - c, pc = p - c, n = cross(ba, ac);
  float in3 = sign(dot(cross(ba, n), pa)) + sign(dot(cross(cb, n), pb)) + sign(dot(cross(ac, n), pc));
  return sqrt(in3 < 2.0
    ? min(min(dot2(ba * sat(dot(ba, pa) / dot2(ba)) - pa), dot2(cb * sat(dot(cb, pb) / dot2(cb)) - pb)), dot2(ac * sat(dot(ac, pc) / dot2(ac)) - pc))
    : sq(dot(n, pa)) / dot2(n)) - th;
}

// Folded from a sheet of letter paper; the nose points along +z
float plane(vec3 p) {
  p.x = abs(p.x);
  float d = sheet(p, vec3(0.003, 0.0, 0.19), vec3(0.118, 0.036, -0.13), vec3(0.008, 0.0, -0.13), 0.0018);
  return min(d, sheet(p, vec3(0.002, 0.0, 0.19), vec3(0.007, 0.0, -0.13), vec3(0.002, -0.058, -0.12), 0.0018));
}

// ---- a pencil, for want of a lamp post -----------------------------------------------

vec2 pencil(vec3 p, vec2 r) {
  vec3 q = alongPencil(p);
  float R = length(q.xz);
  if (max(R - 0.25, abs(q.y + 0.5) - 0.75) > r.x) return r;
  vec2 h = abs(q.xz);
  float hex = max(h.x * 0.866 + h.y * 0.5, h.y) - 0.040;
  // somebody has been chewing it
  for (int i = ZERO; i < 5; i++) {
    vec4 b = cellRnd(vec3(float(i), 23.0, 5.0));
    hex = smax(hex, 0.021 - length((q - vec3(cos(b.x * 6.28) * 0.050, -0.20 - 0.16 * b.y, sin(b.x * 6.28) * 0.050)) * vec3(1.0, 1.5, 1.0)), 0.006);
  }
  float d = max(hex, max(q.y + 0.13, -1.2 - q.y)) - 0.002;
  if (d < r.x) r = vec2(d, P_PENCIL);
  d = sdRoundCylinder(q + vec3(0, 0.085, 0), 0.042 + 0.0018 * sin(q.y * 260.0) * step(abs(q.y + 0.085), 0.034), 0.048, 0.003);
  d = min(d, sdRoundCylinder(q + vec3(0, 0.008, 0), 0.038, 0.036, 0.014));
  return d < r.x ? vec2(d, P_PENCIL) : r;
}

// ---- surfaces ----------------------------------------------------------------------

// Nobody can read it, but it is clearly handwriting. One line per unit of y.
float scribble(vec2 p, float seed) {
  float row = floor(p.y), y = p.y - row - 0.5, x = p.x + 7.0 * hash11(row + seed);
  float word = smoothstep(0.30, 0.38, noise2(vec2(x * 0.85, row * 3.0 + seed)));
  float tall = 0.10 + 0.10 * noise2(vec2(x * 3.1, row + 9.0)) + 0.34 * pow(noise2(vec2(x * 2.3, row * 5.0 + 2.0)), 4.0);
  float pen = sin(x * 13.0 + 4.0 * noise2(vec2(x * 1.9, row + 31.0))) * tall;
  return smoothstep(0.085, 0.030, abs(y + 0.1 - pen)) * word;
}

// Fine lines, thicker where the picture is darker
float engrave(vec2 p, float tone) { return smoothstep(-0.18, 0.18, tone - abs(fract(p.y / 0.0068) - 0.5) * 2.0); }

vec3 stampPaint(vec2 p, int i) {
  const vec3 cream = pow(vec3(240.0, 226.0, 198.0) / 255.0, vec3(2.2));
  vec3 c = i == 0 ? rgb(38.0, 62.0, 112.0) : (i == 1 ? rgb(164.0, 58.0, 40.0) : (i == 2 ? rgb(34.0, 104.0, 98.0) : rgb(150.0, 98.0, 26.0)));
  vec2 b = STAMPS - vec2(0.013);
  float panel = sdBox2(p, b);
  // the picture sits in an arch, the price below
  vec2 q = p - vec2(0.0, 0.014);
  float arch = max(sdBox2(q - vec2(0, -0.010), vec2(b.x - 0.010, 0.066)), -1.0);
  float tone = 0.62 + 0.25 * sat(-q.y / 0.08), pic = 1.0;
  if (i == 0) {
    pic = max(length(q) - 0.046, 0.040 - length(q - vec2(0.022, 0.012)));
    for (int k = 0; k < 5; k++) { vec4 h = cellRnd(vec3(float(k), 4.0, 8.0)); pic = min(pic, length(q - (h.xy - 0.5) * vec2(0.13, 0.11)) - 0.0028); }
  } else if (i == 1) pic = sdStar5(q, 0.056, 0.46);
  else if (i == 2) {
    pic = sdBox2(q + vec2(0, 0.034), vec2(0.026, 0.010));
    pic = min(pic, sdBox2(q - vec2(0, 0.027), vec2(0.024 - 0.6 * max(q.y - 0.024, 0.0), 0.006)));
    pic = min(pic, abs(length(q * vec2(1.25, 1.0) - vec2(0, -0.002)) - 0.026) - 0.0022);
    pic = min(pic, max(abs(length(q - vec2(0, 0.036)) - 0.020) - 0.0018, 0.030 - q.y));
    pic = min(pic, sdEllipsoid(vec3(q - vec2(0, -0.006), 0), vec3(0.006, 0.015, 0.01)));
  } else {
    vec2 l = rot(0.6) * q; float t = (l.y + 0.055) / 0.11;
    pic = max(abs(l.x) - 0.034 * sin(PI * pow(sat(t), 0.75)), max(-t, t - 1.0) * 0.11);
    pic = max(pic, 0.0016 - abs(l.x));
    pic = min(pic, max(abs(l.x) - 0.0022, abs(l.y + 0.062) - 0.016));
  }
  float dark = engrave(p + vec2(0, 0.0014 * sin(p.x * 90.0)), tone);
  dark = mix(dark, engrave(p.yx, 0.16), smoothstep(0.0006, -0.0006, pic));
  dark = mix(dark, 1.0, smoothstep(0.0014, 0.0004, abs(pic)));
  dark = mix(0.92, dark, smoothstep(0.0006, -0.0006, arch));
  dark = max(dark, smoothstep(0.0022, 0.0010, abs(arch)));
  dark *= 1.0 - ink(5 + i, p + vec2(0, 0.080), 0.0185);
  dark *= smoothstep(0.0008, -0.0008, panel);
  dark *= 0.80 + 0.35 * noise2(p * 300.0);
  return mix(cream, c, sat(dark));
}

// A round mark, and five wavy lines so nobody uses the stamps again
float postmark(vec2 p) {
  float r = length(p), k = 0.0;
  k = max(k, smoothstep(0.0040, 0.0022, abs(r - 0.150)));
  k = max(k, smoothstep(0.0032, 0.0016, abs(r - 0.092)));
  k = max(k, ink(0, vec2(atan(p.x, p.y) * 0.121, r - 0.121), 0.042));
  k = max(k, ink(1, vec2(atan(p.x, -p.y) * 0.121, 0.121 - r), 0.042));
  k = max(k, ink(2, p, 0.0305));
  float w = abs(fract((p.y + 0.010 * sin(p.x * 34.0)) / 0.042) - 0.5) * 0.042;
  k = max(k, smoothstep(0.0042, 0.0024, w) * step(0.155, p.x) * step(abs(p.y), 0.105) * step(p.x, 0.56));
  return k * smoothstep(0.30, 0.52, noise2(p * 26.0 + 5.0) * 0.6 + noise2(p * 130.0) * 0.4 + 0.17);
}

// Stencilled on by somebody who had never met a planet
float thisWayUp(vec2 p) {
  float k = ink(15, p + vec2(0.0, 0.052), 0.082);
  vec2 a = p - vec2(0.0, 0.060);
  float arrow = min(max(abs(a.x) * 0.86 + a.y * 0.5 - 0.032, -a.y - 0.002), max(abs(a.x) - 0.013, abs(a.y + 0.024) - 0.030));
  k = max(k, smoothstep(0.0010, -0.0010, arrow));
  return k * smoothstep(0.28, 0.50, noise2(p * 34.0) * 0.6 + noise2(p * 150.0) * 0.4 + 0.12);
}

float postFuzz(float id) { return id == P_TWINE ? 0.006 : 0.0; }

Mat postMat(vec3 p, inout vec3 n, float id) {
  vec3 q = p - PARCEL;
  if (id >= P_KRAFT && id <= P_TAPE) {
    vec3 dir = normalize(q);
    Mat m;
    crumple(dir);
    if (id == P_KRAFT) {
      float fib = noise(p * vec3(70.0, 190.0, 70.0)), blot = fbm(dir * 5.0, 3);
      vec3 c = mix(rgb(172.0, 130.0, 90.0), rgb(200.0, 160.0, 116.0), fib * 0.25 + blot * 0.75);
      c = mix(c, rgb(236.0, 210.0, 172.0), gFold * 0.60);
      c = mix(c, rgb(120.0, 86.0, 58.0), smoothstep(0.70, 0.86, noise(p * vec3(90.0, 90.0, 260.0))) * 0.45);
      m = newMat(c);
      m.rough = 0.50; m.spec = 0.045;
      // somebody has sat on it as well
      vec3 v = voronoi(dir * 11.0 + 0.8 * vec3(noise(dir * 6.0), noise(dir * 6.0 + 9.0), noise(dir * 6.0 + 17.0)));
      float hard = smoothstep(0.30, 0.62, noise(dir * 3.0 + 4.0));
      n = normalize(n + (hash13(v.z * 917.0) - 0.5) * 0.26 * hard + (vec3(noise(p * 34.0), noise(p * 34.0 + 9.0), noise(p * 34.0 + 17.0)) - 0.5) * 0.10);
      m.alb *= 1.0 + 0.22 * hard * smoothstep(0.07, 0.0, v.y - v.x);
    } else if (id == P_TAPE) {
      vec3 t = stuck(q, 6);
      m = newMat(mix(rgb(196.0, 142.0, 66.0), rgb(222.0, 176.0, 98.0), noise2(t.xy * vec2(9.0, 60.0))) * (0.75 + 0.25 * smoothstep(0.046, 0.040, abs(t.y))));
      m.rough = 0.40; m.spec = 0.05;
    } else {
      int i = int((id - P_STAMP) * 32.0 + 0.5);
      m = newMat(stampPaint(stuck(q, i).xy, i));
      m.rough = 0.5; m.spec = 0.03;
    }
    vec3 s = stuck(q, 4);
    if (s.z > 0.0) m.alb = mix(m.alb, rgb(24.0, 24.0, 44.0), postmark(s.xy) * 0.86);
    s = stuck(q, 7);
    if (s.z > 0.0) m.alb = mix(m.alb, rgb(120.0, 34.0, 26.0), thisWayUp(s.xy) * 0.80);
    return m;
  }
  if (id == P_TWINE) { Mat m = newMat(rgb(224.0, 198.0, 152.0) * (0.7 + 0.5 * noise(p * 140.0))); m.spec = 0.0; return m; }
  if (id == P_ENAMEL) {
    vec3 b = inBox(p);
    float wear = fbm(b * 15.0 + 3.0, 4), fine = noise(b * 70.0);
    vec3 c = mix(rgb(182.0, 44.0, 34.0), rgb(206.0, 84.0, 62.0), smoothstep(0.35, 0.75, fbm(b * 3.0, 3)));
    if (b.x < -0.10 && abs(b.z) < BOXL) {
      float t = max(ink(3, b.zy - vec2(-0.055, 0.142), 0.100), ink(4, b.zy - vec2(-0.055, 0.060), 0.052));
      c = mix(c, rgb(240.0, 222.0, 186.0), t * smoothstep(0.26, 0.40, noise(b * 45.0) + 0.16));
    }
    // enamel goes first at the edges and where things have hit it
    float edge = min(abs(abs(b.z) - BOXL), abs(b.y) + 0.01), chip = wear + 0.12 * exp(-edge * 40.0) + 0.05 * fine;
    if (b.x < 0.0) chip -= 0.09 * smoothstep(0.32, 0.24, abs(b.z + 0.055)) * smoothstep(0.02, 0.05, b.y);
    Mat m = newMat(c);
    m.rough = 0.24 + 0.3 * wear; m.spec = 0.05;
    m.alb = mix(m.alb, rgb(214.0, 196.0, 170.0), smoothstep(0.690, 0.698, chip));
    float bare = smoothstep(0.708, 0.716, chip);
    m.alb = mix(m.alb, mix(rgb(70.0, 58.0, 58.0), rgb(140.0, 78.0, 44.0), noise(b * 30.0)), bare);
    m.rough = mix(m.rough, 0.6, bare);
    return m;
  }
  if (id == P_FLAG) {
    float wear = fbm(p * 16.0, 3);
    Mat m = newMat(mix(rgb(238.0, 176.0, 56.0), rgb(104.0, 78.0, 62.0), smoothstep(0.62, 0.66, wear)));
    m.rough = 0.35; m.spec = 0.05;
    return m;
  }
  if (id == P_TIMBER) {
    vec3 k = alongPost(p);
    float g = noise(vec3(k.x * 60.0, k.y * 5.0, k.z * 60.0)), ring = fbm(vec3(k.x * 14.0, k.y * 1.3, k.z * 14.0), 3);
    Mat m = newMat(mix(rgb(82.0, 62.0, 54.0), rgb(168.0, 142.0, 118.0), g * 0.6 + ring * 0.5));
    m.rough = 0.75;
    return m;
  }
  if (id == P_PENCIL) {
    vec3 k = alongPencil(p);
    Mat m = newMat(rgb(236.0, 170.0, 44.0));
    m.rough = 0.28; m.spec = 0.05;
    if (k.y > -0.037) { m = newMat(rgb(214.0, 122.0, 112.0) * (0.75 + 0.4 * noise(p * 70.0))); }
    else if (k.y > -0.133) { m = newMat(rgb(214.0, 170.0, 104.0)); m.metal = 1.0; m.rough = 0.34; }
    else {
      float bare = smoothstep(0.62, 0.66, fbm(k * vec3(40.0, 14.0, 40.0), 3));
      m.alb = mix(m.alb, rgb(206.0, 158.0, 112.0), bare); m.rough = mix(m.rough, 0.7, bare);
    }
    return m;
  }
  if (id == P_WIRE) { Mat m = newMat(rgb(190.0, 190.0, 196.0)); m.metal = 1.0; m.rough = 0.3; return m; }
  if (id == P_LETTER) { Mat m = newMat(rgb(246.0, 234.0, 208.0)); m.spec = 0.0; m.trans = 0.45; m.thick = 0.008; return m; }
  if (id == P_PLANE) { Mat m = newMat(rgb(242.0, 232.0, 212.0)); m.spec = 0.0; m.trans = 0.35; m.thick = 0.006; return m; }
  if (id == P_WAX) { Mat m = newMat(rgb(150.0, 30.0, 32.0)); m.rough = 0.22; m.spec = 0.06; return m; }
  if (id >= P_ENVELOPE && id < P_LETTER) {
    int i = int((id - P_ENVELOPE) * 32.0 + 0.5);
    vec3 e = turnBy(p - ENV[i].xyz, ENVT[i]);
    vec2 s = envSize(i), a = abs(e.xy);
    float kind = ENV[i].w;
    vec3 c = kind < 1.5 ? rgb(240.0, 224.0, 192.0) : (kind < 2.5 ? rgb(230.0, 232.0, 226.0) : rgb(166.0, 194.0, 212.0));
    c *= 0.88 + 0.14 * noise(vec3(e.xy * 70.0, float(i)));
    if (e.z > 0.0) {
      // the flap, and the two seams under it
      float flap = (e.y - s.y + (s.x - a.x) * (s.y + 0.012) / s.x) * 0.80, seam = (e.y + s.y - (s.x - a.x) * (s.y - 0.006) / s.x) * 0.80;
      c *= 1.0 - 0.55 * smoothstep(0.0016, 0.0004, abs(flap)) - 0.22 * smoothstep(0.012, 0.0, -flap) * step(flap, 0.0);
      c *= 1.0 - 0.28 * smoothstep(0.0014, 0.0004, abs(seam)) * step(flap, 0.0);
    } else {
      vec2 f = vec2(-e.x, e.y);
      float st = sdBox2(f - s + vec2(0.024, 0.027), vec2(0.0145, 0.0175));
      vec3 sc = rgb(150.0, 60.0, 44.0) * (0.7 + 0.6 * hash11(float(i)));
      c = mix(c, i % 3 == 0 ? rgb(44.0, 96.0, 102.0) : sc, smoothstep(0.0006, -0.0006, st + 0.003));
      vec2 w = (f - vec2(0.008, -0.010)) / 0.0165;
      if (abs(w.y) < 1.5) c = mix(c, rgb(40.0, 40.0, 72.0), scribble(w + 1.5, float(i)) * step(abs(w.x), 2.6 - 0.4 * w.y) * 0.85);
    }
    if (kind == 2.0) {
      float edge = min(s.x - a.x, s.y - a.y), u = fract((e.x + e.y) * 17.0);
      vec3 st = u < 0.25 ? rgb(186.0, 52.0, 44.0) : (u > 0.5 && u < 0.75 ? rgb(44.0, 74.0, 134.0) : c);
      c = mix(c, st, smoothstep(0.0092, 0.0084, edge));
    }
    Mat m = newMat(c);
    m.spec = 0.0; m.trans = 0.18; m.thick = 0.014;
    return m;
  }
  return newMat(vec3(0.5));
}
