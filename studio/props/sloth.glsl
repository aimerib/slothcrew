// ---------------------------------------------------------------------------
// sloth.glsl: the traveller.
// A wool-covered puppet about one unit tall, standing at the origin, facing +z,
// his left hand on the +x side. Pose him in sceneInit(): start from slothRest(),
// move what you like, then call slothRig(). Elbows and knees sort themselves out.
// Material ids used: 1 to 9.
// ---------------------------------------------------------------------------

#define S_FUR 1.0
#define S_FACE 2.0
#define S_EYE 3.0
#define S_NOSE 4.0
#define S_CLAW 5.0
#define S_LID 6.0
#define S_MOUTH 7.0
#define S_SCARF 8.0
#define S_BROW 9.0

struct Sloth {
  vec3 hip, chest, head;   // joint positions
  vec3 headAng;            // pitch (+ looks down), yaw (+ to his left), roll
  vec3 handL, handR;       // wrists
  vec3 footL, footR;       // ankles
  vec3 poleHL, poleHR;     // which way the elbows point
  vec3 poleFL, poleFR;     // and the knees
  vec3 clawHL, clawHR;     // which way the claws reach
  vec3 clawFL, clawFR;
  vec3 wideHL, wideHR;     // the line the three claws stand along (flip to curl the other way)
  vec3 wideFL, wideFR;
  vec2 gaze;               // where the eyes point, about -1..1
  float curl;              // how far the claws hook round
  float lid;               // 0 wide awake, 1 asleep
  float smile;             // 0 flat, 1 content
  float wind;              // swing of the scarf's tail, about -1..1
};

// Where each joint is kept once the pose is set (see SETMARK in head.glsl)
#ifndef SLOTH_AT
#define SLOTH_AT 0
#endif
#define SLM(i) MARK(SLOTH_AT + i)
#define SL_hip SLM(0).xyz
#define SL_chest SLM(1).xyz
#define SL_head SLM(2).xyz
#define SL_headM mat3(SLM(3).xyz, SLM(4).xyz, SLM(5).xyz)
#define SL_handL SLM(6).xyz
#define SL_handR SLM(7).xyz
#define SL_footL SLM(8).xyz
#define SL_footR SLM(9).xyz
#define SL_elbL SLM(10).xyz
#define SL_elbR SLM(11).xyz
#define SL_kneL SLM(12).xyz
#define SL_kneR SLM(13).xyz
#define SL_shoL SLM(14).xyz
#define SL_shoR SLM(15).xyz
#define SL_hipL SLM(16).xyz
#define SL_hipR SLM(17).xyz
#define SL_clawHL SLM(18).xyz
#define SL_clawHR SLM(19).xyz
#define SL_clawFL SLM(20).xyz
#define SL_clawFR SLM(21).xyz
#define SL_wideHL SLM(23).xyz
#define SL_wideHR SLM(24).xyz
#define SL_wideFL SLM(25).xyz
#define SL_wideFR SLM(26).xyz
#define SL_neck SLM(27).xyz
#define SL_neckM mat3(SLM(28).xyz, SLM(29).xyz, SLM(30).xyz)
#define SL_curl SLM(0).w
#define SL_lid SLM(1).w
#define SL_smile SLM(2).w
#define SL_gaze vec2(SLM(3).w, SLM(4).w)
#define SL_wind SLM(5).w
#define SL_mid SLM(22).xyz
#define SL_reach SLM(22).w

Sloth slothRest() {
  Sloth s;
  s.hip = vec3(0, 0.25, 0); s.chest = vec3(0, 0.47, 0.0); s.head = vec3(0, 0.76, 0.05);
  s.headAng = vec3(0);
  s.handL = vec3(0.27, 0.14, 0.10); s.handR = vec3(-0.27, 0.14, 0.10);
  s.footL = vec3(0.13, 0.06, 0.08); s.footR = vec3(-0.13, 0.06, 0.08);
  s.poleHL = vec3(1, 0, -0.8); s.poleHR = vec3(-1, 0, -0.8);
  s.poleFL = vec3(0.5, 0, 1); s.poleFR = vec3(-0.5, 0, 1);
  s.clawHL = vec3(0.1, -1, 0.25); s.clawHR = vec3(-0.1, -1, 0.25);
  s.clawFL = vec3(0.12, -0.25, 1); s.clawFR = vec3(-0.12, -0.25, 1);
  s.wideHL = vec3(0.35, 0, 1); s.wideHR = vec3(0.35, 0, -1);
  s.wideFL = vec3(-1, 0, 0.12); s.wideFR = vec3(-1, 0, -0.12);
  s.gaze = vec2(0);
  s.curl = 0.6; s.lid = 0.34; s.smile = 1.0; s.wind = 0.0;
  return s;
}

