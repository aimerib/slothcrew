// ---------------------------------------------------------------------------
// home.glsl: the planet on the cover, with its crooked tree, its pins and its
// quilt. Needs world.glsl. home(p) is the shape, homeMat() the surface; both use
// the cover's coordinates (the planet sits at PLANET).
// ---------------------------------------------------------------------------

const vec3 PLANET = vec3(1.15, -1.60, 0.0);
const float PR = 1.38;

vec3 turned(vec3 q) { return rotX(rotY(q, 2.9), 2.03); }   // the prettiest side of the quilt

// ---- the tree -----------------------------------------------------------------------

vec2 tree(vec3 p, vec2 r) {
  if (length(p - vec3(1.12, 0.95, -0.1)) - 2.05 > r.x) return r;
  Limb L = limbs();
  // trunk, in two unhurried bends
  limb(L, p, vec3(1.02, -0.40, -0.10), vec3(1.46, 0.10, -0.22), vec3(1.24, 0.62, -0.16), 0.150, 0.108, 0.05, 0.0);
  limb(L, p, vec3(1.24, 0.62, -0.16), vec3(1.10, 0.98, -0.12), vec3(1.42, 1.28, -0.16), 0.108, 0.078, 0.05, 1.04);
  // roots, holding on
  limb(L, p, vec3(1.04, -0.24, -0.08), vec3(0.78, -0.14, 0.06), vec3(0.58, -0.38, 0.18), 0.080, 0.018, 0.10, 3.0);
  limb(L, p, vec3(1.06, -0.24, -0.06), vec3(1.18, -0.08, 0.26), vec3(1.42, -0.29, 0.40), 0.075, 0.018, 0.10, 4.0);
  limb(L, p, vec3(1.02, -0.24, -0.12), vec3(1.44, -0.10, -0.10), vec3(1.72, -0.38, -0.06), 0.080, 0.016, 0.10, 5.0);
  // the branch he likes
  limb(L, p, vec3(1.22, 0.74, -0.14), vec3(0.98, 1.60, -0.08), vec3(0.10, 1.60, 0.05), 0.080, 0.043, 0.05, 1.17);
  limb(L, p, vec3(0.10, 1.60, 0.05), vec3(-0.30, 1.60, 0.10), vec3(-0.42, 1.86, 0.12), 0.043, 0.024, 0.02, 2.59);
  limb(L, p, vec3(-0.42, 1.86, 0.12), vec3(-0.47, 2.06, 0.13), vec3(-0.30, 2.05, 0.13), 0.024, 0.011, 0.01, 3.17);
  limb(L, p, vec3(-0.30, 2.05, 0.13), vec3(-0.18, 2.03, 0.13), vec3(-0.24, 1.94, 0.13), 0.011, 0.006, 0.006, 3.39);
  // the others
  limb(L, p, vec3(1.42, 1.28, -0.16), vec3(1.66, 1.60, -0.20), vec3(1.46, 2.02, -0.22), 0.076, 0.044, 0.04, 1.73);
  limb(L, p, vec3(1.46, 2.02, -0.22), vec3(1.34, 2.34, -0.20), vec3(1.58, 2.62, -0.20), 0.044, 0.030, 0.02, 2.46);
  limb(L, p, vec3(1.40, 1.24, -0.16), vec3(1.92, 1.30, -0.02), vec3(2.16, 1.74, 0.02), 0.060, 0.026, 0.04, 1.70);
  limb(L, p, vec3(2.16, 1.74, 0.02), vec3(2.28, 2.00, 0.04), vec3(2.44, 1.86, 0.05), 0.026, 0.011, 0.01, 2.63);
  limb(L, p, vec3(2.44, 1.86, 0.05), vec3(2.53, 1.76, 0.05), vec3(2.41, 1.74, 0.05), 0.011, 0.006, 0.006, 2.94);
  limb(L, p, vec3(1.86, 1.38, -0.04), vec3(2.20, 1.26, 0.02), vec3(2.48, 1.44, 0.08), 0.030, 0.008, 0.03, 2.2);
  limb(L, p, vec3(0.72, 1.50, -0.02), vec3(0.62, 1.80, 0.02), vec3(0.80, 2.06, 0.04), 0.030, 0.009, 0.03, 1.81);
  limb(L, p, vec3(1.52, 1.72, -0.22), vec3(1.86, 1.94, -0.30), vec3(1.92, 2.32, -0.34), 0.030, 0.010, 0.03, 2.17);
  limb(L, p, vec3(0.20, 1.60, 0.04), vec3(0.02, 1.76, -0.04), vec3(0.08, 1.98, -0.10), 0.022, 0.007, 0.03, 2.49);
  float d = bark(L);
  return d < r.x ? vec2(d, W_BARK) : r;
}

