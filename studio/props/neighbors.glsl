// ---------------------------------------------------------------------------
// neighbors.glsl: one very small tin planet and the two who share it. The
// flatterer is a glass drinking bird and agrees with everything. The echo is a
// cuckoo clock and says everything twice. A matchstick fence keeps the peace.
// The tin-can telephone was the sloth's idea.
// Needs world.glsl and lantern.glsl. Call neighborsPose() from sceneInit().
// Marks used: 41 to 58. Material ids used: 50 to 81. Print slots 0 to 11 are the dial,
// 12 to 14 the notices; the scene orders them.
// ---------------------------------------------------------------------------

#define N_TIN 50.0
#define N_RIVET 51.0
#define N_MATCH 52.0
#define N_HEAD 53.0      // 53.0 new, 53.5 struck
#define N_TWINE 54.0
#define N_BRASS 55.0
#define N_LIQUID 56.0
#define N_FELT 57.0
#define N_BEAK 58.0
#define N_HAT 59.0
#define N_TIE 60.0
#define N_BUTTON 61.0
#define N_BEAD 62.0
#define N_FEATHER 63.0   // 63.0, 63.3, 63.6: three colours
#define N_THIMBLE 64.0
#define N_WATER 65.0
#define N_WOOD 66.0
#define N_TRIM 67.0
#define N_SHINGLE 68.0
#define N_DIAL 69.0
#define N_IRON 70.0
#define N_LEAF 71.0      // the little door that will not close
#define N_CUCKOO 72.0
#define N_BILL 73.0
#define N_CONE 74.0
#define N_REEL 75.0
#define N_VINE 76.0
#define N_PANE 77.0
#define N_TONGS 78.0
#define N_CAN 79.0
#define N_YARN 80.0
#define N_CARD 81.0

const float NR = 1.30;                    // the planet
const vec3 NC = vec3(0.0, -NR, 0.0);
const float SEAM = 0.38;                  // the seam runs this far off the lens axis
const float PICKET = TAU / 62.0;          // sixty-two pickets make it round

// ---- where things stand -------------------------------------------------------

// Stand something up: three marks from `i` remember it. +y is its up, +z the way it faces.
void plant(int i, vec3 foot, vec3 up, vec3 face) {
  vec3 z = normalize(face - up * dot(face, up)), x = cross(up, z);
  SETMARK(i, vec4(x, foot.x));
  SETMARK(i + 1, vec4(up, foot.y));
  SETMARK(i + 2, vec4(z, foot.z));
}
vec3 planted(vec3 p, int i) {
  p -= vec3(MARK(i).w, MARK(i + 1).w, MARK(i + 2).w);
  return vec3(dot(p, MARK(i).xyz), dot(p, MARK(i + 1).xyz), dot(p, MARK(i + 2).xyz));
}

// A place on the fence line: which picket, how high, how far in front of it, how far
// over into the echo's garden.
vec3 onFence(float i, float h, float ahead, float over) {
  float a = i * PICKET;
  vec2 s = vec2(cos(a), sin(a));
  return NC + rotY(vec3(over, s * (NR + h) + vec2(-s.y, s.x) * ahead), SEAM);
}
#define TALL 5.0        // the picket that holds the lantern, and leans because of it
#define LEAN -0.06

// Twelve frames. He goes down, drinks, and comes back up still agreeing.
const float BOW[12] = float[12](56.0, 82.0, 95.0, 97.0, 93.0, 60.0, 12.0, -10.0, -7.0, 4.0, 16.0, 34.0);
// Out, back a little, out again. Then a rest.
const float OUT[12] = float[12](1.0, 0.60, 1.04, 0.97, 0.90, 0.72, 0.58, 0.50, 0.50, 0.50, 0.50, 0.58);
const float SAY[12] = float[12](1.0, 0.25, 1.0, 0.85, 0.35, 0.10, 0.0, 0.0, 0.0, 0.0, 0.0, 0.2);

#define BIRD_AT 41
#define CLOCK_AT 44
#define BOWED MARK(47)      // cos, sin, how high the red stands in the bulb, and in the tube
#define CALL MARK(48)       // how far out the cuckoo is, how wide his bill
#define HOOK MARK(49).xyz   // where the lantern hangs
#define WIRE_AT 50
#define NOTICE_AT 53

void neighborsPose() {
  int k = uFrame % 12;
  vec3 u = onSphere(-80.0, 59.0);
  plant(BIRD_AT, NC + u * NR, normalize(mix(u, vec3(0, 1, 0), 0.38)), vec3(0.88, 0.0, 0.47));
  u = onSphere(100.0, 62.0);
  plant(CLOCK_AT, NC + u * NR, normalize(mix(u, vec3(0, 1, 0), 0.32)), vec3(-0.74, 0.0, 0.67));
  float a = radians(BOW[k]);
  SETMARK(47, vec4(cos(a), sin(a), 0.50 - 0.30 * cos(a) + 0.02, mix(0.0, 0.24, smoothstep(0.2, 1.5, a))));
  SETMARK(48, vec4(OUT[k], SAY[k], 0.0, 0.0));
  SETMARK(49, vec4(onFence(TALL, 0.470, 0.050, -0.130) + vec3(0, 0.010, 0), 0.0));
  vec3 a1 = onSphere(-21.0, 56.0), a2 = onSphere(54.0, 50.0);
  plant(WIRE_AT, NC + a1 * NR, a1, cross(a2, a1));
  u = onSphere(-74.0, 40.0);
  plant(NOTICE_AT, NC + u * NR, normalize(mix(u, vec3(0.05, 1, 0), 0.66)), vec3(-0.10, 0.0, 1.0));
  u = onSphere(78.0, 43.0);
  plant(NOTICE_AT + 3, NC + u * NR, normalize(mix(u, vec3(-0.02, 1, 0), 0.70)), vec3(-0.22, 0.0, 1.0));
}

// ---- the planet: two halves of painted tin --------------------------------------

// Planet space, turned so the seam is the plane x = 0. The echo has the + side.
vec3 tinned(vec3 p) { return rotY(p - NC, -SEAM); }

vec2 tin(vec3 p, vec2 r) {
  vec3 q = tinned(p);
  float l = length(q), d = l - NR;
  if (d - 0.05 > r.x) return r;
  if (d > 0.14) return vec2(d - 0.05, N_TIN);
  vec3 u = q / l;
  float x = abs(q.x), arc = atan(q.z, q.y) * NR, lat = asin(clamp(abs(u.x), 0.0, 1.0)) * NR;
  // toys get dropped
  d -= (fbm(u * 2.3 + 4.0, 2) - 0.5) * 0.030;
  // rings pressed into each half to stiffen it
  d -= 0.008 * (exp(-sq((lat - 0.245) / 0.016)) + exp(-sq((lat - 0.300) / 0.016)));
  vec2 o = vec2(d, N_TIN);
  // the folded lip where they meet
  float lip = sdBox2(vec2(x - 0.0125, d), vec2(0.0055, 0.026)) - 0.003;
  o.x = smin(o.x, lip, 0.012);
  // and a rivet between every two pickets
  float a = PICKET * NR, riv = (length(vec3(x - 0.070, (fract(arc / a) - 0.5) * a, d * 1.5)) - 0.0175) * 0.7;
  if (riv < o.x) o = vec2(riv, N_RIVET);
  o.x *= 0.92;
  return o.x < r.x ? o : r;
}

// ---- the fence ----------------------------------------------------------------

float picketHeight(float i, vec4 w) {
  if (abs(i) < 1.5) return 0.295;    // these hold him up
  if (i == 2.0) return 0.17;         // this one did not survive the climb
  if (i == 3.0) return 0.24;
  if (i == TALL) return 0.52;
  return 0.36 + 0.10 * w.y;
}