const float ARM1 = 0.33, ARM2 = 0.35, LEG1 = 0.19, LEG2 = 0.20;

void slothRig(Sloth s) {
  vec3 spine = normalize(s.chest - s.hip);
  vec3 side = normalize(cross(spine, vec3(0, 0, 1)) + vec3(1e-4, 0, 0));
  if (side.x < 0.0) side = -side;
  vec3 shoL = s.chest + side * 0.118 + spine * 0.045;
  vec3 shoR = s.chest - side * 0.118 + spine * 0.045;
  vec3 hipL = s.hip + side * 0.090 - spine * 0.05;
  vec3 hipR = s.hip - side * 0.090 - spine * 0.05;
  float cx = cos(s.headAng.x), sx = sin(s.headAng.x);
  float cy = cos(s.headAng.y), sy = sin(s.headAng.y);
  float cz = cos(s.headAng.z), sz = sin(s.headAng.z);
  mat3 M = mat3(cy, 0, -sy, 0, 1, 0, sy, 0, cy) * mat3(1, 0, 0, 0, cx, sx, 0, -sx, cx) * mat3(cz, sz, 0, -sz, cz, 0, 0, 0, 1);
  vec3 mid = mix(s.hip, s.head, 0.55);
  float reach = max(max(length(s.handL - mid), length(s.handR - mid)), max(length(s.footL - mid), length(s.footR - mid)));
  // The scarf sits square on the neck.
  vec3 ny = normalize(s.head - s.chest), nx = normalize(side - ny * dot(side, ny));
  SETMARK(SLOTH_AT + 0, vec4(s.hip, s.curl));
  SETMARK(SLOTH_AT + 1, vec4(s.chest, s.lid));
  SETMARK(SLOTH_AT + 2, vec4(s.head, s.smile));
  SETMARK(SLOTH_AT + 3, vec4(M[0], s.gaze.x));
  SETMARK(SLOTH_AT + 4, vec4(M[1], s.gaze.y));
  SETMARK(SLOTH_AT + 5, vec4(M[2], s.wind));
  SETMARK(SLOTH_AT + 6, vec4(s.handL, 0));
  SETMARK(SLOTH_AT + 7, vec4(s.handR, 0));
  SETMARK(SLOTH_AT + 8, vec4(s.footL, 0));
  SETMARK(SLOTH_AT + 9, vec4(s.footR, 0));
  SETMARK(SLOTH_AT + 10, vec4(elbow(shoL, s.handL, ARM1, ARM2, s.poleHL), 0));
  SETMARK(SLOTH_AT + 11, vec4(elbow(shoR, s.handR, ARM1, ARM2, s.poleHR), 0));
  SETMARK(SLOTH_AT + 12, vec4(elbow(hipL, s.footL, LEG1, LEG2, s.poleFL), 0));
  SETMARK(SLOTH_AT + 13, vec4(elbow(hipR, s.footR, LEG1, LEG2, s.poleFR), 0));
  SETMARK(SLOTH_AT + 14, vec4(shoL, 0));
  SETMARK(SLOTH_AT + 15, vec4(shoR, 0));
  SETMARK(SLOTH_AT + 16, vec4(hipL, 0));
  SETMARK(SLOTH_AT + 17, vec4(hipR, 0));
  SETMARK(SLOTH_AT + 18, vec4(normalize(s.clawHL), 0));
  SETMARK(SLOTH_AT + 19, vec4(normalize(s.clawHR), 0));
  SETMARK(SLOTH_AT + 20, vec4(normalize(s.clawFL), 0));
  SETMARK(SLOTH_AT + 21, vec4(normalize(s.clawFR), 0));
  SETMARK(SLOTH_AT + 22, vec4(mid, max(reach + 0.24, 0.66)));
  SETMARK(SLOTH_AT + 23, vec4(normalize(s.wideHL), 0));
  SETMARK(SLOTH_AT + 24, vec4(normalize(s.wideHR), 0));
  SETMARK(SLOTH_AT + 25, vec4(normalize(s.wideFL), 0));
  SETMARK(SLOTH_AT + 26, vec4(normalize(s.wideFR), 0));
  SETMARK(SLOTH_AT + 27, vec4(mix(s.chest, s.head, 0.36), 0));
  SETMARK(SLOTH_AT + 28, vec4(nx, 0));
  SETMARK(SLOTH_AT + 29, vec4(ny, 0));
  SETMARK(SLOTH_AT + 30, vec4(cross(nx, ny), 0));
}

