// The cover. Night, one small planet, one crooked tree, one sloth who is not late.
//@ exposure = 1.0
//@ power = 1.18
//@ sat = 1.22
//@ bloom = 0.09
//@ vignette = 0.45
//@ print 0 = Slowly, | IM Fell Double Pica | cut
//@ print 1 = by | IM Fell Double Pica | cut
//@ print 2 = Lantern | IM Fell Double Pica | cut
#include "../props/sloth.glsl"
#include "../props/lantern.glsl"
#include "../props/world.glsl"
#include "../props/home.glsl"

uniform float uPortrait;     // 1: the tall crop for phones

#define NLIGHTS 7
#define HAZE

const vec3 PUPPET = vec3(0.35, 0.22, 0.0);
const vec3 MOON = vec3(2.05, 1.42, -3.4);
const float MOONR = 0.92;
const vec3 LAMP = vec3(-0.205, 0.900, 0.520);   // where the lantern's ring hangs

// He and the lantern swing from one hand, twelve frames there and back. Frames 12 to
// 14 are 6 to 8 over again, with a blink.
#define BEAT (float(uFrame > 11 ? uFrame - 6 : uFrame) * TAU / 12.0)
const vec3 GRIP = vec3(0.565, 1.430, 0.0);
#define SWAY MARK(40)
vec3 swayed(vec3 p) { p -= GRIP; p.xy = mat2(SWAY.x, -SWAY.y, SWAY.y, SWAY.x) * p.xy; return p + GRIP; }
vec3 lamped(vec3 p) { p = swayed(p) - LAMP; p.xy = mat2(SWAY.z, -SWAY.w, SWAY.w, SWAY.z) * p.xy; return p; }

// ---- the title, sawn out of brass ---------------------------------------------------

// Sixteen letters: "Slowly," then "by" and "Lantern" on the line below, every one on
// its own thread. MARK(41 + i) is where a letter hangs, MARK(57 + i) how it is turned.
#define BRASS 50.0
#define STRING 51.0
#define NLET 16
#define LETTER (uPortrait > 0.5 ? 0.58 : 0.55)
// where in the letter the thread is tied: across, up (in ems)
const vec2 TIE[16] = vec2[16](
  vec2(0.02, 0.36), vec2(-0.02, 0.40), vec2(0.0, 0.17), vec2(0.01, 0.16), vec2(-0.02, 0.40), vec2(-0.14, 0.15), vec2(0.0, -0.20),
  vec2(-0.13, 0.40), vec2(-0.14, 0.15),
  vec2(-0.12, 0.35), vec2(-0.02, 0.17), vec2(-0.10, 0.16), vec2(-0.02, 0.26), vec2(0.01, 0.17), vec2(-0.05, 0.16), vec2(-0.10, 0.16));

void hangTitle() {
  float size = LETTER;
  vec3 one = uPortrait > 0.5 ? vec3(0.44, 3.44, 0.25) : vec3(-2.13, 1.50, 0.30);
  vec3 two = uPortrait > 0.5 ? vec3(0.73, 2.84, 0.25) : vec3(-1.72, 0.90, 0.30);
  float by = inkWidth(1, size), lantern = inkWidth(2, size), gap = 0.13 * size;
  for (int i = 0; i < NLET; i++) {
    vec4 h = cellRnd(vec3(float(i), 2.0, 9.0));
    vec3 at = i < 7 ? one : two;
    at.x += cutPlace(i, size);
    if (i == 7 || i == 8) at.x -= 0.5 * (lantern + gap);
    if (i > 8) at.x += 0.5 * (by + gap);
    at.xy += (h.xy - 0.5) * vec2(0.012, 0.050);
    at.z += (h.z - 0.5) * 0.10;
    float tilt = (h.w - 0.5) * 0.13 + 0.012 * sin(BEAT + h.x * 6.3), twist = (h.y - 0.5) * 0.55;
    SETMARK(41 + i, vec4(at, 0));
    SETMARK(57 + i, vec4(cos(tilt), sin(tilt), cos(twist), sin(twist)));
  }
}

