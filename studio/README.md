# The studio

Every picture on the site is made here, by code. A scene is a sculpture written
as mathematics (a signed distance function), dressed in felt, wool, brass and
paper, lit by a handful of lamps, and photographed by a small path tracer that
runs on the GPU in headless Chrome. There are no models, no stock images and no
image generators. Nothing here ships to visitors; only the developed pictures do.

```bash
node studio/render.mjs cover --size 960x540 --spp 12 --out /tmp/cover.png
```

It needs Google Chrome and `playwright-core`, the same pair the resume PDF uses.
The options are listed at the top of [render.mjs](render.mjs).

| Folder | What is in it |
| --- | --- |
| `engine/` | camera, light, film, denoiser and darkroom. `core.glsl` is the modelling toolbox |
| `props/` | the sloth, his lantern, and `world.glsl` with felt, pins, trees, stars and clouds; then the furniture of single pictures (`desk`, `lamps`, `birds`, `neighbors`, `door`, `kapok`, `post`, and `home`, the cover's planet) |
| `scenes/` | one file per picture |
| `shoot.mjs` | takes every final picture and develops it into `assets/images/story/` |

## What a scene supplies

```glsl
//@ exposure = 1.0          // the grade: exposure, power (contrast), sat, bloom, vignette
//@ print 0 = killa | American Typewriter | bold     // lettering, see ink() below
#include "../props/sloth.glsl"
#include "../props/lantern.glsl"
#include "../props/world.glsl"
uniform float uPortrait;    // 1 for the tall crop
#define NLIGHTS 5
#define HAZE                // only if haze() exists

void  sceneInit()                             // once per frame: pose things, leave MARKs
vec4  bounds()                                // sphere (centre, radius) that holds the whole set
vec4  hero()                                  // optional cube (centre, half size) measured more finely
vec2  map(vec3 p)                             // distance, material id
float fuzz(float id)                          // wool length for that material, 0 for hard things
Mat   material(vec3 p, inout vec3 n, float id)
Light getLight(int i)
float haze(vec3 p)                            // smoke density, about 0.02 to 0.06
vec3  sky(vec3 rd)                            // the painted backdrop, seen by the camera
vec3  ambient(vec3 rd)                        // the light the set gets from it (dim)
Cam   camera()
```

`scenes/cover.glsl` is the reference for all of it. Uniforms you declare can be set
from the command line with `--set name=value`; anything unset is 0.

### Conventions

- y is up, the camera looks along -z. The sloth is about 1 unit tall, faces +z, and
  his left hand is on the +x side. Small planets have a radius of 1.2 to 2.
- Material ids: 1 to 9 sloth, 10 to 13 lantern, 20 to 44 world. **Ids 11.0 and 12.0 do not
  stop light** (lamp glass, flames); leave such things out of `map()` while `gShadow` is 1.
  Your own ids start at 50.
- Marks (`SETMARK(i, vec4)` in `sceneInit`, `MARK(i)` anywhere): 0 to 30 belong to the
  sloth, 40 to 95 are yours. Work out anything with sines, elbows or loops there, once
  per frame, instead of in `map()`.
- `uFrame` is the animation frame. It also restirs the wool, so a loop "boils" slightly,
  as it does when an animator's fingers have been in the fur.
- `uPortrait > 0.5` is a separate camera for phones (4:5; the cover uses 9:16). Recompose
  for it: move the camera, do not just crop.

### Lamps

`Light(position, radius, colour * strength, direction, cone)`. `cone` is the cosine of a
spot's outer angle, `-1` for a bare bulb, and `-2` for a bare bulb the smoke ignores (use
it for lamps behind the camera or outside the frame, or the haze goes flat). Strength is
radiant intensity: a lantern is about 1.2, a rim light four units away about 40.

The recipe that makes the pictures belong together:

1. **The practical**: something warm in the frame that really gives light (lantern, lamp,
   doorway). `LANTERN_COLOR` or thereabouts.
2. **The rim**: cold blue, high, behind and to the side, so wool edges glow.
3. **The silk**: a big, dim violet-blue lamp, front left, so shadows are never black.
4. **The gold card**: a weak warm lamp near the lens, so we can see what he is thinking.
5. The moon, or whatever else the scene has.

### Lettering

Order it with `//@ print <slot 0-15> = text | font | weight or style` and stamp it in
`material()`: `ink(slot, p2, size)` is how much ink there is at `p2`, measured from the middle
of the line in scene units, for letters `size` tall. `inkWidth(slot, size)` is its length.

A longer text, such as the sloth's letter, takes up to eight short lines to a slot, with ` / `
between them. `ink(slot, n, p2, size)` reads line `n`, from 0, with `p2` measured from its beginning.

