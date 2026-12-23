// ---------------------------------------------------------------------------
// desk.glsl: the narrator's desk and what is kept on it. Needs world.glsl (and
// lantern.glsl if you want its glass). Every prop stands at its own origin, y up,
// front towards +z, and takes the nearest thing so far: r = mug(p - AT, r);
//
//   desk        3.2 wide, 1.24 deep; the top is DESK_H above the floor
//   deskLamp    on an iron foot; bend it with elbow and wrist, point it with aim
//   smallModel  0.47 tall, looking along +z and up
//   tape        what the small model says, standing on edge along the desk
//   tapeEnd     the same tape, falling over an edge
//   book, books one book lying down; a pile of three, BOOKS_H high
//   mug         0.21 tall, 0.2 across
//   pencils     0.42 tall, in a thimble
//   paper       one sheet lying down, 0.42 by 0.30
//   card        a lesson, 0.24 by 0.17, leaning back a little
//   crumple     a ball of paper, 0.08 in radius
//   chair       1.56 tall, its back towards +z, with a coat over it
//   tripod      a bellows camera on three legs, 1.36 tall, looking along +z
//
// deskMat() paints from where we are on the thing itself, which the shapes leave
// in gOn: run map(p) once more at p before calling it. deskFuzz() is for fuzz().
// Material ids used: 50 to 69. The scene orders the lettering (//@ print):
//   uTape is the slot the tape is printed from (0 unless you set it),
//   INK_CARD the lesson, INK_SPINE and the one after it two book spines.
// ---------------------------------------------------------------------------

#ifndef INK_CARD
#define INK_CARD 1
#endif
#ifndef INK_SPINE
#define INK_SPINE 2
#endif

uniform float uTape;     // which print the small model is saying

#define D_WOOD 50.0      // .0 the desk, .25 its drawers and legs, .5 dark, .75 the chair
#define D_KNOB 51.0      // .0 button, .25 bead, .5 cotton on a reel, .75 string
#define D_LABEL 52.0     // the matchbox
#define D_ENAMEL 53.0    // teal; .5 the white inside of the shade
#define D_BULB 54.0
#define D_BRASS 55.0     // .5 steel and iron
#define D_FLEX 56.0      // the lamp's cloth cord
#define D_CASE 57.0      // the small model's box; .5 its lid
#define D_DIAL 58.0      // .5 the black hub and needle
#define D_VALVE 59.0     // bakelite; .5 what glows in it
#define D_TAPE 60.0
#define D_PAPER 61.0     // .0 loose sheet, .25 lesson card, .5 pages of a book, .75 crumpled
#define D_BOOK 62.0      // cloth covers: .0 blue, .25 red, .5 green, .75 mustard
#define D_MUG 63.0       // .5 tea
#define D_PENCIL 64.0    // .0 yellow, .25 red, .5 teal, .75 cream
#define D_COAT 65.0      // .25 its belt, .5 its buttons, .75 its corduroy collar
#define D_LEATHER 66.0   // bellows; .5 the rubber bulb
#define D_LENS 67.0

vec3 gOn;                // where we are on the nearest prop, in its own frame
void put(inout vec2 r, float d, float id, vec3 at) { if (d < r.x) { r = vec2(d, id); gOn = at; } }

// ---- the desk ---------------------------------------------------------------

const float DESK_H = 1.05;

vec2 desk(vec3 p, vec2 r) {
  float b = sdBox(p - vec3(0, 0.53, 0.02), vec3(1.64, 0.55, 0.68));
  if (b > r.x) return r;
  if (b > 0.25) return vec2(b, D_WOOD);

  if (p.y > DESK_H - 0.30) {
    // four boards that have not agreed for years
    vec3 q = p - vec3(0, DESK_H - 0.036, 0);
    float i = clamp(floor(q.z / 0.31), -2.0, 1.0);
    vec4 h = cellRnd(vec3(i + 4.0, 1.0, 5.0));
    q.z -= (i + 0.5) * 0.31;
    q.y += 0.003 * sin(q.x * (1.3 + h.y) + h.z * 6.0);
    q.x -= (h.y - 0.5) * 0.05;
    float d = sdRoundBox(q, vec3(1.585, 0.036, 0.1525), 0.012);
    if (d < 0.05) {
      // the edge has been leaned on, and dropped things on
      float edge = max(abs(q.x) - 1.545, i > 0.0 ? q.z - 0.115 : -1.0);
      d += 0.016 * smoothstep(-0.02, 0.05, edge) * smoothstep(0.50, 0.85, noise(vec3(p.x * 5.0, p.y * 9.0, p.z * 5.0) + 3.0));
      d = max(d, 0.010 - length(vec2(q.y - 0.040, q.z - 0.158)));
    }
    put(r, d * 0.9, D_WOOD, p);
  }

  // carcass, and three drawers that nearly fit
  vec3 q = p - vec3(0, DESK_H - 0.232, 0);
  float body = sdBox(q, vec3(1.47, 0.163, 0.55));
  float j = clamp(floor(p.x / 0.97 + 0.5), -1.0, 1.0);
  vec3 k = q - vec3(j * 0.97, -0.006, 0.555);
  k = rotZ(k, j == 0.0 ? -0.012 : 0.010 * j);
  k.z -= j == 0.0 ? 0.050 : 0.0;                          // the middle one never closes
  body = max(body, -sdBox(k, vec3(0.452, 0.137, 0.09)));
  put(r, body, D_WOOD + 0.5, p);
  float front = sdRoundBox(k + vec3(0, 0, 0.05), vec3(0.440, 0.125, 0.062), 0.010);
  front = max(front, -(abs(sdBox2(k.xy, vec2(0.405, 0.092))) - 0.004 + 40.0 * max(0.008 - k.z, 0.0)));
  put(r, front, D_WOOD + 0.25, k + vec3(j * 3.0, 0, 0));

  k -= vec3(0.0, 0.004, 0.012);
  if (j > 0.0) {
    // a coat button, sewn on
    k = rotZ(k - vec3(0, 0, 0.016), 0.5);
    float d = sdRoundCylinder(k.xzy, 0.064, 0.0105, 0.005);
    d = max(d, -(length(vec3(k.xy, k.z - 0.062)) - 0.0575));
    vec2 e = abs(k.xy) - 0.0145;
    d = max(d, 0.0068 - length(e));
    put(r, d * 0.9, D_KNOB, k);
    float t = min(sdCapsule(k, vec3(0.0145, 0.0145, 0.003), vec3(-0.0145, -0.0145, 0.003), 0.0038),
                  sdCapsule(k, vec3(-0.0145, 0.0145, 0.006), vec3(0.0145, -0.0145, 0.006), 0.0038));
    put(r, t, D_KNOB + 0.75, k);
  } else if (j == 0.0) {
    // a glass bead on a pin
    float d = sdEllipsoid(k - vec3(0, 0, 0.044), vec3(0.043, 0.041, 0.037));
    put(r, max(d, 0.009 - length(k.xy)), D_KNOB + 0.25, k);
    put(r, sdCapsule(k, vec3(0), vec3(0, 0, 0.080), 0.0055), D_BRASS, k);
    put(r, sdEllipsoid(k - vec3(0, 0, 0.082), vec3(0.013, 0.013, 0.006)), D_BRASS, k);
  } else {
    // a loop of string
    float d = sdBezier(k, vec3(-0.008, 0.02, 0.004), vec3(-0.072, -0.100, 0.034), vec3(0.004, -0.104, 0.036), 0.0070, 0.0070);
    d = min(d, sdBezier(k, vec3(0.008, 0.02, 0.004), vec3(0.066, -0.104, 0.034), vec3(0.004, -0.104, 0.036), 0.0070, 0.0070));
    d = min(d, sdSphere(k - vec3(0, 0.016, 0.006), 0.015));
    put(r, d, D_KNOB + 0.75, k);
  }

  // four legs, none of them related
  if (p.y < DESK_H - 0.36) {
    vec3 l = vec3(p.x - sign(p.x) * 1.39, p.y, p.z - sign(p.z) * 0.47);
    if (p.x > 0.0 && p.z > 0.0) {
      // turned, from something grander
      float y = l.y / 0.70, R = 0.047 + 0.020 * exp(-sq((y - 0.78) / 0.10)) + 0.013 * exp(-sq((y - 0.56) / 0.030))
        + 0.030 * exp(-sq((y - 0.30) / 0.13)) - 0.018 * exp(-sq((y - 0.09) / 0.05)) + 0.012 * exp(-sq(y / 0.05));
      put(r, max(length(l.xz) - R, l.y - 0.72) * 0.62, D_WOOD + 0.25, l.yxz);
    } else if (p.z > 0.0) {
      // cotton reels
      float n = clamp(floor(l.y / 0.138), 0.0, 4.0);
      vec4 h = cellRnd(vec3(n, 3.0, 8.0));
      vec3 c = l - vec3((h.x - 0.5) * 0.022, (n + 0.5) * 0.138, (h.y - 0.5) * 0.022);
      float s = sdRoundCylinder(vec3(c.x, abs(c.y) - 0.060, c.z), 0.078, 0.009, 0.004);
      put(r, s, D_WOOD + 0.75, c);
      float cot = sdCylinder(c, 0.062 - 0.004 * cos(c.y * 40.0), 0.052) - 0.0015 * sin(c.y * 520.0 + c.x * 30.0);
      put(r, cot, D_KNOB + 0.5, c + vec3(0, n, 0));
    } else if (p.x > 0.0) {
      // the short one, on its matchbox
      put(r, sdBox(l - vec3(0, 0.41, 0), vec3(0.032 + 0.022 * l.y, 0.324, 0.032 + 0.022 * l.y)) * 0.95 - 0.004, D_WOOD + 0.5, l.yxz);
      vec3 m = rotY(l - vec3(0.02, 0.043, 0.01), 0.35);
      float box = sdRoundBox(m, vec3(0.115, 0.041, 0.072), 0.003);
      put(r, max(box, -sdBox(m - vec3(0.112, 0, 0), vec3(0.008, 0.034, 0.066))), D_LABEL, m);
      put(r, sdBox(m - vec3(-0.004, 0, 0), vec3(0.112, 0.033, 0.064)), D_PAPER, m);
    } else {
      put(r, sdCone(l, vec3(0, 0.03, 0), vec3(0, 0.75, 0), 0.036, 0.052), D_WOOD + 0.75, l.yxz);
    }
  }
  return r;
}