vec2 fence(vec3 p, vec2 r) {
  vec3 q = tinned(p);
  float R = length(q.yz), h = R - NR;
  float b = max(abs(q.x) - 0.11, h - 0.67);
  if (b > r.x) return r;
  if (b > 0.2) return vec2(b, N_MATCH);
  float a = atan(q.z, q.y), c = floor(a / PICKET + 0.5);
  vec2 o = vec2(1e3, N_MATCH);
  for (int k = ZERO - 1; k <= 1; k++) {
    float i = c + float(k), s = i * PICKET;
    vec4 w = cellRnd(vec3(i, 3.0, 12.0));
    if (i == TALL) w = vec4(0.5);
    vec3 m = vec3(q.x, R * cos(a - s) - NR, R * sin(a - s) + (w.x - 0.5) * 0.018);
    float H = picketHeight(i, w);
    // nobody owned a spirit level
    m.x -= (i == TALL ? LEAN : (w.z - 0.5) * 0.16) * m.y;
    m.z -= (w.w - 0.5) * 0.24 * m.y;
    float d = sdRoundBox(m - vec3(0, H * 0.5 - 0.02, 0), vec3(0.0165, H * 0.5 + 0.02, 0.0165), 0.0035);
    if (i == 2.0) d = max(d, m.y - H + 0.05 - 2.4 * abs(m.x + 0.006) - noise(m * 120.0) * 0.02);   // snapped
    if (d < o.x) o = vec2(d, N_MATCH);
    if (abs(i - 0.5) > 3.0) {
      float t = (m.y - H) / 0.045;
      float hd = (length(vec3(m.xz, (m.y - H - 0.012) * 0.62)) - 0.0265 + 0.005 * sat(t)) * 0.85;
      if (hd < o.x) o = vec2(hd, w.y > 0.80 ? N_HEAD + 0.5 : N_HEAD);
    }
    // thread, round and round, where the rails cross
    if (k == 0) {
      for (int e = 0; e < 2; e++) {
        vec3 t = m - vec3(0.018, e == 0 ? 0.285 : 0.125, 0);
        if (abs(i) < 1.5 || i == 2.0 || (e == 0 && i == 3.0)) continue;
        float tw = sdRoundBox(t, vec3(0.0375, 0.0185, 0.0200), 0.006) - 0.0020 * sin((t.y + t.z * 0.5 + t.x * 0.3) * 1000.0);
        if (tw * 0.6 < o.x) o = vec2(tw * 0.6, N_TWINE);
      }
    }
  }
  // two rails, whole matches laid end past end
  for (int e = 0; e < 2; e++) {
    float span = PICKET * 4.0, off = e == 0 ? 0.5 : 0.0, m0 = floor(a / span + off + 0.5);
    for (int k = ZERO - 1; k <= 1; k++) {
      float i = m0 + float(k), s = (i - off) * span;
      if (e == 0 && i == 1.0) continue;      // the rail that broke when he climbed up
      vec4 w = cellRnd(vec3(i, float(e), 31.0));
      float ha = (e == 0 ? 0.280 : 0.120) + (mod(i, 2.0) - 0.5) * 0.030;
      vec3 m = vec3(q.x - 0.036 - 0.004 * w.z, R * cos(a - s) - NR - ha, R * sin(a - s) + (w.x - 0.5) * 0.05);
      m.y -= m.z * (w.y - 0.5) * 0.10;
      float d = sdRoundBox(m, vec3(0.0155, 0.0155, 0.275), 0.0035);
      if (d < o.x) o = vec2(d, N_MATCH);
      if (w.w > 0.62) {
        d = (length(vec3(m.xy, (m.z - 0.285) * 0.62)) - 0.0245) * 0.85;
        if (d < o.x) o = vec2(d, N_HEAD);
      }
    }
  }
  // a bent nail for the lantern
  vec3 nail = HOOK - vec3(0, 0.010, 0);
  if (length(p - nail) < 0.3) {
    vec3 back = onFence(TALL, 0.462, 0.0, LEAN * 0.462);
    float d = min(sdCapsule(p, back, nail, 0.0055), sdCapsule(p, nail, nail + vec3(0.004, 0.026, 0.012), 0.0055));
    if (d < o.x) o = vec2(d, N_IRON);
  }
  return o.x < r.x ? o : r;
}

// ---- the flatterer ------------------------------------------------------------------

const float BIRD = 1.12;
const float AXLE = 0.50;
const vec3 BULB = vec3(0.0, -0.30, 0.0);

// Into the glass, as he bows
vec3 tipped(vec3 q) {
  q.y -= AXLE;
  return vec3(q.x, BOWED.x * q.y + BOWED.y * q.z, BOWED.x * q.z - BOWED.y * q.y);
}
vec3 hatted(vec3 b) { return rotZ(rotX(b - vec3(0.0, 0.392, -0.006), 0.16), -0.10); }

// The tie has slipped round to one side.
vec3 tied(vec3 b) { return rotZ(rotY(b - vec3(0.0, 0.186, 0.0), 0.85) - vec3(0.0, 0.0, 0.036), 0.16); }

vec2 thimble(vec3 q, vec2 r) {
  q -= vec3(0, 0, 0.285);
  float R = length(q.xz), b = max(R - 0.12, q.y - 0.30);
  if (b > r.x) return r;
  if (b > 0.1) return vec2(b, N_THIMBLE);
  float w = 0.079 + 0.075 * q.y;
  float d = max(R - w, abs(q.y - 0.125) - 0.135) * 0.95;
  d = smin(d, length(vec2(R - 0.099, q.y - 0.258)) - 0.0065, 0.006);
  d = min(d, length(vec2(R - 0.0965, q.y - 0.205)) - 0.0035);
  // pressed dimples, in rings
  if (d < 0.02 && q.y < 0.198) {
    float k = floor(q.y / 0.0185), n = 30.0, a = atan(q.z, q.x) / TAU * n + 0.5 * mod(k, 2.0);
    vec2 f = vec2((fract(a) - 0.5) * TAU * w / n, q.y - (k + 0.5) * 0.0185);
    d += 0.0035 * smoothstep(0.0085, 0.002, length(f));
  }
  d = smax(d, -max(R - w + 0.008, 0.222 - q.y), 0.003);
  if (d < r.x) r = vec2(d, R < w - 0.010 && q.y < 0.232 ? N_WATER : N_THIMBLE);
  return r;
}

