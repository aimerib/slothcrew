#version 300 es
precision highp float;
precision highp int;
precision highp sampler2D;

uniform vec2 uRes;       // size of this render target
uniform vec2 uFull;      // size of the full frame when rendering a crop
uniform vec2 uCrop;      // where the crop starts
uniform int uFrame;      // animation frame; also stirs the wool, like fingers do
uniform int uSpp;
uniform int uSampleBase;
int uSample;

struct Mat {
  vec3 alb;     // colour
  vec3 emi;     // glow
  float rough;  // 0 mirror, 1 chalk
  float spec;   // how much coat
  float metal;
  float trans;  // share of light let through (paper, leaves)
  float thick;  // how far to step to get out the other side
  float glass;
  float lamp;   // 1 for flames that are also lights
};

struct Light {
  vec3 pos;
  float rad;
  vec3 col;     // radiant intensity
  vec3 dir;     // for spots
  float cone;   // cosine of the outer angle, -1 for a bare bulb, -2 for one the smoke ignores
};

struct Cam {
  vec3 ro;
  vec3 ta;
  float fov;      // vertical, degrees
  float aperture; // lens radius
  float focus;    // distance to the sharp plane
  float roll;
  vec2 shift;     // slide the frame without turning the camera
};

vec3 gLook;           // where this pixel points before the lens blurs it; handy in sky()
float gShadow = 0.0;  // 1 while testing whether a lamp is hidden

// Two material ids are reserved for things that do not stop light: lamp glass and
// flames. map() should leave them out while gShadow is 1.
#define GHOST(id) ((id) == 11.0 || (id) == 12.0)

// Poses are worked out once per frame rather than once per pixel: sceneInit()
// runs in a short rehearsal and leaves its marks here for the real shoot.
#ifdef REHEARSAL
vec4 gMark[96];
#define MARK(i) gMark[i]
#define SETMARK(i, v) gMark[i] = v
#else
uniform vec4 uMark[96];
#define MARK(i) uMark[i]
#define SETMARK(i, v)
#endif

// The print shop. A scene orders lettering with comment lines such as
//   //@ print 0 = killa | American Typewriter | bold
// and reads it back with ink(): how much ink there is at p, measured from the
// middle of the line, for letters `size` tall. inkWidth() says how long it runs.
uniform sampler2D uPrint;
uniform vec2 uInk[16];
float ink(int slot, vec2 p, float size) {
  vec2 e = p / size * uInk[slot].x;
  if (abs(e.x) > 506.0 || abs(e.y) > 124.0) return 0.0;
  vec2 c = vec2(float(slot & 1) * 1024.0 + 512.0, float(slot >> 1) * 256.0 + 128.0);
  return textureLod(uPrint, (c + e) / 2048.0, 0.0).r;
}
float inkWidth(int slot, float size) { return uInk[slot].y * size; }
// A longer text takes up to eight short lines to a strip:
//   //@ print 1 = Dear whoever, / it was very late and / it would not work. | Bradley Hand
// Here p is measured from where line n (from 0) begins, halfway up.
float ink(int slot, int n, vec2 p, float size) {
  vec2 e = p / size * uInk[slot].x;
  if (abs(e.x - 248.0) > 254.0 || abs(e.y) > 30.0) return 0.0;
  vec2 c = vec2(float(slot & 1) * 1024.0 + float(n & 1) * 512.0 + 8.0, float(slot >> 1) * 256.0 + 224.0 - float(n >> 1) * 64.0);
  return textureLod(uPrint, (c + e) / 2048.0, 0.0).r;
}

// With `cut` as its style a line is not printed but sawn out of sheet metal, letter
// by letter. Letters are numbered from 0 in the order they were ordered. cutout() is
// the distance in the plane from p to the outline of letter i, with p measured from
// the middle of that letter; cutPlace() is where that middle sits in its line.
uniform sampler2D uCut;
uniform vec4 uGlyph[48];   // cell centre in the sheet, place in the line, pixels to the em
uniform vec2 uCell[48];    // half width of the cell in pixels, width of the letter in ems
float cutout(int i, vec2 p, float size) {
  float px = uGlyph[i].w / size;
  vec2 h = vec2(uCell[i].x, 128.0) - 1.0, e = p * px, c = clamp(e, -h, h);
  float d = textureLod(uCut, (uGlyph[i].xy + c) / 2048.0, 0.0).r;
  vec2 far = e - c;
  return (dot(far, far) > 0.0 ? sqrt(dot(far, far) + d * abs(d)) : d) / px;
}
float cutPlace(int i, float size) { return uGlyph[i].z * size; }

// A plain dry surface; change what you need after.
Mat newMat(vec3 albedo) {
  Mat m;
  m.alb = albedo; m.emi = vec3(0); m.rough = 0.9; m.spec = 0.03;
  m.metal = 0.0; m.trans = 0.0; m.thick = 0.02; m.glass = 0.0; m.lamp = 0.0;
  return m;
}