// ---- the lamp ---------------------------------------------------------------

const float LAMP_BULB = 0.225;       // from the wrist to the bulb, along aim
const float LAMP_GLASS = 0.052;      // how big the bulb is. It casts a shadow, so the light must be a little bigger:
// Light(AT + lampBulb(wrist, aim), 0.058, colour, normalize(aim), 0.28)
vec3 lampBulb(vec3 wrist, vec3 aim) { return wrist + normalize(aim) * LAMP_BULB; }

// A coil of wire round the y axis, from 0 to h
float coil(vec3 p, float R, float h, float turns, float wire) {
  float pitch = h / turns, y = p.y - pitch * atan(p.z, p.x) / TAU;
  y = (fract(y / pitch + 0.5) - 0.5) * pitch;
  return max(length(vec2(length(p.xz) - R, y * 0.9)) - wire, max(-p.y, p.y - h)) * 0.8;
}

// p in the frame of a rod that runs from a to b: y along it, 0 at a
vec3 along(vec3 p, vec3 a, vec3 b) { return (p - a) * frameY(normalize(b - a)); }

vec2 deskLamp(vec3 p, vec2 r, vec3 elbow, vec3 wrist, vec3 aim) {
  // foot: a pressing iron's worth of iron
  float b = length(p - vec3(0, 0.05, 0)) - 0.30;
  if (b < r.x) {
    if (b > 0.2) r = vec2(b, D_ENAMEL);
    else {
      float d = smin(sdRoundCylinder(p - vec3(0, 0.024, 0), 0.240, 0.022, 0.010), sdEllipsoid(p - vec3(0, 0.030, 0), vec3(0.165, 0.062, 0.165)), 0.03);
      put(r, d, D_ENAMEL, p);
      put(r, sdRoundCylinder(p - vec3(0, 0.103, 0), 0.047, 0.022, 0.006), D_BRASS, p);
      vec3 s = p - vec3(0.105, 0.074, 0.115);             // the switch
      put(r, sdRoundCylinder(s, 0.026, 0.012, 0.004), D_VALVE, p);
      put(r, sdEllipsoid(s - vec3(0, 0.014, 0), vec3(0.015, 0.012, 0.015)), D_BRASS, p);
    }
  }

  // two arms with the flex wound round them
  float L1 = length(elbow - vec3(0, 0.08, 0)), L2 = length(wrist - elbow);
  vec3 u = along(p, vec3(0, 0.08, 0), elbow), v = along(p, elbow, wrist);
  float d = max(length(u.xz) - 0.027, max(-u.y, u.y - L1));
  d = min(d, max(length(v.xz) - 0.023, max(-v.y, v.y - L2)));
  if (d - 0.05 < r.x) {
    put(r, d, D_BRASS, p);
    put(r, sdRoundCylinder(u - vec3(0, L1 - 0.09, 0), 0.036, 0.045, 0.006), D_ENAMEL, u);
    put(r, sdRoundCylinder(v - vec3(0, 0.085, 0), 0.033, 0.040, 0.006), D_ENAMEL, v);
    put(r, sdRoundCylinder(v - vec3(0, L2 - 0.075, 0), 0.031, 0.030, 0.006), D_ENAMEL, v);
    if (d < 0.05) {
      put(r, coil(u - vec3(0, 0.12, 0), 0.0345, L1 - 0.28, 5.0, 0.0085), D_FLEX, u);
      put(r, coil(v - vec3(0, 0.15, 0), 0.0305, L2 - 0.28, 7.0, 0.0085), D_FLEX, v);
    }
  }

  // the elbow, its wing nut, and a spring that is doing its best
  vec3 e = p - elbow;
  b = length(e) - 0.12;
  if (b < r.x) {
    if (b > 0.1) r = vec2(b, D_BRASS + 0.5);
    else {
      put(r, sdRoundCylinder(e.xzy, 0.056, 0.036, 0.008), D_ENAMEL, e);
      put(r, sdRoundCylinder(e.xzy - vec3(0, 0.046, 0), 0.030, 0.012, 0.004), D_BRASS, e);
      vec3 w = rotZ(e - vec3(0, 0, 0.066), 0.6);
      float wing = sdEllipsoid(vec3(abs(w.x) - 0.036, w.y - 0.010, w.z - 0.008), vec3(0.029, 0.017, 0.008));
      put(r, smin(wing, sdRoundCylinder(w.xzy, 0.016, 0.016, 0.004), 0.012), D_BRASS, e);
    }
  }
  vec3 A = mix(elbow, vec3(0, 0.08, 0), 0.24), B = mix(elbow, wrist, 0.130);
  float S = length(B - A);
  vec3 s = along(p, A, B);
  b = max(length(s.xz) - 0.03, abs(s.y - S * 0.5) - S * 0.5 - 0.02);
  if (b < r.x) {
    if (b > 0.06) r = vec2(b, D_BRASS + 0.5);
    else {
      put(r, coil(s - vec3(0, 0.05, 0), 0.0185, S - 0.10, 17.0, 0.0050), D_BRASS + 0.5, s);
      float hook = min(sdCapsule(s, vec3(0), vec3(0, 0.055, 0), 0.0052), sdCapsule(s, vec3(0, S - 0.055, 0), vec3(0, S, 0), 0.0052));
      put(r, hook, D_BRASS + 0.5, s);
    }
  }

  // the shade: enamel on tin, dropped more than once
  vec3 q = (p - wrist) * frameY(-normalize(aim));
  b = length(q + vec3(0, 0.18, 0)) - 0.34;
  if (b > r.x) return r;
  if (b > 0.2) return vec2(b, D_ENAMEL);
  float R = length(q.xz), y = -q.y;
  float dent = 0.030 * exp(-dot(q - vec3(-0.14, -0.20, 0.15), q - vec3(-0.14, -0.20, 0.15)) / 0.0042)
             + 0.018 * exp(-dot(q - vec3(0.20, -0.25, 0.09), q - vec3(0.20, -0.25, 0.09)) / 0.0030);
  float a = atan(q.z, q.x), wob = 0.006 * sin(a * 2.0 + 0.7) + 0.004 * sin(a * 3.0);
  vec3 s2 = vec3(R + dent + wob * smoothstep(0.1, 0.3, y), y, 0);
  d = sdBezier(s2, vec3(0.052, 0.075, 0), vec3(0.120, 0.185, 0), vec3(0.268, 0.300, 0), 0.0065, 0.0065);
  bool inside = gOff.x < gOff.y && y > 0.08;
  put(r, d * 0.85, inside ? D_ENAMEL + 0.5 : D_ENAMEL, q);
  put(r, length(s2.xy - vec2(0.268, 0.302)) - 0.0105, D_ENAMEL, q);
  d = smin(sdRoundCylinder(q + vec3(0, 0.050, 0), 0.054, 0.032, 0.010), sdRoundCylinder(q + vec3(0, 0.012, 0), 0.034, 0.022, 0.008), 0.02);
  put(r, d, D_ENAMEL, q);
  put(r, sdTorus(q + vec3(0, 0.080, 0), 0.055, 0.0065), D_BRASS, q);
  // the knuckle it hangs from
  vec3 w = p - wrist;
  put(r, sdRoundCylinder(w.xzy, 0.034, 0.030, 0.006), D_BRASS, w);
  put(r, sdRoundCylinder(w.xzy - vec3(0, 0.040, 0), 0.020, 0.014, 0.004), D_BRASS, w);
  if (gShadow < 0.5) {
    vec3 g = q + vec3(0, LAMP_BULB, 0);
    put(r, smin(length(g) - LAMP_GLASS, sdCapsule(g, vec3(0), vec3(0, 0.09, 0), 0.026), 0.03), D_BULB, q);
  }
  return r;
}

