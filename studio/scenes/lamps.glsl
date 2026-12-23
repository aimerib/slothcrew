// Chapter II. The first planet had three lamps, and all of them were out.
//@ exposure = 1.0
//@ power = 1.18
//@ sat = 1.20
//@ bloom = 0.10
//@ vignette = 0.45
//@ print 0 = LEAVE ON | American Typewriter | bold
//@ print 1 = n = 1 | American Typewriter | bold
//@ print 2 = TAKE ONE | American Typewriter | bold
//@ print 3 = 1     2     3     4     5     6     7     8 | Futura | bold
//@ print 4 = PATIENCE | Rockwell | bold
//@ print 5 = AVERAGE CONTENTS 40 | Futura | bold

uniform float uPortrait;     // 1: the tall crop for phones
uniform float uLit;          // how many lamps are lit, 0 to 3; he walks further off with each

#include "../props/sloth.glsl"
#include "../props/lantern.glsl"
#include "../props/world.glsl"
#include "../props/lamps.glsl"

#define NLIGHTS (4 + int(uLit + 0.5))      // the lamps come last, and only count when they are lit
#define HAZE
#define HAZE_COLOR vec3(1.3, 1.4, 0.9)      // lamp smoke, a little more golden than the lamps

Cam camera();

// Marks. Frames take four each
#define ONE 40
#define TWO 44
#define THREE 48
#define LOW vec2(MARK(TWO + 1).w, MARK(TWO + 2).w)      // the ground under the dandelion and its label
#define HIM 52
#define HELD 56
#define FIRE 60      // where the flames are: 60 his lantern, 61 to 63 the lamps
#define BOX 64
#define STARS 68     // the brass ones, on threads

float flicker(float k) {
  float b = float(uFrame) * TAU / 12.0;
  return 1.0 + 0.045 * sin(b * 2.0 + k * 2.1) + 0.030 * sin(b * 5.0 + k * 1.3);
}

// How high the ground is under a spot in somebody's own frame, so that both feet reach it
float ground(int who, vec2 at, float paving) {
  vec3 up = MARK(who + 2).xyz, v = outside(who, vec3(at.x, 0, at.y)) - PL;
  float b = dot(v, up);
  return (sqrt(max(b * b - dot(v, v) + sq(PLR + paving), 0.0)) - b) / MARK(who).w;
}
vec3 step3(float x, float lift, float z) { return vec3(x, 0.058 + lift + ground(HIM, vec2(x, z), 0.024), z); }

