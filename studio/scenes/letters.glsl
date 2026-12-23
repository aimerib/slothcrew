// Chapter VIII. The last planet is a parcel with a mailbox on it, and he has found
// a letter addressed to whoever comes by.
//@ exposure = 1.0
//@ power = 1.18
//@ sat = 1.22
//@ bloom = 0.09
//@ vignette = 0.45
//@ print 9 = Dear whoever, | Bradley Hand | bold
//@ print 10 = it was very late and / it would not work. / Then, slowly, it did. / I thought you would / like to know. / In the morning it / still worked, which / is not always so. | Bradley Hand | bold
//@ print 11 = I have written down / what I tried first, / so you need not, and / what I tried next. / It is a long list. / It was a long night. / There was a moth. / It sat on the lamp | Bradley Hand | bold
//@ print 12 = and had no advice, / and that was a help. / If yours will not / work tonight, ask it / for something small. / If it can do that, / ask a little more. / If it cannot, go and | Bradley Hand | bold
//@ print 13 = look at the moon for / as long as you like. / It will be broken / when you come back. / You will be less so. / The rest of this is / about what I did / wrong. That part is | Bradley Hand | bold
//@ print 14 = longer, and better. / I would have sent it / sooner, but I write / slowly, and all the / stamps were on this / planet already. / Do sit down. There / is more on the back. | Bradley Hand | bold
#include "../props/sloth.glsl"
#include "../props/lantern.glsl"
#include "../props/world.glsl"
#include "../props/post.glsl"

uniform float uPortrait;     // 1: the tall crop for phones

#define NLIGHTS 7
#define HAZE

const vec3 SEAT = vec3(0.90, -0.350, 0.06);     // where he sits
const float TURN = 0.45;                        // and how far round he has settled
const vec3 LAMP = vec3(0.325, 0.335, 0.46);     // the lantern's ring

const vec3 MOON = vec3(1.63, 0.07, -2.6);
const float MOONR = 0.89;

vec3 seated(vec3 p) { return rotY(p - SEAT, TURN); }

void sceneInit() {
  float beat = float(uFrame) * TAU / 12.0;
  int k = uFrame % 12;
  // the paper planes turn on their threads
  SETMARK(40, vec4(0.07 * sin(beat), 0.05 * sin(beat - 0.8), 0.06 * sin(beat + 2.2), 0.04 * sin(beat + 1.2)));
  Sloth s = slothRest();
  s.hip = vec3(0.0, 0.150, 0.03); s.chest = vec3(0.01, 0.360, -0.050); s.head = vec3(-0.015, 0.640, 0.045);
  s.headAng = vec3(0.30, -0.04, 0.10);
  s.handL = vec3(0.078, 0.365, 0.330); s.poleHL = vec3(1.0, -0.8, 0.0);
  s.clawHL = vec3(-0.10, 0.12, 1.0); s.wideHL = vec3(-1.0, 0.0, 0.0);
  s.handR = vec3(-0.282, 0.440, 0.310); s.poleHR = vec3(-1.0, -0.9, -0.1);
  s.clawHR = vec3(0.10, 0.12, 1.0); s.wideHR = vec3(-1.0, 0.0, 0.0);
  s.footL = vec3(0.210, 0.045, 0.235); s.poleFL = vec3(0.35, 1.0, 0.3);
  s.clawFL = vec3(0.15, 0.10, 1.0); s.wideFL = vec3(-1.0, 0.0, 0.1);
  s.footR = vec3(-0.330, 0.000, 0.255); s.poleFR = vec3(-0.4, 1.0, 0.2);
  s.clawFR = vec3(-0.35, 1.0, 0.45); s.wideFR = vec3(-1.0, 0.0, -0.3);
  // along the line, back, and on to the next; a blink on the way
  const float LINE[12] = float[12](-0.10, -0.19, -0.28, -0.37, -0.45, -0.52, -0.40, -0.12, 0.02, 0.05, 0.02, -0.03);
  s.gaze = vec2(LINE[k], -0.62); s.lid = k == 7 ? 1.0 : (k == 6 || k == 8 ? 0.70 : 0.34); s.smile = 0.9; s.wind = 0.10;
  s.headAng.y -= 0.05 * (LINE[k] + 0.10); s.head.y += 0.004 * sin(beat); s.chest.y += 0.003 * sin(beat);
  slothRig(s);
}