// ---- the small model --------------------------------------------------------

// Its left dial is the larger. MODEL_SLOT is where the tape comes out.
const vec3 MODEL_SLOT = vec3(-0.158, 0.085, 0.030);
const vec3 MODEL_VALVE = vec3(-0.035, 0.385, -0.045);   // where its thoughts glow; a Light of 0.2 will do

vec2 smallModel(vec3 p, vec2 r, vec2 look) {
  float b = length(p - vec3(0, 0.23, 0)) - 0.30;
  if (b > r.x) return r;
  if (b > 0.2) return vec2(b, D_CASE);

  // a cigar box with a sloping face, not quite square
  vec3 q = p - vec3(0, 0.168, 0);
  q.x += q.y * 0.06;
  const float SL = 0.35;
  vec3 u = rotX(q - vec3(0, 0.0, 0.087), SL);      // on its face: x across, y up, z out
  float d = sdBox(q, vec3(0.153, 0.133, 0.118) - 0.010);
  d = smax(d, u.z + 0.010, 0.004) - 0.010;
  put(r, d, D_CASE, vec3(q.xy, u.z));
  vec3 l = rotZ(q - vec3(0.002, 0.139, -0.036), -0.014);
  put(r, sdRoundBox(l, vec3(0.169, 0.0125, 0.094), 0.005), D_CASE + 0.5, l);
  // brass feet
  vec3 f = vec3(abs(p.x) - 0.116, p.y - 0.023, abs(p.z + 0.004) - 0.084);
  put(r, min(sdSphere(f, 0.023), sdRoundCylinder(f - vec3(0, 0.014, 0), 0.025, 0.004, 0.002)), D_BRASS, p);

  // two dials to see with
  bool left = u.x > 0.0;
  float R = left ? 0.0615 : 0.0535;
  vec3 e = u - (left ? vec3(0.071, 0.040, 0) : vec3(-0.067, 0.036, 0));
  float er = length(e.xy);
  put(r, max(er - R, abs(e.z - 0.002) - 0.004), D_DIAL, vec3(e.xy, left ? 1.0 : 0.0));
  float bez = length(vec2(er - R, e.z - 0.006) * vec2(1.0, 0.8)) - 0.0090;
  put(r, bez, D_BRASS, u);
  vec3 h = e - vec3(look * 0.021, 0.006);
  put(r, sdEllipsoid(h, vec3(0.0245, 0.0245, 0.0085)), D_DIAL + 0.5, e);
  vec2 tip = normalize(look + vec2(left ? 0.25 : -0.10, 0.02)) * (R - 0.012);
  put(r, sdCone(e, vec3(look * 0.021, 0.009), vec3(tip, 0.010), 0.0050, 0.0014), D_DIAL + 0.5, e);
  if (gShadow < 0.5) {
    float dome = abs(length(e + vec3(0, 0, 0.076)) - 0.100) - 0.0008;
    put(r, max(dome, max(er - R + 0.004, 0.004 - e.z)), 11.0, e);
  }

  // a horn to talk with
  vec3 m = rotX(u - vec3(0.004, -0.066, 0.0), -0.28);
  float hr = length(m.xy);
  float horn = sdBezier(vec3(hr, m.z, 0), vec3(0.0105, -0.01, 0), vec3(0.0125, 0.050, 0), vec3(0.0430, 0.058, 0), 0.0026, 0.0026);
  put(r, horn, D_BRASS, m);
  put(r, sdTorus((m - vec3(0, 0, 0.058)).xzy, 0.0435, 0.0042), D_BRASS, m);
  put(r, sdRoundCylinder((m - vec3(0, 0, 0.004)).xzy, 0.024, 0.006, 0.003), D_BRASS, m);
  put(r, max(hr - 0.0105, abs(m.z - 0.004) - 0.004), D_VALVE, m);

  // the slot the words come out of
  vec3 t = q - vec3(-0.156, -0.083, 0.030);
  put(r, max(sdRoundBox(t, vec3(0.006, 0.054, 0.016), 0.003), -sdBox(t, vec3(0.02, 0.042, 0.0035))), D_BRASS, t);

  // the key in its side
  vec3 k = p - vec3(0.158, 0.175, -0.012);
  put(r, sdCapsule(k, vec3(-0.02, 0, 0), vec3(0.050, 0, 0), 0.0072), D_BRASS, k);
  put(r, sdRoundCylinder(k.yxz, 0.016, 0.006, 0.002), D_BRASS, k);
  k = rotX(k - vec3(0.072, 0, 0), 0.45);
  float bow = length(vec2(length(vec2(k.x * 0.9, abs(k.y) - 0.030)) - 0.0245, k.z)) - 0.0068;
  put(r, smin(bow, sdSphere(k + vec3(0.012, 0, 0), 0.010), 0.008), D_BRASS, k);

  // the valve on its head: what it is thinking with
  vec3 v = rotZ(p - vec3(-0.036, 0.322, -0.045), 0.07);
  put(r, sdRoundCylinder(v - vec3(0, 0.010, 0), 0.033, 0.013, 0.005), D_VALVE, v);
  put(r, sdTorus(v - vec3(0, 0.024, 0), 0.027, 0.0040), D_BRASS, v);
  float g = sdCapsule(v, vec3(0, 0.030, 0), vec3(0, 0.094, 0), 0.0265);
  if (g < r.x) {
    put(r, sdCapsule(v, vec3(-0.008, 0.020, 0), vec3(-0.008, 0.088, 0), 0.0016), D_BRASS + 0.5, v);
    put(r, sdCapsule(v, vec3(0.008, 0.020, 0), vec3(0.008, 0.088, 0), 0.0016), D_BRASS + 0.5, v);
    put(r, sdCapsule(v, vec3(-0.010, 0.090, 0), vec3(0.010, 0.090, 0), 0.0050), D_BRASS + 0.5, v);
    if (gShadow < 0.5) {
      put(r, coil(v - vec3(0, 0.040, 0), 0.0062, 0.040, 5.0, 0.0024), D_VALVE + 0.5, v);
      g = min(g, sdCone(v, vec3(0, 0.115, 0), vec3(0, 0.131, 0), 0.008, 0.002));
      put(r, abs(g) - 0.0010, 11.0, v);
    }
  }
  return r;
}

// ---- books --------------------------------------------------------------------

// One book lying on its back cover, spine towards +z. h is half its width, thickness, depth.
vec2 book(vec3 p, vec2 r, vec3 h, float tint) {
  p.y -= h.y;
  float b = sdBox(p, h + 0.01);
  if (b > r.x) return r;
  if (b > 0.15) return vec2(b, D_BOOK);
  // the spine is rounded, and has ribs
  vec3 q = p;
  q.z -= 0.55 * h.y * max(1.0 - sq(p.y / h.y), 0.0) * smoothstep(0.0, h.z, p.z);
  float rib = smoothstep(0.010, 0.0, abs(abs(p.x) - h.x * 0.62)) * step(h.z * 0.8, p.z);
  float d = sdRoundBox(q, h, 0.007) - 0.0025 * rib;
  d = max(d, -sdBox(q + vec3(0, 0, 0.024), vec3(h.x + 0.05, h.y - 0.0105, h.z)));
  put(r, d * 0.9, D_BOOK + tint, vec3(q.xy, q.z - h.z));
  put(r, sdBox(q + vec3(0, 0, 0.004), h - vec3(0.014, 0.009, 0.012)) , D_PAPER + 0.5, p);
  return r;
}

