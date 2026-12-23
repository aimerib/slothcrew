// ---------------------------------------------------------------------------
// trace.glsl: the camera, the lights and the film.
// A small path tracer. Light leaves the lamps, bounces off felt and clay a few
// times, and lands on the sensor through a real (thin) lens, which is why the
// far stars go soft.
//
// A scene supplies:
//   vec2  map(vec3 p)                          distance, material id
//   Mat   material(vec3 p, inout vec3 n, float id)
//   float fuzz(float id)                       wool length, 0 for hard things
//   vec3  sky(vec3 rd)                         what the lens sees past the set
//   vec3  ambient(vec3 rd)                     what the set sees past the set
//   Light getLight(int i)                      with #define NLIGHTS
//   Cam   camera()
//   float haze(vec3 p)                         density of the smoke, 0 for none
//   vec4  bounds()                             sphere that holds the whole set
//   void  sceneInit()                          runs once per frame: pose things here
// ---------------------------------------------------------------------------

#ifndef MAX_STEPS
#define MAX_STEPS 170
#endif
#ifndef MAX_BOUNCES
#define MAX_BOUNCES 5
#endif
#ifndef NEAR
#define NEAR 0.16
#endif
#ifndef HAZE_COLOR
#define HAZE_COLOR vec3(0.9)
#endif

// ---- finding things ------------------------------------------------------

struct Hit { float t; float id; float fiber; };

float eps(float t) { return max(0.00025, 0.00045 * t); }

// The whole set, measured once on a coarse grid and again on a fine one around
// the hero (engine/survey.glsl). Rays cross the empty air by reading the grids
// and only touch the real sculpture up close; bounced light, which nobody looks
// at directly, never leaves the grids at all.
uniform highp sampler3D uSet, uHero;     // r: distance to the wool's outside, g: to its middle, b: what it is
uniform vec4 uSetBox, uHeroBox;          // centre, half size
uniform float uGridN;

vec4 survey(vec3 p, out float cell) {
  vec3 h = (p - uHeroBox.xyz) / (2.0 * uHeroBox.w) + 0.5;
  if (all(greaterThan(h, vec3(0.01))) && all(lessThan(h, vec3(0.99)))) {
    cell = 2.0 * uHeroBox.w / uGridN;
    return texture(uHero, h);
  }
  cell = 2.0 * uSetBox.w / uGridN;
  return texture(uSet, (p - uSetBox.xyz) / (2.0 * uSetBox.w) + 0.5);
}

float whatIsAt(vec3 p) {
  vec3 h = (p - uHeroBox.xyz) / (2.0 * uHeroBox.w) + 0.5;
  if (all(greaterThan(h, vec3(0.01))) && all(lessThan(h, vec3(0.99))))
    return texture(uHero, (floor(h * uGridN) + 0.5) / uGridN).b;
  h = (p - uSetBox.xyz) / (2.0 * uSetBox.w) + 0.5;
  return texture(uSet, (floor(h * uGridN) + 0.5) / uGridN).b;
}

bool enter(vec3 ro, vec3 rd, inout float t, inout float tmax) {
  vec4 b = bounds();
  vec3 oc = ro - b.xyz;
  float qb = dot(oc, rd), qc = dot(oc, oc) - b.w * b.w, qh = qb * qb - qc;
  if (qh < 0.0) return false;
  qh = sqrt(qh);
  t = max(-qb - qh, t);
  tmax = min(tmax, -qb + qh);
  return t < tmax;
}

// Bounced light: grids only.
bool stroll(vec3 ro, vec3 rd, float t, float tmax, out Hit hit) {
  hit = Hit(-1.0, 0.0, 0.0);
  if (!enter(ro, rd, t, tmax)) return false;
  float t0 = t;
  bool loose = false;            // have we got clear of the surface we left?
  for (int i = ZERO; i < 72; i++) {
    vec3 p = ro + rd * t;
    float cell, d = survey(p, cell).g;
    if (d > cell * 0.6) loose = true;
    if (d < cell * 0.45 && (loose || t - t0 > cell * 3.0)) {
      float id = whatIsAt(p);
      hit = Hit(t, id, fuzz(id) > 0.0 ? 1.0 : 0.0);
      return true;
    }
    t += max(d, cell * 0.4);
    if (t > tmax) return false;
  }
  return false;
}