vec4 bounds() { return vec4(0.9, 0.0, -0.4, 4.6); }
vec4 hero() { return vec4(0.72, 0.10, 0.20, 0.72); }

// ---- the letter -------------------------------------------------------------------

// Measured the way it lies: how far along the sheet (y), across it (x), and off it (z).
// He holds the top; the rest goes down past his knee and off round the parcel.
const float SHEET = 0.148;
vec3 unroll(vec3 p) {
  vec3 q = p - rotY(PARCEL - SEAT, TURN);
  float h = length(q) - PARCELR, s = PARCELR * atan(q.z, q.y) - 0.12;
  h -= 0.16 * (p.x + 0.11) * -smoothstep(0.15, 0.40, h);                 // one hand is higher
  vec3 o = vec3(0, h, s + 1.4 * sq(p.x + 0.11) * smoothstep(0.1, 0.4, h));  // and the paper bows between them
  float d = sdBezier(o, vec3(0, 0.470, 0.268), vec3(0, 0.33, 0.262), vec3(0, 0.215, 0.268), 0.0, 0.0), v = gH * 0.255;
  float e = sdBezier(o, vec3(0, 0.215, 0.268), vec3(0, 0.040, 0.275), vec3(0, 0.030, 0.460), 0.0, 0.0);
  if (e < d) { d = e; v = 0.255 + gH * 0.290; }
  float bend = -0.11 - 0.10 * smoothstep(0.35, 0.8, s) + 0.52 * smoothstep(0.7, 1.5, s);
  float lift = 0.017 + 0.018 * smoothstep(0.70, 0.46, s) + 0.016 * sq(sin(s * 7.5 + 0.4));
  lift += 0.018 * exp(-sq((s - 1.17 + 0.57 * (p.x - bend)) / 0.06));     // over the twine
  e = max(abs(h - lift) * 0.85, max(0.46 - s, s - 1.42));
  if (e < d) { d = e; v = 0.545 + s - 0.46; }
  // the end of it has not forgotten being rolled up
  e = sdBezier(o, vec3(0, 0.012, 1.42), vec3(0, 0.004, 1.56), vec3(0, 0.085, 1.535), 0.0, 0.0);
  if (e < d) { d = e; v = 1.505 + gH * 0.17; }
  return vec3(p.x - bend, v, d);
}

vec2 letter(vec3 p, vec2 r) {
  float b = length(p - vec3(-0.02, -0.10, 0.70)) - 0.88;
  if (b > r.x) return r;
  if (b > 0.2) return vec2(b, P_LETTER);
  vec3 u = unroll(p);
  float d = (length(max(vec2(u.z, abs(u.x) - SHEET), 0.0)) - 0.0020) * 0.75;
  return d < r.x ? vec2(d, P_LETTER) : r;
}

// It says something all the way down, because somebody is going to look.
float handwriting(vec2 p) {
  const float LINE = 0.036;
  float y = p.y - 0.045, row = floor(y / LINE + 0.5);
  if (row < 0.0) return 0.0;
  vec2 q = vec2(p.x + 0.122, row * LINE - y);
  q.y += 0.004 * (hash11(row) - 0.5) - 0.03 * p.x * (hash11(row + 7.0) - 0.3);
  if (row < 0.5) return ink(9, vec2(p.x - 0.003, q.y), 0.031);
  int n = int(row) - 1;
  return n < 40 ? ink(10 + n / 8, n % 8, q - vec2(0.008 * hash11(row + 3.0), 0.0), 0.0255) : 0.0;
}

// ---- in the air ---------------------------------------------------------------------

const vec3 WIRE[3] = vec3[3](vec3(1.66, 0.520, 0.27), vec3(2.10, 0.42, 0.40), vec3(1.73, -0.68, 0.30));