const float BOOKS_H = 0.176;
vec2 books(vec3 p, vec2 r) {
  r = book(rotY(p, 0.10), r, vec3(0.275, 0.040, 0.195), 0.0);
  r = book(rotY(p - vec3(0.015, 0.080, 0.0), -0.13), r, vec3(0.245, 0.026, 0.175), 0.25);
  return book(rotY(p - vec3(-0.010, 0.132, 0.01), 0.05), r, vec3(0.215, 0.022, 0.160), 0.5);
}

// ---- what the small model says ----------------------------------------------------

const float TAPE_W = 0.047;     // half its width

// The tape comes out of the slot at the origin, `lift` above the desk, sinks to it and
// wanders off along -x on its edge, about 1.1 long, ending in a curl.
const int NBEND = 7;
const vec2 BEND[15] = vec2[15](vec2(0, 0), vec2(-0.090, 0.0), vec2(-0.150, 0.070), vec2(-0.205, 0.134), vec2(-0.300, 0.120),
  vec2(-0.400, 0.105), vec2(-0.470, 0.175), vec2(-0.545, 0.250), vec2(-0.650, 0.205), vec2(-0.745, 0.164), vec2(-0.790, 0.080),
  vec2(-0.822, 0.020), vec2(-0.765, 0.006), vec2(-0.712, -0.007), vec2(-0.725, 0.045));

vec2 tape(vec3 p, vec2 r, float lift) {
  float b = sdBox(p - vec3(-0.41, -lift * 0.5, 0.12), vec3(0.43, 0.05 + lift * 0.5, 0.15));
  if (b > r.x) return r;
  if (b > 0.12) return vec2(b, D_TAPE);
  float best = 1e3, s = 0.0, at = 0.0, side = 1.0;
  for (int i = ZERO; i < NBEND; i++) {
    vec2 A = BEND[i * 2], B = BEND[i * 2 + 1], C = BEND[i * 2 + 2];
    float d = sdBezier(vec3(p.x, p.z, 0), vec3(A, 0), vec3(B, 0), vec3(C, 0), 0.0, 0.0);
    float len = 0.5 * (length(B - A) + length(C - B) + length(C - A));
    if (d < best) {
      best = d; at = s + gH * len;
      vec2 t = mix(B - A, C - B, gH);
      side = sign(t.y * gOff.x - t.x * gOff.y);
    }
    s += len;
  }
  float y = p.y + lift - mix(TAPE_W, lift, smoothstep(0.32, 0.0, at));
  y += 0.004 * sin(at * 9.0);
  float d = max(best - 0.0012, (abs(y) - TAPE_W) * 0.9);
  put(r, d * 0.85, D_TAPE, vec3(-at, y, side));
  return r;
}

// The end of it, lying on a table and falling over the edge, which runs along x at the origin.
vec2 tapeEnd(vec3 p, vec2 r, float len) {
  float b = sdBox(p - vec3(0, -len * 0.5, -0.12), vec3(0.09, len * 0.5 + 0.03, 0.26));
  if (b > r.x) return r;
  if (b > 0.12) return vec2(b, D_TAPE);
  p.x -= 0.022 * sin(p.y * 5.0 + 0.5) + 0.10 * p.z * step(p.z, 0.0);
  vec3 q = vec3(p.z, p.y, 0);
  float s1 = 0.33, s2 = 0.075, s3 = len - 0.16;
  float d = sdBezier(q, vec3(-0.36, 0.004, 0), vec3(-0.18, 0.010, 0), vec3(-0.035, 0.005, 0), 0.0012, 0.0012), at = gH * s1;
  vec3 o = gOff;
  float e = sdBezier(q, vec3(-0.035, 0.005, 0), vec3(0.016, 0.008, 0), vec3(0.018, -0.040, 0), 0.0012, 0.0012);
  if (e < d) { d = e; at = s1 + gH * s2; o = gOff; }
  e = sdBezier(q, vec3(0.018, -0.040, 0), vec3(0.040, -0.5 * len, 0), vec3(0.030, 0.10 - len, 0), 0.0012, 0.0012);
  if (e < d) { d = e; at = s1 + s2 + gH * s3; o = gOff; }
  e = sdBezier(q, vec3(0.030, 0.10 - len, 0), vec3(0.018, -len, 0), vec3(0.070, -len, 0), 0.0012, 0.0012);
  if (e < d) { d = e; at = s1 + s2 + s3 + gH * 0.12; o = gOff; }
  e = sdBezier(q, vec3(0.070, -len, 0), vec3(0.118, -len, 0), vec3(0.100, 0.055 - len, 0), 0.0012, 0.0012);
  if (e < d) { d = e; at = s1 + s2 + s3 + 0.12 + gH * 0.09; o = gOff; }
  d = max(d, (abs(p.x) - TAPE_W) * 0.9);
  put(r, d * 0.85, D_TAPE, vec3(at, p.x, o.x + o.y));
  return r;
}

// ---- small things ---------------------------------------------------------------

vec2 mug(vec3 p, vec2 r) {
  float b = length(p - vec3(0.02, 0.105, 0)) - 0.19;
  if (b > r.x) return r;
  if (b > 0.15) return vec2(b, D_MUG);
  float R = length(p.xz), y = p.y / 0.21, a = atan(p.z, p.x);
  float prof = 0.092 + 0.006 * y - 0.010 * smoothstep(0.10, 0.0, y) + 0.0025 * sin(a * 2.0 + 1.0);
  float d = max(abs(R - prof) - 0.0045, abs(p.y - 0.107) - 0.103);
  d = min(d, max(R - prof, abs(p.y - 0.012) - 0.008));
  d = min(d, length(vec2(R - prof - 0.002, p.y - 0.211)) - 0.0075);
  vec3 h = p - vec3(0.118, 0.112, 0);
  float ear = length(vec2(length(h.xy * vec2(0.95, 0.80)) - 0.046, h.z * 0.75)) - 0.0095;
  d = smin(d, max(ear, prof - R), 0.012);
  put(r, d * 0.9, D_MUG, p);
  put(r, max(R - prof, abs(p.y - 0.165) - 0.002), D_MUG + 0.5, p);
  return r;
}

vec2 pencils(vec3 p, vec2 r) {
  float b = sdCapsule(p, vec3(0, 0.08, 0), vec3(0.0, 0.40, 0), 0.115);
  if (b > r.x) return r;
  if (b > 0.15) return vec2(b, D_BRASS + 0.5);
  // the thimble, upside down
  float R = length(p.xz), prof = mix(0.056, 0.077, p.y / 0.165), a = atan(p.z, p.x);
  float d = abs(R - prof) - 0.0045;
  if (d < 0.02 && p.y < 0.118) {
    vec2 c = vec2(a * 0.066 / 0.0148, p.y / 0.0130);
    c.x += 0.5 * mod(floor(c.y), 2.0);
    d += 0.0026 * smoothstep(0.42, 0.05, length(fract(c) - 0.5));
  }
  d = max(d, abs(p.y - 0.083) - 0.082);
  d = min(d, max(R - prof, abs(p.y - 0.006) - 0.005));
  d = min(d, length(vec2(R - 0.079, p.y - 0.163)) - 0.0075);
  put(r, d * 0.85, D_BRASS + 0.5, p);
  for (int i = ZERO; i < 4; i++) {
    float t = float(i), len = 0.36 - 0.050 * t + 0.03 * sin(t * 2.7);
    vec3 q = p - vec3(0.026 * cos(t * 1.7 + 0.4), 0.016, 0.026 * sin(t * 1.7 + 0.4));
    q = rotX(rotZ(q, 0.13 * cos(t * 1.7 + 0.4)), -0.13 * sin(t * 1.7 + 0.4));
    q = rotY(q, t);
    vec2 h = abs(q.xz);
    float hex = max(h.x * 0.866 + h.y * 0.5, h.y) - 0.0125;
    float tip = (length(q.xz) - (len + 0.045 - q.y) * 0.30) * 0.95;
    put(r, max(max(hex, tip), -q.y), D_PENCIL + t * 0.25, vec3(q.x, q.y - len, q.z));
  }
  return r;
}