void sceneInit() {
  int k = int(uLit + 0.5);
  bool tall = uPortrait > 0.5;      // phones look from the other end of the street

  // the lamps, each crooked in its own way
  vec3 u = onStreet(-0.05, 0.250);
  stand(ONE, PL + u * PLR, u + vec3(0.20, 0, -0.34), 0.0, 1.06);
  u = onStreet(0.17, -0.285);
  stand(TWO, PL + u * PLR, u + vec3(-0.08, 0, -0.06), tall ? 0.45 : 0.0, 0.96);
  SETMARK(TWO + 1, vec4(MARK(TWO + 1).xyz, ground(TWO, WEED.xz, 0.0)));
  SETMARK(TWO + 2, vec4(MARK(TWO + 2).xyz, ground(TWO, NOTE.xz, 0.0)));
  u = onStreet(0.48, -0.340);
  stand(THREE, PL + u * PLR, u + vec3(-0.27, 0, -0.16), tall ? 0.75 : -0.12, 0.95);

  // where he has got to, and which way he faces
  vec2 at = k == 0 ? vec2(-0.31, -0.01) : (k == 1 ? vec2(-0.46, -0.02) : (k == 2 ? vec2(-0.59, -0.02) : vec2(-0.71, -0.03)));
  if (tall && k > 1) at.y = 0.06;      // or the magnifying glass is in the way
  float size = k == 0 ? 1.0 : (k == 1 ? 0.88 : (k == 2 ? 0.77 : 0.68));
  float turn = k == 1 ? -1.10 : 0.80;
  u = onStreet(at.x, at.y);
  // the planet pulls straight down everywhere, but he was brought up to stand upright
  vec3 up = u + (k == 0 ? vec3(0.12, 0.10, 0) : (k == 1 ? vec3(0.22, 0.20, 0) : (k == 2 ? vec3(0.34, 0.35, 0) : vec3(0.40, 0.42, 0.04))));
  stand(HIM, PL + u * (PLR + 0.024), up, turn, size);

  Sloth s = slothRest();
  if (k == 0) {
    // under the first lamp, looking up, one hand on the valve
    s.hip = vec3(0.0, 0.365, -0.02); s.chest = vec3(-0.015, 0.590, -0.040); s.head = vec3(-0.02, 0.870, -0.030);
    s.headAng = vec3(-0.40, -0.14, 0.12); s.gaze = vec2(0.05, 0.45); s.lid = 0.27;
    s.handL = inside(HIM, outside(ONE, VALVE + VALVE_IN * vec3(-0.060, 0.120, 0.195)));
    s.clawHL = vec3(0.1, -0.4, 1.0); s.wideHL = vec3(-1.0, 0, 0.1); s.poleHL = vec3(0.6, -1.0, -0.3);
    s.handR = vec3(-0.505, 0.990, 0.100); s.clawHR = vec3(-1.0, 0.12, 0.25); s.wideHR = vec3(0.25, 0, 1.0); s.poleHR = vec3(-0.35, -1.0, -0.25);
    s.footL = step3(0.125, 0.0, 0.075); s.footR = step3(-0.115, 0.0, -0.035);
    s.wind = 0.10;
  } else if (k == 1) {
    // off he goes, looking back over his shoulder
    s.hip = vec3(0.0, 0.350, 0.0); s.chest = vec3(0.02, 0.570, 0.050); s.head = vec3(0.045, 0.850, 0.070);
    s.headAng = vec3(-0.16, 1.62, 0.05); s.gaze = vec2(0.5, 0.25); s.lid = 0.30;
    s.handR = vec3(-0.230, 0.560, 0.430); s.clawHR = vec3(-0.15, 0.05, 1.0); s.wideHR = vec3(1.0, 0, 0.15); s.poleHR = vec3(-0.6, -1.0, -0.4);
    s.handL = vec3(0.300, 0.300, -0.120); s.clawHL = vec3(0.15, -1.0, 0.1); s.poleHL = vec3(1.0, 0.0, -0.9);
    s.footL = step3(0.110, 0.0, -0.110); s.footR = step3(-0.110, 0.0, 0.150);
    s.wind = -0.35;
  } else if (k == 2) {
    // further, backwards now, with a hand against the glare
    s.hip = vec3(0.005, 0.350, -0.030); s.chest = vec3(0.0, 0.565, -0.065); s.head = vec3(-0.005, 0.845, -0.050);
    s.headAng = vec3(-0.14, -0.06, 0.12); s.gaze = vec2(0.10, 0.10); s.lid = 0.44;
    s.handL = vec3(0.205, 1.055, 0.190); s.clawHL = vec3(-1.0, 0.0, 0.20); s.wideHL = vec3(-0.22, 0.05, -1.0); s.poleHL = vec3(1.0, -0.4, 0.1);
    s.handR = vec3(-0.400, 0.480, 0.020); s.clawHR = vec3(-1.0, -0.25, 0.25); s.wideHR = vec3(0.25, 0, 1.0); s.poleHR = vec3(-0.5, -1.0, -0.6);
    if (tall) { s.handR = vec3(-0.110, 0.440, 0.330); s.clawHR = vec3(-0.15, -0.10, 1.0); s.wideHR = vec3(1.0, 0, 0.35); }
    s.footL = step3(0.110, 0.0, 0.130); s.footR = step3(-0.120, 0.030, -0.170); s.clawFR = vec3(-0.1, -0.35, 1.0);
    s.wind = 0.20;
  } else {
    // the far edge: enough light now to put the lantern down, and look
    s.hip = vec3(-0.010, 0.350, -0.01); s.chest = vec3(-0.020, 0.570, 0.0); s.head = vec3(-0.005, 0.850, 0.045);
    s.headAng = vec3(-0.14, -0.04, 0.15); s.gaze = vec2(0.10, 0.10); s.lid = 0.34;
    s.handR = vec3(-0.275, 0.115 + ground(HIM, vec2(-0.275, 0.050), 0.024), 0.050); s.clawHR = vec3(-0.12, -1.0, 0.20); s.poleHR = vec3(-0.9, 0.0, -1.0);
    s.handL = vec3(0.130, 0.530, 0.260); s.clawHL = vec3(-0.8, -0.2, 0.5); s.wideHL = vec3(0.1, 1.0, 0.0); s.poleHL = vec3(1.0, -0.8, -0.4);
    s.footL = step3(0.120, 0.0, 0.070); s.footR = step3(-0.120, 0.0, 0.050);
    s.wind = 0.05;
  }

  // what else is lying about, and hanging about
  u = normalize(tall ? vec3(0.10, 0.75, 0.62) : vec3(-0.530, 0.752, 0.392));
  stand(BOX, PL + u * (PLR + 0.030), u + vec3(0.03, 0, -0.04), tall ? 0.95 : -0.12, tall ? 1.25 : 1.0);
  SETMARK(STARS, tall ? vec4(0.11, 1.82, -2.58, 0.090) : vec4(3.00, 1.39, -0.88, 0.075));
  SETMARK(STARS + 1, tall ? vec4(-1.59, 2.14, -0.78, 0.060) : vec4(3.52, 1.76, -1.53, 0.055));

  vec3 lamp = s.handR + normalize(s.clawHR) * 0.148 + vec3(0, 0.020, 0);
  slothRig(s);

  stand(HELD, outside(HIM, lamp), MARK(HIM + 2).xyz, turn, size);
  if (k == 3) stand(HELD, PL + onStreet(-0.475, 0.055) * (PLR + 0.018) + up * 0.345 * size, up, turn, size);
  SETMARK(FIRE, vec4(outside(HELD, LANTERN_FLAME), 0));
  SETMARK(FIRE + 1, vec4(outside(ONE, rotZ(ONE_FLAME - MENDED, -0.075) + MENDED), 0));
  SETMARK(FIRE + 2, vec4(outside(TWO, TWO_BULB), 0));
  SETMARK(FIRE + 3, vec4(outside(THREE, THREE_FLAME), 0));
}

