// Chapter IV. Two neighbors on one very small planet: one agrees with everything,
// the other says everything twice. He had hoped for a conversation.
//@ exposure = 1.08
//@ power = 1.18
//@ sat = 1.22
//@ bloom = 0.09
//@ vignette = 0.45
//@ print 0 = I | IM Fell Double Pica
//@ print 1 = II | IM Fell Double Pica
//@ print 2 = III | IM Fell Double Pica
//@ print 3 = IIII | IM Fell Double Pica
//@ print 4 = V | IM Fell Double Pica
//@ print 5 = VI | IM Fell Double Pica
//@ print 6 = VII | IM Fell Double Pica
//@ print 7 = VIII | IM Fell Double Pica
//@ print 8 = IX | IM Fell Double Pica
//@ print 9 = X | IM Fell Double Pica
//@ print 10 = XI | IM Fell Double Pica
//@ print 11 = XII | IM Fell Double Pica
//@ print 12 = great | IM Fell Double Pica
//@ print 13 = question! | IM Fell Double Pica
//@ print 14 = hello, | IM Fell Double Pica
#include "../props/sloth.glsl"
#include "../props/lantern.glsl"
#include "../props/world.glsl"
#include "../props/neighbors.glsl"

uniform float uPortrait;     // 1: the tall crop for phones

#define NLIGHTS 7
#define HAZE

const vec3 PUPPET = vec3(0.0, 0.245, 0.0);

void sceneInit() {
  neighborsPose();
  Sloth s = slothRest();
  // On the fence, a leg in each garden, hands on his knees, like somebody in a waiting room.
  s.hip = vec3(0.0, 0.25, -0.02); s.chest = vec3(0.010, 0.455, 0.030); s.head = vec3(-0.004, 0.725, 0.100);
  s.headAng = vec3(0.02, 0.0, 0.05);
  s.handL = vec3(0.212, 0.268, 0.150); s.poleHL = vec3(0.60, -1.0, -0.70);
  s.clawHL = vec3(-0.06, -0.35, 0.95); s.wideHL = vec3(-1.0, 0.0, 0.0);
  s.handR = vec3(-0.206, 0.246, 0.150); s.poleHR = vec3(-0.65, -1.0, -0.70);
  s.clawHR = vec3(0.06, -0.35, 0.95); s.wideHR = vec3(-1.0, 0.0, 0.0);
  s.footL = vec3(0.165, -0.005, 0.200); s.poleFL = vec3(1.0, 0.7, 0.4);
  s.clawFL = vec3(-0.12, -0.55, 0.85); s.wideFL = vec3(-1.0, 0.0, -0.1);
  s.footR = vec3(-0.178, -0.030, 0.205); s.poleFR = vec3(-1.0, 0.7, 0.4);
  s.clawFR = vec3(0.16, -0.60, 0.80); s.wideFR = vec3(-1.0, 0.0, 0.1);
  s.gaze = vec2(0.0); s.lid = 0.41; s.smile = -0.1; s.wind = 0.02;
  slothRig(s);
}

vec4 bounds() { return uPortrait > 0.5 ? vec4(0.0, -0.1, -0.3, 3.2) : vec4(-0.75, 0.15, -0.3, 3.7); }
vec4 hero() { return vec4(0.0, 0.45, 0.10, 1.0); }

// ---- things that hang -------------------------------------------------------------

// On the echo's side even the stars come in twos.
const int NSTAR = 6;
const vec4 STARS[6] = vec4[6](
  vec4(-1.02, 1.30, -0.8, 0.085), vec4(-3.30, 1.10, -1.4, 0.075),
  vec4(1.37, 1.04, -0.9, 0.082), vec4(1.55, 1.04, -0.9, 0.082), vec4(1.85, -0.02, -0.7, 0.062), vec4(1.985, -0.02, -0.7, 0.062));