// A sheet that has been rolled once and remembers it
vec2 paper(vec3 p, vec2 r) {
  p.y -= 0.003 + 0.018 * smoothstep(0.10, 0.24, length(p.xz - vec2(-0.05, -0.02))) * sat(0.5 + p.x * 2.2);
  float d = sdBox(p, vec3(0.21, 0.0012, 0.15)) * 0.8;
  put(r, d, D_PAPER, p);
  return r;
}

vec2 card(vec3 p, vec2 r) {
  vec3 q = rotX(p, 0.24) - vec3(0, 0.085, 0);
  q.z += 0.10 * q.x * q.x;
  put(r, sdRoundBox(q, vec3(0.120, 0.085, 0.0032), 0.003) * 0.9, D_PAPER + 0.25, q);
  return r;
}

// Noise with flat facets and sharp folds between them, which is what paper does
float folds(vec3 p) {
  vec3 i = floor(p), f = p - i, g = step(f.yzx, f.xyz), l = 1.0 - g;
  float hi = max(f.x, max(f.y, f.z)), lo = min(f.x, min(f.y, f.z)), mid = f.x + f.y + f.z - hi - lo;
  return (1.0 - hi) * cellRnd(i).x + (hi - mid) * cellRnd(i + min(g, l.zxy)).x
       + (mid - lo) * cellRnd(i + max(g, l.zxy)).x + lo * cellRnd(i + 1.0).x;
}

vec2 crumple(vec3 p, vec2 r, float seed) {
  p.y -= 0.068;
  float d = length(p * vec3(1.0, 1.10, 0.92)) - 0.105;
  if (d > r.x) return r;
  if (d < 0.06) {
    vec3 q = ROT3 * p * 15.0 + seed * 7.3;
    d += 0.022 + (folds(q) - 0.5) * 0.062 + (folds(ROT3 * q * 2.3) - 0.5) * 0.024;
    d *= 0.62;
  }
  put(r, d, D_PAPER + 0.75, p);
  return r;
}

// ---- the chair, with his coat over it -----------------------------------------------

vec2 chair(vec3 p, vec2 r) {
  float b = sdBox(p - vec3(0, 0.80, -0.12), vec3(0.50, 0.82, 0.44));
  if (b > r.x) return r;
  if (b > 0.2) return vec2(b, D_WOOD);
  vec3 m = vec3(abs(p.x), p.yz);
  if (p.y < 1.0 || p.z < -0.1) {
    float d = sdBezier(m, vec3(0.285, 0.0, 0.05), vec3(0.275, 0.60, -0.06), vec3(0.262, 1.49, 0.06), 0.027, 0.020);
    d = min(d, sdCone(m, vec3(0.265, 0.0, -0.50), vec3(0.250, 0.64, -0.46), 0.020, 0.029));
    d = min(d, sdCapsule(m, vec3(0.262, 0.30, -0.48), vec3(0.280, 0.30, 0.01), 0.013));
    d = min(d, sdCapsule(p, vec3(-0.27, 0.42, 0.0), vec3(0.27, 0.42, 0.0), 0.013));
    vec3 q = p - vec3(0, 0.655, -0.24);
    d = min(d, sdRoundBox(q, vec3(0.31 - 0.10 * q.z, 0.024, 0.27), 0.014) + 0.012 * exp(-dot(q.xz, q.xz) * 14.0) * step(0.0, q.y));
    put(r, d * 0.9, D_WOOD + 0.75, p.yxz);
  }

  // The back of the coat. The posts push up its shoulders; below them it falls in folds.
  float drop = sat((1.46 - p.y) / 0.92);
  float w = 0.300 - 0.026 * smoothstep(0.0, 0.45, drop) + 0.092 * smoothstep(0.35, 1.0, drop), u = p.x / w;
  float wave = sin(u * 7.6 + 0.9 * sin(p.y * 3.1) + 0.5), fold = drop * (0.026 * wave + 0.010 * sin(u * 16.0 + 2.0));
  fold -= 0.007 * smoothstep(0.009, 0.0, abs(p.x)) + 0.024 * smoothstep(0.016, 0.0, abs(p.x - 0.012)) * smoothstep(0.93, 0.86, p.y);
  float top = 1.520 - 0.62 * p.x * p.x + 0.013 * exp(-sq((m.x - 0.262) / 0.035)), hem = 0.560 + 0.016 * wave;
  float d = smax(smax(m.x - w, abs(p.z - 0.075) - 0.036 - 0.022 * drop - fold, 0.055), smax(p.y - top, hem - p.y, 0.030), 0.050);
  // empty sleeves, flattened by nobody being in them
  vec3 e = vec3(m.x, p.y, 0.09 + (p.z - 0.09) * 1.35);
  float lean = p.x > 0.0 ? 0.0 : 0.022;
  vec3 S = vec3(0.288, 1.402, 0.075), E = vec3(0.384 - lean, 1.115, 0.10), W = vec3(0.372 - lean, 0.795, 0.13);
  float crease = 0.0045 * sin(p.y * 88.0 + 20.0 * p.x + 5.0 * noise(p * 7.0)) * smoothstep(0.16, 0.02, abs(p.y - 1.13));
  float sl = smin(sdCone(e, S, E, 0.080, 0.074), sdCone(e, E, W, 0.074, 0.070), 0.05) + crease;
  sl = smax(sl, 0.800 - p.y, 0.010);
  sl = min(sl, max(abs(sdCone(e, E, W, 0.080, 0.078)) - 0.006, abs(p.y - 0.838) - 0.034));     // turned-back cuff
  sl = max(sl, -sdCone(e, vec3(E.x, 0.95, 0.115), vec3(W.x, 0.70, 0.14), 0.048, 0.060));
  d = smin(d, sl * 0.8, 0.012);
  put(r, d * 0.72, D_COAT, p);
  // collar, half a belt, two buttons
  vec3 c = p - vec3(0.006, 1.508, 0.112);
  c.y += 1.5 * c.x * c.x + 0.10 * c.x; c.z += 3.4 * c.x * c.x + 0.45 * c.y;
  put(r, sdRoundBox(c, vec3(0.172 - 0.35 * c.y, 0.050, 0.017), 0.015) * 0.62, D_COAT + 0.75, p);
  vec3 k = p - vec3(0.0, 1.035, 0.118 + fold);
  put(r, sdRoundBox(k, vec3(0.140, 0.028, 0.016), 0.006) * 0.7, D_COAT + 0.25, p);
  k.x = abs(k.x) - 0.112;
  put(r, sdRoundCylinder((k - vec3(0, 0, 0.020)).xzy, 0.021, 0.006, 0.003) * 0.7, D_COAT + 0.5, k);
  return r;
}

// ---- a camera for portraits -----------------------------------------------------------