// Five tufts of grass and four pins: which way they lie from the planet's middle, then a seed
const vec4 WILD[9] = vec4[9](
  vec4(-0.641, 0.741, 0.200, 1.0), vec4(-0.400, 0.735, 0.546, 2.3), vec4(-0.142, 0.809, 0.571, 3.1), vec4(-0.331, 0.907, -0.261, 4.7), vec4(0.140, 0.700, 0.700, 5.2),
  vec4(-0.687, 0.687, 0.239, 1.7), vec4(-0.651, 0.685, 0.328, 2.9), vec4(-0.567, 0.696, 0.439, 4.1), vec4(-0.105, 0.726, 0.680, 5.3)
);
vec2 wild(vec3 p, vec2 r) {
  vec3 o = p - PL;
  float l = length(o) - PLR;
  if (l > 0.40) return l - 0.30 < r.x ? vec2(l - 0.30, W_GRASS) : r;
  for (int i = ZERO; i < 9; i++) {
    vec4 w = WILD[i];
    float b = length(o - w.xyz * PLR) - 0.24;
    if (b > r.x) continue;
    if (b > 0.10) { r = vec2(b, W_GRASS); continue; }
    vec3 q = standAt(p, PL + w.xyz * PLR, normalize(w.xyz + vec3(0.10, 0.0, 0.10) * sin(w.w * 5.0)), w.w);
    if (i < 5) r = tuft(q, w.w, r);
    else { vec2 o = pin(q, 0.13 + 0.03 * sin(w.w * 3.0), 0.021, fract(w.w * 0.37)); if (o.x < r.x) r = o; }
  }
  return r;
}

