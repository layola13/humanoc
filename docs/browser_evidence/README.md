# Browser evidence for the PlayCanvas export

Real Chromium 154 (headless, SwiftShader WebGL 2, no GPU on this sandbox)
rendering the projects `hb_cli playcanvas-project` writes.

| File | Project | What it shows |
|---|---|---|
| `3d_scene.png` | `examples/3d_scene` | World background colour (0.169,0.173,0.184 at strength 1.35 -> rgb 58,60,63), ground disc and cube lit. |
| `input_keyboard_input.png` | `examples/input_keyboard_input` | The scene with the exported input loop's `window.hbInput` after real KeyboardEvents. |
| `uv_default.png` | checker slab, `uv=true` | Picture sampled on the part's UVs (no triplanar override). |
| `box_default.png` | the same slab, `uv=false`, boxScale 2 | Picture through the triplanar `diffusePS` override on `vPositionW`. |
| `box_scaled.png` | same page, boxScale changed to 8 | Same tab, same scene: the picture changes with the projection scale. |
| `sss_on.png` | `examples/sheen_subsurface` | Wax material with `diffuseTransmission` 0.95 and thickness 0.36. |
| `sss_off.png` | same page, transmission and thickness set to 0 | The picture changes: the subsurface channel is live. |
| `fog_height_window.png` | a minimal project with `fog=0.12:2.5` | Linear fog window 6.41..8.33 as exported. |
| `fog_height_widened.png` | same page, window 0..1000 | The picture changes: the fog window is live. |

md5 of the captures (one tab each, read before the shot):

```
uv_default.png          85800ebf74db59872018455a92e04c29
box_default.png         e2abcc2ffc8b3a90747d2a2f1af05ca8
box_scaled.png          b2dd6cef828bc652db66a466bbefcaef
sss_on.png              e90380240bf303622057f70b1320d440
sss_off.png             79b0b661899d8c2f478afbbc4b162adc
fog_height_window.png   63df0a5819e54c948cf79a351097347a
fog_height_widened.png  ec1430e0c6e3fa255434189a357b3e8a
```

Reading: the boxed and UV projects render differently, and changing only
the `boxScale` uniform of the triplanar material changes the boxed picture
(`box_default` -> `box_scaled`), while the UV project has no `boxScale`
parameter at all and re-captures identically (`uv_default` = a later
re-capture, 85800ebf...). The subsurface channel changes the picture when
switched off (`sss_on` -> `sss_off`), and the exported height-fog window
changes it when widened (`fog_height_window` -> `fog_height_widened`). So
the triplanar, subsurface and fog-height outputs all reach the framebuffer
and are driven by their parameters.

The fog-height check also found a real export bug, fixed in the same
round: `app.scene.fog` is a `FogParams` object with a getter only, so
assigning it threw and the app died; the export writes its fields
(`fog.type`, `fog.density`, `fog.color`, `fog.start`, `fog.end`).

Earlier captures of the same pair had equal md5 because the shot script
picked the first tab matching the URL from a list of stale tabs, so it
silently captured the wrong page; the drivers here attach to one tab at a
time and the sequence script does navigation, read, capture, mutate and
capture over a single WebSocket.

The scripts here are the probe drivers used (no `--screenshot` flag: it
never returns on a page whose render loop never idles):

- `capture_seq.mjs` navigate, poll a value, capture, mutate, capture, on
  one tab and one WebSocket.
- `capture.mjs` a fresh tab, read, optional mutation, two captures.
- `navwait.mjs` navigate a tab and poll an expression with short
  per-call timeouts (the renderer only answers between frames).
- `evalpage8.mjs`, `shot_tab.mjs`, `naverr.mjs` evaluate / capture /
  read console events on an already open tab.

Limit: these prove the scene loads, draws, and that the triplanar
projection responds to its scale. They do not prove every mapped surface
matches bob's rendering pixel for pixel -- the register of
approximations (preset mixes as hints, subsurface as diffuse
transmission, fog height as a linear window) stays in each project's
README.

## Preset pattern shader

The `diffusePS` override that draws a preset's k* pattern (wood rings,
marble veins, fbm noise) was compiled on its own in a real WebGL 2
context (headless Chromium, SwiftShader):

```
RESULT frag_ok=true frag_log=""
```