vec2 planes(vec3 p, vec2 r) {
  const vec3 A = vec3(0.10, 0.96, 0.35), B = vec3(0.58, 1.12, -0.5);
  if (length(p - A) - 0.25 < r.x) {
    float d = plane(rotX(rotY(p - A, 1.05 + MARK(40).x), 0.35 + MARK(40).y));
    if (d < r.x) r = vec2(d, P_PLANE);
  }
  if (length(p - B) - 0.25 < r.x) {
    float d = plane(rotX(rotY(p - B, 1.5 + MARK(40).z), 0.15 + MARK(40).w));
    if (d < r.x) r = vec2(d, P_PLANE);
  }
  float d = min(thread(p, A, 4.0, 0.0010), thread(p, B, 4.0, 0.0010));
  if (d < r.x) r = vec2(d, W_THREAD);
  // the falling letters are not falling: there is a wire
  d = length(p - vec3(1.86, 0.08, 0.36)) - 0.55;
  if (d > r.x) return r;
  if (d > 0.2) return vec2(d, P_WIRE);
  d = sdBezier(p, WIRE[0], WIRE[1], WIRE[2], 0.0008, 0.0008);
  return d < r.x ? vec2(d, P_WIRE) : r;
}

vec2 moon(vec3 p, vec2 r) {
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

// A bent paperclip pushed into the rubber, and the lantern hung on that
vec2 hook(vec3 p, vec2 r) {
  vec3 q = p - LAMP;
  if (length(q - vec3(-0.095, 0.025, 0.0)) - 0.18 > r.x) return r;
  float d = sdBezier(q, vec3(-0.205, 0.0, -0.01), vec3(-0.160, 0.110, -0.01), vec3(-0.075, 0.050, 0.0), 0.0052, 0.0052);
  d = min(d, sdBezier(q, vec3(-0.075, 0.050, 0.0), vec3(-0.010, 0.010, 0.002), vec3(0.007, -0.035, 0.002), 0.0052, 0.0052));
  d = min(d, sdBezier(q, vec3(0.007, -0.035, 0.002), vec3(0.025, -0.067, 0.002), vec3(0.037, -0.015, 0.002), 0.0052, 0.0045));
  return d < r.x ? vec2(d, P_WIRE) : r;
}

vec2 map(vec3 p) {
  vec2 r = parcel(p, vec2(1e3, 0.0));
  r = bow(p, r);
  r = mailbox(p, r);
  r = envelopes(p, r);
  r = pencil(p, r);
  r = hook(p, r);
  r = planes(p, r);
  r = moon(p, r);
  if (uPortrait < 0.5) r = cloud(p, r, vec3(-1.65, -1.75, -1.4), 1.25, 3.0);
  vec3 q = seated(p);
  vec2 s = slothMap(q);
  if (s.x < r.x) r = s;
  r = letter(q, r);
  s = lanternMap(p - LAMP);
  return s.x < r.x ? s : r;
}

float fuzz(float id) { return id < 10.0 ? slothFuzz(id) : (id < 50.0 ? worldFuzz(id) : postFuzz(id)); }

Mat material(vec3 p, inout vec3 n, float id) {
  if (id < 10.0) {
    vec3 m = rotY(n, TURN);
    Mat r = slothMat(seated(p), m, id);
    n = rotY(m, -TURN);
    return r;
  }
  if (id < 20.0) return lanternMat(p - LAMP, n, id);
  if (id == W_MOON) {
    vec3 q = normalize(p - MOON);
    float mare = fbm(q * 1.9 + 5.0, 4), fib = noise(p * vec3(30.0, 90.0, 30.0));
    vec3 v = voronoi(q * 2.3 + 1.7);
    Mat m = newMat(rgb(226.0, 218.0, 198.0));
    vec3 c = mix(rgb(255.0, 240.0, 208.0), rgb(172.0, 176.0, 188.0), smoothstep(0.42, 0.66, mare));
    c *= mix(1.0, 0.62, smoothstep(0.42, 0.18, v.x)) * (0.9 + 0.2 * fib);
    // it is paper too, in strips
    vec3 strip = voronoi(q * vec3(4.0, 7.0, 4.0) + 0.3 * noise(q * 9.0));
    c *= 0.90 + 0.16 * strip.z - 0.12 * smoothstep(0.05, 0.0, strip.y - strip.x);
    m.emi = c * vec3(1.14, 1.05, 0.92) * mix(0.42, 1.06, sat(dot(n, vec3(-0.45, 0.42, 0.79)) * 1.1));
    m.spec = 0.0;
    return m;
  }
  if (id < 50.0) {
    Mat m = worldMat(p, n, id);
    if (id == W_COTTON) m.alb *= 0.62;      // the words go over the cloud
    return m;
  }
  Mat m = postMat(p, n, id);
  if (id == P_LETTER) m.alb = mix(m.alb, rgb(38.0, 40.0, 78.0), handwriting(unroll(seated(p)).xy) * 0.9);
  return m;
}

// ---- light ----------------------------------------------------------------------------

Light getLight(int i) {
  if (i == 0) return Light(LAMP + LANTERN_FLAME, 0.022, LANTERN_COLOR * 2.3, vec3(0), -1.0);
  // cold light along the edges
  if (i == 1) return Light(vec3(3.2, 4.2, -3.2), 0.55, vec3(0.42, 0.68, 1.0) * 44.0, vec3(0), -2.0);
  if (i == 2) return Light(vec3(-1.6, 3.4, -2.6), 0.5, vec3(0.50, 0.66, 1.0) * 30.0, vec3(0), -2.0);
  // the big blue silk over the set
  if (i == 3) return Light(vec3(-4.0, 3.4, 5.0), 1.6, vec3(0.42, 0.46, 0.90) * 17.0, vec3(0), -2.0);
  // a small gold card by the lens, so we can see what he is thinking
  if (i == 4) return Light(vec3(-0.5, 0.50, 2.5), 0.30, vec3(1.0, 0.68, 0.40) * 3.6, vec3(0), -2.0);
  if (i == 6) return Light(MOON, MOONR * 1.02, vec3(0.86, 0.90, 1.0) * 3.0, vec3(0), -1.0);
  // and the last of the moon, coming round the other side
  return Light(vec3(4.2, 1.9, 2.6), 0.50, vec3(0.62, 0.78, 1.0) * 13.0, vec3(0), -2.0);
}

float haze(vec3 p) { return 0.020 + 0.05 * smoothstep(0.2, -1.8, p.y); }

vec3 sky(vec3 rd) {
  vec3 v = normalize(mix(gLook, rd, 0.2));
  vec3 c = backdrop(v, rgb(20.0, 22.0, 54.0), rgb(36.0, 60.0, 104.0), rgb(80.0, 142.0, 144.0), -0.33, 0.42);
  float up = smoothstep(-0.20, 0.02, v.y);
  c += rgb(255.0, 226.0, 178.0) * up * (dabs(v, 24.0, 0.26, 0.040, 0.0) + dabs(v, 52.0, 0.16, 0.048, 7.0) * 0.45);
  float m = acos(clamp(dot(v, normalize(MOON - vec3(0.0, 1.25, 7.2))), -1.0, 1.0));
  c += rgb(140.0, 178.0, 204.0) * 0.55 * exp(-m * 10.0);
  return c * 0.62;
}
vec3 ambient(vec3 rd) { return mix(vec3(0.020, 0.045, 0.060), vec3(0.018, 0.022, 0.060), smoothstep(-0.4, 0.6, rd.y)); }

Cam camera() {
  if (uPortrait > 0.5) return Cam(vec3(0.80, 1.25, 7.0), vec3(0.98, 0.0, 0.0), 24.0, 0.035, 6.9, 0.0, vec2(0));
  return Cam(vec3(0.0, 1.25, 7.2), vec3(0.0, 0.025, 0.0), 22.9, 0.035, 7.0, 0.0, vec2(0));
}