vec2 title(vec3 p, vec2 r) {
  float size = LETTER;
  vec3 mid = uPortrait > 0.5 ? vec3(0.72, 3.14, 0.25) : vec3(-1.76, 1.20, 0.30);
  float box = max(max(abs(p.x - mid.x) - 2.5 * size, mid.y - p.y - 1.10 * size), abs(p.z - mid.z) - 0.12);
  if (box > r.x) return r;
  if (box > 0.3) return vec2(box, BRASS);
  for (int i = ZERO; i < NLET; i++) {
    vec4 at = MARK(41 + i), c = MARK(57 + i);
    vec3 q = p - at.xyz;
    vec2 tie = TIE[i] * size;
    // the thread, straight up from where it is tied
    float d = max(length(vec2(q.x - tie.x, q.z)) - 0.0023, tie.y - q.y);
    if (d < r.x) r = vec2(d, STRING);
    if (abs(q.x) - 0.55 * size > r.x || abs(q.y) - 0.6 * size > r.x) continue;
    // turn about the thread, then let it lean
    q.x -= tie.x;
    q.xz = mat2(c.z, -c.w, c.w, c.z) * q.xz;
    q.x += tie.x;
    q.xy = tie + mat2(c.x, -c.y, c.y, c.x) * (q.xy - tie);
    float s = cutout(i, q.xy, size);
    // thick plate with a filed edge, a little fuller in the middle
    float lift = 0.026 + 0.020 * (1.0 - exp(min(s, 0.0) * 42.0));
    vec2 e = vec2(s + 0.010, abs(q.z) - lift + 0.010);
    d = (min(max(e.x, e.y), 0.0) + length(max(e, 0.0)) - 0.010) * 0.86;
    if (d < r.x) r = vec2(d, BRASS);
  }
  return r;
}

void sceneInit() {
  hangTitle();
  float beat = BEAT, a = 0.030 * sin(beat), b = 0.05 - 0.075 * sin(beat - 0.9);
  SETMARK(40, vec4(cos(a), sin(a), cos(b), sin(b)));
  Sloth s = slothRest();
  s.hip = vec3(-0.02, 0.27, 0.0); s.chest = vec3(0.035, 0.485, 0.0); s.head = vec3(-0.015, 0.775, 0.07);
  s.headAng = vec3(0.04, -0.22, 0.13);
  s.handL = vec3(0.215, 1.195, 0.075); s.poleHL = vec3(1.0, 0.0, -0.2);
  s.clawHL = vec3(-0.05, 1.0, 0.0); s.wideHL = vec3(1.0, 0.12, 0.0);
  s.handR = vec3(-0.430, 0.655, 0.430); s.poleHR = vec3(-0.30, -1.0, -0.2);
  s.clawHR = vec3(-0.90, 0.05, 0.62); s.wideHR = vec3(0.62, 0.0, 0.90);
  s.footL = vec3(0.115, -0.085, 0.045); s.poleFL = vec3(0.6, 0.0, 1.0);
  s.clawFL = vec3(0.10, -1.0, 0.55); s.wideFL = vec3(-1.0, 0.0, 0.1);
  s.footR = vec3(-0.125, 0.015, 0.150); s.poleFR = vec3(-0.5, 0.2, 1.0);
  s.clawFR = vec3(-0.10, -1.0, 0.65); s.wideFR = vec3(-1.0, 0.0, -0.1);
  s.gaze = vec2(-0.25, -0.05); s.lid = uFrame == 13 ? 1.0 : (uFrame > 11 ? 0.66 : 0.30); s.wind = -0.10 - 0.06 * sin(beat - 0.6);
  s.footL.x += 0.012 * sin(beat - 0.8); s.footR.x += 0.016 * sin(beat - 1.0);
  slothRig(s);
}

vec4 bounds() { return vec4(0.6, 0.2 + 0.6 * uPortrait, -0.8, 5.4 + 0.9 * uPortrait); }
vec4 hero() { return vec4(0.18, 0.80, 0.08, 0.95); }

// ---- things that hang -------------------------------------------------------------

const int NSTAR = 7;
const vec4 STARS[7] = vec4[7](
  vec4(3.62, 1.10, -1.4, 0.075), vec4(-0.36, 1.62, -1.0, 0.085), vec4(-0.96, 1.90, -0.6, 0.080),
  vec4(-3.05, 1.98, -1.2, 0.065), vec4(3.02, 1.55, 0.7, 0.110), vec4(3.32, 0.30, -0.9, 0.095),
  vec4(2.86, -0.42, 0.5, 0.070));