// Combed wool: noise stretched along the lie of the coat
float comb(vec3 p, vec3 dir, float k) {
  vec3 q = p * k;
  q -= dir * dot(q, dir) * 0.86;
  return noise(q) * 0.62 + noise(q * 2.3 + 5.1) * 0.38;
}

// Stocking stitch, measured in stitches
float knit(vec2 u) {
  float col = abs(fract(u.x) - 0.5) * 2.0;
  float row = fract(u.y + col * 0.62);
  float leg = 1.0 - sq(abs(col - 0.5) * 2.0);
  return leg * smoothstep(0.0, 0.42, row) * smoothstep(1.0, 0.52, row);
}

// Three hooked claws at the end of a limb
float claws(vec3 p, vec3 wrist, vec3 dir, vec3 wide, float len) {
  float d = 1e3, curl = SL_curl;
  wide = normalize(wide - dir * dot(wide, dir));
  vec3 bend = cross(dir, wide);
  for (int i = ZERO; i < 3; i++) {
    float s = float(i) - 1.0;
    vec3 a = wrist + wide * s * 0.029 + dir * 0.022;
    vec3 b = a + dir * len * (0.66 - 0.06 * abs(s)) + wide * s * 0.010 + bend * len * 0.02;
    vec3 c = a + dir * len * (1.0 - 0.55 * curl - 0.06 * abs(s)) + wide * s * 0.014 + bend * len * 0.80 * curl;
    d = min(d, sdBezier(p, a, b, c, 0.0150, 0.0045));
  }
  return d;
}

float slothLimb(vec3 p, vec3 a, vec3 e, vec3 w, float r0, float r1, float r2) {
  float d1 = sdCone(p, a, e, r0, r1);
  float d2 = sdCone(p, e, w, r1, r2);
  float d = smin(d1, d2, 0.045);
  // a shaggy cuff at the wrist
  d = smin(d, length(p - w) - r2 * 1.12, 0.03);
  if (d < 0.06) {
    vec3 dir = d1 < d2 ? normalize(e - a) : normalize(w - e);
    d -= (comb(p, dir, 34.0) - 0.42) * 0.026;
  }
  return d;
}

// Position in head space, where the face is painted
vec3 slothHead(vec3 p) { return (p - SL_head) * SL_headM; }

float faceOpening(vec3 h) {
  // A heart: the fringe dips in the middle.
  float d = sdEllipsoid(h - vec3(0, -0.018, 0.178), vec3(0.166, 0.140, 0.130));
  return d + 0.030 * exp(-sq(h.x / 0.040)) * smoothstep(0.05, 0.13, h.y);
}