vec2 hung(vec3 p, vec2 r) {
  for (int i = ZERO; i < NSTAR; i++) {
    vec4 S = STARS[i];
    if (uPortrait > 0.5) {
      if (i > 3) break;      // the tall crop has room for one pair
      if (i > 1) S.xy += vec2(-0.12, 0.12);
    }
    vec3 q = p - S.xyz;
    float b = length(q.xz) - S.w;
    if (b > r.x) continue;
    if (b > 0.3) { r = vec2(b, W_THREAD); continue; }
    vec4 h = cellRnd(vec3(float(i / 2), 5.0, 2.0));
    float d = thread(p, S.xyz + vec3(0, S.w * 0.98, 0), 4.0, 0.0030);
    if (d < r.x) r = vec2(d, W_THREAD);
    q = rotZ(rotY(q, (h.x - 0.5) * 1.6), (h.z - 0.5) * 0.35);
    d = star(q, S.w);
    if (d < r.x) r = vec2(d, W_STAR);
  }
  return r;
}

// The end of his scarf is one thread shorter than it was.
vec2 loose(vec3 p, vec2 r) {
  vec3 a = PUPPET + SL_neck + SL_neckM * vec3(0.090, -0.295, 0.205);
  if (length(p - a) - 0.16 > r.x) return r;
  float d = min(sdBezier(p, a, a + vec3(0.004, -0.075, 0.035), a + vec3(0.040, -0.070, 0.020), 0.0048, 0.0042),
                sdBezier(p, a + vec3(0.040, -0.070, 0.020), a + vec3(0.070, -0.066, 0.006), a + vec3(0.050, -0.120, 0.012), 0.0042, 0.0034));
  return d * 0.8 < r.x ? vec2(d * 0.8, N_YARN) : r;
}

vec2 clouds(vec3 p, vec2 r) {
  r = cloud(p, r, vec3(-2.25, -1.62, -1.1), 1.12, 3.0);
  return cloud(p, r, vec3(1.80, -1.62, -0.9), 0.95, 8.0);
}

vec2 map(vec3 p) {
  vec2 r = neighbors(p, vec2(1e3, 0.0));
  r = clouds(p, r);
  r = hung(p, r);
  vec2 s = slothMap(p - PUPPET);
  if (s.x < r.x) r = s;
  r = loose(p, r);
  s = lanternMap(p - HOOK);
  if (s.x < r.x) r = s;
  return r;
}

float fuzz(float id) { return id < 10.0 ? slothFuzz(id) : neighborsFuzz(id); }

Mat material(vec3 p, inout vec3 n, float id) {
  if (id < 10.0) {
    Mat m = slothMat(p - PUPPET, n, id);
    if (id == S_EYE) {
      // light caught low in the glass, and the silk in the top corner of each eye
      vec3 h = slothHead(p - PUPPET);
      vec2 q = (h.xy - vec2(sign(h.x) * 0.083, 0.014)) / 0.043;
      float r = length(q);
      m.emi = rgb(196.0, 112.0, 48.0) * 0.30 * smoothstep(0.50, 0.58, r) * smoothstep(0.82, 0.66, r) * smoothstep(0.15, -0.55, q.y);
      m.emi += vec3(0.70, 0.82, 1.0) * 0.8 * smoothstep(0.17, 0.12, length(q - vec2(-0.27, 0.15)));
    }
    // the night along the edge of his hood
    if (id == S_FUR) {
      float rim = sq(1.0 - abs(dot(n, gLook))) * smoothstep(0.0, 0.9, dot(n, vec3(0.52, 0.80, -0.30)));
      m.emi = vec3(0.30, 0.52, 0.86) * 0.075 * rim * smoothstep(0.62, 0.80, p.y);
    }
    return m;
  }
  if (id == L_GLASS) {
    Mat m = newMat(vec3(0.97, 0.96, 0.94)); m.glass = 1.0; m.thick = 0.012;
    if (length(p - HOOK) > 0.4) {
      // blown glass: a pale rim, and the studio window in it
      float f = -dot(n, gLook);
      m.emi = vec3(0.16, 0.30, 0.40) * pow(1.0 - abs(f), 3.0) * 0.8;
      vec3 w = reflect(gLook, n) * mat3(0.78, 0.0, 0.62, -0.34, 0.84, 0.43, -0.52, -0.54, 0.66);
      vec2 g = abs(w.xy) - 0.20;
      if (f > 0.0 && w.z > 0.0 && max(g.x, g.y) < 0.0 && min(abs(w.x), abs(w.y)) > 0.022) m.emi += vec3(0.50, 0.62, 0.85) * 0.75;
    }
    return m;
  }
  if (id < 20.0) return lanternMat(p - HOOK, n, id);
  Mat m = neighborsMat(p, n, id);
  // keep the quiet side quiet
  if (id == W_COTTON) m.alb *= p.x < 0.0 ? vec3(0.30, 0.27, 0.36) : vec3(0.62, 0.58, 0.68);
  if ((id == W_THREAD || id == W_STAR) && p.x < -2.0) m.alb *= 0.40;
  return m;
}