vec3 gridNormal(vec3 p) {
  float c, _;
  survey(p, c);
  vec3 n = vec3(0);
  for (int i = ZERO; i < 4; i++) {
    vec3 k = 0.5773 * (2.0 * vec3((((i + 3) >> 1) & 1), ((i >> 1) & 1), (i & 1)) - 1.0);
    n += k * survey(p + k * c * 1.2, _).g;
  }
  return normalize(n + 1e-6);
}

// What the camera sees, and the shadows it sees: the real sculpture.
bool march(vec3 ro, vec3 rd, float t, float tmax, out Hit hit) {
  hit = Hit(-1.0, 0.0, 0.0);
  if (!enter(ro, rd, t, tmax)) return false;
  float tau = -log(1.0 - rnd());
  float coarse = gShadow > 0.5 ? 2.0 : 1.0;
  for (int i = ZERO; i < MAX_STEPS; i++) {
    vec3 p = ro + rd * t;
    float cell;
    vec4 g = survey(p, cell);
    float q = g.r - cell * 0.95;
    if (q > cell * 0.4) { t += q; if (t > tmax) return false; continue; }
    vec2 h;
    // Deep in wool the fine grid knows the way well enough.
    float gf = 0.0;
    if (cell < 0.016) { float id = whatIsAt(p); gf = fuzz(id); h = vec2(g.r + gf * 0.96, id); }
    if (gf < 0.012 || h.x < max(gf * 0.42, cell * 1.3)) h = map(p);
    float e = eps(t);
    if (h.x < e) { hit = Hit(t, h.y, 0.0); return true; }
    float fz = fuzz(h.y);
    if (fz > 0.0 && h.x < fz) {
      // Inside the wool: walk slowly and see whether we meet a fibre.
      float u = h.x / fz;
      float len = 0.50 + 0.50 * fluff(p * (2.4 / fz) + float(uFrame) * 3.17);
      float strand = smoothstep(0.40, 0.72, fluff(p * (9.0 / fz) + float(uFrame) * 7.31));
      float dens = sat(1.0 - u / len);
      dens = dens * dens * (0.25 + 1.75 * strand);
      float stepLen = clamp(h.x * 0.6, fz * 0.07 * coarse, fz * 0.20 * coarse);
      tau -= dens * stepLen * (5.5 / fz);
      if (tau < 0.0) { hit = Hit(t, h.y, 1.0); return true; }
      t += stepLen;
    } else {
      t += fz > 0.0 ? max(h.x - fz * 0.96, e) : h.x;
    }
    if (t > tmax) return false;
  }
  // Ran out of steps at a grazing angle: take it if we are nearly there.
  vec2 h = map(ro + rd * t);
  if (h.x < 6.0 * eps(t)) { hit = Hit(t, h.y, 0.0); return true; }
  return false;
}

vec3 normalAt(vec3 p, float e) {
  vec3 n = vec3(0);
  for (int i = ZERO; i < 4; i++) {
    vec3 k = 0.5773 * (2.0 * vec3((((i + 3) >> 1) & 1), ((i >> 1) & 1), (i & 1)) - 1.0);
    n += k * map(p + k * e).x;
  }
  return normalize(n);
}

// ---- sampling ------------------------------------------------------------

mat3 basis(vec3 n) {
  float s = n.z >= 0.0 ? 1.0 : -1.0;
  float a = -1.0 / (s + n.z), b = n.x * n.y * a;
  return mat3(vec3(1.0 + s * n.x * n.x * a, s * b, -s * n.x),
              vec3(b, s + n.y * n.y * a, -n.y), n);
}