vec2 flatterer(vec3 p, vec2 r) {
  vec3 q = planted(p, BIRD_AT) / BIRD;
  float ball = (length(q - vec3(0, 0.52, 0.06)) - 0.67) * BIRD;
  if (ball > r.x) return r;
  if (ball > 0.25) return vec2(ball, N_BRASS);
  r.x /= BIRD;
  vec2 o = thimble(q, vec2(1e3, N_BRASS));

  // the stand: two brass legs with their knees on backwards, and webbed feet
  vec3 s = vec3(abs(q.x), q.yz);
  float d = sdRoundBox(vec3(s.x - 0.156 - (AXLE - s.y) * 0.055, s.y - 0.237, s.z + 0.050 * sin(sat(s.y / 0.52) * PI)), vec3(0.0055, 0.293, 0.017 - 0.012 * s.y), 0.004) * 0.9;
  if (d < o.x) o = vec2(d, N_BRASS);
  // (painted, like the beak, and flat on the ground however the ground lies)
  s.y = (length(p - NC) - NR) / BIRD;
  vec2 w = vec2(abs(s.x - 0.186), s.z + 0.020);
  float a = atan(w.x, w.y), rad = length(w);
  float web = max(rad - 0.142 + 0.034 * sq(sin(a * 5.4)), (a - 0.56) * rad * 0.8) * 0.8;
  d = max(web, abs(s.y - 0.006) - 0.004);
  vec3 toe = vec3(w.x, s.y, w.y);
  d = smin(d, min(sdCone(toe, vec3(0, 0.020, 0), vec3(0, 0.006, 0.150), 0.016, 0.008), sdCone(toe, vec3(0, 0.020, 0), vec3(0.074, 0.006, 0.122), 0.015, 0.008)), 0.008);
  if (d < o.x) o = vec2(d, N_BILL);
  d = sdCapsule(q, vec3(-0.185, 0.014, -0.012), vec3(0.185, 0.014, -0.012), 0.0065);
  d = min(d, sdCapsule(q, vec3(-0.172, AXLE, 0), vec3(0.172, AXLE, 0), 0.0062));
  d = min(d, sdRoundCylinder((s - vec3(0.170, AXLE, 0)).yxz, 0.013, 0.006, 0.002));

  // him
  vec3 b = tipped(q);
  float R = length(b.xz);
  d = min(d, sdRoundCylinder(b, 0.0300, 0.016, 0.004));      // the collar he swings on
  if (d < o.x) o = vec2(d, N_BRASS);

  // red, level whatever he does
  d = max(length(b - BULB) - 0.1175, q.y - BOWED.z);
  d = min(d, max(R - 0.0130, abs(b.y - 0.5 * (BOWED.w - 0.30)) - 0.5 * (BOWED.w + 0.30)));
  if (d < o.x) o = vec2(d, N_LIQUID);

  // a head of felt
  vec3 h = b - vec3(0, 0.305, 0.004);
  if (length(h) - 0.30 < o.x) {
    d = sdEllipsoid(h, vec3(0.098, 0.104, 0.108));
    d = smin(d, sdEllipsoid(h - vec3(0, -0.086, 0.004), vec3(0.042, 0.040, 0.042)), 0.045);
    d -= (noise(h * 42.0) - 0.5) * 0.005;
    float seam = abs(h.z + 0.030);
    d += 0.007 * exp(-seam * 160.0);
    if (d < o.x) o = vec2(d, N_FELT);
    // a beak with a smile in it
    d = sdCone(h, vec3(0, -0.004, 0.080), vec3(0, -0.044, 0.262), 0.038, 0.007);
    float gape = abs(h.y + 0.012 + (h.z - 0.09) * 0.20 - 0.9 * sq(max(0.135 - h.z, 0.0)) * 6.0);
    d = smax(d, 0.0022 - gape, 0.004);
    d -= (noise(h * 60.0) - 0.5) * 0.003;
    if (d < o.x) o = vec2(d, N_BEAK);
    // shirt buttons for eyes: he is so interested
    vec3 e = vec3(abs(h.x), h.yz) - vec3(0.083, 0.030, 0.052);
    vec3 look = normalize(vec3(0.86, 0.16, 0.44));
    float along = dot(e, look), out2 = length(e - look * along);
    d = max(abs(along) - 0.0050, out2 - 0.0310) - 0.0015;
    d = min(d, length(vec2(out2 - 0.0275, along - 0.006)) - 0.0040);
    if (d < o.x) o = vec2(d, N_BUTTON);
    d = length(e - look * 0.006 - vec3(0.0, 0.003, 0.004)) - 0.0145;
    if (d < o.x) o = vec2(d, N_BEAD);
    // the hat, raised to everyone
    vec3 t = hatted(b);
    float TR = length(t.xz);
    d = sdFrustum(t - vec3(0, 0.070, 0), 0.062, 0.058, 0.066) - 0.004;
    d = smax(d, -(TR - 0.052 + max(0.128 - t.y, 0.0) * 9.0), 0.004);
    d = min(d, sdRoundCylinder(t - vec3(0, 0.004 + 1.6 * t.x * t.x - 0.5 * t.z * t.z, 0), 0.098, 0.0055, 0.004) * 0.9);
    if (t.y < 0.040) d = min(d, sdRoundCylinder(t - vec3(0, 0.024, 0), 0.0665, 0.0135, 0.003));
    if (d < o.x) o = vec2(d, N_HAT);
    // and a tie
    vec3 k = tied(b);
    float wing = max(abs(k.y) - 0.013 - 0.44 * abs(k.x), abs(abs(k.x) - 0.050) - 0.050);
    d = max(wing * 0.85, abs(k.z + 3.0 * k.x * k.x) - 0.010 - 0.004 * sin(k.y * 160.0)) - 0.005;
    d = min(d, sdRoundBox(k - vec3(0, 0, 0.008), vec3(0.016, 0.020, 0.018), 0.009));
    if (d < o.x) o = vec2(d, N_TIE);
  }

  // three paper feathers, for balance
  vec2 f = b.yz - vec2(-0.325, -0.112);
  if (length(vec3(b.x, f)) - 0.26 < o.x) {
    for (int i = ZERO; i < 3; i++) {
      float an = 0.10 + 0.50 * float(i), L = 0.215 - 0.02 * abs(float(i) - 1.0);
      vec2 dir = vec2(sin(an), -cos(an));
      float al = dot(f, dir), ac = dot(f, vec2(dir.y, -dir.x)) + al * al * 0.9;
      float wd = 0.034 * pow(max(sin(PI * pow(sat(al / L), 0.75)), 0.0), 0.8) + 0.002;
      wd -= 0.005 * step(0.72, fract((al - abs(ac) * 0.8) * 46.0)) * step(0.05, al);
      float x = b.x - (float(i) - 1.0) * 0.012 - 0.25 * al * al * (float(i) - 1.0);
      d = max(max(abs(ac) - wd, max(-al - 0.01, al - L)), abs(x) - 0.0022 - 0.002 * step(abs(ac), 0.003)) * 0.65;
      if (d < o.x) o = vec2(d, N_FEATHER + 0.3 * float(i));
    }
  }

  if (gShadow < 0.5) {
    d = smin(length(b - BULB) - 0.126, sdCapsule(b, vec3(0, -0.24, 0), vec3(0, 0.24, 0), 0.0205), 0.045);
    d = abs(d) - 0.0012;
    if (d < o.x) o = vec2(d, L_GLASS);
  }
  if (o.x < r.x) r = o;
  r.x *= BIRD;
  return r;
}

// ---- the echo ---------------------------------------------------------------------------

// The house is not quite straight.
vec3 housed(vec3 p) {
  vec3 q = planted(p, CLOCK_AT);
  q.x -= 0.040 * sin(q.y * 2.7 + 0.5) - 0.019;
  return q;
}

const vec3 DIAL = vec3(0.0, 0.655, 0.150);
const vec3 DOOR = vec3(0.0, 0.968, 0.150);
const float ROW = 0.0860;       // shingles

float arch(vec2 p, float w, float low) { return p.y > 0.0 ? length(p) - w : max(abs(p.x) - w, -low - p.y); }

// Where on the roof: down the slope, along the ridge, height over the boards
vec3 roofed(vec3 q) {
  vec2 g = vec2(abs(q.x), q.y - 1.27);
  return vec3(dot(g, vec2(0.507, -0.862)), q.z, dot(g, vec2(0.862, 0.507)));
}

// Paper shingles: which one (xy), and how high its top is (z)
vec3 shingle(vec3 s, float side) {
  float k = floor(s.x / ROW), f = s.x / ROW - k;
  for (int i = 0; i < 2; i++) {
    float row = k + float(i), off = 0.5 * mod(row, 2.0) + 0.13 * sin(row * 5.0 + side);
    float c = s.y / 0.074 + off, n = floor(c), u = (c - n) * 2.0 - 1.0;
    vec4 w = cellRnd(vec3(n + 20.0, row + 5.0, 40.0 + side));
    float t = f - float(i);                             // 1 at the hem of this row
    float hem = 1.0 - 0.34 * u * u * u * u - 0.10 * w.x + (w.y - 0.5) * 0.16 * u;
    if (i == 0 && (t > hem || abs(u) > 0.95)) continue;
    return vec3(n + 20.0, row + 5.0, 0.010 + 0.015 * t + 0.004 * w.z + 0.010 * w.w * u * u * sat(t));
  }
  return vec3(0.0);
}