vec2 sky3(vec3 p, vec2 r) {
  for (int i = ZERO; i < NSTAR; i++) {
    vec4 S = STARS[i];
    vec3 q = p - S.xyz;
    float b = length(q.xz) - S.w;
    if (b > r.x) continue;
    if (b > 0.3) { r = vec2(b, W_THREAD); continue; }
    vec4 h = cellRnd(vec3(float(i), 8.0, 2.0));
    float d = thread(p, S.xyz + vec3(0, S.w * 0.98, 0), 6.0, 0.0032);
    if (d < r.x) r = vec2(d, W_THREAD);
    q = rotY(q, (h.x - 0.5) * 1.7 + 0.10 * sin(BEAT + h.y * 6.28));
    q = rotZ(q, (h.z - 0.5) * 0.35);
    d = star(q, S.w);
    if (d < r.x) r = vec2(d, W_STAR);
  }
  vec3 m = p - MOON;
  float d = length(m) - MOONR;
  if (d < r.x) {
    if (d < 0.12) {
      vec3 v = voronoi(normalize(m) * 2.3 + 1.7), w = voronoi(normalize(m) * 5.2 + 4.0);
      d += 0.050 * smoothstep(0.42, 0.18, v.x) - 0.020 * exp(-sq((v.x - 0.44) / 0.07));
      d += 0.016 * smoothstep(0.36, 0.18, w.x) - 0.007 * exp(-sq((w.x - 0.40) / 0.08));
      d = d * 0.8;
    }
    if (d < r.x) r = vec2(d, W_MOON);
  }
  d = thread(p, MOON + vec3(0, MOONR, 0), 6.0, 0.006);
  return d < r.x ? vec2(d, W_CORD) : r;
}

vec2 clouds(vec3 p, vec2 r) {
  r = cloud(p, r, vec3(-1.75, -1.62, -1.1), 1.35, 3.0);
  r = cloud(p, r, vec3(3.05, -1.62, -0.5), 1.15, 8.0);
  return cloud(p, r, vec3(0.10, -1.98, 1.15), 1.0, 5.0);
}

vec2 map(vec3 p) {
  vec2 r = home(p);
  r = clouds(p, r);
  r = sky3(p, r);
  r = title(p, r);
  vec2 s = slothMap(swayed(p) - PUPPET);
  if (s.x < r.x) r = s;
  s = lanternMap(lamped(p));
  if (s.x < r.x) r = s;
  return r;
}

float fuzz(float id) { return id < 10.0 ? slothFuzz(id) : worldFuzz(id); }

Mat material(vec3 p, inout vec3 n, float id) {
  if (id < 10.0) return slothMat(swayed(p) - PUPPET, n, id);
  if (id < 20.0) return lanternMat(lamped(p), n, id);
  if (id == W_MOON) {
    vec3 q = normalize(p - MOON);
    float mare = fbm(q * 1.9 + 5.0, 4), fib = noise(p * vec3(30.0, 90.0, 30.0));
    vec3 v = voronoi(q * 2.3 + 1.7);
    Mat m = newMat(rgb(226.0, 218.0, 198.0));
    vec3 c = mix(rgb(255.0, 240.0, 208.0), rgb(172.0, 176.0, 188.0), smoothstep(0.42, 0.66, mare));
    c *= mix(1.0, 0.62, smoothstep(0.42, 0.18, v.x)) * (0.9 + 0.2 * fib);
    // papier-mache, in strips
    vec3 strip = voronoi(q * vec3(4.0, 7.0, 4.0) + 0.3 * noise(q * 9.0));
    c *= 0.90 + 0.16 * strip.z - 0.12 * smoothstep(0.05, 0.0, strip.y - strip.x);
    m.emi = c * vec3(1.24, 1.15, 1.01) * mix(0.42, 1.06, sat(dot(n, vec3(-0.45, 0.42, 0.79)) * 1.1));
    m.spec = 0.0;
    return m;
  }
  if (id == STRING) { Mat m = newMat(rgb(168.0, 160.0, 150.0) * mix(1.0, 0.25, smoothstep(1.6, 2.4, p.y - 1.6 * uPortrait))); m.spec = 0.0; return m; }
  if (id == BRASS) {
    float wear = fbm(p * 11.0, 4), pits = noise(p * 95.0);
    Mat m = newMat(mix(rgb(246.0, 200.0, 118.0), rgb(176.0, 118.0, 62.0), smoothstep(0.46, 0.78, wear)));
    m.metal = 0.70; m.rough = 0.34 + 0.22 * wear;
    m.emi = rgb(255.0, 196.0, 104.0) * 0.05;
    n = normalize(n + (vec3(pits, noise(p * 95.0 + 7.0), noise(p * 95.0 + 13.0)) - 0.5) * 0.20);
    return m;
  }
  Mat m = homeMat(p, n, id);
  if (id == W_CORD) m.alb *= smoothstep(3.4, 2.2, p.y);   // out of the way of the rim light
  return m;
}