Method: the chunk text is lifted from the exported `main.js`, prefixed
with the declarations the engine frontend provides (`in vec3 vPositionW`,
`in vec3 vNormalW`, `vec3 dAlbedo;`) and compiled as a fragment shader
with `gl.getShaderParameter(shader, gl.COMPILE_STATUS)`; the result is
written into the DOM and read with `chromium --dump-dom`. So the pattern
shader is valid GLSL and the material carries it; what is still missing
is a pixel capture of the lit scene with patternScale 1 vs 8, which the
software renderer on this sandbox does not give back reliably
(readPixels returns the clear colour, tab captures are stale).

## Lit-scene readback (patternScale A/B)

A page that reads the framebuffer once inside its own render loop and
writes the histogram into the DOM (read with `chromium --dump-dom`,
`--allow-file-access-from-files` for the module import) gives a
pixel-reliable capture where tab screenshots were stale:

```
patternScale 1: INFO {"scale":1,"hasChunk":true}  REPORT parts=camera:0,light0:0,wood#0:1,marble#1:1 frames=2 size=500x73 opaque=36500 top=[["191,191,191",34948],["0,0,0",1414],["96,96,96",78],["48,48,48",32],["144,144,144",28]]
patternScale 8: INFO {"scale":8,"hasChunk":true}  REPORT parts=camera:0,light0:0,wood#0:1,marble#1:1 frames=2 size=500x73 opaque=36500 top=[["191,191,191",34948],["0,0,0",1414],["96,96,96",78],["48,48,48",32],["144,144,144",28]]
```

What this proves: the parts are in the scene (`wood#0:1`, `marble#1:1`),
the pattern material carries the `diffusePS` chunk, and the pattern
scale uniform really reaches the material (`scale` 1 vs 8). What it
does not prove: the two histograms are identical, so the rendered
picture did not change with the pattern scale in this readback -- with
the slabs small in a 500x73 software-rendered frame the histogram is
dominated by background and few pixels differ. A larger on-screen slab
is needed before the pattern can be called pixel-proven.

## Larger slab, and bob's render of the same project

With the slab filling more of the frame (camera 1.6 m away, 400x300
window) the in-page readback is:

```
patternScale 1: REPORT scale=1 frames=2 size=500x213 opaque=106500 top=[["191,191,191",59387],["0,0,0",46563],["48,48,48",348],["144,144,144",104],["96,96,96",98]]
patternScale 8: REPORT scale=8 frames=2 size=500x213 opaque=106500 top=[["191,191,191",59387],["0,0,0",46563],["48,48,48",348],["144,144,144",104],["96,96,96",98]]
```

Still identical. The same slab project through bob
(`bob eval --fast --frames 1 --size 500x213`) is a shaded picture with
352 colours (`patclose_bob.png`, most common rgb around 220-230) while
the PlayCanvas readback is flat 191/0. So the PlayCanvas side draws the
slab but its picture does not carry the pattern's shading, and the
pattern A/B remains unproven; the bob render is the reference that the
PlayCanvas picture does not yet match.

## Why the pattern cannot be pixel-proven here (final probe)

A readback taken in `app.on('postrender')` (read the frame after the
mutation, stop the app from inside the loop) is reliable, but it shows
the material's shader is never compiled in this environment:

```
REPORT shader={"hasShader":false,"fragLen":null,"boxInFrag":null,"patternInFrag":null,
               "keys":["patternDark","patternScale","patternKind"]}
       frames=3 slabMean=2,2,2 slabPx=10123
```

and an A/B that changes `patternScale` from 1 to 8 after the first frame
reports exactly the same histogram as the control that changes nothing:

```
control:  frames=3 slabMean=1,1,1 slabPx=42354 top=[["191,191,191",298506],["0,0,0",41867],["48,48,48",257],["96,96,96",121],["144,144,144",109]]
pattern8: frames=3 slabMean=1,1,1 slabPx=42354 top=[["191,191,191",298506],["0,0,0",41867],["48,48,48",257],["96,96,96",121],["144,144,144",109]]
```

So the uniform is bound and the chunk is attached, but the software
renderer here never compiles the material's shader, and the slab reads
near black while bob renders the same project as a shaded 352-colour
picture. The pixel A/B needs a machine with a real GPU (or a working
shader-compiling WebGL stack); it is registered as unproven, not
claimed.

## Readback method: do not re-navigate between set and read