float pineCone(vec3 p) {
  p.y += 0.090;
  float d = sdEllipsoid(p, vec3(0.052, 0.090, 0.052)) + 0.05 * max(-p.y, 0.0) * 1.2;
  if (d > 0.03) return d - 0.012;
  float v = p.y / 0.0225, k = floor(v), u = fract(atan(p.x, p.z) / TAU * 8.0 + 0.5 * mod(k, 2.0)) * 2.0 - 1.0;
  return (d - 0.013 * (1.0 - fract(v)) * (1.0 - u * u) + 0.004) * 0.6;
}

float chain(vec3 p, float len) {
  float d = 1e3, y = clamp(p.y, -len, 0.0);
  float k = floor(y / 0.0145 + 0.5);
  for (int i = ZERO - 1; i <= 1; i++) {
    float n = clamp(k + float(i), -floor(len / 0.0145), 0.0);
    vec3 c = p - vec3(0, n * 0.0145, 0);
    if (mod(n, 2.0) > 0.5) c = c.zyx;
    d = min(d, length(vec2(length(vec2(c.x, max(abs(c.y) - 0.0055, 0.0))) - 0.0062, c.z)) - 0.0019);
  }
  return d;
}

// The cuckoo sits on the end of a pair of lazy tongs, leaning into his last word.
const vec3 TONGS = DOOR + vec3(0.0, -0.034, -0.06);
#define THROW (0.62 * CALL.x)
vec3 perched(vec3 q) {
  float L = THROW;
  vec3 c = q - TONGS - vec3(0.14 * L * L, 0.082 - 0.24 * L * L, L - 0.005);
  return rotZ(rotX(c, 0.14), 0.15) / 1.22;
}

vec2 cuckoo(vec3 q, vec2 r) {
  vec3 e = q - TONGS;
  if (length(e - vec3(0, 0.02, 0.38)) - 0.56 > r.x) return r;
  // they sag, and they have got stuck
  e.y += 0.24 * e.z * e.z;
  e.x -= 0.14 * e.z * e.z;
  float n = 4.0, l = THROW / n, tall = 0.5 * sqrt(max(sq(0.180) - l * l, 0.0006));
  float k = clamp(floor(e.z / l), 0.0, n - 1.0);
  vec2 v = vec2(e.z - (k + 0.5) * l, e.y), w = abs(v), tip = vec2(0.5 * l, tall);
  float slat = length(w - tip * clamp(dot(w, tip) / dot(tip, tip), 0.0, 1.0)) - 0.0094;
  float d = max(slat, abs(e.x - (v.x * v.y > 0.0 ? 0.0050 : -0.0050)) - 0.0046) * 0.9;
  if (d < r.x) r = vec2(d, N_TONGS);
  d = max(min(length(w), length(w - tip)) - 0.0066, abs(e.x) - 0.0135);
  if (d < r.x) r = vec2(d, N_BRASS);

  vec3 c = perched(q);
  if ((length(c) - 0.19) * 1.22 > r.x) return r;
  vec3 b = rotX(c, 0.42), m = vec3(abs(c.x), c.yz);
  d = sdEllipsoid(b, vec3(0.046, 0.048, 0.084));
  d = smin(d, length(c - vec3(0, 0.050, 0.060)) - 0.0435, 0.022);
  d = smin(d, sdRoundBox(rotX(c - vec3(0, 0.006, -0.112), -0.25), vec3(0.028, 0.0065, 0.056), 0.004), 0.012);
  // wings up: he is making a point
  vec3 g = rotZ(m - vec3(0.040, 0.014, -0.004), -0.45 - 0.85 * CALL.y);
  d = min(d, sdEllipsoid(rotX(g - vec3(0, -0.020, -0.018), 0.4), vec3(0.0085, 0.036, 0.062)));
  d *= 1.22 * 0.95;
  if (d < r.x) r = vec2(d, N_CUCKOO);
  // a turned foot, so he can be glued on
  d = sdRoundCylinder(c - vec3(0, -0.052, 0.0), 0.030, 0.007, 0.003) * 1.22;
  if (d < r.x) r = vec2(d, N_TONGS);
  d = sdCone(c, vec3(0, 0.054, 0.092), vec3(0, 0.060 + 0.020 * CALL.y, 0.168), 0.0170, 0.003);
  d = min(d, sdCone(c, vec3(0, 0.045, 0.090), vec3(0, 0.040 - 0.056 * CALL.y, 0.150), 0.0140, 0.003));
  d *= 1.22;
  return d < r.x ? vec2(d, N_BILL) : r;
}

// A leaf with two points, half length a, half width b
float vesica(vec2 p, float a, float b) { float R = (a * a + b * b) / (2.0 * b); return length(vec2(p.x, abs(p.y) + R - b)) - R; }