vec2 tripod(vec3 p, vec2 r) {
  float b = min(sdBox(p - vec3(0, 1.17, 0.02), vec3(0.24, 0.20, 0.26)), sdCone(p, vec3(0, 0.02, 0), vec3(0, 1.0, 0), 0.50, 0.10));
  if (b > r.x) return r;
  if (b > 0.2) return vec2(b, D_WOOD);
  // legs: two in front, one behind
  if (p.y < 1.02) {
    float a = floor(atan(p.x, p.z) / (TAU / 3.0)) * TAU / 3.0 + PI / 3.0;
    vec3 q = vec3(dot(p.xz, vec2(sin(a), cos(a))), p.y, dot(p.xz, vec2(cos(a), -sin(a))));      // x: out along the leg
    vec3 A = vec3(0.045, 0.965, 0), M = vec3(0.235, 0.47, 0), F = vec3(0.415, 0.012, 0);
    float d = sdCapsule(vec3(q.xy, abs(q.z) - 0.020), A, M, 0.0115);
    d = min(d, sdCone(q, mix(A, M, 0.55), F, 0.0135, 0.0095));
    put(r, d, D_WOOD + 0.75, q.yxz);
    vec3 l = along(q, M, F);
    d = sdRoundBox(l, vec3(0.019, 0.022, 0.036), 0.004);
    d = min(d, sdRoundCylinder((l - vec3(0.024, 0, 0)).yxz, 0.013, 0.009, 0.003));
    d = min(d, sdCone(q, mix(M, F, 0.90), F, 0.0125, 0.0040));
    d = min(d, sdRoundBox(q - vec3(0.045, 0.958, 0), vec3(0.018, 0.026, 0.034), 0.006));
    put(r, d, D_BRASS, q);
  }
  put(r, sdRoundCylinder(p - vec3(0, 0.985, 0), 0.075, 0.014, 0.004), D_BRASS, p);
  // bed, back and front
  vec3 q = p - vec3(0, 1.185, 0);
  put(r, sdRoundBox(q + vec3(0, 0.172, -0.015), vec3(0.092, 0.012, 0.185), 0.004), D_WOOD + 0.25, q.zyx);
  put(r, sdRoundBox(q - vec3(0, 0.0, -0.130), vec3(0.158, 0.160, 0.062), 0.008), D_WOOD + 0.25, q);
  put(r, sdRoundBox(q - vec3(0, -0.028, 0.132), vec3(0.108, 0.132, 0.014), 0.006), D_WOOD + 0.25, q.yxz);
  put(r, sdRoundBox(vec3(abs(q.x) - 0.112, q.y + 0.075, q.z - 0.132), vec3(0.007, 0.092, 0.011), 0.003), D_BRASS, q);
  vec3 c = vec3(abs(q.xy) - vec2(0.146, 0.148), abs(q.z + 0.130) - 0.052);
  put(r, max(sdRoundBox(c, vec3(0.0145), 0.004), -sdSphere(c + 0.013, 0.021)), D_BRASS, q);
  // bellows
  float t = sat((q.z + 0.075) / 0.200), saw = abs(fract(t * 9.0) - 0.5) * 2.0;
  vec2 h = mix(vec2(0.132, 0.134), vec2(0.082, 0.086), t) - 0.017 * saw;
  put(r, max(sdBox2(vec2(q.x, q.y + 0.028 * t), h) - 0.004, abs(q.z - 0.025) - 0.102) * 0.62, D_LEATHER, vec3(q.xy, t));
  // lens
  vec3 e = q - vec3(0, -0.030, 0.146);
  float R = length(e.xy);
  float d = max(R - 0.056 - 0.004 * step(0.030, e.z), abs(e.z - 0.045) - 0.045);
  d = min(d, length(vec2(R - 0.059, e.z - 0.088)) - 0.0065);
  d = min(d, sdRoundCylinder((e - vec3(0, 0, 0.004)).xzy, 0.074, 0.006, 0.003));
  d = max(d, -max(R - 0.050, 0.070 - e.z));
  put(r, d, D_BRASS, q);
  put(r, max(length(e - vec3(0, 0, 0.012)) - 0.074, R - 0.051), D_LENS, e);
  // a rubber bulb on a tube, for the photographer who is also in the picture
  d = sdBezier(q, vec3(0.055, -0.050, 0.160), vec3(0.230, -0.080, 0.200), vec3(0.205, -0.340, 0.100), 0.0060, 0.0060);
  d = min(d, sdEllipsoid(q - vec3(0.205, -0.385, 0.100), vec3(0.030, 0.044, 0.030)));
  put(r, d, D_LEATHER + 0.5, q);
  return r;
}

// ---- their surfaces -------------------------------------------------------------

float deskFuzz(float id) {
  if (id == D_FLEX || id == D_KNOB + 0.5 || id == D_KNOB + 0.75) return 0.003;
  if (id == D_COAT || id == D_COAT + 0.25) return 0.007;
  if (id == D_COAT + 0.75) return 0.004;
  return 0.0;
}

// Sawn wood with its grain along x. x: 0 in the dark lines, 1 between them; y: fibres
vec2 grain(vec3 p, float seed) {
  p += vec3(3.1, 7.7, 5.3) * seed;
  float wander = fbm(vec3(p.x * 0.9, p.y * 1.4, p.z * 1.4), 3);
  float ring = length(vec2(p.y + 0.25, p.z * 0.9 + (wander - 0.5) * 0.7)) * 24.0 + noise(p * vec3(2.2, 13.0, 13.0)) * 1.1;
  float s = fract(ring);
  float fibre = 0.6 * noise(p * vec3(7.0, 170.0, 170.0)) + 0.4 * noise(p * vec3(15.0, 390.0, 390.0));
  return vec2(smoothstep(0.0, 0.55, s) * smoothstep(1.0, 0.86, s), fibre);
}

Mat wooden(vec3 p, inout vec3 n, float seed, vec3 dark, vec3 pale, float rough) {
  vec2 g = grain(p, seed);
  vec3 c = mix(dark, pale, sat(g.x * 0.72 + g.y * 0.42 - 0.06));
  c *= 0.82 + 0.36 * fbm(p * 2.6 + seed, 2);
  Mat m = newMat(c);
  m.rough = rough + 0.16 * (1.0 - g.y); m.spec = 0.035;
  vec3 q = p * vec3(9.0, 150.0, 150.0) + seed;
  n = normalize(n + (vec3(0.5, noise(q), noise(q + 9.0)) - 0.5) * 0.30 + vec3(0, 0, 0.10 * (g.x - 0.6)));
  return m;
}

Mat enamel(vec3 p, inout vec3 n, vec3 c, float wear) {
  // chips go down through a dark ground coat to the iron, and the iron rusts
  float chip = 0.62 * fbm(p * 21.0 + 4.0, 3) + 0.38 * noise(p * 95.0) + wear;
  float bare = smoothstep(0.700, 0.712, chip), rim = smoothstep(0.672, 0.700, chip) - bare;
  c *= 0.84 + 0.26 * fbm(p * 6.0, 3);
  c = mix(c, c * 0.35, sat(rim));
  c = mix(c, mix(rgb(40.0, 36.0, 42.0), rgb(116.0, 66.0, 42.0), smoothstep(0.35, 0.75, noise(p * 60.0))), bare);
  Mat m = newMat(c);
  m.rough = mix(0.24 + 0.16 * fbm(p * 9.0 + 2.0, 2), 0.75, bare); m.spec = 0.05;
  n = normalize(n + (vec3(noise(p * 26.0), noise(p * 26.0 + 7.0), noise(p * 26.0 + 13.0)) - 0.5) * 0.10);
  return m;
}

Mat metal(vec3 p, inout vec3 n, vec3 bright, vec3 dull) {
  float wear = fbm(p * 30.0, 3), pits = noise(p * 170.0);
  Mat m = newMat(mix(bright, dull, smoothstep(0.38, 0.72, wear)));
  m.metal = 1.0 - 0.4 * smoothstep(0.55, 0.8, wear);
  m.rough = 0.26 + 0.28 * wear + 0.08 * pits;
  n = normalize(n + (vec3(pits, noise(p * 170.0 + 7.0), noise(p * 170.0 + 13.0)) - 0.5) * 0.16);
  return m;
}

Mat paperish(vec3 c) { Mat m = newMat(c); m.spec = 0.0; m.trans = 0.30; m.thick = 0.006; return m; }