vec3 cosineDir(vec3 n, vec2 u) {
  float r = sqrt(u.x), a = TAU * u.y;
  return normalize(basis(n) * vec3(r * cos(a), r * sin(a), sqrt(max(1.0 - u.x, 0.0))));
}

vec3 sphereDir(vec2 u) {
  float z = 1.0 - 2.0 * u.x, r = sqrt(max(1.0 - z * z, 0.0)), a = TAU * u.y;
  return vec3(r * cos(a), r * sin(a), z);
}

float ggxD(float nh, float a) { float a2 = a * a, d = nh * nh * (a2 - 1.0) + 1.0; return a2 / (PI * d * d); }
float ggxV(float nv, float nl, float a) {
  float k = a * 0.5;
  return 0.25 / ((nv * (1.0 - k) + k) * (nl * (1.0 - k) + k));
}
vec3 schlick(vec3 f0, float u) { return f0 + (1.0 - f0) * pow(1.0 - u, 5.0); }

// Reflected light towards v from direction l, cosine included. The very shiny
// lobes are left to the bounce rays, so they mirror the lamps cleanly.
vec3 brdf(Mat m, vec3 n, vec3 v, vec3 l, float fiber) {
  float nl = dot(n, l), nv = max(dot(n, v), 0.02);
  vec3 base = m.alb * (1.0 - m.metal) / PI;
  if (fiber > 0.5) {
    // Wool takes light from every side; that is what makes the edges glow.
    float w = 0.50 * max(nl, 0.0) + 0.24 + 0.16 * (1.0 - abs(nl));
    return base * w;
  }
  vec3 c = base * max(nl, 0.0) * (1.0 - m.trans) + base * max(-nl, 0.0) * m.trans;
  if (nl > 0.0 && m.rough >= 0.16) {
    vec3 h = normalize(l + v);
    float nh = max(dot(n, h), 0.0), vh = max(dot(v, h), 0.0);
    vec3 f0 = mix(vec3(m.spec), m.alb, m.metal);
    c += schlick(f0, vh) * ggxD(nh, m.rough * m.rough) * ggxV(nv, nl, m.rough * m.rough) * nl;
  }
  return c;
}

float luma(vec3 c) { return dot(c, vec3(0.2126, 0.7152, 0.0722)); }

float spotFall(Light L, vec3 toLight) {
  if (L.cone <= -1.0) return 1.0;
  return smoothstep(L.cone, mix(L.cone, 1.0, 0.35), dot(-toLight, L.dir));
}

float visible(vec3 p, vec3 l, float dist, float t0, bool exact) {
  Hit h;
  gShadow = 1.0;
  // Contact shadows need the sculpture; past that the lamps are too soft to tell.
  bool hit = exact && march(p, l, t0, min(dist, NEAR), h);
  if (!hit) hit = stroll(p, l, exact ? NEAR : t0, dist, h);
  gShadow = 0.0;
  return hit ? 0.0 : 1.0;
}

