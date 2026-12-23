// Chapter five, Nightrunner. A planet with the lamps off, and a door that waits.
//@ exposure = 1.0
//@ power = 1.18
//@ sat = 1.2
//@ bloom = 0.10
//@ vignette = 0.45

// Everything idles in twelve frames. Frames 12 to 14 are 6 to 8 over again, with a blink.
#define BEAT (float(uFrame > 11 ? uFrame - 6 : uFrame) * TAU / 12.0)
uniform float uPortrait;     // 1: the tall crop for phones
uniform float uOpen;         // 0 shut, 1 wide open
// Three more for the game behind the door, where words can be taken away.
uniform float uDark;         // 1: the light is gone from under the door
uniform float uAlone;        // 1: he is not here
uniform float uTimeless;     // 1: the mat says TAKE YOUR
#define DOOR_LIT (1.0 - uDark)

#include "../props/sloth.glsl"
#include "../props/lantern.glsl"
#include "../props/world.glsl"
#include "../props/door.glsl"

#define NLIGHTS 9
#define HAZE

#define N_SLATE 60.0
#define N_COIR 61.0
#define N_KEY 62.0
#define N_SHARD 63.0

const vec3 PLANET = vec3(-0.92, -2.62, 0.0);
const float PR = 2.0, SLATE = 5.2;

vec3 gAt = vec3(0);     // what is being lit just now, in the door's frame
float gWho = 0.0;       // and what it is: 0 a thing, 1 the ground, 2 the mist

// ---- who stands where ---------------------------------------------------------------

// Four marks each: a foot, and three axes. 40 the door, 44 the sloth, 48 the lantern, 52 the mat.
mat3 axes(vec3 up, float yaw) {
  vec3 x = vec3(cos(yaw), 0.0, -sin(yaw));
  x = normalize(x - up * dot(x, up));
  return mat3(x, up, cross(x, up));
}
vec3 into(int i, vec3 p) { p -= MARK(i).xyz; return vec3(dot(p, MARK(i + 1).xyz), dot(p, MARK(i + 2).xyz), dot(p, MARK(i + 3).xyz)); }
vec3 turnIn(int i, vec3 v) { return vec3(dot(v, MARK(i + 1).xyz), dot(v, MARK(i + 2).xyz), dot(v, MARK(i + 3).xyz)); }
vec3 turnOut(int i, vec3 v) { return MARK(i + 1).xyz * v.x + MARK(i + 2).xyz * v.y + MARK(i + 3).xyz * v.z; }
#define SL_WORLD(h) (MARK(44).xyz + MARK(46).xyz * (h))
#define PLACE(i, foot, w, M) SETMARK(i, vec4(foot, w)); SETMARK(i + 1, vec4(M[0], 0)); SETMARK(i + 2, vec4(M[1], 0)); SETMARK(i + 3, vec4(M[2], 0));

Cam camera() {
  if (uPortrait > 0.5) return Cam(vec3(-0.83, 0.75, 8.2), vec3(-0.83, 0.02, 0.0), 23.6, 0.040, 8.0, 0.0, vec2(0));
  return Cam(vec3(-0.06, 0.72, 8.2), vec3(-0.06, 0.04, 0.0), 19.6, 0.040, 8.0, 0.0, vec2(0));
}

// A ball clad in split slate: flakes laid one over another, no two alike.
// x: distance, y: which flake, z: how far in from its edge
vec3 slates(vec3 p) {
  float l = length(p), best = l - PR + 0.030, who = 0.5, edge = 0.0;
  vec3 x = p / l * SLATE, n = floor(x);
  float rag = (noise(p * 17.0) - 0.5) * 0.030 + (noise(p * 62.0) - 0.5) * 0.010;
  for (int k = ZERO - 1; k <= 1; k++)
  for (int j = -1; j <= 1; j++)
  for (int i = -1; i <= 1; i++) {
    vec3 g = n + vec3(float(i), float(j), float(k));
    vec4 o = cellRnd(g);
    vec3 c = g + o.xyz;
    float lc = length(c);
    if (abs(lc - SLATE) > 0.66) continue;
    c /= lc;
    // under the mat and where he stands they have been trodden flat
    vec3 at = c * PR + PLANET;
    float calm = max(smoothstep(0.62, 0.30, length(at - MARK(52).xyz)), 0.9 * smoothstep(0.95, 0.60, length(at - MARK(44).xyz)));
    float lift = (o.w - 0.5) * mix(0.044, 0.012, calm);
    vec3 h = p - c * (PR + lift);
    if (length(h) - 0.42 > best) continue;
    vec3 N = normalize(c + (fract(o.wxy * vec3(17.1, 13.7, 5.3)) - 0.5) * 0.17 * (1.0 - calm));
    float a = o.w * 57.0;
    vec3 T = normalize(cross(N, vec3(cos(a), sin(a * 1.7), sin(a))));
    vec2 u = vec2(dot(h, T), dot(h, cross(N, T)) * 1.35);
    // five breaks, more or less straight
    float cut = -1.0;
    for (int e = 0; e < 5; e++) {
      float t = (float(e) + 0.7 * fract(o.x * 31.0 + float(e) * 0.37)) * 1.2566;
      cut = max(cut, dot(u, vec2(cos(t), sin(t))) - 0.17 - 0.15 * fract(o.y * 47.0 + float(e) * 0.61));
    }
    cut += rag;
    float d = smax(cut * 0.8, abs(mix(dot(h, N), l - PR - lift, calm)) - 0.010, 0.004);
    if (d < best) { best = d; who = o.w; edge = -cut; }
  }
  return vec3(best, who, edge);
}