// ---- light ----------------------------------------------------------------------------

Light getLight(int i) {
  // the lantern; its own tank keeps the light off the ground underneath
  if (i == 0) return Light(HOOK + LANTERN_FLAME, 0.022, LANTERN_COLOR * 2.7, vec3(0, 1, 0), -0.95);
  // cold light from behind
  if (i == 1) return Light(vec3(2.4, 4.3, -3.0), 0.55, vec3(0.52, 0.74, 1.0) * 84.0, vec3(0), -2.0);
  if (i == 2) return Light(vec3(-3.2, 2.0, -2.6), 0.60, vec3(0.36, 0.78, 0.90) * 52.0, vec3(0), -2.0);
  // the big blue silk over the set
  if (i == 3) return Light(vec3(-4.0, 3.4, 5.0), 1.6, vec3(0.46, 0.46, 0.92) * 20.0, vec3(0), -2.0);
  // a second lamp in front of the lantern, to carry its light up to all three of them
  if (i == 4) return Light(vec3(0.44, 0.35, 1.26), 0.12, vec3(1.0, 0.58, 0.28) * 1.5, vec3(0), -2.0);
  // a match held up to his face, so that we can see he means it
  if (i == 5) return Light(vec3(0.26, 0.80, 0.84), 0.10, vec3(1.0, 0.66, 0.38) * 0.18, vec3(0), -2.0);
  // and a gold card by the lens
  return Light(vec3(0.80, 1.25, 3.2), 0.40, vec3(1.0, 0.72, 0.46) * 3.8, vec3(0), -2.0);
}

float haze(vec3 p) { return 0.055; }

vec3 sky(vec3 rd) {
  vec3 v = normalize(mix(gLook, rd, 0.2));
  vec3 c = backdrop(v, rgb(20.0, 22.0, 54.0), rgb(40.0, 60.0, 112.0), rgb(64.0, 126.0, 130.0), -0.285, 0.370);
  float up = smoothstep(-0.20, 0.02, v.y);
  c += rgb(255.0, 226.0, 178.0) * up * (dabs(v, 24.0, 0.22, 0.040, 0.0) + dabs(v, 52.0, 0.14, 0.048, 7.0) * 0.45);
  // somebody has left a lamp on behind the canvas
  float m = acos(clamp(dot(v, normalize(vec3(0.20, -0.42, -7.9))), -1.0, 1.0));
  c *= vec3(1.0) + vec3(2.6, 2.4, 2.1) * exp(-sq(m / 0.145));
  return c * 0.58;
}
vec3 ambient(vec3 rd) {
  if (rd.z < -0.86 && rd.y < 0.16 && rd.y > -0.34) return sky(rd);     // so glass shows the night behind it
  return mix(vec3(0.020, 0.045, 0.060), vec3(0.018, 0.022, 0.060), smoothstep(-0.4, 0.6, rd.y));
}

Cam camera() {
  if (uPortrait > 0.5) return Cam(vec3(0.0, 1.0, 7.5), vec3(0.0, 1.0, 0.0), 27.0, 0.040, 7.2, 0.0, vec2(0.02, -0.47));
  return Cam(vec3(0.0, 1.0, 7.5), vec3(0.0, 1.0, 0.0), 23.36, 0.040, 7.2, 0.0, vec2(-0.548, -0.529));
}