vec2 echo(vec3 p, vec2 r) {
  vec3 q = housed(p);
  float ball = min(length(q - vec3(0, 0.66, 0.03)) - 0.78, length(q - vec3(0.03, 0.96, 0.42)) - 0.58);
  if (ball > r.x) return r;
  if (ball > 0.25) return vec2(ball, N_WOOD);
  vec3 m = vec3(abs(q.x), q.yz);

  // downstairs, and the case that juts out over it
  float d = sdRoundBox(q - vec3(0, 0.215, 0), vec3(0.150, 0.245, 0.122), 0.010);
  d += 0.006 * smoothstep(0.0055, 0.0, abs(fract((abs(q.z) > 0.121 ? q.x : q.z) / 0.058) - 0.5) * 0.058);
  d = min(d, sdRoundBox(q - vec3(0, 0.655, 0), vec3(0.205, 0.205, 0.150), 0.012));
  vec3 s = roofed(q);
  d = min(d, max(max(s.z + 0.020, 0.84 - q.y), abs(q.z) - 0.150));
  // the way in, and out
  float hole = max(arch(q.xy - DOOR.xy, 0.066, 0.068), abs(q.z - 0.10) - 0.10);
  d = max(d, -hole);
  vec2 o = vec2(d, N_WOOD);

  // painted trim: ledges, skirting, a frame round the door, gingerbread under the roof
  d = sdRoundBox(q - vec3(0, 0.452, 0.004), vec3(0.228, 0.017, 0.174), 0.006);
  d = min(d, sdRoundBox(q - vec3(0, 0.862, 0.004), vec3(0.216, 0.011, 0.164), 0.005));
  d = min(d, sdRoundBox(q - vec3(0, 0.010, 0.0), vec3(0.178, 0.040, 0.148), 0.008));
  d = min(d, max(abs(arch(q.xy - DOOR.xy, 0.072, 0.076)) - 0.008, abs(q.z - 0.152) - 0.012));
  float wave = 0.050 + 0.016 * abs(sin(s.x * PI / 0.0762));
  float barge = max(max(s.z - 0.012, -wave - s.z), max(-s.x, s.x - 0.612));
  barge = max(barge, 0.0085 - length(vec2((fract(s.x / 0.0762) - 0.5) * 0.0762, s.z + 0.042)));
  d = min(d, max(barge, abs(q.z - 0.212) - 0.010) * 0.8);
  // a carved leaf at the top
  vec3 fi = m - vec3(0, 1.330, 0.212);
  float fin = sdEllipsoid(fi - vec3(0, 0.012, 0), vec3(0.024, 0.062, 0.013));
  fin = min(fin, sdEllipsoid(rotZ(fi - vec3(0.036, -0.022, 0), -0.95), vec3(0.018, 0.044, 0.011)));
  d = min(d, fin * 0.8);
  if (d < o.x) o = vec2(d, N_TRIM);

  // the roof
  float slab = max(max(-s.z - 0.016, -s.x - 0.01), max(s.x - 0.606, abs(q.z) - 0.206));
  if (max(slab, s.z - 0.05) < o.x) {
    vec3 sh = shingle(s, sign(q.x));
    d = max(slab, (s.z - sh.z) * 0.62);
    if (d < o.x) o = vec2(d, N_SHINGLE);
  }
  // a cotton reel makes a good chimney
  vec3 c = q - vec3(0.135, 1.165, -0.070);
  float CR = length(c.xz);
  d = sdRoundCylinder(c, 0.036, 0.070, 0.004);
  d = min(d, sdRoundCylinder(vec3(c.x, abs(c.y) - 0.070, c.z), 0.054, 0.010, 0.004));
  d = max(d, 0.014 - CR);
  if (abs(c.y) < 0.060) d = min(d, CR - 0.047 - 0.0022 * abs(sin(c.y * 420.0 + 0.6 * sin(atan(c.z, c.x)))));
  if (d * 0.8 < o.x) o = vec2(d * 0.8, N_REEL);

  // five o'clock, as it keeps saying
  vec3 f = q - DIAL;
  if (length(f) - 0.18 < o.x) {
    float R = length(f.xy);
    d = length(vec2(R - 0.138, f.z - 0.004)) - 0.013;
    if (d < o.x) o = vec2(d, N_TRIM);
    d = max(R - 0.134, abs(f.z - 0.002) - 0.006);
    if (d < o.x) o = vec2(d, N_DIAL);
    vec2 a = vec2(0.5, -0.866), hr = vec2(dot(f.xy, a), dot(f.xy, vec2(0.866, 0.5)));
    d = max(sdBox2(hr - vec2(0.026, 0), vec2(0.044, 0.0052)), abs(f.z - 0.017) - 0.0025);
    d = min(d, max(max(abs(hr.y) - 0.013 + max(hr.x - 0.072, 0.0) * 0.9, abs(hr.x - 0.074) - 0.013), abs(f.z - 0.017) - 0.0025));
    vec2 mn = f.xy - vec2(0.03 * f.y, 0.0);
    d = min(d, max(sdBox2(mn - vec2(0, 0.040), vec2(0.0042, 0.062)), abs(f.z - 0.024) - 0.0022));
    d = min(d, max(max(abs(mn.x) - 0.009 + max(mn.y - 0.098, 0.0) * 0.55, abs(mn.y - 0.102) - 0.015), abs(f.z - 0.024) - 0.0022));
    d = min(d, length(f - vec3(0, 0, 0.022)) - 0.0095);
    if (d < o.x) o = vec2(d, N_IRON);
  }

  // the little door, hanging open
  vec2 hd = vec2(q.x + 0.074, q.z - 0.160);
  vec3 lp = vec3(dot(hd, vec2(-0.42, 0.906)), q.y - DOOR.y, dot(hd, vec2(0.906, 0.42)));
  d = max(arch(lp.xy - vec2(0.066, 0), 0.062, 0.066), abs(lp.z) - 0.005) - 0.001;
  if (d < o.x) o = vec2(d, N_LEAF);

  // a wreath of carved leaves, and berries
  float wr = length(f.xy), wa = atan(f.x, f.y) / TAU * 18.0, wk = floor(wa);
  if (max(abs(wr - 0.170) - 0.04, abs(f.z) - 0.04) < o.x) {
    vec2 lf = rot((mod(wk, 2.0) < 0.5 ? 0.75 : -0.55) + 0.3 * sin(wk * 2.7)) * vec2((wa - wk - 0.5) * TAU * 0.170 / 18.0, wr - 0.170);
    d = max(vesica(lf, 0.036, 0.0125), abs(f.z) - 0.013 + 0.35 * abs(lf.y) - 0.004 * step(abs(lf.y), 0.0012)) * 0.7;
    if (d < o.x) o = vec2(d, N_VINE);
    float ba = floor(wa / 3.0 + 0.5) * 3.0 * TAU / 18.0;
    d = length(f - vec3(vec2(sin(ba), cos(ba)) * 0.166, 0.009)) - 0.0095;
    if (d < o.x) o = vec2(d, N_HEAD);
  }

  // somebody is in: a window on the side, with shutters
  vec3 v = q - vec3(0.152, 0.245, -0.004);
  if (length(v) - 0.16 < o.x) {
    vec2 g = abs(v.zy);
    d = max(sdBox2(g, vec2(0.049, 0.062)), -sdBox2(g, vec2(0.038, 0.051)));
    d = min(d, max(min(g.x, g.y) - 0.0036, sdBox2(g, vec2(0.045, 0.058))));
    d = max(d, abs(v.x) - 0.012) * 0.9;
    if (d < o.x) o = vec2(d, N_TRIM);
    d = max(sdBox2(g, vec2(0.040, 0.053)), abs(v.x) - 0.003);
    if (d < o.x) o = vec2(d, N_PANE);
    d = sdRoundBox(vec3(v.x - 0.006 - 0.30 * (g.x - 0.05), v.y, g.x - 0.0760), vec3(0.005, 0.064, 0.0235), 0.003) * 0.9 - 0.0012 * sin(v.y * 420.0) * step(g.y, 0.050);
    if (d < o.x) o = vec2(d, N_LEAF);
  }

  // his weights, which nobody has pulled up in years
  vec3 g = q - vec3(-0.088, 0.436, 0.150);
  if (length(vec3(q.x, q.y - 0.25, q.z - 0.15)) - 0.30 < o.x) {
    d = chain(g, 0.170);
    d = min(d, chain(q - vec3(0.086, 0.436, 0.150), 0.060));
    if (d < o.x) o = vec2(d, N_BRASS);
    d = pineCone(g + vec3(0, 0.180, 0));
    d = min(d, pineCone(q - vec3(0.086, 0.366, 0.150)));
    if (d < o.x) o = vec2(d, N_CONE);
  }
  // a key in his side
  vec3 y = q - vec3(0.205, 0.640, 0.010);
  if (length(y) - 0.14 < o.x) {
    d = sdCapsule(y, vec3(0), vec3(0.062, 0, 0), 0.0085);
    vec3 yy = rotX(y - vec3(0.082, 0, 0), 0.7);
    d = min(d, max(length(vec2(length(vec2(yy.x, abs(yy.y) - 0.026)) - 0.022, yy.z)) - 0.0065, -1.0));
    if (d < o.x) o = vec2(d, N_BRASS);
  }
  o = cuckoo(q, o);
  o.x *= 0.92;
  return o.x < r.x ? o : r;
}

// ---- what he brought -----------------------------------------------------------------------

// Two tins, and a thread out of his own scarf, so that all three of them could talk.
const float WIRE = 0.982;
// Along the thread from the flatterer's end, up off the ground, across
vec3 wired(vec3 p) {
  vec3 q = p - NC;
  float l = length(q);
  return vec3(atan(dot(q, MARK(WIRE_AT).xyz), dot(q, MARK(WIRE_AT + 1).xyz)) * NR, l - NR, asin(clamp(dot(q, MARK(WIRE_AT + 2).xyz) / l, -1.0, 1.0)) * NR);
}
// Either tin: x runs from its bottom to its mouth
vec3 canned(vec3 e) {
  float side = e.x < 0.5 * WIRE ? -1.0 : 1.0;
  vec3 c = vec3((e.x - (side < 0.0 ? 0.0 : WIRE)) * side, e.y - 0.059, e.z);
  c.xz = rot(-0.95) * c.xz;
  return (c - vec3(0.066, 0, 0)) / 1.12;
}

vec2 telephone(vec3 p, vec2 r) {
  vec3 e = wired(p);
  float b = max(max(e.y - 0.14, abs(e.z) - 0.17), abs(e.x - 0.5 * WIRE) - 0.5 * WIRE - 0.13);
  if (b > r.x) return r;
  if (b > 0.1) return vec2(b, N_YARN);
  // slack: nobody is on the line
  float s = clamp(e.x, 0.0, WIRE), up = 0.006 + 0.053 * (exp(-s / 0.035) + exp((s - WIRE) / 0.035));
  float d = (length(vec3(e.x - s, e.y - up, e.z + 0.028 * sin(s * TAU * 1.5 / WIRE))) - 0.0062) * 0.55;
  vec3 c = canned(e);
  d = min(d, (length(c + vec3(0.063, 0, 0)) - 0.0105) * 1.12);
  if (d < r.x) r = vec2(d, N_YARN);
  float R = length(c.yz);
  d = max(R - 0.051 - 0.0016 * cos(c.x * 380.0) * step(abs(c.x), 0.052), abs(c.x) - 0.060);
  d = min(d, length(vec2(R - 0.051, abs(c.x) - 0.060)) - 0.0036);
  d = max(d, -max(R - 0.0465, -0.054 - c.x)) * 0.95;
  return d < r.x ? vec2(d, N_CAN) : r;
}