// How high the slate is under a point x, z of someone's own frame
float under(vec3 foot, mat3 M, vec2 xz) {
  float y = 0.16;
  for (int i = ZERO; i < 24; i++) y -= 0.6 * slates(foot + M * vec3(xz.x, y, xz.y) - PLANET).x;
  return y;
}

void sceneInit() {
  // a heavy door: slow to start, slow to stop
  float u = uOpen, turn = radians(150.0) * (0.35 * u + 0.65 * u * u * (3.0 - 2.0 * u));
  vec3 out_ = normalize(vec3(0.215, 1.0, -0.02)), up = normalize(vec3(0.140, 1.0, -0.02));
  mat3 M = axes(up, radians(-24.0));
  vec3 foot = PLANET + out_ * (PR + 0.092);
  PLACE(40, foot, turn, M)
  SETMARK(56, vec4(normalize(turnIn(40, foot + up * 0.6 - camera().ro)), 0));

  // the mat lies in front of the step, where the ground starts to fall away
  vec3 mat = normalize(foot + M[2] * 0.70 - M[0] * 0.03 - PLANET);
  mat3 A = axes(mat, radians(-19.0));
  PLACE(52, PLANET + mat * PR, 0.0, A)

  out_ = normalize(vec3(-0.345, 1.0, 0.12)); up = normalize(vec3(-0.150, 1.0, 0.05));
  M = axes(up, radians(50.0));
  foot = PLANET + out_ * PR;
  PLACE(44, foot, 0.0, M)

  // he holds the lantern up and leans in to see; as the door opens he straightens,
  // and forgets that he is holding anything
  float awe = smoothstep(0.10, 0.75, u), back = sin(PI * sat(u * 1.15)) * 0.020, breath = sin(BEAT);
  Sloth s = slothRest();
  s.hip = vec3(0.0, 0.25, -0.045);
  s.chest = mix(vec3(0.010, 0.455, 0.070), vec3(0.005, 0.468, 0.040), awe) + vec3(0.0, 0.002 * breath, -back);
  s.head = mix(vec3(0.010, 0.722, 0.205), vec3(0.0, 0.752, 0.145), awe) + vec3(0.0, 0.003 * breath, -1.6 * back);
  s.headAng = vec3(mix(-0.02, -0.13, awe), 0.06, mix(0.10, 0.03, awe) + 0.010 * breath);
  s.handL = mix(vec3(0.24, 1.030, 0.410), vec3(0.25, 0.900, 0.380), awe) + vec3(0.0, 0.004 * breath, 0.0); s.poleHL = vec3(1.0, -0.6, 0.0);
  s.clawHL = vec3(0.25, 0.05, 0.96); s.wideHL = vec3(0.96, 0.0, -0.25);
  s.handR = vec3(-0.05, 0.45, 0.265 - 0.02 * awe - back); s.poleHR = vec3(-0.45, -1.0, -0.1);
  s.clawHR = vec3(0.95, 0.25, 0.10); s.wideHR = vec3(0.0, 1.0, 0.0);
  // feet flat on the slate, whatever the slate is doing
  vec2 fl = vec2(0.125, 0.10), fr = vec2(-0.165, -0.03);
  float hl = under(foot, M, fl), hr = under(foot, M, fr);
  s.footL = vec3(fl.x, hl + 0.055, fl.y); s.footR = vec3(fr.x, hr + 0.055, fr.y);
  s.clawFL = vec3(0.12, (under(foot, M, fl + vec2(0.01, 0.10)) - hl - 0.030) * 10.0, 1.0);
  s.clawFR = vec3(-0.12, (under(foot, M, fr + vec2(-0.01, 0.10)) - hr - 0.030) * 10.0, 1.0);
  s.gaze = vec2(1.1, -0.10 + 0.10 * awe); s.lid = uFrame == 13 ? 1.0 : (uFrame > 11 ? 0.66 : mix(0.22, 0.06, awe)); s.smile = mix(0.25, 0.90, awe);
  s.wind = -0.08 - 0.42 * awe - 0.05 * sin(BEAT - 0.6);
  slothRig(s);

  // the lantern hangs in the crook of the middle claw, towards the middle of the
  // planet, as everything does here
  vec3 ring = foot + M * (s.handL + normalize(s.clawHL) * 0.0914 + vec3(0.0, 0.030, 0.0));
  mat3 L = axes(normalize(normalize(ring - PLANET) + M[2] * 0.045 * sin(BEAT - 0.9) + M[0] * 0.030 * sin(BEAT + 0.4)), radians(65.0));
  PLACE(48, ring, 0.0, L)
}