// Direct light: consider every lamp, then follow just one, chosen in
// proportion to how much it would give if nothing stood in the way.
vec3 direct(vec3 p, vec3 n, vec3 v, Mat m, float fiber, vec2 u0, bool exact) {
  float wsum = 0.0, wpick = 0.0, dpick = 0.0;
  vec3 cpick = vec3(0), lpick = vec3(0, 1, 0);
  for (int i = ZERO; i < NLIGHTS; i++) {
    Light L = getLight(i);
    if (luma(L.col) <= 0.0) continue;
    vec3 d = L.pos - p;
    float d2 = dot(d, d), sin2 = sat(L.rad * L.rad / d2);
    float cosM = sqrt(max(1.0 - sin2, 0.0));
    vec2 u = i == 0 ? u0 : fract(u0 + rnd2());
    float ct = 1.0 - u.x * (1.0 - cosM), st = sqrt(max(1.0 - ct * ct, 0.0)), ph = TAU * u.y;
    vec3 l = normalize(basis(normalize(d)) * vec3(st * cos(ph), st * sin(ph), ct));
    float solid = TAU * max(1.0 - cosM, 1e-7);
    vec3 Le = L.col / (PI * L.rad * L.rad);
    vec3 c = Le * solid * brdf(m, n, v, l, fiber) * spotFall(L, l);
    float w = luma(c);
    wsum += w;
    if (w > 0.0 && rnd() * wsum < w) { wpick = w; cpick = c; lpick = l; dpick = sqrt(d2) - L.rad; }
  }
  if (wpick <= 0.0) return vec3(0);
  float side = dot(n, lpick);
  vec3 o = p + n * (fiber > 0.5 ? 0.0 : (side < 0.0 ? -m.thick : 0.0015));
  float t0 = fiber > 0.5 ? 0.012 : 0.0015;
  return cpick * (wsum / wpick) * visible(o, lpick, dpick, t0, exact);
}

// Smoke in the air: one scattering event along the first ray, placed where the
// lamp is closest to the ray (equiangular sampling).
vec3 smoke(vec3 ro, vec3 rd, float tEnd, out float trans) {
  trans = 1.0;
#ifdef HAZE
  vec4 b = bounds();
  vec3 oc = ro - b.xyz;
  float qb = dot(oc, rd), qc = dot(oc, oc) - b.w * b.w, qh = qb * qb - qc;
  if (qh < 0.0) return vec3(0);
  qh = sqrt(qh);
  float ta = max(-qb - qh, 0.0), tb = min(tEnd, -qb + qh);
  if (tb <= ta) return vec3(0);
  float mean = haze(ro + rd * mix(ta, tb, rnd()));
  trans = exp(-mean * (tb - ta));

  // follow one lamp, chosen by how much it can do for this ray
  Light L;
  float sum = 0.0, share = 0.0;
  for (int i = ZERO; i < NLIGHTS; i++) {
    Light K = getLight(i);
    if (luma(K.col) <= 0.0 || K.cone < -1.5) continue;
    float k = luma(K.col) / max(length(ro + rd * clamp(dot(K.pos - ro, rd), ta, tb) - K.pos), 0.02);
    sum += k;
    if (rnd() * sum < k) { L = K; share = k; }
  }
  if (share <= 0.0) return vec3(0);
  vec3 lp = L.pos + sphereDir(rnd2()) * L.rad * 0.7;
  float delta = dot(lp - ro, rd);
  float D = max(length(ro + rd * delta - lp), 0.02);
  float a0 = atan(ta - delta, D), a1 = atan(tb - delta, D);
  float th = mix(a0, a1, rnd());
  float t = delta + D * tan(th);
  float pdf = D / ((a1 - a0) * (D * D + sq(t - delta)));
  vec3 p = ro + rd * t, d = lp - p;
  float dist = length(d);
  vec3 l = d / dist;
  float s = haze(p) * exp(-mean * (t - ta));
  vec3 c = L.col / (dist * dist) * spotFall(L, l) * s / (4.0 * PI) / pdf * sum / share;
  c *= visible(p, l, dist - L.rad, 0.001, false);
  return min(c * HAZE_COLOR, vec3(30.0));
#else
  return vec3(0);
#endif
}

// Mirror-like bounces see the lamps themselves.
bool hitLamp(vec3 ro, vec3 rd, float tmax, out vec3 Le) {
  float best = tmax;
  Le = vec3(0);
  bool any = false;
  for (int i = ZERO; i < NLIGHTS; i++) {
    Light L = getLight(i);
    vec3 oc = ro - L.pos;
    float b = dot(oc, rd), h = b * b - dot(oc, oc) + L.rad * L.rad;
    if (h < 0.0) continue;
    float t = -b - sqrt(h);
    if (t > 0.0 && t < best) { best = t; any = true; Le = L.col / (PI * L.rad * L.rad) * spotFall(L, -normalize(oc)); }
  }
  return any;
}