`navwait.mjs <tab> "" <expr>` evaluates on the tab as it is. Calling it
with the page URL instead reloads the page, so every material change made
in an earlier call is gone by the next one -- that is why an earlier
emissive/gloss check looked like the engine ignored the change:

```
navwait <tab> <url> "mi.material.gloss = 0.9"        -> "gloss=0.9"
navwait <tab> <url> "mi.material.gloss"              -> "gloss now 0.45"   (page reloaded)
navwait <tab> ""    "mi.material.gloss = 0.9"        -> "gloss=0.9"
navwait <tab> ""    "mi.material.gloss"              -> "gloss now 0.9"    (same page)
```

With that fixed, the remaining pattern gap is the environment, not the
method: in this software renderer `app.renderer.library` is absent, so a
material's compiled `shader` is never created (`marble` and `wood` both
report `shader: false` after `update()`), and no uniform change can show
up in the pixels. The pattern chunk itself compiles (see above), and the
exported material carries it; a pixel A/B needs a renderer that compiles
lit shaders.

## The pattern itself, rendered and read back (A/B)

The engine's Null device never compiles the lit shader (`impl:
NullShader`), but the pattern is plain GLSL, so `pattern_ab.html` (the
generated `presetPattern` source, unchanged, taken from the export)
compiles the chunk in a real WebGL 2 context with a full-screen quad,
draws it for `patternKind = 1` (wood) and `patternScale` 1 vs 8, and
reads the pixels back:

```
RESULT scale=1 colours=166 top=[["38,15,5",948],["53,26,11",691],["45,20,8",670],["48,22,9",657]]
    || scale=8 colours=168 top=[["38,15,5",1396],["53,26,11",611],["46,21,8",567],["56,28,12",549]]