vec4 bounds() { return vec4(-0.9, -0.6, 0.0, 3.6); }
vec4 hero() { return vec4(-0.93, 0.02, 0.10, 1.08); }

// ---- the ground -----------------------------------------------------------------------

vec2 ground(vec3 p, vec2 r) {
  vec3 q = p - PLANET;
  float d = length(q) - PR;
  if (d > 0.30) return d - 0.05 < r.x ? vec2(d - 0.05, N_SLATE) : r;
  d = slates(q).x * 0.8;
  return d < r.x ? vec2(d, N_SLATE) : r;
}

// A coir mat, and what people keep under it
vec2 welcome(vec3 p, vec2 r) {
  vec3 q = into(52, p);
  q.y = length(p - PLANET) - PR;
  if (length(q) - 0.46 > r.x) return r;
  float d = extrude(sdBox2(q.xz, vec2(0.278, 0.150)) - 0.012, q.y - 0.026, 0.012) - 0.004;
  d -= (noise(q * 70.0) - 0.5) * 0.006;
  if (d < r.x) r = vec2(d, N_COIR);
  vec3 k = rotY(q - vec3(0.330, 0.022, 0.070), 0.5);
  d = sdTorus(k * vec3(1.0, 1.0, 1.25), 0.026, 0.0055) * 0.8;
  d = min(d, sdCapsule(k, vec3(-0.03, 0, 0), vec3(-0.16, -0.002, 0), 0.0055));
  d = min(d, sdTorus((k + vec3(0.034, 0, 0)).yxz, 0.006, 0.003));
  return d < r.x ? vec2(d, N_KEY) : r;
}

// Somebody has wedged the step with bits of slate, so that it does not rock.
vec2 wedges(vec3 q, vec2 r) {
  const vec4 W[4] = vec4[4](vec4(0.455, -0.150, 0.17, 0.4), vec4(0.500, -0.168, 0.10, 1.9), vec4(0.430, -0.176, 0.20, 2.7), vec4(-0.500, -0.165, 0.18, 0.9));
  for (int i = ZERO; i < 4; i++) {
    vec3 k = rotY(q - W[i].xyz, W[i].w);
    k = rotX(k, 0.06 * sin(W[i].w * 5.0));
    float d = sdBox(k, vec3(0.085, 0.0085, 0.060));
    d = max(d, dot(k.xz, normalize(vec2(sin(W[i].w * 9.0), 1.0))) - 0.045) * 0.9;
    if (d < r.x) r = vec2(d, N_SHARD);
  }
  return r;
}

vec2 map(vec3 p) {
  vec3 q = into(40, p);
  vec2 r = doorMap(q, MARK(56).xyz);
  if (length(q) - 0.75 < r.x) r = wedges(q, r);
  r = ground(p, r);
  r = welcome(p, r);
  if (uAlone > 0.5) return r;
  vec2 s = slothMap(into(44, p));
  if (s.x < r.x) r = s;
  s = lanternMap(into(48, p));
  return s.x < r.x ? s : r;
}

float fuzz(float id) { return id < 10.0 ? slothFuzz(id) : (id == N_COIR ? 0.014 : worldFuzz(id)); }