Mat deskMat(vec3 p, inout vec3 n, float id) {
  vec3 q = gOn;
  if (id == D_WOOD) {
    float board = floor(q.z / 0.31);
    Mat m = wooden(vec3(q.x, q.y * 0.6, q.z), n, board + 5.0, rgb(82.0, 48.0, 32.0), rgb(186.0, 128.0, 78.0), 0.58);
    m.spec = 0.020;
    float gap = abs(fract(q.z / 0.31 + 0.5) - 0.5) * 0.31;
    m.alb *= mix(0.45, 1.0, smoothstep(0.004, 0.022, gap));
    // tea, ink, years
    float w = noise(q * 26.0);
    float ring = min(abs(length(q.xz - vec2(0.35, 0.22)) - 0.098), abs(length(q.xz - vec2(0.44, 0.16)) - 0.099));
    m.alb *= 1.0 - 0.42 * smoothstep(0.009, 0.003, ring) * smoothstep(0.25, 0.6, w);
    m.alb = mix(m.alb, rgb(28.0, 30.0, 58.0), smoothstep(0.040, 0.034, length(q.xz - vec2(0.80, 0.42)) + (w - 0.5) * 0.03) * 0.8);
    m.alb = mix(m.alb, rgb(190.0, 146.0, 100.0), 0.35 * smoothstep(0.56, 0.62, q.z) * smoothstep(0.3, 0.7, noise(q * 5.0)));
    return m;
  }
  if (id == D_WOOD + 0.25) return wooden(q, n, floor(q.x / 1.5 + 0.5) + 11.0, rgb(82.0, 48.0, 34.0), rgb(158.0, 104.0, 66.0), 0.46);
  if (id == D_WOOD + 0.5) return wooden(q, n, 2.0, rgb(44.0, 30.0, 30.0), rgb(96.0, 64.0, 48.0), 0.55);
  if (id == D_WOOD + 0.75) return wooden(q, n, 7.0, rgb(104.0, 70.0, 48.0), rgb(196.0, 152.0, 104.0), 0.5);
  if (id == D_KNOB) {
    float swirl = fbm(q * vec3(18.0, 40.0, 18.0) + 3.0, 3);
    Mat m = newMat(mix(rgb(206.0, 170.0, 112.0), rgb(112.0, 66.0, 40.0), smoothstep(0.35, 0.65, swirl)));
    m.rough = 0.22; m.spec = 0.06;
    return m;
  }
  if (id == D_KNOB + 0.25) { Mat m = newMat(mix(rgb(178.0, 44.0, 44.0), rgb(226.0, 96.0, 66.0), smoothstep(0.4, 0.6, noise(q * 30.0)))); m.rough = 0.10; m.spec = 0.07; return m; }
  if (id == D_KNOB + 0.5) {
    float k = floor(q.y + 0.5);
    vec3 c = k < 0.5 ? rgb(180.0, 76.0, 52.0) : (k < 1.5 ? rgb(226.0, 176.0, 82.0) : (k < 2.5 ? rgb(60.0, 118.0, 116.0) : (k < 3.5 ? rgb(216.0, 196.0, 164.0) : rgb(120.0, 132.0, 70.0))));
    Mat m = newMat(c * (0.75 + 0.4 * noise(vec3(q.x * 20.0, q.y * 300.0, q.z * 20.0)))); m.spec = 0.0; return m;
  }
  if (id == D_KNOB + 0.75) { Mat m = newMat(rgb(214.0, 190.0, 146.0) * (0.7 + 0.4 * noise(q * 160.0))); m.spec = 0.0; return m; }
  if (id == D_LABEL) {
    // yellow paper, one brass star, and sandpaper on the sides
    vec3 c = mix(rgb(222.0, 172.0, 76.0), rgb(170.0, 60.0, 44.0), step(0.0, abs(sdBox2(q.xz, vec2(0.098, 0.056))) * -1.0 + 0.003));
    c = mix(c, rgb(170.0, 60.0, 44.0), step(sdStar5(q.xz, 0.040, 0.45), 0.0));
    if (abs(q.z) > 0.0715) c = rgb(70.0, 44.0, 46.0) * (0.6 + 0.8 * noise(q * 300.0));
    return newMat(c * (0.8 + 0.3 * fbm(q * 30.0, 2)));
  }
  if (id == D_ENAMEL) return enamel(q, n, rgb(60.0, 160.0, 150.0), 0.13 * smoothstep(0.335, 0.385, length(q)) + 0.05 * smoothstep(0.24, 0.34, length(q)));
  if (id == D_ENAMEL + 0.5) {
    Mat m = enamel(q, n, rgb(244.0, 232.0, 206.0), 0.12 * smoothstep(0.345, 0.390, length(q)) - 0.02);
    float near = length(q + vec3(0, LAMP_BULB, 0));
    m.emi = vec3(1.0, 0.54, 0.20) * 0.050 / (near * near + 0.022) * step(0.3, m.alb.r);
    return m;
  }
  if (id == D_BULB) {
    Mat m = newMat(vec3(0));
    float core = smoothstep(LAMP_GLASS * 1.1, 0.0, abs(q.y + LAMP_BULB) + length(q.xz) * 0.4);
    m.emi = mix(vec3(1.0, 0.56, 0.24) * 7.0, vec3(1.0, 0.74, 0.46) * 22.0, core);
    m.lamp = 1.0; m.spec = 0.0;
    return m;
  }
  if (id == D_BRASS) return metal(q, n, rgb(230.0, 172.0, 90.0), rgb(112.0, 74.0, 42.0));
  if (id == D_BRASS + 0.5) return metal(q, n, rgb(186.0, 188.0, 196.0), rgb(92.0, 82.0, 82.0));
  if (id == D_FLEX) {
    float t = fract(q.y * 26.0 + atan(q.z, q.x) * 1.2);
    Mat m = newMat(mix(rgb(120.0, 42.0, 40.0), rgb(206.0, 160.0, 92.0), smoothstep(0.42, 0.5, t) * smoothstep(0.92, 0.84, t)));
    m.spec = 0.0;
    return m;
  }
  if (id == D_CASE || id == D_CASE + 0.5) {
    bool lid = id > D_CASE + 0.25;
    Mat m = wooden(q, n, lid ? 21.0 : 17.0, rgb(134.0, 80.0, 46.0), rgb(232.0, 176.0, 110.0), 0.36);
    if (!lid) {
      // finger joints down both edges
      float s = abs(q.x) - 0.124, k = step(0.5, fract(q.y / 0.052 + 0.25));
      float cut = min(abs(s), s > 0.0 ? abs(fract(q.y / 0.026 + 0.5) - 0.5) * 0.026 : 1.0);
      if (s > 0.0 && k > 0.5) m.alb = mix(m.alb, rgb(120.0, 72.0, 44.0) * (0.7 + 0.5 * noise(q * 200.0)), 0.75);
      m.alb *= mix(0.35, 1.0, smoothstep(0.0008, 0.0028, s > 0.0 || k > 0.5 ? cut : 1.0));
      // a gold star, for trying
      float st = q.z > -0.014 ? sdStar5(rot(0.22) * (q.xy - vec2(0.104, -0.074)), 0.0265, 0.46) : 1.0;
      if (st < 0.0) { m.alb = rgb(246.0, 194.0, 84.0) * (0.85 + 0.2 * noise(q * 120.0)); m.metal = 0.5; m.rough = 0.3; m.emi = m.alb * 0.10; }
      else m.alb *= mix(0.55, 1.0, smoothstep(0.0, 0.0030, st));
    }
    return m;
  }
  if (id == 11.0) { Mat m = newMat(vec3(0.96, 0.95, 0.92)); m.glass = 1.0; m.thick = 0.005; return m; }
  if (id == D_DIAL) {
    float a = atan(q.x, q.y), l = length(q.xy) / (q.z > 0.5 ? 0.0615 : 0.0535);
    vec3 c = rgb(246.0, 232.0, 200.0) * (0.90 + 0.12 * noise(q * 60.0));
    // a scale round the upper edge, and a red bit nobody has explained
    float w = abs(a) / 2.2, t = abs(fract(a * 3.4 + 0.5) - 0.5) / 3.4 * l;
    float tick = smoothstep(0.030, 0.018, t) * step(0.70, l) * step(l, 0.84);
    tick = max(tick, smoothstep(0.018, 0.010, abs(l - 0.70)));
    if (w > 1.0) tick = 0.0;
    c = mix(c, a > 1.25 ? rgb(176.0, 52.0, 40.0) : rgb(46.0, 36.0, 34.0), tick * 0.85);
    c *= mix(0.62, 1.0, smoothstep(1.0, 0.86, l));
    Mat m = newMat(c); m.spec = 0.0;
    return m;
  }
  if (id == D_DIAL + 0.5) { Mat m = newMat(rgb(22.0, 18.0, 20.0)); m.rough = 0.18; m.spec = 0.06; return m; }
  if (id == D_VALVE) { Mat m = newMat(rgb(48.0, 30.0, 28.0)); m.rough = 0.3; m.spec = 0.05; return m; }
  if (id == D_VALVE + 0.5) { Mat m = newMat(vec3(0)); m.emi = vec3(1.0, 0.42, 0.12) * 34.0; m.lamp = 1.0; m.spec = 0.0; return m; }
  if (id == D_TAPE) {
    vec3 c = rgb(246.0, 230.0, 194.0) * (0.92 + 0.10 * noise(q * vec3(30.0, 30.0, 1.0)));
    // q: along the tape, across it, which side we are on
    int slot = int(uTape + 0.5);
    const float SIZE = 0.074;
    float w = inkWidth(slot, SIZE) + SIZE * 0.40, x = (fract(q.x / w + 0.5) - 0.5) * w;
    float k = ink(slot, vec2(x, q.y - 0.004), SIZE);
    k *= 0.72 + 0.4 * noise(vec3(q.xy * 190.0, 4.0));
    c = mix(c, rgb(48.0, 36.0, 44.0), sat(k) * (q.z > 0.0 ? 0.92 : 0.14));
    // sprocket holes along one edge
    c *= 1.0 - 0.75 * smoothstep(0.0052, 0.0040, length(vec2((fract(q.x / 0.026) - 0.5) * 0.026, q.y + 0.036)));
    Mat m = paperish(c); m.trans = 0.42;
    return m;
  }
  if (id >= D_PAPER && id < D_PAPER + 0.9) {
    float k = id - D_PAPER;
    vec3 c = rgb(240.0, 226.0, 196.0) * (0.86 + 0.18 * fbm(q * 14.0, 3));
    if (k < 0.1) {
      // two paragraphs that were given up on
      float line = floor(q.z / 0.024), t = fract(q.z / 0.024) - 0.5;
      float word = step(0.30, noise(vec3(q.x * 26.0, line * 7.3, 2.0)));
      float hand = (noise(vec3(q.x * 210.0, line * 3.1, 5.0)) - 0.5) * 0.9;
      float on = step(abs(q.x + 0.01), 0.155 - 0.05 * hash11(line + 3.0)) * step(abs(q.z), 0.115) * step(0.012, abs(q.z - 0.02));
      c = mix(c, rgb(50.0, 50.0, 84.0), 0.75 * smoothstep(0.16, 0.06, abs(t - hand * 0.5)) * word * on);
    } else if (k < 0.3) {
      c = rgb(250.0, 238.0, 208.0) * (0.94 + 0.08 * noise(q * 40.0));
      c = mix(c, rgb(52.0, 38.0, 60.0), 0.95 * ink(INK_CARD, q.xy, 0.098) * step(0.0, q.z));
      c = mix(c, rgb(190.0, 78.0, 56.0), 0.8 * smoothstep(0.0022, 0.0010, abs(sdBox2(q.xy, vec2(0.104, 0.070)))));
    } else if (k < 0.6) {
      c = rgb(226.0, 206.0, 168.0) * (0.62 + 0.45 * noise(vec3(q.x * 8.0, q.y * 520.0, q.z * 8.0)));
    }
    Mat m = paperish(c);
    if (k > 0.4 && k < 0.6) m.trans = 0.0;
    return m;
  }
  if (id >= D_BOOK && id < D_BOOK + 0.9) {
    float k = (id - D_BOOK) * 4.0;
    vec3 c = k < 0.5 ? rgb(46.0, 74.0, 92.0) : (k < 1.5 ? rgb(158.0, 66.0, 48.0) : (k < 2.5 ? rgb(96.0, 104.0, 60.0) : rgb(190.0, 142.0, 66.0)));
    float weave = noise(q * 210.0), rub = smoothstep(0.35, 0.75, fbm(q * 11.0, 3));
    c *= 0.78 + 0.34 * weave;
    c = mix(c, c * 1.5 + 0.02, rub * 0.35);
    Mat m = newMat(c); m.rough = 0.8; m.spec = 0.02;
    if (k < 1.5 && q.z > -0.03) {
      float gold = ink(INK_SPINE + (k < 0.5 ? 0 : 1), q.xy, k < 0.5 ? 0.056 : 0.040);
      float bar = smoothstep(0.0024, 0.0012, abs(abs(q.x) - (k < 0.5 ? 0.222 : 0.196)));
      gold = max(gold, bar * 0.9) * smoothstep(0.05, 0.35, noise(q * 90.0) + 0.12);
      m.alb = mix(m.alb, rgb(232.0, 184.0, 104.0), gold);
      m.metal = 0.6 * gold; m.rough = mix(0.8, 0.35, gold);
    }
    return m;
  }
  if (id == D_MUG) {
    Mat m = enamel(q, n, rgb(212.0, 200.0, 174.0), 0.13 * smoothstep(0.190, 0.215, q.y) + 0.08 * smoothstep(0.03, 0.0, q.y));
    if (m.alb.r > 0.3) m.alb = mix(m.alb, rgb(38.0, 64.0, 108.0), smoothstep(0.196, 0.200, q.y));
    return m;
  }
  if (id == D_MUG + 0.5) { Mat m = newMat(rgb(74.0, 36.0, 20.0)); m.rough = 0.08; m.spec = 0.04; return m; }
  if (id >= D_PENCIL && id < D_PENCIL + 0.9) {
    // q.y is measured from the shoulder of the point
    float k = (id - D_PENCIL) * 4.0;
    vec3 c = k < 0.5 ? rgb(222.0, 164.0, 62.0) : (k < 1.5 ? rgb(176.0, 62.0, 48.0) : (k < 2.5 ? rgb(58.0, 104.0, 112.0) : rgb(214.0, 200.0, 170.0)));
    vec3 lead = k < 0.5 || k > 2.5 ? rgb(44.0, 42.0, 48.0) : c;
    float cut = 0.004 * sin(atan(q.z, q.x) * 6.0);
    Mat m = newMat(q.y > 0.024 ? lead : (q.y > cut ? rgb(220.0, 178.0, 124.0) * (0.8 + 0.3 * noise(q * 90.0)) : c * (0.8 + 0.3 * noise(q * 40.0))));
    m.rough = q.y > cut ? 0.8 : 0.35;
    return m;
  }
  if (id == D_COAT || id == D_COAT + 0.25) {
    // moss tweed with a check in it, and a patch on the elbow
    vec2 w = vec2(q.x * (1.0 - 0.25 * smoothstep(1.2, 0.5, q.y)), q.y);
    float twill = noise(vec3((w.x + w.y) * 260.0, (w.y - w.x) * 110.0, 3.0));
    vec3 c = mix(rgb(62.0, 66.0, 50.0), rgb(128.0, 124.0, 82.0), twill);
    c = mix(c, rgb(166.0, 146.0, 96.0), smoothstep(0.80, 0.95, noise(q * 170.0 + 5.0)) * 0.6);
    vec2 g = abs(fract(w / 0.078 + 0.5) - 0.5) * 0.078;
    c = mix(c, rgb(196.0, 142.0, 62.0), smoothstep(0.0042, 0.0022, g.x) * 0.60);
    c = mix(c, rgb(156.0, 66.0, 48.0), smoothstep(0.0042, 0.0022, g.y) * 0.60);
    vec2 e = vec2(abs(q.x) - (q.x > 0.0 ? 0.392 : 0.370), q.y - 1.105);
    float patch_ = length(e * vec2(1.15, 0.8)) - 0.058;
    c = mix(c, rgb(122.0, 76.0, 48.0) * (0.75 + 0.35 * noise(q * 90.0)), smoothstep(0.003, 0.0, patch_));
    c = mix(c, rgb(216.0, 184.0, 130.0), smoothstep(0.0035, 0.002, abs(patch_ + 0.010)) * step(0.5, fract(atan(e.y, e.x) * 4.5)));
    // seams
    float seam = min(id < D_COAT + 0.1 ? abs(q.x) : 1.0, abs(length(vec2(abs(q.x) - 0.400, q.y - 1.350)) - 0.128) + step(abs(q.x), 0.24) + step(q.y, 1.23));
    c *= mix(0.55, 1.0, smoothstep(0.0015, 0.006, seam));
    Mat m = newMat(c);
    m.spec = 0.0;
    return m;
  }
  if (id == D_COAT + 0.75) {
    // corduroy, rubbed thin where it folds
    float rib = abs(fract(q.x / 0.0085) - 0.5) * 2.0;
    Mat m = newMat(mix(rgb(70.0, 42.0, 34.0), rgb(154.0, 98.0, 62.0), rib * (0.55 + 0.45 * noise(q * 24.0))));
    m.spec = 0.0;
    return m;
  }
  if (id == D_COAT + 0.5) { Mat m = newMat(rgb(92.0, 58.0, 40.0)); m.rough = 0.25; m.spec = 0.05; return m; }
  if (id == D_LEATHER || id == D_LEATHER + 0.5) {
    Mat m = newMat(id > D_LEATHER + 0.25 ? rgb(120.0, 46.0, 38.0) : mix(rgb(58.0, 26.0, 30.0), rgb(112.0, 54.0, 46.0), smoothstep(0.62, 0.95, abs(fract(q.z * 9.0) - 0.5) * 2.0)) * (0.75 + 0.4 * noise(q * 50.0)));
    n = normalize(n + (vec3(noise(q * 190.0), noise(q * 190.0 + 9.0), noise(q * 190.0 + 17.0)) - 0.5) * 0.25);
    m.rough = 0.45; m.spec = 0.045;
    return m;
  }
  if (id == D_LENS) { Mat m = newMat(rgb(16.0, 20.0, 34.0)); m.rough = 0.04; m.spec = 0.08; return m; }
  return newMat(vec3(0.5));
}