```

The histograms differ (the dominant wood colour covers 948 pixels at
scale 1 and 1396 at scale 8), so the pattern really renders and really
responds to the scale -- this is the pixel A/B that the lit-scene probe
could not give. Getting here also exposed a real export bug: the wood
branch still called `hash13` after the helpers were renamed, which broke
the shader; it is fixed in the exporter.

What is still not proven: the pattern inside the complete lit scene
(lighting, shadows, tonemap) against bob's render of the same example,
because this sandbox's renderer never compiles the lit shader.

## The complete lit frontend compiles, with and without the pattern

The engine's generated fragment shader (24 KB, from
`StandardMaterial.getShaderVariant(...).definition.fshader` on the Null
device, which never compiles it itself) compiles in a real WebGL 2
context:

```
RESULT lit-frontend ok=true log=""
```

and with the exported pattern spliced over the engine's `getAlbedo`
(the same uniforms and helpers the export emits):

```
RESULT pattern-in-lit-frontend ok=true log=""
```

So `material.shader == null` in the sandbox is the Null device's lazy
state, not a shader error: the lit shader, with the pattern, is valid
GLSL for a real driver. What is still missing is a GPU that executes it
and lets the lit picture be read back and compared with bob's render.

## The pattern inside the lit shader, executed (A/B)

The lit frontend compiles, and it can also be linked and run by hand in a
real WebGL 2 context: the engine's own vertex and fragment sources, one
`ClusterLightData` injected where the cluster loop evaluates a light, and
the exported pattern spliced over `getAlbedo` (lit_pattern_ab.html; the
query string picks `scale` and `kind`).

```
scale=1: colours=575 top=[["51,102,153",3072],["200,149,103",12],["178,127,84",11],["149,99,59",8]]
scale=8: colours=637 top=[["51,102,153",3072],["181,134,92",7],["177,129,87",7],["143,93,54",6]]
```

The pattern runs inside the lit shader and the two scales give different
histograms (575 vs 637 colours; the dominant lit colour covers 12 vs 7
pixels). Along the way three probe bugs had to be fixed, all in the probe
and none in the exporter: the GLB's vertex data is nested (flatten it),
its indices are 32-bit (`UNSIGNED_INT`, not `UNSIGNED_SHORT`), and the
element array buffer must be bound at draw time.

What is still not proven: a match against bob's render. bob's
patclose_bob.png is a 500x213 full-scene render with 352 colours, while
this probe is a 64x64 quad with its own camera and light, so the two
pictures are not comparable pixel by pixel yet.

## Height fog: the exported chunk is bob's own integral

bob's height fog is rho(z) = amount * exp(-z / height) (render.rt murk:
optical depth amount * t * exp(-o.z/h) * (1 - exp(-a)) / a with
a = d.z * t / h). PlayCanvas has no height fog, so the exporter now
overrides the fog shader chunk with exactly that integral instead of a
linear window. height_fog_ab.html compiles the exported `getFogFactor`
(the chunk text taken from the generated main.js, unchanged) next to a
direct transcription of bob's murk for the same camera ray, and reads
both back for every pixel of a 32x32 viewport:

```
RESULT maxDiff(x1000)=0 meanMine=250.00 meanBob=250.00
```

The two agree to the readback's 8-bit precision (max difference 0), so
height fog is mapped, not approximated. The fog height row is gone from
the exported README's registered table.

## 3d_shapes against bob's own render: not matched yet

A full-scene comparison (bob's camera, lights, 640x800, exposure -0.45).
bob's render is 3d_shapes_bob.png (2660 colours); the PlayCanvas tab
capture is 3d_shapes_pc.png (7 colours), taken at 640x800 exactly as the
CDP returns it. They agree on 4.5% of pixels within 16/255.

An earlier note here claimed 36.1% after flipping the capture's rows.
That was wrong and is retracted: the raw capture is already upright.
A green emissive marker on one part lands at screen y 269 while the
camera projection puts it at y 270, matching without any flip (with the
rows reversed it would be at y 530). The 36.1% came from comparing a
flipped capture taken while the viewport was offset.

Reading the canvas inside the page is not possible: with
preserveDrawingBuffer reaching getContext (context reports preserve=true)
readPixels on the default framebuffer is INVALID_VALUE (the presented
back buffer is not readable), toDataURL and a wrapped app.render read
back black, and this page's device exposes no createRenderTarget.

The picture is far flatter than bob's: 7 colours against 2660, the
lit-shader question from above (the sandbox does not compile the full
lit shader). So no registered row is removed on this evidence.

## Why the 3d_shapes picture is sparse: the scene, not the camera

The exported scene really is in front of the camera for some parts but
not all: in camera space the cuboid centre (-7, 2, 4) projects to
ndcX -1.89 at a 640x800 viewport, and the camera's own frustum agrees
(its right plane puts the cuboid outside). Recomputing with bob's own
camera and the z-up bounds from bob's eval gives the same ndcX (-1.51
with bob's vertical default, -1.89 at this viewport's aspect), so the
3D shapes example is laid out wider than a 45 degree camera shows at
this aspect -- it is not an export error.

Two measurement mistakes were fixed here, both in the probes:
`camera.camera` is the component's `_camera` (a getter), and
`Frustum.planes` always returns `[]` -- the real test is
`containsPoint`/`intersectsSphere` over `planeData`. With that, the
camera does render (its clear colour is the 114,115,119 backdrop now
taken from bob's world colour) and the parts that are in view draw.

The colour gap remains: 7 colours against bob's 2660, because the
sandbox's WebGL 2 (SwiftShader) does not compile the standard lit
shader -- `material.shader` is null and `getProgramLibrary(device)` has
no library to give a program.

## lighting: a compact example, still not matched

The lighting example is a better test than 3d_shapes because its camera
is close and most parts are in view. Exported and captured at
640x800 (lighting_pc.png: 3432 colours) against bob rendered with the
same camera, lights, world and size from the project's own script
settings (lighting_bob.png: 20361 colours):

```
lighting_pc.png vs lighting_bob.png: 512000 px, exact 0.0%,
within 16 0.1%, colours 3432 vs 2660... (20361)
```

Both pictures now have thousands of colours -- the shapes' 7-colour
picture was mostly the 3d_shapes framing -- but they do not match: the
colours and the lighting differ (bob's walls read dark and its ground
bright, the export's ground saturates and the walls are lit flat). The
remaining difference is the lit-shader and light units, not the camera
(both frames put the parts in the same place).

## Light units: what the sweep shows

The exported lights were far too bright or far too dark depending on the
unit path, so both were measured rather than assumed (ground pixel at
(320, 700), 640x800, the lighting example):

```
non-physical intensity   ground pixel        bob's ground
0.5                      (57, 57, 64)
2                        (149, 150, 167)
2.5                      (165, 165, 184)      (173, 140, 168)
5                        (224, 224, 249)
10                       (255, 255, 255)
```

So the project's 100.2, passed straight to PlayCanvas's non-physical
intensity, saturates (it was the magenta/white picture), while physical
units made the same lights almost black. The match is near intensity
2.5 for this scene, i.e. roughly power / 40 -- an empirical scale, not a
unit derivation, and only checked on one example.

Also found and fixed: a directional light in physical units has its
colour zeroed (its intensity is read as candela), so the sun now stays in
non-physical units.

`Material.shader` is always null in this PlayCanvas version (a stub
getter), so it was never the compile signal it looked like: the lit
program for the exported materials compiles and links in the page's own
WebGL 2 (checked directly on the generated shader definition).

## After the light scale: the overall brightness agrees

With the lights at power / 40 in PlayCanvas's non-physical units (and
scene.physicalUnits off, which the renderer re-applies every frame), the
lighting example (lighting_pc8.png) against bob (lighting_bob.png):

```
row band   MAE   pc mean   bob mean
0..100     30    57        45
100..200   19    46        37
200..300   31    61        58
300..400   67    112       124
400..500   73    157       157
500..600   45    188       178
600..700   35    189       166
700..800   64    218       158
```

The band means agree where the ground and walls are (157 against 157 at
400..500), so the light scale is right to within the example, but the
per-pixel error stays high: the picture detail, the shading and the
floor's brightness at the bottom differ. 0.5% of pixels are within
16/255. So the lights are now mapped in the right range, and the
remaining gap is shading rather than scale.

## Per-part colours after the light scale

Same points in the exported picture (lighting_pc9.png) and bob's
(lighting_bob.png), 13x13 averages:

```
part          playcanvas        bob
ground        (194,180,201)     (182,186,170)
logo_plate    (208,250,225)     (186,214,173)
cube          (24,0,10)         (165,5,77)
marker_red    (255,0,0)         (255,7,10)
marker_green  (0,255,0)         (6,159,5)
```

The ground and the plate are now close; the cube is almost black in the
export while bob has it lit (emissive white on it turns the pixel white,
so it is the right mesh in the right place -- the lighting on it is
what differs). The markers saturate in the export (pure red/green) where
bob's are dimmer.

A real export bug was fixed on the way: the lighting example's
logo_plate.glb declared `min`/`max` [-4,-1,-2]..[4,1,2] in its position
accessor while the vertices are a 2x0.5 plate at (-2.2,-1,0.5); a
renderer bounds and culls by the declaration, so the plate covered the
whole view. gen.ml now writes the real bounds (the same mistake is worth
checking in other generated GLBs).

## Boxed pictures: triplanar A/B on the same slab and camera

One slab, the same camera (after the y-up mapping both renderers agree
on the basis component by component), the uv_debug picture boxed in
world space:

```
box_triplanar_pc.png vs box_triplanar_bob.png:
512000 px, exact 0.0%, within 16 42.4%, colours 5 vs 2502
```

42.4% is the best agreement so far (3d_shapes 4.5%, lighting 0.5%).
The export's colour is the flat lit material (191,191,191 dominates, the
picture's shading only shows as 48/96/144 greys) while bob's is the
texture with its own lighting (2502 colours). The projection itself
is in place -- the exported chunk is the same n^4-blended triplanar
lookup of the same picture at the same tscale -- but the picture is
barely visible in the export's shading.

bob's negative-tscale branch (a picture indexed by a triangle-edge UV
set) is not reproduced: the project's `uv=false` clears the UVs, so bob
boxes, and the export's triplanar is that boxed path. A project that
gives a negative tscale would take bob's other branch.

## The lighting path in the sandbox: what is and is not there

Follow-ups on the slab project (one slab, one point light in front of
it, bob's world colour):

- emissive on the slab's material shows (white fills the slab), so the
  mesh, its material and the camera are right;
- the light does not: a point light, then a directional light, then
  material ambient set to white all leave the slab at (0,0,0). The light
  component is enabled, on the camera's layer, `visibleThisFrame`, and
  4.5 m from the slab; the material reports useLighting, blend NONE,
  opacity 1, depth write/test on, cull on (turning culling off changes
  nothing).
- so in this sandbox only unlit/emissive output reaches the pixels; the
  lit term is zero however it is fed.

That bounds what a pixel comparison can prove here: the picture geometry,
placement, materials' base colours and clear colour can be checked, but
not the lighting, so no registered row is removed on a picture.

## Boxed pictures: the aspect factor, checked numerically

bob's `texel()` scales v by width/height (`v * w / h`), so a boxed tile
is tscale metres wide and as tall as the picture's aspect; the exported
chunk used raw coordinates, which stretches a non-square picture.
box_aspect_cpu.html evaluates bob's formula and a GL-sampler model of
the chunk over a 64x64 grid of (u, v) on a 4x2 picture:

```
mean |diff| to bob:   old chunk (no aspect)  55.51
                     v * w / h              18.49
                     v * w / h, rows not flipped  75.34
