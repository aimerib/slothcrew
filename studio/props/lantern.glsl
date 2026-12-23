// ---------------------------------------------------------------------------
// lantern.glsl: the brass storm lantern he carries everywhere.
// Hangs from its ring at the origin, down along -y; about 0.36 tall.
// The flame sits at LANTERN_FLAME, which is where to put the light.
// Material ids used: 10 to 13.
// ---------------------------------------------------------------------------

#define L_BRASS 10.0
#define L_GLASS 11.0
#define L_FLAME 12.0
#define L_WICK 13.0

const vec3 LANTERN_FLAME = vec3(0, -0.232, 0);
const vec3 LANTERN_COLOR = vec3(1.0, 0.50, 0.17);

vec2 lanternMap(vec3 p) {
  float ball = length(p + vec3(0, 0.18, 0)) - 0.215;
  if (ball > 0.12) return vec2(ball, L_BRASS);
  vec2 r;
  float R = length(p.xz);

  // ring and bail
  float d = sdTorus((p + vec3(0, 0.017, 0)).xzy, 0.0165, 0.0036);
  vec3 q = p + vec3(0, 0.112, 0);
  float bail = length(vec2(length(q.xy * vec2(1.0, 0.92)) - 0.071, q.z)) - 0.0032;
  d = min(d, max(bail, -q.y));

  // hood: chimney, cone, rim
  float cap = sdRoundCylinder(p + vec3(0, 0.094, 0), 0.027, 0.012, 0.003);
  cap = smin(cap, sdFrustum(p + vec3(0, 0.120, 0), 0.013, 0.063, 0.030) - 0.002, 0.006);
  cap = min(cap, sdTorus(p + vec3(0, 0.136, 0), 0.064, 0.0042));
  d = min(d, cap);

  // tank and foot
  float base = sdRoundCylinder(p + vec3(0, 0.282, 0), 0.040, 0.008, 0.003);
  base = smin(base, sdRoundCylinder(p + vec3(0, 0.312, 0), 0.061, 0.022, 0.011), 0.010);
  base = min(base, sdTorus(p + vec3(0, 0.340, 0), 0.060, 0.0055));
  base = min(base, sdRoundCylinder(p + vec3(0, 0.268, 0), 0.016, 0.010, 0.002));
  d = min(d, base);
  // the little wheel that raises the wick
  d = min(d, sdRoundCylinder((p - vec3(0.066, -0.284, 0)).yxz, 0.0105, 0.0035, 0.0015));
  d = min(d, sdCapsule(p, vec3(0.03, -0.284, 0), vec3(0.066, -0.284, 0), 0.0024));

  // cage
  vec3 w = p;
  float a = atan(w.z, w.x), k = floor(a / (PI * 0.5) + 0.5) * PI * 0.5 + PI * 0.25;
  a = floor(atan(w.z, w.x) / (PI * 0.5)) * PI * 0.5 + PI * 0.25;
  w.xz = mat2(cos(a), -sin(a), sin(a), cos(a)) * w.xz;
  w.x = abs(w.x);
  float bow = 0.046 + 0.017 * cos(clamp((w.y + 0.208) / 0.074, -1.0, 1.0) * PI * 0.5);
  float wire = max(length(vec2(w.x - bow, w.z)) * 0.93 - 0.0030, abs(w.y + 0.208) - 0.072);
  wire = min(wire, sdTorus(p + vec3(0, 0.208, 0), 0.0635, 0.0028));
  d = min(d, wire);
  r = vec2(d, L_BRASS);

  if (gShadow < 0.5) {
    // the chimney glass, and the flame inside it
    float prof = 0.033 + 0.020 * cos(clamp((p.y + 0.205) / 0.074, -1.0, 1.0) * PI * 0.5);
    float glass = max(abs(R - prof) - 0.0010, abs(p.y + 0.205) - 0.068) * 0.9;
    if (glass < r.x) r = vec2(glass, L_GLASS);
    vec3 f = p - LANTERN_FLAME;
    float sway = sin(float(uFrame) * 2.1) * 0.004;
    f.x -= sway * smoothstep(-0.01, 0.04, f.y);
    float y = (f.y + 0.018) / 0.058;
    float fl = (length(f.xz) - 0.0125 * sqrt(sat(y)) * (1.0 - smoothstep(0.25, 1.0, y)) * 1.5) * 0.7;
    fl = max(fl, max(-0.018 - f.y, f.y - 0.040));
    if (fl < r.x) r = vec2(fl, L_FLAME);
  }
  float wick = sdCapsule(p, vec3(0, -0.262, 0), vec3(0, -0.246, 0), 0.0045);
  if (wick < r.x) r = vec2(wick, L_WICK);
  return r;
}

Mat lanternMat(vec3 p, inout vec3 n, float id) {
  if (id == L_FLAME) {
    Mat m = newMat(vec3(0));
    float y = sat((p.y - LANTERN_FLAME.y + 0.018) / 0.058);
    m.emi = mix(vec3(1.0, 0.62, 0.26) * 26.0, vec3(1.0, 0.36, 0.08) * 16.0, y);
    m.lamp = 1.0; m.spec = 0.0;
    return m;
  }
  if (id == L_GLASS) { Mat m = newMat(vec3(0.96, 0.95, 0.92)); m.glass = 1.0; m.thick = 0.005; return m; }
  if (id == L_WICK) return newMat(rgb(60.0, 44.0, 36.0));
  // Old brass: bright where hands have been, brown and green where they have not.
  float wear = fbm(p * 34.0, 3), pits = noise(p * 160.0);
  vec3 c = mix(rgb(226.0, 168.0, 88.0), rgb(116.0, 78.0, 42.0), smoothstep(0.38, 0.72, wear));
  c = mix(c, rgb(74.0, 104.0, 88.0), smoothstep(0.64, 0.80, noise(p * 22.0 + 4.0)) * 0.55);
  Mat m = newMat(c);
  m.metal = 1.0 - 0.5 * smoothstep(0.55, 0.8, wear);
  m.rough = 0.26 + 0.30 * wear + 0.10 * pits;
  n = normalize(n + (vec3(pits, noise(p * 160.0 + 7.0), noise(p * 160.0 + 13.0)) - 0.5) * 0.18);
  return m;
}