vec2 slothFaceMap(vec3 h, vec2 r) {
  vec3 he = vec3(abs(h.x), h.yz);

  // the coat: a round hood of wool, combed outwards from the face
  float hood = sdEllipsoid(h - vec3(0, 0.016, -0.018), vec3(0.236, 0.214, 0.216));
  hood = smin(hood, sdSphere(he - vec3(0.150, -0.085, 0.045), 0.070), 0.09);   // jowls
  if (hood < 0.10) {
    hood -= (comb(h, normalize(vec3(h.xy * 1.2, -0.55)), 28.0) - 0.40) * 0.034;
    // the tuft that never lies down, and a parted fringe
    float t = sdBezier(h, vec3(0.0, 0.19, 0.01), vec3(0.01, 0.275, 0.03), vec3(0.075, 0.268, 0.07), 0.038, 0.007);
    t = min(t, sdBezier(h, vec3(-0.03, 0.18, 0.01), vec3(-0.045, 0.250, 0.03), vec3(-0.088, 0.238, 0.05), 0.032, 0.007));
    t = min(t, sdBezier(he, vec3(0.012, 0.170, 0.130), vec3(0.030, 0.158, 0.205), vec3(0.084, 0.108, 0.212), 0.028, 0.006));
    t = min(t, sdBezier(he, vec3(0.055, 0.165, 0.110), vec3(0.088, 0.142, 0.180), vec3(0.142, 0.070, 0.180), 0.026, 0.006));
    t -= (comb(h, normalize(vec3(sign(h.x) * 0.8, -0.5, 0.4)), 44.0) - 0.4) * 0.014;
    hood = smin(hood, t, 0.032);
  }

  // the face sits inside it, like someone looking out of a warm coat
  float face = sdEllipsoid(h - vec3(0, -0.020, 0.105), vec3(0.178, 0.150, 0.113));
  face = smin(face, sdEllipsoid(h - vec3(0, -0.064, 0.192), vec3(0.080, 0.056, 0.056)), 0.070);
  face = smin(face, sdSphere(he - vec3(0.098, -0.072, 0.158), 0.046), 0.070);  // cheeks
  face = smax(face, -sdSphere(he - vec3(0.083, 0.020, 0.252), 0.046), 0.030);   // hollows for the eyes
  // the mouth: one pressed line, turned up at the ends
  bool front = h.z > 0.10;
  vec3 mo = h - vec3(0, -0.099, 0);
  float line = abs(mo.y - SL_smile * (3.0 * mo.x * mo.x + 60.0 * sq(mo.x * mo.x)));
  float mouth = max(line, abs(mo.x) - 0.074);
  if (front) face += smoothstep(0.013, 0.0, mouth) * 0.0085;
  face -= (noise(h * 60.0) - 0.5) * 0.003;

  float coat = smax(hood, -faceOpening(h), 0.030);
  if (coat < r.x) r = vec2(smin(coat, r.x, 0.05), S_FUR);
  else r.x = smin(coat, r.x, 0.05);
  if (face < r.x) r = vec2(face, (front && mouth < 0.0036) ? S_MOUTH : S_FACE);

  // eyes: glass beads under felt lids
  vec3 ec = vec3(0.083, 0.014, 0.200), q = he - ec;
  float eye = length(q) - 0.0430;
  if (eye < r.x) r = vec2(eye, S_EYE);
  float shell = abs(length(q) - 0.0465) - 0.0030;
  float a = mix(1.05, -1.0, SL_lid);
  float upper = smax(shell, dot(q, normalize(vec3(-0.30, -cos(a), sin(a)))), 0.004);
  float lower = smax(shell, dot(q, normalize(vec3(0.10, 0.92, 0.38))) + 0.010, 0.004);
  float lid = min(upper, lower);
  if (lid < r.x) r = vec2(lid, S_LID);

  // brows, a little worried, mostly kind
  float brow = sdBezier(he, vec3(0.046, 0.097, 0.200), vec3(0.086, 0.102, 0.214), vec3(0.136, 0.052, 0.178), 0.0120, 0.0065);
  brow -= (noise(h * 90.0) - 0.4) * 0.006;
  if (brow < r.x) r = vec2(brow, S_BROW);

  // nose: a soft leather triangle
  vec3 nq = h - vec3(0, -0.034, 0.247);
  float nose = sdEllipsoid(nq - vec3(0, 0.004, 0), vec3(0.036, 0.0195, 0.021));
  nose = smin(nose, sdEllipsoid(nq + vec3(0, 0.012, 0), vec3(0.017, 0.016, 0.017)), 0.022);
  nose = smax(nose, -(length(vec3(abs(nq.x) - 0.0150, nq.y + 0.004, nq.z - 0.019)) - 0.0050), 0.006);
  if (nose < r.x) r = vec2(nose, S_NOSE);
  return r;
}