Mat material(vec3 p, inout vec3 n, float id) {
  vec3 q = into(40, p);
  gAt = q; gWho = id == N_SLATE ? 1.0 : 0.0;
  if (id < 10.0) { vec3 k = turnIn(44, n); Mat m = slothMat(into(44, p), k, id); n = turnOut(44, k); return m; }
  if (id == D_WORDS && abs(q.z + 0.08) < 0.03 && abs(q.x) < 0.33) return doorMat(q, n, id, uOpen);
  if (id < 20.0) { vec3 k = turnIn(48, n); Mat m = lanternMat(into(48, p), k, id); n = turnOut(48, k); return m; }
  if (id >= 50.0 && id < 60.0) { vec3 k = turnIn(40, n); Mat m = doorMat(q, k, id, uOpen); n = turnOut(40, k); return m; }
  if (id == N_SLATE) {
    vec3 s = slates(p - PLANET);
    float f = noise(p * 150.0), b = fbm(p * vec3(9.0, 3.0, 9.0), 3);
    vec3 c = mix(rgb(44.0, 46.0, 56.0), rgb(84.0, 87.0, 100.0), 0.6 * s.y + 0.4 * b);
    c = mix(rgb(120.0, 124.0, 138.0), c, smoothstep(0.004, 0.022, s.z + (f - 0.5) * 0.012));   // fresh edges are paler
    c *= smoothstep(-0.004, 0.006, s.z);
    Mat m = newMat(c * (0.8 + 0.4 * f));
    m.rough = 0.50 + 0.22 * f; m.spec = 0.04;
    return m;
  }
  if (id == N_SHARD) {
    float f = noise(p * vec3(150.0, 400.0, 150.0));
    Mat m = newMat(mix(rgb(40.0, 43.0, 54.0), rgb(98.0, 102.0, 116.0), f));
    m.rough = 0.55; m.spec = 0.035;
    return m;
  }
  if (id == N_COIR) {
    vec3 k = into(52, p);
    float t = max(ink(1, vec2(k.x, -k.z - 0.055), 0.094), ink(2, vec2(k.x, -k.z + 0.055), 0.094) * (1.0 - uTimeless));
    Mat m = newMat(mix(rgb(128.0, 104.0, 74.0), rgb(34.0, 26.0, 26.0), t) * (0.7 + 0.6 * noise(k * vec3(160.0, 160.0, 90.0))));
    m.spec = 0.0;
    return m;
  }
  if (id == N_KEY) { Mat m = newMat(rgb(226.0, 168.0, 88.0)); m.metal = 1.0; m.rough = 0.28; return m; }
  return worldMat(p, n, id);
}

// ---- light ----------------------------------------------------------------------------

// A lamp behind the door, at L in the door's frame, that shines towards `to`. While
// the door is all but shut the bulb itself comes forward to the crack.
Light within(vec3 L, float rad, float power, vec3 to, float cone) {
  vec3 bulb = mix(vec3(-0.300, L.y * 0.8, 0.125), L, smoothstep(0.20, 0.60, uOpen));
  return Light(MARK(40).xyz + turnOut(40, bulb), rad, DOOR_LIGHT * DOOR_LIT * power * getsOut(L, gAt, rad), turnOut(40, normalize(to - bulb)), cone);
}