vec2 stars(vec3 p, vec2 r) {
  for (int i = ZERO; i < 2; i++) {
    vec4 s = MARK(STARS + i);
    vec3 q = p - s.xyz;
    float b = max(length(q.xz) - s.w, -q.y - s.w);
    if (b > r.x) continue;
    if (b > 0.10) { r = vec2(b, W_STAR); continue; }
    float d = star(rotY(q, 0.35 - float(i) * 0.6 - READER), s.w);
    if (d < r.x) r = vec2(d, W_STAR);
    d = thread(p, s.xyz + vec3(0, s.w * 0.9, 0), 3.0, 0.0032);
    if (d < r.x) r = vec2(d, W_THREAD);
  }
  return r;
}

vec4 bounds() { return vec4(0.8, 0.1, -0.2, 3.9); }
vec4 hero() { return vec4(outside(HIM, vec3(0.0, 0.62, 0.10)), 0.85 * MARK(HIM).w); }

vec2 map(vec3 p) {
  vec2 r = planet(p, vec2(1e3, M_MOSS)), o;
  r = stars(p, wild(p, r));
  r = matchbox(inside(BOX, p), r);
  float s = MARK(ONE).w;
  o = lampOne(inside(ONE, p), vec2(r.x / s, r.y)); if (o.x * s < r.x) r = vec2(o.x * s, o.y);
  s = MARK(TWO).w;
  o = lampTwo(inside(TWO, p), LOW, vec2(r.x / s, r.y)); if (o.x * s < r.x) r = vec2(o.x * s, o.y);
  s = MARK(THREE).w;
  o = lampThree(inside(THREE, p), vec2(r.x / s, r.y)); if (o.x * s < r.x) r = vec2(o.x * s, o.y);
  s = MARK(HIM).w;
  o = slothMap(inside(HIM, p)); if (o.x * s < r.x) r = vec2(o.x * s, o.y);
  o = lanternMap(inside(HELD, p)); if (o.x * s < r.x) r = vec2(o.x * s, o.y);
  return r;
}

float fuzz(float id) {
  if (id < 10.0) return slothFuzz(id) * MARK(HIM).w;
  return id < 49.0 ? worldFuzz(id) : lampsFuzz(id);
}

Mat material(vec3 p, inout vec3 n, float id) {
  if (id < 10.0) {
    mat3 F = FRAME(HIM);
    vec3 m = n * F;
    Mat o = slothMat(inside(HIM, p), m, id);
    n = F * m;
    return o;
  }
  if (id == L_FLAME) {
    // his, the bulb of the second lamp, or one of the others
    if (length(p - MARK(FIRE).xyz) < 0.10) return lanternMat(inside(HELD, p), n, id);
    Mat m = newMat(vec3(0));
    m.lamp = 1.0; m.spec = 0.0;
    if (length(p - MARK(FIRE + 2).xyz) < 0.10) {
      m.emi = mix(vec3(1.0, 0.50, 0.18) * 7.0, vec3(1.0, 0.82, 0.55) * 20.0, smoothstep(0.1, 0.8, dot(n, normalize(camera().ro - p))));
      return m;
    }
    if (length(p - MARK(FIRE + 1).xyz) < 0.30) lampOne(inside(ONE, p), vec2(1e3, 0.0)); else lampThree(inside(THREE, p), vec2(1e3, 0.0));
    m.emi = mix(vec3(1.0, 0.64, 0.28) * 26.0, vec3(1.0, 0.36, 0.08) * 15.0, smoothstep(0.25, 1.0, gFlame));
    return m;
  }
  if (id < 20.0) return lanternMat(inside(HELD, p), n, id);
  if (id < 49.0) return worldMat(p, n, id);
  if (id >= M_BOX || ((id == M_WOOD || id == M_BUTTON + 0.2) && length(p - MARK(BOX).xyz) < 0.30)) {
    vec3 m = n * FRAME(BOX);
    Mat o = lampsMat(inside(BOX, p), m, id, vec3(0));
    n = FRAME(BOX) * m;
    return o;
  }
  if (id >= M_SLATE && id < M_CARD) return lampsMat(p, n, id, vec3(0));
  // the rest belongs to one of the lamps, and is painted in that lamp's own frame
  vec3 a = inside(ONE, p), b = inside(TWO, p), c = inside(THREE, p);
  float da = lampOne(a, vec2(1e3, 0.0)).x, db = lampTwo(b, LOW, vec2(1e3, 0.0)).x, dc = lampThree(c, vec2(1e3, 0.0)).x;
  int f = da < min(db, dc) ? ONE : (db < dc ? TWO : THREE);
  if (f == ONE) lampOne(a, vec2(1e3, 0.0)); else if (f == TWO) lampTwo(b, LOW, vec2(1e3, 0.0));      // once more, for gLabel
  vec3 q = vec3(gLabel.xy, f == ONE ? -1.0 : 1.0), m = n * FRAME(f);
  Mat o = lampsMat(f == ONE ? a : (f == TWO ? b : c), m, id, q);
  n = FRAME(f) * m;
  return o;
}