// ---- two notices ------------------------------------------------------------------------------

vec3 pasted(vec3 q) {
  vec3 c = rotZ(q - vec3(0.004, 0.222, 0.024), 0.05);
  c.z -= 1.1 * c.x * c.x - 0.6 * max(c.y, 0.0) * c.x;
  return c;
}

vec2 notice(vec3 q, vec2 r) {
  float b = length(q - vec3(0, 0.16, 0)) - 0.24;
  if (b > r.x) return r;
  if (b > 0.15) return vec2(b, N_CARD);
  float d = sdRoundBox(q - vec3(0, 0.110, 0), vec3(0.0155, 0.150, 0.0155), 0.0035);
  if (d < r.x) r = vec2(d, N_MATCH);
  vec3 c = pasted(q);
  d = (sdBox2(c.xy, vec2(0.150, 0.088)) + 0.003 * noise(c * 55.0));
  d = max(d, abs(c.z) - 0.0020) * 0.75;
  if (d < r.x) r = vec2(d, N_CARD);
  d = length(c - vec3(0.0, 0.066, 0.006)) - 0.0105;
  return d < r.x ? vec2(d, W_PIN + 0.45) : r;
}

// ---- both gardens -------------------------------------------------------------------------

vec2 gardens(vec3 p, vec2 r) {
  if (length(p - NC) - NR - 0.30 > r.x) return r;
  r = notice(planted(p, NOTICE_AT), r);
  r = notice(planted(p, NOTICE_AT + 3), r);
  // his flowers nod as well
  const vec4 P[4] = vec4[4](vec4(-44.0, 38.0, 0.24, 0.10), vec4(-16.0, 34.0, 0.18, 0.62), vec4(-31.0, 22.0, 0.21, 0.35),
    vec4(-3.0, 48.0, 0.16, 0.10));
  for (int i = ZERO; i < 4; i++) {
    vec3 up = onSphere(P[i].x, P[i].y), foot = NC + up * NR;
    vec3 v = p - foot;
    if (length(v) - 0.32 > r.x) continue;
    vec3 to = normalize(vec3(0.05, 0.55, 0.2) - foot), x = normalize(to - up * dot(to, up));
    float H = P[i].z;
    vec3 q = vec3(dot(v, x), dot(v, up), dot(v, cross(x, up))), top = vec3(0.50 * H, 0.98 * H, 0);
    float d = length(q - top) - 0.034;
    if (d < r.x) r = vec2(d, W_PIN + P[i].w * 0.9);
    d = sdBezier(q, vec3(0, -0.02, 0), vec3(-0.06 * H, 1.45 * H, 0), top, 0.0050, 0.0050);
    if (d < r.x) r = vec2(d, W_STEEL);
  }
  // and here there are two of everything
  const vec4 Q[4] = vec4[4](vec4(41.0, 38.0, 0.17, 0.35), vec4(47.0, 22.0, 0.15, 0.10), vec4(62.0, 26.0, 0.22, 0.62), vec4(78.0, 16.0, 0.16, 0.80));
  for (int i = ZERO; i < 4; i++) for (int k = 0; k < 2; k++) {
    vec3 up = onSphere(Q[i].x + (float(k) - 0.5) * 6.5 / cos(radians(Q[i].y)), Q[i].y), foot = NC + up * NR;
    vec2 o = pin(standAt(p, foot, normalize(up + vec3(0.10, 0.05, 0.0) * sin(float(i) * 2.4)), 0.0), Q[i].z, 0.034, Q[i].w);
    if (o.x < r.x) r = o;
  }
  return r;
}

vec2 neighbors(vec3 p, vec2 r) {
  r = tin(p, r);
  r = fence(p, r);
  r = flatterer(p, r);
  r = echo(p, r);
  r = telephone(p, r);
  return gardens(p, r);
}

float neighborsFuzz(float id) {
  if (id == N_FELT || id == N_BEAK) return 0.010;
  if (id == N_HAT || id == N_TIE) return 0.005;
  if (id == N_TWINE || id == N_YARN) return 0.004;
  return id < N_TIN ? worldFuzz(id) : 0.0;
}

// ---- their surfaces --------------------------------------------------------------------------

// How much paint is left on the tin: none below 0
float paint(vec3 u, float lat) {
  return fbm(u * 11.0 + 7.0, 4) - 0.330 - 0.070 * exp(-lat * 9.0) - 0.035 * exp(-sq((lat - 0.27) / 0.05));
}
float edge(float k) { return smoothstep(0.0, 0.020, k); }

Mat tinMat(vec3 p, inout vec3 n, float id) {
  vec3 q = tinned(p), u = normalize(q);
  float lat = asin(clamp(abs(u.x), 0.0, 1.0)) * NR, k = paint(u, lat);
  vec3 c;
  if (q.x < 0.0) {
    c = rgb(212.0, 146.0, 134.0);
    // little flowers printed in rings; the plates did not quite line up
    float row = floor((lat - 0.37) / 0.165), round1 = TAU * NR * cos((0.37 + 0.165 * (row + 0.5)) / NR);
    vec2 g = vec2(atan(q.z, q.y) / TAU * max(floor(round1 / 0.165), 3.0) + 0.5 * mod(row, 2.0), (lat - 0.37) / 0.165);
    vec2 f = fract(g) - 0.5, o = f - vec2(0.05, 0.035);
    float turn = floor(g.x) * 1.3 + floor(g.y) * 2.1, on = step(0.37, lat) * smoothstep(0.30, 0.42, noise(u * 7.0 + 30.0));
    float line = length(f) - 0.27 * (0.62 + 0.38 * abs(cos((atan(f.y, f.x) + turn) * 2.5)));
    float fill = length(o) - 0.27 * (0.62 + 0.38 * abs(cos((atan(o.y, o.x) + turn) * 2.5)));
    c = mix(c, rgb(246.0, 220.0, 198.0), smoothstep(0.02, -0.01, fill) * on * 0.85);
    c = mix(c, rgb(148.0, 70.0, 74.0), smoothstep(0.030, 0.012, abs(line)) * on * 0.6);
    c = mix(c, rgb(226.0, 166.0, 74.0), smoothstep(0.085, 0.060, length(o)) * on * 0.9);
  } else {
    // mown in stripes, and then mown in stripes again
    c = mix(rgb(104.0, 142.0, 92.0), rgb(140.0, 170.0, 108.0), smoothstep(-0.12, 0.12, sin((lat - 0.33) * PI / 0.125)));
  }
  c *= 0.84 + 0.32 * fbm(u * 6.0, 3);
  c = mix(c, rgb(104.0, 74.0, 54.0), 0.5 * smoothstep(0.07, 0.015, lat) + 0.22 * smoothstep(0.55, 0.75, fbm(u * 5.0 + 20.0, 3)));
  // a cream undercoat shows round every chip
  c = mix(rgb(232.0, 214.0, 184.0), c, smoothstep(0.018, 0.026, k));
  Mat m = newMat(c);
  m.rough = 0.27 + 0.14 * noise(u * 30.0); m.spec = 0.05;
  if (k < 0.0 || id == N_RIVET) {
    // bare tin, a little rusty round the edges
    float rust = smoothstep(0.45, 0.70, fbm(u * 14.0 + 3.0, 3));
    m = newMat(mix(rgb(176.0, 168.0, 158.0), rgb(140.0, 84.0, 54.0), rust * 0.8));
    m.metal = 0.45 - rust * 0.4; m.rough = 0.50 + 0.3 * rust;
  }
  if (id == N_TIN) {
    float e = 0.004;
    vec3 g = vec3(edge(paint(u + vec3(e, 0, 0), lat)), edge(paint(u + vec3(0, e, 0), lat)), edge(paint(u + vec3(0, 0, e), lat))) - edge(k);
    n = normalize(n - rotY(g - u * dot(g, u), SEAM) * 0.45);
  }
  return m;
}