// ---- following one path --------------------------------------------------

vec3 gAlb, gNrm;   // colour and facing of the first thing seen, for the denoiser

vec4 trace(vec3 ro, vec3 rd) {
  gAlb = vec3(0); gNrm = vec3(0);
  vec3 L = vec3(0), thr = vec3(1);
  float alpha = 0.0;
  bool mirror = true;
  int glassy = 0;

  for (int b = ZERO; b < MAX_BOUNCES; b++) {
    Hit hit;
    // Reflections and things behind glass are looked at too.
    bool exact = b == 0 || (mirror && b == 1);
    bool ok = exact ? march(ro, rd, 0.0, 200.0, hit) : stroll(ro, rd, 0.0, 200.0, hit);
    float tEnd = ok ? hit.t : 200.0;

    if (b == 0) {
      float tr;
      L += smoke(ro, rd, tEnd, tr);
      thr *= tr;
    } else if (mirror) {
      vec3 Le;
      if (hitLamp(ro, rd, tEnd, Le)) { L += thr * min(Le, vec3(60.0)); break; }
    }

    if (!ok) { L += thr * ((b == 0 && glassy == 0) ? sky(rd) : ambient(rd)); break; }
    if (b == 0) alpha = 1.0;

    vec3 p = ro + rd * hit.t;
    float e = eps(hit.t);
    float cell;
    survey(p, cell);
    vec3 n = exact && !(hit.fiber > 0.5 && cell < 0.016) ? normalAt(p, hit.fiber > 0.5 ? 0.012 : max(e * 1.5, 0.0009)) : gridNormal(p);
    vec3 ng = n;
    Mat m = material(p, n, hit.id);
    if (hit.fiber < 0.5 && dot(n, rd) > 0.0) n = normalize(n - 1.05 * dot(n, rd) * rd);
    if (b == 0) { gAlb = m.alb + min(m.emi, vec3(1)); gNrm = n; }

    // A lamp's flame is seen by the eye; its light on others is handled above.
    if (m.lamp < 0.5 || mirror) L += min(thr * m.emi, vec3(b == 0 ? 400.0 : 14.0));

    if (m.glass > 0.5 && glassy < 6) {
      float f = 0.04 + 0.96 * pow(1.0 - abs(dot(ng, rd)), 5.0);
      if (rnd() < f) { rd = reflect(rd, ng); ro = p + ng * 3.0 * e; }
      else { thr *= m.alb; ro = p + rd * m.thick; }
      glassy++;
      b--;
      mirror = true;
      continue;
    }

    vec3 v = -rd;
    vec2 uL = b == 0 ? ld2(3u) : rnd2();
    vec3 dl = thr * direct(p, n, v, m, hit.fiber, uL, b == 0);
    L += b == 0 ? dl : min(dl, vec3(8.0));

    // Choose how the light leaves.
    vec2 uB = b == 0 ? ld2(4u) : rnd2();
    if (hit.fiber > 0.5) {
      vec3 nn = normalize(n + 0.7 * sphereDir(rnd2()));
      rd = cosineDir(nn, uB);
      thr *= m.alb * 0.96;
      ro = p + rd * 0.008;
      mirror = false;
    } else {
      vec3 f0 = mix(vec3(m.spec), m.alb, m.metal);
      vec3 F = schlick(f0, max(dot(n, v), 0.0));
      float ps = m.spec <= 0.0 && m.metal <= 0.0 ? 0.0 : clamp(luma(F) / (luma(F) + luma(m.alb) * (1.0 - m.metal) + 1e-4), 0.05, 1.0);
      if (rnd() < ps) {
        float a = m.rough * m.rough;
        float ct = sqrt((1.0 - uB.x) / (1.0 + (a * a - 1.0) * uB.x)), st = sqrt(max(1.0 - ct * ct, 0.0));
        vec3 h = normalize(basis(n) * vec3(st * cos(TAU * uB.y), st * sin(TAU * uB.y), ct));
        rd = reflect(rd, h);
        if (dot(rd, ng) <= 0.0) break;
        float nl = max(dot(n, rd), 0.001), nv = max(dot(n, v), 0.001), nh = max(dot(n, h), 0.001), vh = max(dot(v, h), 0.001);
        thr *= schlick(f0, vh) * ggxV(nv, nl, a) * 4.0 * nl * vh / nh / ps;
        mirror = m.rough < 0.16;
        ro = p + ng * 3.0 * e;
      } else {
        thr *= m.alb * (1.0 - m.metal) * (1.0 - F) / (1.0 - ps);
        if (rnd() < m.trans) { rd = cosineDir(-n, uB); ro = p - ng * m.thick; }
        else { rd = cosineDir(n, uB); ro = p + ng * 3.0 * e; }
        mirror = false;
      }
    }

    if (b >= 2) {
      float q = clamp(max(thr.r, max(thr.g, thr.b)), 0.05, 0.98);
      if (rnd() > q) break;
      thr /= q;
    }
  }
  return vec4(L, alpha);
}