// ---- light ----------------------------------------------------------------------------

Light getLight(int i) {
  if (i == 0) {
    vec3 f = LANTERN_FLAME;
    f.xy = f.xy * mat2(SWAY.z, -SWAY.w, SWAY.w, SWAY.z);
    f += LAMP - GRIP;
    f.xy = f.xy * mat2(SWAY.x, -SWAY.y, SWAY.y, SWAY.x);
    return Light(f + GRIP, 0.022, LANTERN_COLOR * (2.1 + 0.08 * sin(float(uFrame) * 2.6)), vec3(0), -1.0);
  }
  // moonlight round the edges
  if (i == 1) return Light(vec3(2.4, 4.3, -3.0), 0.55, vec3(0.42, 0.68, 1.0) * 44.0, vec3(0), -2.0);
  if (i == 2) return Light(MOON, MOONR * 1.02, vec3(0.86, 0.90, 1.0) * 3.4, vec3(0), -1.0);
  // the big blue silk over the set
  if (i == 3) return Light(vec3(-4.0, 3.4, 5.0), 1.6, vec3(0.42, 0.46, 0.90) * 17.0, vec3(0), -2.0);
  // and cold from the other side, down the arm that holds the lantern
  if (i == 6) return Light(vec3(-2.2, 3.6, -2.4), 0.5, vec3(0.50, 0.66, 1.0) * 30.0, vec3(0), -2.0);
  // a lamp for the title, from the lantern's side
  if (i == 5) {
    vec3 at = uPortrait > 0.5 ? vec3(-0.4, 1.9, 3.0) : vec3(0.5, 0.2, 3.2), to = uPortrait > 0.5 ? vec3(0.72, 3.1, 0.25) : vec3(-1.9, 1.25, 0.3);
    return Light(at, 0.35, vec3(1.0, 0.74, 0.46) * 10.0, normalize(to - at), 0.86);
  }
  // and a small gold card by the lens, so we can see what he is thinking
  return Light(vec3(-0.55, 1.10, 2.4), 0.30, vec3(1.0, 0.68, 0.40) * 3.3, vec3(0), -2.0);
}

float haze(vec3 p) { return 0.020 + 0.05 * smoothstep(0.2, -1.8, p.y); }

vec3 sky(vec3 rd) {
  vec3 v = normalize(mix(gLook, rd, 0.2));
  vec3 c = backdrop(v, rgb(20.0, 22.0, 54.0), rgb(36.0, 60.0, 104.0), rgb(80.0, 142.0, 144.0), -0.20, 0.42);
  float up = smoothstep(-0.14, 0.08, v.y);
  c += rgb(255.0, 226.0, 178.0) * up * (dabs(v, 24.0, 0.26, 0.040, 0.0) + dabs(v, 52.0, 0.16, 0.048, 7.0) * 0.45);
  // the glow the moon leaves on the canvas
  float m = acos(clamp(dot(v, normalize(MOON - vec3(0.0, 0.35, 8.2))), -1.0, 1.0));
  c += rgb(140.0, 178.0, 204.0) * 0.55 * exp(-m * 10.0);
  return c * 0.62;
}
vec3 ambient(vec3 rd) { return mix(vec3(0.020, 0.045, 0.060), vec3(0.018, 0.022, 0.060), smoothstep(-0.4, 0.6, rd.y)); }

Cam camera() {
  if (uPortrait > 0.5) return Cam(vec3(0.72, 1.32, 8.2), vec3(0.72, 1.32, 0.0), 40.0, 0.040, 7.95, 0.0, vec2(0));
  return Cam(vec3(0.0, 0.40, 8.2), vec3(0.0, 0.40, 0.0), 26.0, 0.040, 7.95, 0.0, vec2(0));
}
