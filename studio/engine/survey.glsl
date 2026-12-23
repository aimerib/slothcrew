// ---------------------------------------------------------------------------
// survey.glsl: walks the set once with a tape measure before the cameras roll,
// one slice at a time, and writes down how far away the nearest thing is.
// ---------------------------------------------------------------------------

uniform vec4 uBox;
uniform float uSlice;   // 0..1
in vec2 vUv;
out vec4 fragColor;

void main() {
  vec3 p = uBox.xyz + (vec3(vUv, uSlice) * 2.0 - 1.0) * uBox.w;
  vec2 a = map(p), b = a;
  if (GHOST(a.y)) { gShadow = 1.0; b = map(p); }
  fragColor = vec4(a.x - fuzz(a.y) * 0.96, b.x - fuzz(b.y) * 0.5, b.y, 1);
}