vec2 slothScarf(vec3 p, vec2 r) {
  vec3 q = (p - SL_neck) * SL_neckM;
  if (length(q - vec3(0.02, -0.10, 0.05)) > r.x + 0.42) return r;
  float d = 1e3;
  for (int i = ZERO; i < 2; i++) {
    float s = float(i);
    vec3 k = q - vec3(0.004 - s * 0.012, 0.030 - s * 0.050, 0.004 + s * 0.012);
    k = rotZ(rotX(k, 0.10 + s * 0.16), mix(0.10, -0.14, s));
    float R = 0.106 + s * 0.012, tr = 0.041;
    vec2 c = vec2(length(k.xz) - R, k.y);
    float t = length(c * vec2(1.0, 0.92)) - tr;
    if (t < 0.03) {
      vec2 u = vec2(atan(k.z, k.x) * R / 0.0205, atan(c.y, c.x) * tr / 0.0190 + s * 0.4);
      t -= knit(u) * 0.0085 - 0.002;
    }
    d = smin(d, t, 0.008);
  }
  // the tail, with a fringe
  float along = -(q.y - 0.02);
  vec3 k = q;
  k.x -= 0.062 + along * (0.10 + 0.35 * SL_wind) + sin(along * 16.0) * 0.004;
  k.z -= mix(0.118, 0.172, smoothstep(0.0, 0.17, along)) + along * along * (0.4 + 1.6 * abs(SL_wind));
  float tail = sdRoundBox(k + vec3(0, 0.125, 0), vec3(0.043, 0.150, 0.013), 0.012);
  if (tail < 0.03) tail -= knit(vec2(k.x / 0.0205 + 0.5, k.y / 0.0190)) * 0.0075 * step(abs(k.x), 0.039) - 0.002;
  vec3 f = k + vec3(0, 0.292, 0);
  float fr = 1e3;
  if (f.y < 0.05) {
    float n = clamp(floor(f.x / 0.0145 + 0.5), -2.0, 2.0);
    f.x -= n * 0.0145 + sin(f.y * 60.0 + n * 2.0) * 0.0025;
    fr = sdCapsule(f, vec3(0, 0.025, 0), vec3(0, -0.026 - 0.006 * sin(n * 3.7), 0), 0.0055);
  }
  d = smin(d, min(tail, fr) * 0.85, 0.012);
  return d < r.x ? vec2(d, S_SCARF) : r;
}

vec2 slothMap(vec3 p) {
  // Cheap early out: a ball round the whole puppet.
  float ball = length(p - SL_mid) - SL_reach;
  if (ball > 0.15) return vec2(ball, S_FUR);

  vec2 r = vec2(1e3, S_FUR);

  // body: a small pear
  vec3 ax = normalize(SL_chest - SL_hip);
  vec3 q = p - SL_hip;
  q = q - ax * dot(q, ax) * 0.12;
  float d = sdEllipsoid(q - vec3(0, 0, 0.012), vec3(0.168, 0.172, 0.158));
  d = smin(d, sdEllipsoid(p - SL_chest, vec3(0.128, 0.138, 0.116)), 0.15);
  d = smin(d, sdCone(p, SL_chest + ax * 0.05, mix(SL_chest, SL_head, 0.8), 0.088, 0.090), 0.07);
  if (d < 0.08) d -= (comb(p, ax, 26.0) - 0.42) * 0.034;
  r.x = d;

  r.x = smin(r.x, slothLimb(p, SL_shoL, SL_elbL, SL_handL, 0.064, 0.047, 0.046), 0.045);
  r.x = smin(r.x, slothLimb(p, SL_shoR, SL_elbR, SL_handR, 0.064, 0.047, 0.046), 0.045);
  r.x = smin(r.x, slothLimb(p, SL_hipL, SL_kneL, SL_footL, 0.080, 0.058, 0.052), 0.045);
  r.x = smin(r.x, slothLimb(p, SL_hipR, SL_kneR, SL_footR, 0.080, 0.058, 0.052), 0.045);

  #define CLAW(w, dir, wide, len) if (length(p - (w)) - 0.21 < r.x) { float c = claws(p, w, dir, wide, len); if (c < r.x) r = vec2(c, S_CLAW); }
  CLAW(SL_handL, SL_clawHL, SL_wideHL, 0.150)
  CLAW(SL_handR, SL_clawHR, SL_wideHR, 0.150)
  CLAW(SL_footL, SL_clawFL, SL_wideFL, 0.095)
  CLAW(SL_footR, SL_clawFR, SL_wideFR, 0.095)

  vec3 h = slothHead(p);
  if (length(h) - 0.34 < r.x) r = slothFaceMap(h, r);
  return slothScarf(p, r);
}

float slothFuzz(float id) {
  if (id == S_FUR) return 0.032;
  if (id == S_FACE || id == S_LID) return 0.0075;
  if (id == S_SCARF) return 0.0085;
  if (id == S_BROW) return 0.011;
  return 0.0;
}