// ---- the camera ----------------------------------------------------------

in vec2 vUv;
layout(location = 0) out vec4 oSum;    // the film: colour, coverage
layout(location = 1) out vec4 oHalf;   // every other exposure, to measure the noise
layout(location = 2) out vec4 oAlb;
layout(location = 3) out vec4 oNrm;

void main() {
  ivec2 px = ivec2(gl_FragCoord.xy);
  oSum = oHalf = oAlb = oNrm = vec4(0);
  vec2 full = uFull.x > 0.0 ? uFull : uRes;
  // Pixel address in the full frame, so crops match the full picture exactly.
  vec2 at = vec2(px) + uCrop;

  Cam c = camera();
  vec3 fw = normalize(c.ta - c.ro);
  vec3 rt = normalize(cross(fw, vec3(sin(c.roll), cos(c.roll), 0.0)));
  vec3 up = cross(rt, fw);
  float k = tan(radians(c.fov) * 0.5);

  for (int s = 0; s < uSpp; s++) {
    gPixel = pcg(uint(at.x) + 65536u * uint(at.y)) ^ uint(uFrame * 7919);
    gSeed = pcg(gPixel ^ pcg(uint(uSampleBase + s) * 2654435761u));
    uSample = uSampleBase + s;

    vec2 j = ld2(1u);
    // Tent filter: a slightly soft lens rather than a hard digital edge.
    vec2 f = vec2(j.x < 0.5 ? sqrt(2.0 * j.x) - 1.0 : 1.0 - sqrt(2.0 - 2.0 * j.x),
                  j.y < 0.5 ? sqrt(2.0 * j.y) - 1.0 : 1.0 - sqrt(2.0 - 2.0 * j.y));
    vec2 q = ((at + 0.5 + f * 0.85) * 2.0 - full) / full.y;
    q += c.shift;
    vec3 rd = normalize(fw + k * (q.x * rt + q.y * up));
    gLook = rd;

    vec2 l = ld2(2u);
    float r = sqrt(l.x) * c.aperture, a = TAU * l.y;
    vec3 focal = c.ro + rd * (c.focus / dot(rd, fw));
    vec3 ro = c.ro + (rt * cos(a) + up * sin(a)) * r;
    rd = normalize(focal - ro);

    vec4 col = trace(ro, rd);
    if (any(isnan(col)) || any(isinf(col))) col = vec4(0);
    oSum += col;
    if ((uSample & 1) == 0) oHalf += col;
    oAlb += vec4(gAlb, 1.0);
    oNrm += vec4(gNrm, 1.0);
  }
}