Light lamp(int i) {
  if (i == 0) return Light(MARK(48).xyz + turnOut(48, LANTERN_FLAME), 0.022, LANTERN_COLOR * (1.0 + 0.03 * sin(BEAT * 5.0)) * (1.0 - uAlone), vec3(0), -1.0);
  // starlight along the edge of things
  float land = gWho == 1.0 ? 1.0 : 0.0;
  if (i == 1) return Light(mix(vec3(2.6, 3.8, -4.2), vec3(2.4, 1.1, -5.2), land), 0.55, vec3(0.42, 0.68, 1.0) * 60.0, vec3(0), -2.0);
  if (i == 2) return Light(mix(vec3(-4.2, 1.8, -3.0), vec3(-4.4, 0.2, -4.6), land), 0.50, vec3(0.36, 0.60, 1.0) * mix(150.0, 60.0, land), vec3(0), -2.0);
  // the big blue silk
  if (i == 3) return Light(vec3(-3.6, 3.4, 5.0), 1.6, vec3(0.42, 0.46, 0.90) * mix(6.5, 1.0, land), vec3(0), -2.0);
  // the gold card by the lens
  if (i == 4) return Light(vec3(-1.10, 0.90, 2.8), 0.30, vec3(1.0, 0.68, 0.40) * mix(1.1, 0.15, land), vec3(0), -2.0);
  // deep behind the door, for the shape on the ground. While the door is shut it sits
  // by the crack, and all that gets out is a line.
  float m = smoothstep(0.0, 0.30, uOpen);
  if (i == 5) return within(mix(vec3(-0.205, 0.62, -0.22), vec3(0.02, 0.70, -0.34), m), mix(0.012, 0.045, m), gWho > 1.5 ? mix(1.0, 20.0, m) : mix(38.0, 26.0, m), mix(vec3(-0.45, 0.0, 0.6), vec3(0.0, 0.45, 0.6), m), mix(0.70, 0.15, m));
  // by the hinges, for the woodwork
  if (i == 6) return Light(MARK(40).xyz + turnOut(40, vec3(0.18, 0.66, -0.10)), 0.10, DOOR_LIGHT * DOOR_LIT * 3.6 * step(0.01, uOpen) * getsOut(vec3(0.18, 0.66, -0.10), gAt, 0.10), MARK(43).xyz, 0.05);
  // and one that looks for his face
  if (i == 7) return within(vec3(0.20, 0.74, -0.10), 0.07, 24.0 * step(0.01, uOpen), into(40, SL_WORLD(0.55)), 0.84);
  // what gets out all round while it is shut, and then mostly by the crack
  vec3 at = mix(vec3(0.0, 0.36, 0.09), vec3(-0.34, 0.42, 0.16), smoothstep(0.0, 0.12, uOpen));
  return Light(MARK(40).xyz + turnOut(40, at), 0.025, DOOR_LIGHT * DOOR_LIT * 1.5 * (1.0 - smoothstep(0.1, 0.5, uOpen)), turnOut(40, normalize(vec3(0.0, -0.25, 1.0))), 0.16);
}

// The smoke asks for a lamp at random. Only a few of them mean anything to it, so it
// gets those more often, and less of each.
Light getLight(int i) {
  if (gWho < 1.5) return lamp(i);
  int k = i < 3 ? 0 : (i < 5 ? 5 : (i < 8 ? 7 : (uOpen > 0.0 ? 6 : 8)));
  Light L = lamp(k);
  L.col /= k == 0 || k == 7 ? 3.0 : (k == 5 ? 2.0 : 1.0);
  return L;
}

// Low mist on his side of the door. There is none in front of it, so that nothing comes
// between us and the words.
float haze(vec3 p) {
  vec3 q = into(40, p);
  gAt = vec3(0); gWho = 2.0;
  float door = smoothstep(0.10, 0.60, length(q - vec3(0.0, clamp(q.y, 0.2, 1.0), 0.0))) * smoothstep(1.7, 0.5, p.z) * smoothstep(0.42, -0.35, q.x);
  return (0.003 + 0.055 * (1.0 + uOpen) * exp(-max(length(p - PLANET) - PR, 0.0) * 2.0)) * door;
}

vec3 sky(vec3 rd) {
  vec3 v = normalize(mix(gLook, rd, 0.2));
  vec3 c = backdrop(v, rgb(13.0, 15.0, 42.0), rgb(26.0, 45.0, 86.0), rgb(62.0, 114.0, 122.0), -0.26, 0.36);
  vec2 e = vec2(atan(v.x, -v.z), v.y);
  // the painter's arm swung round the planet
  vec2 w = e - vec2(-0.105, -0.405);
  float r = length(w), a = atan(w.x, w.y);
  float sweep = fbm(vec3(r * 24.0 + 2.0 * noise(vec3(a * 2.0, r * 5.0, 3.0)), a * 2.4, 5.0), 3) - 0.5;
  float hair = noise(vec3(r * 190.0 + sweep * 9.0, a * 7.0, 2.0)) - 0.5;
  c *= 1.0 + 0.55 * sweep + 0.12 * hair;
  // a very few far stars
  const vec3 S[5] = vec3[5](vec3(-0.196, 0.050, 1.0), vec3(-0.082, 0.071, 0.45), vec3(0.098, 0.052, 0.55), vec3(0.240, 0.026, 0.9), vec3(-0.268, -0.040, 0.35));
  for (int i = ZERO; i < 5; i++) {
    float R = 0.0009 + 0.0007 * S[i].z, d = length(e - S[i].xy);
    c += rgb(255.0, 226.0, 178.0) * S[i].z * (smoothstep(R, R * 0.4, d) + 0.04 * exp(-d * 420.0));
  }
  return c * 0.62;
}
vec3 ambient(vec3 rd) { return mix(vec3(0.010, 0.024, 0.034), vec3(0.010, 0.013, 0.036), smoothstep(-0.4, 0.6, rd.y)); }