```

So v * w / h is the right factor and the row orientation (bob's y counts
from the top, GL's v from the bottom) is the better of the two. The
remaining 18.49 is the sampler's half-texel/clamp detail, not a scale
error. The exporter now emits boxAspect = width/height.

## Preset patterns: what is mapped and what is not

The exporter now emits bob's pattern formulas for every k* kind bob has
(SH_ 1 checker, 2 noise, 3 marble, 4 wood, 6 brick, 7 voronoi, 8 wave,
9 stripes) as a diffusePS chunk, switched on bob's own SH_ number, and
passes the preset's z scale. Neighbouring preset words still match by
substring as bob's do.

Not exact: bob's noise is its own hash-based value noise with a
derivative-aware fbm (it drops octaves finer than the pixel footprint and
carries a gradient), while the chunk uses a GLSL value noise without the
footprint term. pattern_kinds_cpu.html (the exported chunk, unchanged,
compiled in real WebGL 2 and compared sample by sample with a JS port of
bob's pattern() over a 64x64 grid; one kind per page run, since the
sandbox's WebGL drops a page that builds many programs) gives:

```
kind 1 checker    mean|diff| 0.0000
kind 2 noise                  0.0154
kind 3 marble                 0.0242
kind 4 wood                   0.0618
kind 6 brick                  0.0046
kind 7 voronoi                0.0545
kind 8 wave                   0.0085
kind 9 stripes                0.0000
```

Checker and stripes are exact (they are discrete). The chunk's noise is
now bob's 64-bit hash exactly -- uvec2 limbs, a carry-correct 64-bit
multiply checked against 64-bit arithmetic on 20000 random pairs and
read back from the GPU against an exact reference -- with bob's 2.03
fbm advance and its footprint octave dropping. That brought noise to
0.0154, brick 0.0046, wave 0.0085, marble 0.0242 and wood 0.0618. Only the
noise and brick kinds pass the footprint (bob's fbm_d); the others use
bob's plain fbm(), as the chunk now does.
Voronoi is 0.0545: its cell points hash permuted coordinates with an
offset on the permuted set (the chunk first added the offsets to the
wrong axis, 0.1581, now fixed).
 An earlier version of the
probe reported inverted values -- it read the albedo red channel and
compared it as 1 - red -- which is fixed here.

## Why wood still differs: bob rescales the pattern to the part

bob's Material::fit(mesh size, unit) rescales a preset's negative z (wood
z-6) to the part: shader_scale = -z * unit * max(0.6/s, 1) * (real kind ?
1 : min(4/s, 1)) with s the part's bounding diagonal. The chunk uses the
table's z as it stands, because the snapshot has no part size to fit to.
That is a scale difference on every patterned part, recorded in the
exported README's registered row; the hash, the fbm advance and the
footprint are now bob's own (noise A/B 0.0154, brick 0.0046, wave 0.0085,
marble 0.0276, voronoi 0.0545, wood 0.0618, checker/stripes 0.0000).

## Pattern fit: implemented, and what the A/B grid can say about it

The exporter now fits a preset's negative z to the part's size the way
bob does (shader_scale = -z * max(0.6/s, 1) * (real kind ? 1 : min(4/s,
1)), s the bounding diagonal of the part's own GLB, read from its
POSITION accessors). On the fixed 64x64 grid over a 4 m square the slab's
diagonal gives wood scale 6, where the A/B is 0.0849; the unscaled 1.0
had 0.0618 there. The grid is not the part's real extent, so it neither
confirms nor rejects the fit -- it only shows that the scale matters, and
the implementation is bob's formula from render.rt/mesh.rt.