Mat birdMat(vec3 p, inout vec3 n, float id) {
  vec3 q = planted(p, BIRD_AT) / BIRD, b = tipped(q), h = b - vec3(0, 0.305, 0.004);
  if (id == N_LIQUID) { Mat m = newMat(rgb(196.0, 30.0, 30.0)); m.emi = vec3(0.085, 0.004, 0.003); m.rough = 0.12; m.spec = 0.05; return m; }
  if (id == N_FELT) {
    vec3 c = mix(rgb(222.0, 104.0, 84.0), rgb(190.0, 74.0, 62.0), noise(h * 26.0));
    // two halves, sewn
    float s = abs(h.z + 0.030), st = fract(atan(h.x, h.y) * 7.0);
    c = mix(c, rgb(244.0, 222.0, 184.0), smoothstep(0.016, 0.012, s) * smoothstep(0.12, 0.04, abs(st - 0.5) - 0.02));
    c = mix(c, rgb(240.0, 150.0, 120.0), 0.5 * smoothstep(0.050, 0.0, length(vec3(abs(h.x), h.yz) - vec3(0.082, -0.026, 0.056))));
    Mat m = newMat(c); m.spec = 0.0; return m;
  }
  if (id == N_BEAK) {
    vec3 c = mix(rgb(236.0, 170.0, 62.0), rgb(206.0, 128.0, 44.0), noise(h * 40.0));
    c *= mix(0.45, 1.0, smoothstep(0.262, 0.215, h.z));     // the end is always wet
    Mat m = newMat(c); m.spec = 0.0; return m;
  }
  if (id == N_HAT) {
    vec3 t = hatted(b);
    bool band = t.y > 0.0115 && t.y < 0.0375 && length(t.xz) < 0.072;
    Mat m = newMat(band ? rgb(226.0, 158.0, 66.0) : mix(rgb(70.0, 62.0, 78.0), rgb(104.0, 94.0, 112.0), noise(t * 70.0)));
    m.spec = 0.02; m.rough = 0.7;
    return m;
  }
  if (id == N_TIE) {
    vec3 k = tied(b);
    vec2 g = fract(k.xy / 0.026 + vec2(0.0, 0.5 * floor(k.x / 0.026))) - 0.5;
    Mat m = newMat(mix(rgb(44.0, 116.0, 122.0), rgb(242.0, 226.0, 190.0), smoothstep(0.26, 0.20, length(g))));
    m.spec = 0.0; return m;
  }
  if (id == N_BUTTON) { Mat m = newMat(rgb(240.0, 232.0, 214.0)); m.rough = 0.25; m.spec = 0.05; return m; }
  if (id == N_BEAD) { Mat m = newMat(rgb(14.0, 12.0, 16.0)); m.rough = 0.06; m.spec = 0.06; return m; }
  if (id >= N_FEATHER && id < N_THIMBLE) {
    float k = (id - N_FEATHER) / 0.3;
    vec3 c = k < 0.5 ? rgb(52.0, 128.0, 128.0) : (k < 1.5 ? rgb(230.0, 166.0, 70.0) : rgb(192.0, 78.0, 58.0));
    Mat m = newMat(c * (0.8 + 0.4 * noise(b * 50.0)));
    m.trans = 0.35; m.thick = 0.010; m.spec = 0.0;
    return m;
  }
  if (id == N_THIMBLE) {
    float wear = fbm(q * 26.0, 3);
    Mat m = newMat(mix(rgb(214.0, 210.0, 202.0), rgb(120.0, 112.0, 104.0), smoothstep(0.45, 0.75, wear)));
    m.metal = 1.0; m.rough = 0.24 + 0.22 * wear;
    return m;
  }
  if (id == N_WATER) {
    Mat m = newMat(rgb(54.0, 92.0, 104.0)); m.rough = 0.04; m.spec = 0.05;
    n = normalize(n + vec3(noise(p * 60.0) - 0.5, 0.0, noise(p * 60.0 + 9.0) - 0.5) * 0.06);
    return m;
  }
  // brass that somebody still polishes
  float wear = fbm(q * 30.0, 3);
  Mat m = newMat(mix(rgb(236.0, 182.0, 100.0), rgb(140.0, 96.0, 52.0), smoothstep(0.40, 0.75, wear)));
  m.metal = 1.0; m.rough = 0.22 + 0.25 * wear;
  return m;
}

float grain(vec3 q) {
  float w = noise(q * vec3(24.0, 2.2, 24.0) + 3.0);
  return 0.55 * w + 0.45 * noise(vec3(q.x * 90.0 + w * 5.0, q.y * 5.0, q.z * 90.0));
}