// ---- light ----------------------------------------------------------------------------

Light getLight(int i) {
  if (i == 0) return Light(MARK(FIRE).xyz, 0.022 * MARK(HIM).w, LANTERN_COLOR * 1.35 * pow(MARK(HIM).w, 1.4) * flicker(0.0), vec3(0), -1.0);
  // moonlight from behind, over the far edge; the more lamps, the less you notice it
  if (i == 1) return Light(vec3(-2.0, 4.4, -4.6), 0.55, vec3(0.42, 0.68, 1.0) * mix(160.0, 85.0, uLit / 3.0), vec3(0), -2.0);
  // the big blue silk
  if (i == 2) return Light(vec3(-3.4, 3.2, 5.4), 1.6, vec3(0.42, 0.46, 0.90) * mix(13.0, 9.0, uLit / 3.0), vec3(0), -2.0);
  // a small gold card for his face
  if (i == 3) return Light(MARK(HIM).xyz + vec3(1.45, 1.30, 1.75), 0.30, vec3(1.0, 0.70, 0.42) * 4.6, vec3(0), -2.0);
  // and the lamps
  if (i == 4) return Light(MARK(FIRE + 1).xyz, 0.035, vec3(1.0, 0.47, 0.15) * 14.0 * flicker(1.0), vec3(0), -1.0);
  if (i == 5) return Light(MARK(FIRE + 2).xyz, 0.045, vec3(1.0, 0.61, 0.28) * 22.0, normalize(-MARK(TWO + 2).xyz), 0.35);
  return Light(MARK(FIRE + 3).xyz, 0.040, vec3(1.0, 0.46, 0.15) * 9.5 * flicker(2.0), vec3(0), -1.0);
}

float haze(vec3 p) { return 0.020 + 0.05 * smoothstep(-0.4, -2.0, p.y); }

vec3 sky(vec3 rd) {
  vec3 v = normalize(mix(gLook, rd, 0.2));
  vec3 c = backdrop(v, rgb(20.0, 22.0, 54.0), rgb(36.0, 60.0, 104.0), rgb(70.0, 126.0, 132.0), -0.36, 0.50);
  // the canvas is paler behind the lamps, where the moon must be
  vec2 q = vec2(atan(v.x, -v.z) + (uPortrait > 0.5 ? 0.80 : -0.27), v.y - 0.01) * vec2(3.6, 5.0);
  c += rgb(96.0, 140.0, 172.0) * 0.62 * exp(-dot(q, q));
  float up = smoothstep(-0.26, -0.04, v.y);
  c += rgb(255.0, 226.0, 178.0) * up * (dabs(v, 24.0, 0.16, 0.040, 3.0) + dabs(v, 52.0, 0.12, 0.048, 9.0) * 0.45);
  return c * 0.62;
}
vec3 ambient(vec3 rd) { return mix(vec3(0.020, 0.045, 0.060), vec3(0.018, 0.022, 0.060), smoothstep(-0.4, 0.6, rd.y)); }

Cam camera() {
  if (uPortrait > 0.5) return Cam(vec3(5.3, 1.0, 3.3), vec3(1.05, 0.50, 0.0), 37.0, 0.022, 5.3, 0.0, vec2(0));
  return Cam(vec3(0.0, 1.25, 6.2), vec3(0.0, 0.45, 0.0), 32.0, 0.030, 6.2, 0.0, vec2(0.085, 0.0));
}