With `cut` in the third field the line is sawn out of sheet metal instead, letter by letter,
the way the cover's title is: `cutout(i, p2, size)` is the distance to the outline of letter `i`
(counted through every `cut` line in order) and `cutPlace(i, size)` where it sits in its line.
Faces that are not installed on the Mac are fetched from Google Fonts.

## Taking the final pictures

`blog/_data/shots.json` lists every picture; the site's templates read the same file, so
sizes and positions never disagree.

```bash
node studio/shoot.mjs                     # everything (three to four hours on an M1 Max)
node studio/shoot.mjs door --part wide    # one picture, landscape only
node studio/shoot.mjs door --part loops   # only the parts that move
node studio/shoot.mjs --draft             # quick and grainy, to judge composition
node studio/shoot.mjs --develop           # grade and encode again, without photographing again
node studio/shoot.mjs --go-on             # go on where a shoot was stopped
```

The booth takes one picture at a time, whoever asks. If the GPU is wanted elsewhere meanwhile,
`touch $TMPDIR/slothcrew-booth.quiet` makes it rest two thirds of the time, until the file is gone.

| In a shot | |
| --- | --- |
| `wide`, `tall` | the frame, in pixels. `scene` names the file in `scenes/` when it differs |
| `states` | several exposures of one frame, each with its own uniforms (the lamps being lit) |
| `loops` | the parts that move: a crop per format, how many `frames`, in how many `columns`, at which `fps`, and in which order to `play` them. In a `reel` a uniform changes instead of the wool, from 0 to 1 or over its `range` (the door that opens, the moon that comes up) |
| `sprite` | one strip of frames instead of a scene, with `alpha` when it has no background |
| `share`, `icon` | also write a social card, or a touch icon, to that path |
| `scale`, `quality` | develop smaller than it was shot, or press harder (AVIF quality, 72 unless said), for things shown very small |

The masters stay in `studio/film/`, which git ignores. They take up about 3 GB, and only `--develop`
needs them; the site uses the small files in `assets/images/story/`.

## Modelling notes

- Build with `smin` (pressed clay), `sdBezier`, `sdCone`, `sdRoundBox`; `standAt(p, foot, up, spin)`
  gives the local frame of something standing on a planet, `onSphere(lon, lat)` a direction on it.
- **Nothing is straight, nothing is symmetrical.** Lean the posts, bow the planks, vary each
  stitch. If two things are alike, they were made on different days.
- **Show how it was made**: stitches, pins, twine, glue, brush strokes, wood grain, chips in
  paint, fingerprints. Use small real things at the wrong scale (buttons, matchsticks,
  thimbles, stamps, cotton reels) so the eye believes the set is on a table.
- Big shape first. The picture has to read at the size of a stamp before it gets detail.
- Distances must never be too large, or rays jump through things. After bending or
  scaling space multiply by 0.6 to 0.9. Holes, dashes and dark speckles are the symptom.
- Everything that costs something goes behind a ball that holds it:

  ```glsl
  float b = length(p - at) - R;
  if (b > r.x) return r;                       // something else is nearer
  if (b > 0.25) return vec2(b, SOME_ID);       // still far: the ball will do
  ```

  Never skip a thing because it is "too far to matter" without returning that ball. Measure the
  sloth first: he is the dearest, and everything after him can leave early.
- A sheet thinner than two cells of the survey grid shows contour lines in bounced light. Thicken
  it behind the side we see.
- To hang him belly up or lay him down, pose him standing with his limbs reaching forward and turn
  the space instead: `slothMap(rotX(p - AT, a))`. Turn `p` and `n` the same way in `material()`,
  and turn `n` back afterwards (see `scenes/sloth-test.glsl`).
- Keep `hero()` half sizes at or under 1.0; the fine grid is what makes the wool fast and
  shadows crisp. Put it round whatever the eye goes to first.
- Paper and leaves: `trans` (0.3 to 0.5) and a small `thick`. Metal: `metal = 1`, `rough` 0.2 to
  0.5. Clear glass: id 11.0, `glass = 1`. Glowing things: `emi`; add `lamp = 1` when there is
  also a `Light` in the same place.

## The look

Night, seen by lantern light. Handmade, a little melancholy, dryly funny, never cute for its
own sake. Deep blue to teal painted canvas behind, warm brass and candle light in front.

| | |
| --- | --- |
| night | `#12142b` to `#1c2145`, teal haze `#2d4a5e` |
| light | amber `#ffb65c`, candle `#ff8a3c`, marigold `#f2b134` |
| felt and paint | moss `#6b7a3a`, rust `#a8452f`, teal, mustard, faded rose |
| paper | cream `#f3e6cf` |
| the last morning | rose `#d98a7a`, peach, pale gold |

The words of the story sit on the pictures, so every landscape frame keeps one side calm:
painted sky, haze, perhaps one far star. The top and bottom tenth fade into the page.