Mat clockMat(vec3 p, inout vec3 n, float id) {
  vec3 q = housed(p);
  if (id == N_WOOD) {
    float g = grain(q);
    vec3 c = mix(rgb(146.0, 98.0, 62.0), rgb(222.0, 172.0, 112.0), g);
    c *= 0.82 + 0.30 * cellRnd(vec3(floor((abs(q.z) > 0.119 ? q.x : q.z + 3.0) / 0.058 + 0.5) + 9.0, 2.0, 2.0)).x * step(q.y, 0.44);
    c = mix(c, rgb(98.0, 62.0, 42.0), 0.45 * smoothstep(0.55, 0.75, fbm(q * 7.0, 3)));
    if (max(arch(q.xy - DOOR.xy, 0.070, 0.072), abs(q.z - 0.08) - 0.068) < 0.0) c = rgb(96.0, 30.0, 30.0);   // red inside
    Mat m = newMat(c); m.rough = 0.55; m.spec = 0.03;
    return m;
  }
  if (id == N_TRIM || id == N_LEAF) {
    float w = fbm(q * 22.0 + 5.0, 3);
    vec3 c = id == N_TRIM ? rgb(238.0, 218.0, 178.0) : rgb(70.0, 134.0, 126.0);
    c *= 0.85 + 0.25 * noise(q * 60.0);
    c = mix(rgb(140.0, 96.0, 62.0) * (0.7 + 0.6 * grain(q)), c, smoothstep(0.36, 0.40, w));
    Mat m = newMat(c); m.rough = 0.5; m.spec = 0.035;
    return m;
  }
  if (id == N_SHINGLE) {
    vec3 s = roofed(q), k = shingle(s, sign(q.x));
    vec4 w = cellRnd(vec3(k.xy, 7.0));
    vec3 c = rgb(190.0, 84.0, 60.0);
    if (w.x > 0.91) c = rgb(216.0, 160.0, 76.0);
    else if (w.x > 0.80) c = rgb(82.0, 128.0, 122.0);
    else if (w.x > 0.66) c = rgb(232.0, 212.0, 170.0);
    else if (w.x > 0.46) c = rgb(214.0, 128.0, 104.0);
    c *= 0.72 + 0.45 * w.y;
    c *= 0.85 + 0.3 * noise(q * 40.0);
    Mat m = newMat(c); m.spec = 0.0; m.rough = 0.9;
    return m;
  }
  if (id == N_DIAL) {
    vec2 f = q.xy - DIAL.xy;
    float R = length(f), a = atan(f.x, f.y), k = floor(a / TAU * 12.0 + 0.5);
    vec3 c = mix(rgb(246.0, 230.0, 194.0), rgb(214.0, 178.0, 122.0), 0.7 * smoothstep(0.45, 0.8, fbm(q * 14.0, 3)) + 0.5 * smoothstep(0.09, 0.135, R));
    float b = a - k * TAU / 12.0;
    vec2 t = vec2(sin(b), cos(b)) * R;
    c = mix(c, rgb(52.0, 38.0, 40.0), ink(int(mod(k + 11.0, 12.0)), t - vec2(0.0, 0.101), 0.034));
    c = mix(c, rgb(92.0, 60.0, 46.0), 0.8 * smoothstep(0.0022, 0.0010, abs(R - 0.080)) + 0.8 * smoothstep(0.0022, 0.0010, abs(R - 0.122)));
    Mat m = newMat(c); m.rough = 0.45; m.spec = 0.035;
    return m;
  }
  if (id == N_IRON) { Mat m = newMat(rgb(120.0, 116.0, 122.0)); m.metal = 1.0; m.rough = 0.38; return m; }
  if (id == N_CUCKOO) {
    vec3 k = perched(q);
    vec3 c = mix(rgb(112.0, 158.0, 180.0), rgb(82.0, 124.0, 154.0), noise(q * 60.0));
    // a barred waistcoat, painted on by hand
    float belly = smoothstep(0.006, -0.004, k.y - 0.012 - 0.30 * k.z + 0.010 * noise(k * 80.0)) * step(abs(k.x), 0.047);
    c = mix(c, mix(rgb(244.0, 228.0, 196.0), rgb(96.0, 80.0, 84.0), smoothstep(0.35, 0.65, sin(k.y * 330.0 + 6.0 * noise(k * 40.0))) * 0.7), belly);
    float eye = length(vec3(abs(k.x), k.yz) - vec3(0.036, 0.060, 0.078));
    c = mix(c, rgb(248.0, 236.0, 206.0), smoothstep(0.0150, 0.0135, eye));
    c = mix(c, rgb(24.0, 20.0, 26.0), smoothstep(0.0085, 0.0070, eye));
    c = mix(c, rgb(170.0, 122.0, 78.0), smoothstep(0.66, 0.70, fbm(k * 30.0 + 2.0, 3)));
    Mat m = newMat(c); m.rough = 0.5; m.spec = 0.03;
    return m;
  }
  if (id == N_TONGS) { Mat m = newMat(mix(rgb(238.0, 206.0, 150.0), rgb(196.0, 150.0, 98.0), noise(q * vec3(70.0, 70.0, 20.0)))); m.rough = 0.6; return m; }
  if (id == N_VINE) {
    vec3 c = mix(rgb(92.0, 132.0, 78.0), rgb(140.0, 160.0, 90.0), noise(q * 40.0));
    c = mix(c, rgb(170.0, 120.0, 74.0), smoothstep(0.56, 0.62, fbm(q * 26.0, 3)));
    Mat m = newMat(c); m.rough = 0.55;
    return m;
  }
  if (id == N_PANE) { Mat m = newMat(vec3(0.0)); m.emi = vec3(1.0, 0.56, 0.20) * (1.3 + 0.9 * noise(q * 18.0)); m.spec = 0.0; return m; }
  if (id == N_BILL) { Mat m = newMat(rgb(238.0, 160.0, 54.0)); m.rough = 0.45; return m; }
  if (id == N_CONE) {
    float k = noise(q * 90.0);
    Mat m = newMat(mix(rgb(92.0, 58.0, 38.0), rgb(166.0, 118.0, 74.0), k)); m.rough = 0.6; m.spec = 0.03;
    return m;
  }
  // the reel
  vec3 c = q - vec3(0.135, 1.165, -0.070);
  Mat m = newMat(abs(c.y) < 0.060 ? mix(rgb(208.0, 120.0, 116.0), rgb(180.0, 92.0, 92.0), noise(vec3(1.0, c.y * 300.0, 1.0))) : rgb(206.0, 164.0, 110.0) * (0.8 + 0.4 * grain(q)));
  m.spec = 0.02;
  return m;
}

Mat fenceMat(vec3 p, inout vec3 n, float id) {
  vec3 q = tinned(p);
  if (id == N_TWINE) { Mat m = newMat(rgb(226.0, 206.0, 168.0) * (0.75 + 0.4 * noise(p * 150.0))); m.spec = 0.0; return m; }
  if (id >= N_HEAD) {
    bool struck = id > N_HEAD + 0.25;
    float g = noise(p * 160.0);
    Mat m = newMat(struck ? rgb(38.0, 32.0, 32.0) * (0.6 + g) : mix(rgb(196.0, 60.0, 44.0), rgb(150.0, 40.0, 34.0), g));
    m.rough = 0.75; m.spec = 0.03;
    n = normalize(n + (vec3(g, noise(p * 160.0 + 7.0), noise(p * 160.0 + 13.0)) - 0.5) * 0.35);
    return m;
  }
  vec3 c = mix(rgb(228.0, 196.0, 146.0), rgb(190.0, 148.0, 98.0), noise(vec3(q.x * 120.0, length(q.yz) * 7.0, q.z * 120.0)));
  c *= 0.85 + 0.25 * noise(p * 14.0);
  Mat m = newMat(c); m.rough = 0.7; m.spec = 0.025;
  return m;
}

Mat telephoneMat(vec3 p, float id) {
  if (id == N_YARN) { Mat m = newMat(mix(rgb(196.0, 78.0, 50.0), rgb(150.0, 54.0, 42.0), noise(p * 90.0))); m.spec = 0.0; return m; }
  if (id == N_CARD) {
    bool echoes = p.x > 0.0;
    vec3 c = pasted(planted(p, echoes ? NOTICE_AT + 3 : NOTICE_AT));
    float k = echoes ? ink(14, c.xy - vec2(0.0, 0.017), 0.074) + ink(14, c.xy + vec2(0.0, 0.052), 0.074)
                     : ink(12, c.xy - vec2(0.0, 0.014), 0.072) + ink(13, c.xy + vec2(0.004, 0.047), 0.072);
    vec3 col = mix(rgb(244.0, 230.0, 200.0), rgb(206.0, 172.0, 122.0), 0.55 * smoothstep(0.45, 0.8, fbm(p * 16.0, 3)) + 0.5 * smoothstep(-0.018, 0.0, sdBox2(c.xy, vec2(0.150, 0.088))));
    Mat m = newMat(mix(col, rgb(48.0, 36.0, 40.0), sat(k)));
    m.spec = 0.0; m.trans = 0.25; m.thick = 0.010;
    return m;
  }
  vec3 e = wired(p), c = canned(e);
  if (length(c.yz) > 0.049 && abs(c.x) < 0.044) {
    // the labels are still on: his neighbors like plums and peas
    vec3 b = e.x < 0.5 * WIRE ? rgb(168.0, 84.0, 102.0) : rgb(92.0, 142.0, 96.0);
    vec2 g = vec2(fract(atan(c.y, c.z) * 1.6) - 0.5, c.x / 0.032);
    vec3 col = mix(rgb(238.0, 222.0, 186.0), b, smoothstep(0.030, 0.032, abs(c.x)) + smoothstep(0.34, 0.28, length(g)));
    Mat m = newMat(col * (0.85 + 0.25 * noise(p * 70.0))); m.rough = 0.6; m.spec = 0.03;
    return m;
  }
  Mat m = newMat(rgb(214.0, 210.0, 202.0)); m.metal = 0.85; m.rough = 0.32 + 0.2 * noise(p * 60.0);
  return m;
}

// Toy makers airbrush the underside, so that a ball looks round
vec3 airbrush(float y) { return mix(vec3(0.20, 0.25, 0.38), vec3(1.0), smoothstep(-1.40, -0.18, y)); }

Mat neighborsMat(vec3 p, inout vec3 n, float id) {
  if (id < N_BRASS) {
    Mat m;
    if (id < N_TIN) m = worldMat(p, n, id);
    else if (id < N_MATCH) m = tinMat(p, n, id);
    else m = fenceMat(p, n, id);
    if (id > N_TIN - 0.5 || id < W_GRASS) m.alb *= airbrush(p.y);
    return m;
  }
  if (id < N_WOOD) return birdMat(p, n, id);
  if (id >= N_CAN) return telephoneMat(p, id);
  return clockMat(p, n, id);
}