Mat slothMat(vec3 p, inout vec3 n, float id) {
  vec3 h = slothHead(p), he = vec3(abs(h.x), h.yz);
  if (id == S_FUR) {
    bool isHead = length(h) < 0.33;
    vec3 ax = normalize(SL_chest - SL_hip);
    float streak = comb(p, ax, 36.0), broad = noise(p * 5.3 + 2.0);
    vec3 c = mix(rgb(96.0, 72.0, 54.0), rgb(178.0, 146.0, 108.0), sat(streak * 1.35 - 0.18));
    c = mix(c, rgb(128.0, 100.0, 74.0), broad * 0.45);
    // sloths carry a little moss
    float moss = smoothstep(0.50, 0.80, fbm(p * 4.4 + 11.0, 3)) * smoothstep(-0.25, 0.35, n.y + 0.2 - n.z * 0.5);
    c = mix(c, rgb(112.0, 126.0, 62.0), moss * 0.6);
    if (isHead) {
      c = mix(c, rgb(98.0, 72.0, 52.0), smoothstep(0.045, 0.0, abs(faceOpening(h))) * 0.55);
      c = mix(c, rgb(186.0, 158.0, 120.0), smoothstep(0.10, 0.24, h.y) * 0.35);
    }
    Mat m = newMat(c);
    m.spec = 0.0;
    return m;
  }
  if (id == S_SCARF) {
    vec3 q = (p - SL_neck) * SL_neckM;
    vec3 c = mix(rgb(184.0, 74.0, 48.0), rgb(142.0, 52.0, 40.0), noise(q * 38.0) * 0.7);
    // two mustard stripes near the end, because someone cared
    float s = -(q.y - 0.02);
    float stripe = smoothstep(0.012, 0.009, abs(s - 0.205)) + smoothstep(0.012, 0.009, abs(s - 0.245));
    c = mix(c, rgb(226.0, 168.0, 74.0), sat(stripe) * step(0.10, q.z));
    Mat m = newMat(c);
    m.spec = 0.0;
    return m;
  }
  if (id == S_BROW) { Mat m = newMat(mix(rgb(92.0, 66.0, 48.0), rgb(60.0, 42.0, 34.0), noise(h * 70.0))); m.spec = 0.0; return m; }
  if (id == S_FACE || id == S_MOUTH || id == S_LID) {
    vec3 c = mix(rgb(240.0, 219.0, 182.0), rgb(226.0, 196.0, 152.0), noise(h * 22.0) * 0.6);
    // the mask: dark wool from the eyes out towards the cheeks
    float wob = (noise(h * 40.0) - 0.5) * 0.020;
    float mask = sdCone(he, vec3(0.074, 0.018, 0.225), vec3(0.164, -0.052, 0.165), 0.049, 0.024) + wob;
    c = mix(c, rgb(84.0, 56.0, 42.0), smoothstep(0.012, -0.008, mask));
    // warmth in the cheeks and round the muzzle
    c = mix(c, rgb(224.0, 156.0, 120.0), smoothstep(0.065, 0.0, length(he - vec3(0.102, -0.092, 0.182))) * 0.45);
    c = mix(c, rgb(248.0, 232.0, 204.0), smoothstep(0.085, 0.02, length(h - vec3(0, -0.076, 0.240))) * 0.5);
    if (id == S_LID) c = mix(rgb(112.0, 78.0, 58.0), rgb(84.0, 58.0, 45.0), noise(h * 60.0));
    if (id == S_MOUTH) c = rgb(70.0, 42.0, 36.0);
    Mat m = newMat(c);
    m.spec = 0.0;
    return m;
  }
  if (id == S_EYE) {
    vec3 q = normalize(he - vec3(0.083, 0.014, 0.200));
    vec3 g = normalize(vec3(sign(h.x) * SL_gaze.x * 0.5 - 0.02, SL_gaze.y * 0.5, 1.0));
    float a = acos(clamp(dot(q, g), -1.0, 1.0));
    vec3 c = mix(rgb(8.0, 6.0, 7.0), rgb(104.0, 62.0, 30.0), smoothstep(0.50, 0.58, a));
    c = mix(c, rgb(30.0, 18.0, 13.0), smoothstep(0.72, 0.92, a));
    Mat m = newMat(c);
    m.rough = 0.05; m.spec = 0.05;
    return m;
  }
  if (id == S_NOSE) {
    Mat m = newMat(mix(rgb(52.0, 36.0, 34.0), rgb(82.0, 56.0, 50.0), noise(p * 90.0)));
    n = normalize(n + (vec3(noise(p * 220.0), noise(p * 220.0 + 9.0), noise(p * 220.0 + 17.0)) - 0.5) * 0.35);
    m.rough = 0.38; m.spec = 0.06;
    return m;
  }
  Mat m = newMat(mix(rgb(226.0, 206.0, 168.0), rgb(150.0, 124.0, 92.0), noise(p * 40.0) * 0.55));
  m.rough = 0.36; m.spec = 0.05;
  return m;
}