const int NLEAF = 26;
const vec4 LEAF[26] = vec4[26](
  vec4(-0.24, 1.94, 0.13, 0.16), vec4(-0.44, 1.93, 0.13, 0.19), vec4(-0.36, 1.76, 0.12, 0.17), vec4(-0.14, 1.60, 0.08, 0.14),
  vec4(0.80, 2.06, 0.04, 0.20), vec4(0.69, 1.86, 0.03, 0.17), vec4(0.66, 1.74, 0.02, 0.14), vec4(0.08, 1.98, -0.10, 0.18),
  vec4(0.05, 1.80, -0.06, 0.15), vec4(2.41, 1.74, 0.05, 0.20), vec4(2.30, 1.92, 0.05, 0.17), vec4(2.13, 1.68, 0.02, 0.16),
  vec4(2.48, 1.44, 0.08, 0.21), vec4(2.33, 1.34, 0.05, 0.18), vec4(2.13, 1.32, 0.02, 0.15), vec4(1.92, 2.32, -0.34, 0.19),
  vec4(1.86, 2.08, -0.31, 0.17), vec4(1.72, 1.86, -0.27, 0.15), vec4(1.52, 2.44, -0.20, 0.19), vec4(1.40, 2.20, -0.20, 0.17),
  vec4(1.98, 1.44, 0.00, 0.14), vec4(0.98, 1.36, -0.05, 0.13), vec4(0.40, 1.58, 0.03, 0.12), vec4(-0.41, 1.85, 0.12, 0.13),
  vec4(0.50, -0.30, 0.55, 0.15), vec4(1.86, -0.42, 0.30, 0.16));

vec2 leaves(vec3 p, vec2 r) {
  for (int i = ZERO; i < NLEAF; i++) {
    vec4 L = LEAF[i];
    float b = length(p - L.xyz) - L.w;
    if (b > r.x) continue;
    if (b > 0.2) { r = vec2(b, W_LEAF); continue; }
    vec4 h = cellRnd(vec3(float(i), 2.0, 9.0));
    vec3 q = rotY(p - L.xyz, h.x * 6.28);
    q = rotX(q, i > 23 ? 1.45 : 0.10 + h.y * 0.95);
    float d = leafShape(q, L.w);
    if (d < r.x) r = vec2(d, W_LEAF + floor(h.z * 3.0) * 0.3);
  }
  return r;
}

// ---- small things on the planet -----------------------------------------------------

vec2 garden(vec3 p, vec2 r) {
  if (length(p - PLANET) - PR - 0.36 > r.x) return r;
  // pins for flowers
  const vec4 P[8] = vec4[8](vec4(-34.0, 58.0, 0.20, 0.10), vec4(-27.0, 50.0, 0.15, 0.62), vec4(-41.0, 48.0, 0.12, 0.35),
    vec4(30.0, 52.0, 0.22, 0.35), vec4(38.0, 46.0, 0.14, 0.10), vec4(8.0, 34.0, 0.13, 0.80), vec4(56.0, 60.0, 0.20, 0.62), vec4(-6.0, 47.0, 0.10, 0.10));
  for (int i = ZERO; i < 8; i++) {
    vec3 up = onSphere(P[i].x, P[i].y), foot = PLANET + up * PR;
    vec3 q = standAt(p, foot, normalize(up + vec3(0.12, 0.0, 0.08) * sin(float(i) * 2.4)), 0.0);
    vec2 o = pin(q, P[i].z, 0.030 + 0.008 * sin(float(i) * 4.0), P[i].w);
    if (o.x < r.x) r = o;
  }
  // tufts of clipped felt
  const vec3 G[6] = vec3[6](vec3(-22.0, 66.0, 1.0), vec3(24.0, 64.0, 2.0), vec3(-52.0, 40.0, 3.0), vec3(44.0, 36.0, 4.0), vec3(16.0, 44.0, 5.0), vec3(-12.0, 58.0, 6.0));
  for (int i = ZERO; i < 6; i++) {
    vec3 up = onSphere(G[i].x, G[i].y), q = standAt(p, PLANET + up * PR, up, G[i].z);
    if (length(q) - 0.22 > r.x) continue;
    for (int k = 0; k < 5; k++) {
      vec4 h = cellRnd(vec3(float(k), G[i].z, 17.0));
      vec3 b = vec3((h.x - 0.5) * 0.07, 0.0, (h.y - 0.5) * 0.07);
      float d = sdBezier(q, b, b + vec3((h.x - 0.5) * 0.05, 0.08, 0), b + vec3((h.x - 0.5) * 0.22, 0.10 + 0.09 * h.z, (h.y - 0.5) * 0.18), 0.0125, 0.0035);
      if (d < r.x) r = vec2(d, W_GRASS);
    }
  }
  return r;
}

vec2 home(vec3 p) {
  vec2 r = feltPlanet(turned(p - PLANET), PR, 2.15, 0.035);
  r = garden(p, r);
  r = tree(p, r);
  return leaves(p, r);
}

Mat homeMat(vec3 p, inout vec3 n, float id) {
  if (id == W_FELT) {
    Mat m = newMat(feltColor(p, normalize(turned(p - PLANET)), 2.15, rgb(122.0, 142.0, 76.0), rgb(72.0, 124.0, 112.0), rgb(198.0, 158.0, 82.0)));
    m.spec = 0.0;
    return m;
  }
  if (id == W_BARK) tree(p, vec2(1e3, 0.0));
  return worldMat(p, n, id);
}
