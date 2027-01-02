# hb_eevee_probe — EEVEE light-probe surface (eevee line 3/8)

Rattle reimplementation of the Blender EEVEE light-probe
CPU/decision surface. Upstream reference (read-only):
`eevee_lightprobe.hh/.cc`, `eevee_lightprobe_sphere.hh/.cc`,
`eevee_lightprobe_planar.hh/.cc`,
`eevee_lightprobe_volume.hh/.cc`,
`eevee_lightprobe_shared.hh`, `eevee_lightcache.hh/.cc`
(GPL-2.0-or-later, Blender Authors; semantics reimplemented,
no code copied verbatim). Constants are anchored in
`eevee_defines.hh`, which the probe headers reference.

Probe: `ocaml -I tools crates/hb_eevee_probe/probe.ml`
(rattle `--unproved`, precompiled std `.rti` reuse via
`tools/rattle_std.ml`). Selftest: 152 checks (semantic +
exec + planar blur + aniso GGX + reflection bloom +
bright core + lit diffuse + cubemap + GGX convolve +
planar coverage/Smith lobe/GGX mip kernel + volume
visibility/offset).

## Landed

- `types.rt` — Vec2/3/4, column-major Mat4 (inverse,
  determinant, transpose, scale/location), Mat3x4
  transposed-storage form, probe constants (atlas 4096,
  mip levels 5, sphere max 128, planar max 16, grid max
  64, brick 4), loud `execution_blocked` door.
- `sphere.rt` — `LightProbeShape`, resolution enum +
  subdivision, `SphereProbeAtlasCoord` (extent/location/
  offset/sampling/write coords, cube target extent),
  `AtlasLocationFinder` (extra-layer growth, cross-
  subdivision occupancy marking, first free spot),
  octahedral encode/decode + atlas sample coord,
  roughness→lod and roughness mix factor from the shared
  constants, convolve/remap dispatch plans, SH L0+L1
  (basis, accumulate, partial sum, irradiance, low-freq
  light), `SphereProbeData` + world defaults, `sync_sphere`
  math (custom parallax max, influence scale/bias,
  normalized parallax, volume, display size), influence
  factor, parallax correction (ellipsoid/cuboid ray hit,
  exact affine back-projection), selection order + plan
  (max−1, world last, terminator, select dispatch).
- `planar.rt` — `sync_planar` (z axis = normalized ×
  distinf), reflection matrix `P·scale(1,1,−1)·P⁻¹`,
  clip plane, `set_view` math (scale(1,−1,1) handedness
  flip, `winmat[2][1]` negation, wininv, normal flip
  below plane, layer id), reflect point/direction,
  resource plan (dummy 1×1, cap 16, terminator), capture
  format names.
- `volume.rt` — `VolumeProbeData` (world grid, terminator),
  `IrradianceBrick` pack/unpack (16-bit halves), atlas
  sizing search (pool halving to 16 MB, columns doubling
  16..16384, extent/row math), `BrickPool` (brick 0
  reserved for world, alloc from back, free appends,
  loud failure), grid padding/brick counts,
  `grid_to_world` composition + transposed inverse,
  `sync_volume` (world_to_object, display size), grid
  load decisions in upstream order, grid sort comparator,
  sample biases, grid-local coord, brick index, brick
  atlas texel + validity slice, trilinear weights,
  `Surfel`/`SurfelRadiance`/`CaptureInfoData` records,
  bake pass registry.
- `lightcache.rt` — grid data source selection (baking
  wins), visibility modes (present / uniform default /
  baking shared), staging formats per source, cache frame
  presence record, `LightBakeJob` state machine (queue,
  progress `(i+grid_progress)/n`, result replacement
  counting, main-thread `update()` ownership transfer,
  stop, 0.4 s job timer, loud negative delay).
- `registry.rt` — `LightProbeModule` surface: flags,
  type dispatch, lookup-or-add + used marking, resync
  decision, `end_sync` pruning + per-map update flags,
  `sphere_layer_count`, `find_empty_atlas_region`,
  sphere/world atlas reallocation decisions, rerender
  tagging, auto-bake gating, resolution init.

## Exec face (line 4 exec round)

- `src/exec.rt` — octahedral atlas capture (128 tile,
  analytic HDR env), 5-level GGX-convolved mip chain
  (`src/ggx_convolve.rt`), fold-aware
  bilinear + roughness trilinear sampling, roughness mix
  to SH diffuse; SH L0+L1 projection by Fibonacci
  quadrature vs closed-form coefficients/irradiance.
- `src/mirror.rt` — planar mirror CPU render 320x180:
  glossy checker floor = synced planar probe plane,
  reflected rays via `reflect_direction` trace the
  mirrored scene (red/blue spheres, green box, yellow
  pillar recognisable in the floor: 6321 reflect-object
  px of 32102 floor px); objects sample the sphere
  atlas for env reflection. PPMs to `build/`
  (eevee-probe-planar.ppm, eevee-probe-atlas.ppm),
  not committed. Detail: docs/EEVEE_PROBE_EXEC.md.

## GPU exec face (line 4 GPU round)

- `gpu_probe.ml` + `src/gpu_main.rt` (separate binary
  root, rattle imports/image/link chain, hb_cli stays
  extern-free; extern only in hb_gpu::sys) +
  `src/gpu_shaders.rt` (own GLSL, no upstream shader
  code) lowered via hb_pc_spirv + `src/gpu_pass.rt` /
  `src/gpu_exec.rt`: octahedral atlas capture into a
  128 RGBA16F 5-mip image, per-mip convolve draws
  (bilinear 2x2 box), roughness trilinear atlas sampling
  probe, planar mirrored-camera capture RT + main frame
  with projective floor sampling and atlas env
  reflection, all really drawn on Vulkan (SwiftShader
  ICD) and read back against the CPU reference.
  Evidence `build/eevee-probe-gpu{,-planar,-capture,
  -atlas,-sample}.ppm/.txt`, never preview/ledger.
  No ICD/device: loud BLOCKED exit 3, no frame.
- `welcome_probe.ml` + `src/welcome_*.rt`: true GLB
  welcome scene, planar mirrored capture + env atlas
  factorial frames. Blur round: capture RT carries a
  7-level mip chain (`src/planar_blur.rt` CPU
  reference + lod constants single source) and the
  floor samples it with textureLod at
  roughness+distance lod (floor rough 0.07 -> lod
  ~2.05 @5m); floor reflection gradient energy
  sharp 0.00165 -> blur 0.00034 (-79%) with contrib
  mean preserved 0.0883->0.0884, 854x480 SwiftShader.
  Evidence `build/eevee-probe-welcome*`, never
  preview/ledger. Detail: docs/EEVEE_PROBE_EXEC.md.
  Bloom+reflect round: `src/reflect_bloom.rt` CPU
  reference + constants single source, GPU extract
  (generic HDR soft-threshold + lower-threshold
  reflection term on max(scene − reflect_off, 0))
  -> 6-level bright pyramid convolve -> composite
  at scene `bloom=0.35` intensity, per factorial
  frame (on/planar-off/env-off/sharp/rough) in
  `src/welcome_bloom.rt`; reflection glow isolates
  on vs planar-off, roughness coupling measured
  sharp/blur/rough bright+glow peaks. Evidence
  `build/eevee-probe-welcome-bloom*` + side-by-side.
  Bright-core round: `src/reflect_core.rt` CPU
  reference + constants single source (fresnel gain
  2.4->2.7, floor env-spec gain 0.18->0.24,
  highlight-preserving planar sample 0->0.65 mixing
  the sharp lod-0 texel back only where the blurred
  sample is already bright), floor-mask HDR core
  stats per factorial frame in `src/welcome_core.rt`
  (on/planar-off/env-off/sharp/rough + refl-only +
  bloom composite). Diagnosis: capture panel peak
  ~2.85 suppressed mainly by fresnel x main scale
  (~0.51 mid-floor), blur second (logo mirror),
  env spec near-invisible at 0.18. Measured
  before->after (SwiftShader 854x480): on floor
  peak 2.303->2.628, p999 2.230->2.550, bright>1
  7934->9344px, floor mean 0.1363->0.1636, refl-only
  peak 2.218->2.505, env core delta p999
  +0.100->+0.140, bloom glow peak 1.756->1.994,
  halo 56662->57632px; byte floor-zone bloom max
  224.6->227.6 vs bob traced 228.3 (floor byte mean
  still above bob, registered residual). Evidence
  4-panel side-by-side (reflect+bloom | reflect
  no-bloom | bloom planar-off | bob traced) in
  `build/eevee-probe-welcome-sidebyside.png`.
  Convergence round: integrated reflection zone
  mean byte lum 51.2 vs bob traced 40 (+28%) and
  bloom composite floor p999 4.490 meant the mean
  overshot, not the peak; broad terms trimmed
  (fresnel gain 2.7->2.4, floor env-spec
  0.24->0.12, bloom reflection gain 1.4->0.85)
  with preserve 0.65->0.85 holding the bright
  core, visibility floors added to CPU selftest
  and the welcome factorial gates. Measured
  before->after (SwiftShader 854x480): floor mean
  0.1636->0.1239 (-24%), peak 2.628->2.305,
  bright>1 9344->7973px, refl-only mean
  0.0992->0.0894 (mirror streak retained, peak
  2.246), env delta p999 +0.140->+0.070 / bright
  +623->+345px (still > 0), bloom composite floor
  mean 0.2243->0.1644, p999 4.490->3.540, refl
  glow floor contrib +0.05896->+0.03872, CPU/GPU
  glow mean 0.06549/0.06510. Proxy floor byte
  mean stays above bob (planar-off alone 48.3 vs
  bob 39.3 in the y>=300 zone: diffuse/body +
  tonemap term, registered residual outside this
  line).
  Compose retest round: after the core/light/
  material/deferred/post/shader compose changes
  landed around it, the probe surface re-ran
  unchanged (selftest 86, welcome 11, gpu_probe 6,
  welcome sidecar byte-identical, floor linear
  mean 0.1239 / peak 2.305, bloom composite floor
  mean 0.1644 / p999 3.540, refl glow floor
  +0.03872 -- no reflection regression). Two
  evidence gaps fixed so the next compose change
  cannot kill the reflection unseen: the env-off
  factorial frame now lands as
  `build/eevee-probe-welcome-env-off.ppm` (before,
  only its mean lum was recorded), and
  `welcome_probe.ml` recomputes the byte
  floor-zone (y>=300) 2x2 planar/env factorial +
  bloom cells + bob traced cell every run,
  appends them to the sidecar, and gates byte
  visibility floors. Measured (SwiftShader
  854x480): on 71.00 / planar-off 48.59 /
  env-off 57.81 / both-off 34.92, planar +22.41,
  env +13.19, interaction -0.49, reflect+bloom
  73.01 (p999 221.1, max 221.4) vs bob traced
  39.59 (p999 207.1, max 228.3), bloom floor
  +2.02, bloom planar +24.41; negative probe
  (both-off substituted for on) trips the gate,
  exit 2. Eevee floor mean above bob remains the
  registered diffuse/tonemap residual.
  Diffuse/env + aniso GGX round: factorial
  decomposition showed both-off 34.92 already near
  bob 39.59 (planar alone +22.89, env alone
  +13.67) and an offline ACES+sRGB tonemap swap
  raised the zone mean 71.0 -> 83.4, so the excess
  was the floor env spec ignoring the scene
  environment intensity 0.25 (linear env term
  0.0379, ~6x diffuse, double-counted over the
  env-lit capture), fresnel gain 2.4 lifting the
  whole mid floor, and flat albedo*0.14 diffuse.
  Fixed: true Schlick gain 1.0, env spec x ENV_I,
  lit diffuse (direct lambert + atlas env
  irradiance x ENV_I x 0.35, reflect_core
  floor_diffuse mirror), CORE_BOOST 2.0 through
  the bright-only preserve weight (true Schlick
  alone dropped core peak 2.305 -> 0.920,
  bright>1 to 0). Anisotropic GGX planar blur
  landed in planar_blur.rt: 9 GGX-weighted taps
  along the capture-UV view-azimuth stretch
  direction (spacing 0.004 x stretch, stretch =
  clamp(1/cosView, 1, 4), minor-axis lod relieved
  0.5*log2(stretch)), CPU reference + selftest
  (kernel/stretch/constant invariance/spike
  elongation). Measured (SwiftShader 854x480):
  reflect+bloom byte floor zone 73.01 -> 57.38
  vs bob 39.59 (excess -47%), on 71.00 -> 55.39,
  planar contrib +18.45, env +4.88, p999 gap
  +77.9 (reflection plainly visible, not trimmed
  away); floor linear mean 0.1239 -> 0.0748,
  peak 1.730, bright>1 5303px; aniso gradient
  sharp 0.00103 -> blur 0.00077 -> rough 0.00068
  with contrib mean preserved 0.0609 -> 0.0618.
  Negative probes: fresnel gain 0 trips selftest,
  both-off-as-on trips the byte gate exit 2.
  Remaining gap vs bob is capture body/background
  brightness + evidence-tonemap distribution,
  registered residual. Detail:
  docs/EEVEE_PROBE_EXEC.md.
  Cubemap + GGX convolve rounds: true scene cubemap
  atlas (52.19) then GGX importance prefilter chain
  replacing box mips on analytic/scene/synthetic
  atlases (CPU+GPU same 64-sample sequence, mip4
  readback err mean 0.00017), body env-spec ENV_I
  factor restored, direct-light ambient floors
  removed as env-diffuse double count; reflect+bloom
  byte floor zone 52.19 -> 49.57 vs bob 39.59
  (excess -21%), planar +15.15, env +2.91, p999 gap
  +61.9, reflection plainly visible. Detail:
  docs/EEVEE_PROBE_EXEC.md.
  Capture-brightness round then 43.88 (excess
  +4.29). Coverage/lobe round: zone split showed
  excess concentrated x0-200 (50.0 vs bob 27.5,
  bright>100 5935 vs 30px) and foreground, body
  band already below bob. Root causes: clamp-to-
  edge sampler smeared capture edge texels over
  floor points outside the mirrored frustum, and
  env spec stacked at gain 0.12 over the planar
  mirror (double count). Landed in planar_blur:
  planar_coverage fade + coverage-weighted aniso
  taps (outside taps contribute nothing, full-
  weight normalisation), Smith G1 GGX lobe factor,
  aniso spacing derived from alpha=rough^2 /
  tan_half (welcome 0.0040, equals old calibration
  at this rough/fov, now scales), 4x4 GGX-kernel
  planar mip convolve replacing box (CPU+GLSL
  single source, constant invariant); env spec
  now fills only the uncovered fraction at gain
  1.0. Measured (SwiftShader 854x480):
  reflect+bloom zone 43.88 -> 42.61 vs bob 39.59
  (excess 4.29 -> 3.02, -30%), on 43.03 -> 41.80,
  planar +14.49, env +2.73, p999 gap +49.3,
  reflection plainly visible (panel streak +
  body/logo mirror; planar-off none), foreground
  bright>100 4110 -> 3203 vs bob 3218. Env p999
  delta honestly ~0 unstacked; env gates moved to
  mean/byte factorial. Negative probes: env gain
  1.2 trips selftest, bad ICD exit 3 BLOCKED no
  frame. Residual +3.02: left panel streak inside
  coverage brighter/narrower than bob's diffuse
  teal lobe + evidence tonemap; single-probe no
  parallax, SH/select/volume bake loud blocked.
  Parallax/zone round: single-probe box-projection
  parallax correction really executed (cubemap.rt
  CPU reference + GLSL single source, studio box
  [-3.4,-2.6,0]..[3.4,2.6,2.6], floor+body env
  specular re-aimed probe->box hit; parallax-off
  A/B twin delta abs mean 0.000185 / 5788 px,
  gate trips if correction dies). Zone excess
  root: emitter surfaces (softbox panels, logo,
  sparkles) were diffuse-lit on top of emissive
  (env-diffuse self-feedback through the scene
  atlas, panel radiance ~15% over emissive,
  desaturated) and borrowed body clearcoat;
  now emissive + env specular only
  (PANEL_DIFFUSE_WEIGHT=0 pinned), clearcoat
  body-only, minor-axis lobe widened (aniso relief
  0.5->0.25, preserve 0.85->0.5; zone-neutral
  redistribution, refl peak 0.588->0.552, gradient
  blur halved; stretch cap 2 measured worse,
  rejected). Measured (SwiftShader 854x480):
  reflect+bloom zone 42.61 -> 42.09 vs bob 39.59
  (excess 3.02 -> 2.50, -17%), on 41.43,
  planar +14.03, env +2.81, interaction +2.01,
  p999 gap +42.3, reflection plainly visible,
  planar-off none. Negative probes: panel diffuse
  weight 0.5 trips selftest, bad ICD exit 3.
  Residual +2.50: corner/foreground diffuse +
  env fallback and evidence-tonemap shadow lift
  (both-off corner byte 22.6 vs bob 12.2), streak
  still narrower/whiter than bob diffuse teal
  lobe; multi-probe select/influence, SH/volume
  bake loud blocked.

Energy-allocation round (line 4): floor albedo
was the Extract sRGB spelling #263034 used as
linear (~6.5x luminance over-read; material-line
caliber decodes Extract colours before the BxDF,
body gradient already linear) with gain 0.08
absorbing the colour-space error, pooling diffuse
foreground/corners (both-off corner 22.6 vs bob
12.2) while the body band sat below bob. Landed
srgb_decode3 single-source FLOOR_COL decode +
FLOOR_DIRECT_GAIN 1/pi (decode alone overshot
zone 35.12, gain sweep 0.16/0.24/1/pi measured),
bloom extraction energy partition (base/refl
parts extracted once, extract <= scene; old form
read 2.05 from a 1.2 texel), PANEL_ENV_SPEC_
WEIGHT=0 (emitter = emissive only). Measured
(SwiftShader 854x480): reflect+bloom zone
42.09 -> 39.02 vs bob traced 39.59 (excess
+2.50 -> -0.57, with left-over/centre-under
cancellation registered, not per-band pass),
on 38.36, planar +15.57, env +2.91, interaction
+2.42, p999 gap +42.0, reflection plainly
visible, planar-off none, selftest 114->116.
Negative probes: env-spec weight 0.5 / gain 0.08
trip selftest, bad ICD exit 3. Residual: left
streak/env fallback over, centre body-mirror
band under (-17.22), corner diffuse still over
bob, non-floor part albedo decode pending.

Decode + multi-probe select round (line 4):
non-floor part albedo/emissive and params colour
spellings (logo/softbox/eye/cheek/light colours)
now decode sRGB->linear once (soup build_soup +
params_glsl, srgb_decode3 single source; body
gradient pinned already-linear, BG raw registered
radiance proxy). Factorial: soup decode zone
39.02 -> 38.55, +params decode -> 37.85 (streak
band x150-300 +8.46 -> +6.44, panel saturation
toward bob teal; centre -17.22 -> -18.13, body
capture brightness is the centre term, not
colour space). Two-probe select really executed:
second true scene cubemap capture at (1.9,-0.6,
0.8) + GGX atlas, influence-blended with probe 1
in every env sample (specular + diffuse, each
box-parallax re-aimed from its own probe;
cubemap CPU weights + GLSL single source,
select-off A/B twin delta abs mean 0.000081 /
3141 px, gate trips at exactly 0 when probe 2
collapses onto probe 1). Measured (SwiftShader
854x480): reflect+bloom zone 37.96 vs bob traced
39.59, on 37.35, planar-off 22.16, env-off
34.60, both-off 21.69, planar +15.19, env
+2.75, interaction +2.28, bloom_planar +15.77,
p999 gap +39.8, reflection plainly visible,
planar-off none; bands x0-150 +10.28, x150-300
+6.45, centre x300-450 -17.90, corner-L still
over bob. Selftest 116->118, welcome checks
15->19, gpu_probe 6. Gates re-sized ~2/3 of
measured where decode removed over-read energy
(composite combined floor 0.02 -> 0.013, bloom
env-coupled floor 1e-5 -> 5e-6), registered.
Negative probes: soup decode revert trips
selftest, probe2=probe1 select delta exactly 0
trips gate, bad ICD exit 3 BLOCKED no frame.
Residual: left streak placement/width vs bob
diffuse lobe, centre body-mirror deficit (body
direct/env calibration + mirror placement),
corner diffuse over, BG env-skybox radiance
missing, SH extraction/volume bake blocked.

Env-skybox round (line 4): background was the
raw proxy flat BG*0.30 + 5% env leak while bob
traced background is directional (byte lum TL
52.6 vs 87.3 teal, TR 35.4 vs 66.6 warm,
top-mid 40.0 vs 58.0, right-mid 27.7 vs 65.3).
Landed src/skybox.rt: one directional env
definition (studio base + softbox lobes at
parsed light positions + front fill + floor
bounce, CPU mirror + GLSL single source) feeds
analytic atlas capture, background pass and fog
colour at the parsed env_intensity
(skyboxIntensity, environment=studio:0.25);
planar capture reads it at the ENV_I fraction
(halo reflects weakly), cubemap capture keeps
flat base (no lobe double-count), env-off arm
is exactly the old flat base. Factorial arms
measured and rejected: full skybox in capture
zone 37.96 -> 45.79 left +31.84; capture zero
env floor-mean delta 0.0027 under gate;
observer-parallax lobe centres top-mid
+43..+49; pow12 halo TL -0.05 but TR -34.73
zone 37.85; gain 0.353 TL +18.10 top +8.46.
Measured shipped (SwiftShader 854x480):
reflect+bloom zone 37.96 -> 38.03 vs bob
traced 39.59, on 37.42, planar-off 22.10,
env-off 34.60 and both-off 21.69 unchanged
(skybox isolated by env twins), planar +15.32,
env +2.83, interaction +2.41, bloom_planar
+15.90, p999 gap +39.8, reflection plainly
visible, planar-off none; bands x0-150 +11.17,
x150-300 +6.76, centre x300-450 -17.86,
x450-600 -8.40, x600-854 -0.33; background TL
+3.78, top-mid -1.48, TR -27.78, left-mid
-16.15, right-mid -38.24 vs bob. Selftest
118 -> 121, welcome checks 19, gpu_probe 6.
Negative probes: env-off/both-off cells
bit-identical to baseline, bad ICD exit 3
BLOCKED no frame (mtime unchanged). Residual:
warm right-edge halo missing (finite-panel fog
scatter / envAtlas asset, origin-centred env
radiance cannot reach it), centre body-mirror
-17.86, left streak +11.17, corner diffuse
over, SH extraction/volume bake blocked.

Halo-kernel round (line 4): the pow6 skybox lobe
was a kernel-width defect (TL/top-mid already on
bob traced, TR -27.78 / right-mid -38.24 in the
previous round's regions; any gain lift washes
the aligned TL). The skybox now reads the
prefiltered env: cos^p kernel p = 3 (GGX
equivalent of blur roughness 0.63,
p = 2/alpha^2 - 2) with energy-conserving
amplitude ENV_LOBE_GAIN * (p+1)/7 (hemisphere
integral of cos^p), peak drops / tails rise,
nothing injected; below the horizon only the
studio base mixes toward the floor bounce, the
lobes keep the halo (IBL form keeps the
whole-sum mix). Factorial: p = 2 TR -5.2 but
TL +3.8 -> -13.5 (rejected), p = 4 TL -2.4 /
TR -18.0 (rejected). Measured shipped
(SwiftShader 854x480): reflect+bloom zone
38.03 -> 38.01 vs bob traced 39.59, planar
+15.09, env +2.81, interaction +2.18,
bloom_planar +15.68, p999 gap +39.8, reflection
plainly visible, planar-off none; env-off
34.60 / both-off 21.69 unchanged. Background
byte lum TL 91.1 -> 80.2 (bob 87.3), top-mid
55.9 -> 63.8 (bob 58.4), TR 38.8 -> 54.8
(bob 66.6), right x700-854/y60-300 28.4 ->
34.9 (bob 55.9); floor bands x0-150 +11.2 ->
+8.9, centre x300-450 -17.8 unchanged.
Selftest 121 -> 122, welcome checks 19.
Residual: right warm halo still under (finite-
panel fog scatter / envAtlas asset), centre
body-mirror -17.8, top-mid +5.4 over, SH
extraction/volume bake blocked.

Panel-glare round (line 4): diagnosis first --
the warm panel projects off-frame at px
~(995, 69), so its bob-traced halo is
finite-panel fog in-scatter / glare centred
on the observer-to-panel direction; the
origin-centred env lobe cannot shape it
(warm origin dot 0.62 at TR / 0.55 at
right-mid, right columns flat 53-54 while
bob rises 45 -> 76 toward the edge, teal
origin tail over-lighting top-mid +5.3).
Wide observer kernels were rejected in the
skybox round (pow6/pow12 top wash); the
skybox lobe is now two-component: broad
origin kernel gain 0.257143 -> 0.10 plus
narrow observer-centred panel glare
cos^20 gain 0.15 (same panel colours /
emission, CPU + GLSL single source,
welcomeEnvSky(dir, obs); IBL atlas form
unchanged, glare gain 0). Total lobe energy
drops (0.10/4 + 0.15/21 = 0.032 vs 0.064):
concentration, never injection. Offline
background-pass simulation (validated
against measured TL/top-mid/TR within 0.1)
ranked splits: 0.20+0.10 best region sum
but top-mid further over bob (rejected),
0.257+0.05 / 0.15+0.15 / pure glare 0+0.20
worse (rejected). Measured shipped
(SwiftShader software Vulkan, not real GPU,
854x480): background TL 80.2 -> 80.5 (bob
87.3), top-mid 63.8 -> 61.7 (58.4), TR
54.8 -> 64.4 (66.6), right-top 52.3 ->
60.8 (63.3), right x700-854/y60-300 34.9 ->
37.3 (55.9, region includes dark floor);
floor-left +8.9 -> +8.4, centre -17.9
unchanged, reflect+bloom zone 38.01 ->
37.96 vs bob traced 39.59, planar +15.08 /
env +2.76 / interaction +2.17 /
bloom_planar +15.66 / p999 gap +39.8,
reflection plainly visible, planar-off
none (side-by-side visual check); env-off
34.60 / both-off 21.69 bit-unchanged.
Selftest 122 -> 123, welcome checks 19,
gpu_probe 6 green. Negative probes: glare
gain 0 trips selftest (panel glare shape),
bad ICD BLOCKED exit 3, frame mtime
unchanged. Residual: right-mid floor halo
-25.9 (reflected skybox at ENV_I fraction
in capture, not background), left-mid
-24.9, centre body-mirror -17.9, TL -6.8,
top-mid +3.3, SH extraction/volume bake
blocked; frames build/ only, bob traced
sole acceptance.

Reflected-skybox split round (line 4): the
planar capture read the WHOLE skybox at the
ENV_I fraction (env_intensity^2), starving
the far-floor mirror (left-mid background
-30.1 byte lum vs bob traced, right-mid
-25.2, centre -17.9) while the near left
streak already sat +8.4 over. The two
skybox components differ in kind: base +
broad lobe + front fill are a directional
radiance field and reflect at the same
skyboxIntensity they are seen at; the
narrow glare is fitted primary-ray fog
in-scatter and only re-scatters weakly.
Capture background/fog now read env_on 1/0
with glare_scale = env_intensity
(welcomeEnvSky(dir, obs, glareScale), CPU
skybox_reflect_radiance mirror, single
source; glare effective capture gain
unchanged 0.15*0.25*0.25). Factorial arms
rejected: whole-skybox full zone 43.03 /
left floor +17.9 (glare double-count),
whole-skybox 0.5 zone 39.84 / left +12.0 /
mid -24.9,-22.5 (cancellation), split
glare 0 zone 38.80 / left +10.7 / mid
-25.3,-23.3 (zero reflected in-scatter
under-reads halo). Measured shipped
(SwiftShader software Vulkan, not real
GPU, 854x480): reflect+bloom zone 37.96 ->
39.98 vs bob traced 39.59, on 39.38,
planar +17.10 / env +4.78 / interaction
+4.19 / bloom_planar +17.68 / p999 gap
+39.8, reflection plainly visible,
planar-off 22.28 none; env-off 34.60 /
both-off 21.69 bit-unchanged; left-mid
-30.1 -> -22.9, right-mid -25.2 -> -21.8,
right -18.6 -> -16.0, centre -17.9 ->
-17.2; regressions registered: left floor
x0-150 +8.4 -> +12.7, x600-854 +1.3 ->
+3.4 (broad reflection full-strength in
near floor too). Selftest 123 -> 124
(reflected split: capture below primary
toward glare, above old fraction x1.25,
env-off exact flat, glare 1 exact primary /
0 broad-only), welcome checks 19,
gpu_probe 6. Negative probes: glare_scale
1 in the capture form trips selftest
(reflected split), bad ICD BLOCKED exit 3,
frame mtime unchanged. Residual: left/right mid
halo still -22.9/-21.8 (volumetric
in-scatter / envAtlas asset), centre
body-mirror -17.2 (body-top itself -25.6
vs bob, direct/env calibration), TL -6.8,
top-mid +3.3, SH extraction/volume bake
blocked; frames build/ only, bob traced
sole acceptance.

Direct-specular round (line 4): diagnosis first,
reflect not trimmed. Baseline reproduced exact
(reflect+bloom zone 39.98 vs bob traced 39.59,
planar +17.10, env-off 34.60 / both-off 21.69);
centre x300-450 -17.2 byte lum, body-top
x400-550/y120-200 -34.2 (eevee 133,78,50 vs bob
162,114,76, brighter and desaturated), body-mid
-19.7, lower body already over, env contribution
on body-top only +3.3. Missing term: non-floor
shading had diffuse direct + env spec/diffuse
only, NO direct specular, while parsed body is
roughness 0.25 / clearcoat 0.6. Landed
`src/direct_spec.rt`: per parsed area light GGX
D x Smith G x Schlick F (F0 0.04 + clearcoat x
0.04), lobe broadened by emitter angular size
alpha_eff^2 = alpha^2 + r^2/d^2 (finite panel,
no point-light D peak), allocation matched to
the diffuse budget (pi F D G/(4 ndv) x weight x
emit x att x body visibility), CPU mirror +
GLSL single source, emitter-gated, floor
excluded (planar streak already carries it).
Eevee GPL nothing copied. Factorial gain
(SwiftShader software Vulkan, not real GPU,
854x480): 0.35 body-top -30.4 / centre -16.7 /
zone 40.32; 1.0 body-top -25.4 / centre -16.0 /
zone 40.84 but lower body over +15.5 (rejected);
shipped 0.6 body-top -28.3, body-mid -16.8,
centre x300-450 -17.2 -> -16.5, x450-600
-7.6 -> -5.2, orange-mask lum 85.8 -> 89.4
(bob 100.6), reflect+bloom zone 39.98 -> 40.53
vs bob 39.59 (zone over is the left streak
+12.7, unchanged by this term), planar +17.57,
env +4.77, p999 gap +37.7, reflection plainly
visible, planar-off none (side-by-side visual
check). Selftest 124 -> 128, welcome checks 19,
gpu_probe 6 green. Negative probes: gain 0
trips selftest (direct spec base magnitude),
bad ICD BLOCKED exit 3, frame mtime unchanged.
Residual: body-top still -28.3 (direct diffuse /
gradient-texture calibration, texture sampling
loud blocked), centre -16.5, left streak +12.7,
mid halo -15.1/-19.8, SH extraction/volume
bake blocked; frames build/ only, bob traced
sole acceptance.

## SH extraction true execution (line 4)

Diagnosis: baseline exact (selftest 128, welcome
19, zone 40.53 vs bob 39.59, planar +17.57);
floor zone converged, upper frame not (full
57.6 vs bob 70.4, upper 67.8 vs 88.9, body-top
65.7 vs 95.2). Env diffuse was an atlas
roughness-0.7 sample (prefiltered radiance, not
irradiance) x ENV_I 0.25 x 0.35 -- captured
scene radiance attenuated as studio env.
Landed src/sh_extract.rt: L0+L1 SH projection
of both probes' true cubemap faces (per-texel
solid angle), E(n) cosine-lobe factors,
diffuse = albedo x (E/pi) x SH_DIFFUSE_GAIN,
influence-blended, env-off exactly zero; CPU +
GLSL single source, Eevee GPL nothing copied.
Extracted E/pi up/down 0.0478/0.0308 (probe 1),
0.0617/0.0393 (probe 2). Factorial (SwiftShader
software Vulkan, not real GPU): gain 0.6 zone
41.03, gain 1.0 zone 41.46/body-top 66.5 but
cornerL +14.7 (near-uniform SH lifts already-
over floor corners; single capture, no
occlusion) -- rejected. Shipped 0.35: zone
40.53 -> 40.76 (+0.23 registered), planar
+17.36, env +5.00, env-off/both-off byte-exact
unchanged, body-top 65.9, full 57.7, reflect
plainly visible. Selftest 128 -> 133, welcome
19 -> 21, gpu_probe 6 green. Negative probes:
gain 0 trips selftest, bad ICD BLOCKED exit 3.
Residual: body-top -29.3, centre -16.4, left
streak +12.9, mid halo -15.0/-19.6, SH spatial
variation (volume probe), mix-to-SH specular,
sunlight extraction, volume bake blocked;
frames build/ only, bob traced sole acceptance.

## Env-spec fresnel round (line 4)

Diagnosis: baseline exact (selftest 133, welcome
21, reflect+bloom zone 40.76 vs bob traced 39.59,
planar +17.36, env +5.00); centre x300-450 floor
band -16.4 byte lum, body-top -28.1, body env
contribution only +3.1 there. The body env-spec
weight was a constant (F0 0.04 + clearcoat x 0.10,
x ENV_I = 0.025) head-on and at the silhouette
alike -- no grazing reflection on the body rim/top
edge or their planar-capture mirror. Landed
src/env_spec.rt: roughness-aware Schlick
F = F0 + (max(1 - rough, F0) - F0) (1 - ndv)^5
(prefiltered atlas already spreads the lobe, so
the grazing cap is 1 - rough, not 1), head-on
identical to the old constant, roughness 1 never
above F0, body grazing 0.75 x ENV_I = 0.1875
(7.5x head-on); CPU + GLSL single source, main /
planar capture / cubemap captures share the raster
shader, emitter gate unchanged, Eevee GPL nothing
copied. Measured (SwiftShader software Vulkan, not
real GPU, 854x480): reflect+bloom zone 40.76 ->
40.80 vs bob 39.59 (small zone regression
registered; the term lands on body/centre, not the
already-over left streak, which is unchanged
+12.9), on 40.16 -> 40.20, planar +17.36 ->
+17.38, env +5.00 -> +5.04, interaction +3.98,
p999 gap +37.9, reflection plainly visible,
planar-off none (side-by-side visual check);
env-off 35.16 / both-off 21.76 byte-identical to
baseline (isolation), composite max byte delta
+24 at the rim; centre -16.4 -> -16.3, x450-600
-4.9 -> -4.7, body-top -28.1 -> -27.7, full
57.69 -> 57.72 vs bob 70.40. Selftest 133 -> 134,
welcome 21, gpu_probe 6 green. Negative probes:
constant-cap regression trips selftest (env spec
fresnel), bad ICD BLOCKED exit 3, frame mtime
unchanged. Residual: centre -16.3 (body direct/
gradient calibration), body-top -27.7, left streak
+12.9, right-mid halo -15.8, SH spatial variation /
mix-to-SH specular / volume bake blocked, real GPU
unverified; frames build/ only, bob traced sole
acceptance.

## Superellipsoid body occluder round (line 4)

Diagnosis: baseline exact (selftest 134, welcome
21, reflect+bloom zone 40.80 vs bob traced 39.59,
planar +17.38, env +5.04); centre x300-450
-16.3, body-top -29.0, right-mid halo -16.7,
left floor x0-150 +12.9 byte lum. Body regions:
front already over bob (ratio 0.92-0.98), top
under (1.10-1.23), side under (1.36-1.45) --
not a gain defect. The direct-light occluder
was an AABB widened to 0.56 x/y for turn-clip
yaw; its square corners false-shadowed the
body's own rounded corners: side-front point
visibility toward front fill 0.25 / warm
softbox 0.76, top-front edge 0.80. Also
diagnosed: bob panel sits x280-320 vs ours
x160-200 (scene softbox at -2.7 vs upstream
-1.9; acceptance preview predates the scene
move), so part of the centre/streak offset is
scene-version skew, registered, not chased by
moving panel/camera. Rejected arms: aniso lod
relief 0.25->0 (zone 40.82, bands unchanged),
HG phase glare (washes top-mid), penumbra
chord 0.35->0.18 (zone 42.01 vs 42.06).
Landed: occluder is the body's own
superellipsoid implicit form (centre
(0,0,0.48), half 0.5, exponent 2/0.38 from
gen.ml e=0.38), chord sampled 32x with smooth
inside weight, CPU + GLSL single source in
reflect_core, Eevee GPL nothing copied.
Measured (SwiftShader software Vulkan, not
real GPU, 854x480): reflect+bloom zone
40.80 -> 42.06 vs bob 39.59 (zone regression
registered: centre/right floor mirror and
floor diffuse rise with the un-shadowed body;
left streak +13.0 unchanged is the overage),
on 41.46, planar-off 23.72, env-off 36.49,
both-off 22.69, planar +17.74, env +4.98,
interaction +3.94, p999 gap +37.9, reflection
plainly visible, planar-off none (side-by-side
visual check); centre -16.3 -> -12.5,
x450-600 -4.7 -> -1.5, body-top -29.0 ->
-24.4, full -12.7 -> -11.6, right-mid -16.4.
Selftest 134 -> 135, welcome 21, gpu_probe 6
green. Negative probes: occluder half revert
to 0.56 trips selftest (superellipsoid
occluder), bad ICD BLOCKED exit 3, frame
mtime unchanged. Residual: centre -12.5
(panel scene-version skew + body calibration),
body-top -24.4, left streak +13.0, right-mid
halo -16.4, clip-yaw occluder/soup unyawed,
SH spatial variation / mix-to-SH specular /
volume bake blocked, real GPU unverified;
frames build/ only, bob traced sole acceptance.

## Finite-panel direct quadrature round (line 4)

Diagnosis: baseline exact (selftest 135, welcome
21, reflect+bloom zone 42.06 vs bob traced 39.59,
planar +17.74, env +4.98); centre x300-450
-12.5, right-mid halo -16.4, left floor +13.0,
body-mirror core already over bob (+8.4).
Offline form-factor audit: direct diffuse/spec
read the 0.5x2.0 rect panels as a point at the
centre -- over-reading floor beside a panel
(floor-left diffuse factor 0.86 point vs 0.76
integrated) and under-reading surfaces the
panel ends reach (body-top warm 0.086 -> 0.105,
far right floor 0.30 -> 0.33, body-right warm
specular 0.025 -> 0.034). Rejected arms:
capture glare_scale 0.5 (centre/right-mid up
but left floor +14.9, zone 43.13, spatial
cancellation); finite-panel glare taps (primary
right-upper -2.0 -> -3.0, centre unchanged);
spec-only taps (zone 42.01). Landed
src/panel_taps.rt: Simpson quadrature along the
panel long axis (taps at +-size_y/2 parsed from
the scene, weights 1/6-4/6-1/6 sum exactly 1)
shared by direct diffuse (reflect_core) and
direct specular (direct_spec), CPU + GLSL
single source, occlusion at panel centre
(per-tap visibility registered), half_height 0
= point form exactly. Eevee GPL nothing copied.
Measured (SwiftShader software Vulkan, not real
GPU, 854x480): zone 42.06 -> 41.66 vs bob
39.59, on 41.06, planar-off 23.21, env-off
35.95, both-off 22.16, planar +17.74 ->
+17.85, env +5.11, interaction +4.06, p999 gap
+37.9 -> +38.9, reflection plainly visible,
planar-off none; left floor +13.0 -> +12.7,
right-floor +3.8 -> +3.4, body-mirror +4.4 ->
+3.8 (overage toward bob), centre -12.5 ->
-13.0 and right-mid -13.8 -> -14.0 registered
regressions (point diffuse over-read was
compensating the missing reflected halo there;
centre deficit is largely the registered panel
streak scene-version skew). Selftest 135 ->
140, welcome 21 green. Negative probes:
half_height 0 point-form collapse + tap
reversion trips finite-panel diffuse/spec
checks, bad ICD BLOCKED exit 3, frame mtime
unchanged. Residual: centre -13.0, right-mid
halo -16.4, left streak +12.7, per-tap
visibility / panel width-axis quadrature / SH
spatial variation / mix-to-SH specular / volume
bake blocked, real GPU unverified; frames
build/ only, bob traced sole acceptance.

## Area-quadrature + per-tap visibility round (line 4)

Diagnosis: baseline exact (reflect+bloom zone
41.66 vs bob traced 39.59, planar +17.85, env
+5.11, interaction +4.06; centre x300-450
-13.0, left floor +18.2, right-mid halo -11.8,
fg-centre +15.6 byte lum). The finite-panel
form was still 1D: the 3.0-wide front fill read
as a centre column, and occlusion was evaluated
at the panel centre only (registered residual).
Offline form-factor audit: tensor-product
Simpson over both panel axes (3x3 taps, weights
outer product sum 1, half_width = parsed
size_x/2) moves front-fill energy centre ->
sides (fg-centre direct -4.6%, body-front
-4.5%, body sides +3.5%, fg corners +3.6%
registered regression); per-tap body visibility
lets panel ends see past the body (far-centre
floor behind the body direct +10.9%).
Landed: panel_right/panel_tap_pos2 in
panel_taps.rt shared by direct diffuse
(direct_light.rt, split out of reflect_core.rt
at the 1000-line cap, re-exported) and direct
specular, CPU + GLSL single source, exact
segment-box early-out in body_visibility
(nonzero weight needs |coord| < 0.509; box
0.52 miss = visibility exactly 1; vectorised
slab form -- dynamic vec indexing segfaulted
SwiftShader). Eevee GPL nothing copied.
Measured (SwiftShader software Vulkan, not
real GPU, 854x480): zone 41.66 -> 41.31 vs bob
39.59, on 41.06 -> 40.72, planar-off 23.21 ->
22.82, env-off 35.95 -> 35.60, both-off 22.16
-> 21.79, planar +17.85 -> +17.90 (reflection
not trimmed), env +5.12, interaction +4.08,
p999 gap +38.9 -> +41.9, planar-off no
reflection (bloom-planar-off p999 102.0 vs
on 155.7); body-mirror +16.9 -> +15.2,
fg-centre +15.6 -> +14.6, left +18.2 -> +18.1,
right +2.4 -> +2.3 toward bob, centre -13.0 ->
-14.2 and full -11.8 -> -12.1 registered
regressions (centre deficit is the registered
panel-streak scene-version skew; centre-column
diffuse was compensating it), right-mid halo
-11.8 unchanged. Selftest 140 -> 142, welcome
21, gpu_probe 6 green. Negative probes:
width-axis reversion trips panel area
quadrature, centre-vis reversion trips reflect
core area quadrature, bad ICD BLOCKED exit 3
frame mtime unchanged. Residual: centre
-14.2, right-mid halo -11.8, left streak
+18.1, SH spatial variation / mix-to-SH
specular / volume bake blocked, real GPU
unverified; frames build/ only, bob traced
sole acceptance.

Volume-bake round (line 4): diagnosis first --
baseline exact reflect+bloom zone 41.31 vs bob
traced 39.59 planar +17.90 env +5.12, bands
x0-150 +12.6 / x150-300 +8.4 / centre -14.2 /
right-mid halo -12.8 byte lum; env diffuse was a
two-probe influence blend of L0+L1 SH, two points
for a spatial irradiance field (probe E/pi up
already 0.0478 vs 0.0617). Landed
`src/volume_bake.rt` + `src/welcome_volume.rt`:
3x2x2 irradiance grid (x[-1.8,1.8] y[-1.9,-0.9]
z[0.3,0.9]), every node a true scene cubemap
capture (6x48^2, env off in faces, single
bounce) projected to L0+L1 SH, shDiffuse
trilinear tent blend (clamped local, unrolled,
no dynamic indexing) at the same E/pi x
SH_DIFFUSE_GAIN; sphere probes keep specular
select/parallax, volume carries diffuse only.
Node E/pi up min 0.0412 max 0.0881 spread
0.0469 (gate > 0.005, collapsed bake loud).
Measured (SwiftShader software Vulkan, not real
GPU, 854x480): zone 41.31 -> 41.38 vs bob 39.59
(+0.07 registered small regression; diffuse term
is small, the gain is the spatial mechanism),
on 40.72 -> 40.79, planar-off 22.82 -> 22.96,
env-off 35.60 / both-off 21.79 bit-unchanged,
planar +17.83, env +5.19, interaction +4.01,
p999 gap +41.9, reflection plainly visible,
planar-off none; centre band -14.2 -> -14.1,
other bands unchanged. Selftest 142 -> 147,
welcome checks 21 -> 22, gpu_probe 6 green.
Negative probes: uniform weights trip volume
spatial gradient, bad ICD BLOCKED exit 3 frame
mtime unchanged. Cost registered: 72 face
captures raise welcome shader lowerings
86 -> 305 (no module cache), runtime ~4x.
Residual: centre -14.1 (panel scene skew), left
streak, right-mid halo -12.8, surfel bake /
mix-to-SH specular / sunlight extraction
blocked, no volume visibility/offset, real GPU
unverified; frames build/ only, bob traced sole
acceptance.

Bloom-pyramid filter round (line 4): diagnosis
first -- baseline sidecar zone 41.38 vs bob traced
39.59, glow mean 0.02783 peak 0.6902 halo_px
41830, right-mid halo -12.8; pyramid was 2x2 box
downsample (single bilinear fetch) + single
bilinear textureLod per level, kernel hard-cut at
the texel footprint. Landed in reflect_bloom.rt
(CPU+GLSL single source): binomial [1,3,3,1]/8
4x4 downsample + 3x3 tent [1,2,1]/4 composite
upsample, energy-conserving, no intensity/weight
trim. Measured (SwiftShader software Vulkan, not
real GPU, 854x480, welcome checks 22): glow mean
0.02789, peak 0.6715, halo_px 52959,
floor_halo_px 24161, refl floor contrib +0.00361
held, zone 41.38 -> 41.59 (+0.21 regression
registered, bloom_floor +0.60 -> +0.80), factorial
on/planar-off/env-off/both-off bit-unchanged,
planar +17.83 env +5.19 interaction +4.01,
reflection plainly visible, planar-off none
(p999 102.1 vs 155.0); bands +12.85/+8.94/centre
-14.13/-1.98/+3.37. Selftest 147 -> 149,
gpu_probe 6 green. Negative probes: box/bilinear
reversion trips tent halo width selftest, bad ICD
BLOCKED exit 3 frame mtime unchanged. Residual:
centre -14.1, left streak, right-mid halo still
short, surfel/mix-to-SH/sunlight blocked, real
GPU unverified; frames build/ only, bob traced
sole acceptance.

Mix-to-SH specular round (line 4): diagnosis first --
baseline selftest 149, zone 41.59 vs bob 39.59,
factorial 40.79/22.96/35.60/21.79. CPU sample_probe
blends atlas toward SH E/pi at roughness 0.7-0.9
(mip chain built to 0.7), but every GPU env-spec
read clamped lod at 0.7 and never mixed
(gpu_shaders loud blocked; welcome select same),
so rough 0.95 read the rough-0.7 texel. Landed
env_spec env_spec_mix CPU + envSpecMix GLSL single
source; welcome floor/body mix toward volume
shDiffuse E/pi, gpu sweep 0 -> 0.95 vs sample_probe.
SwiftShader software Vulkan: sample err mean
0.00018 max 0.0008, max lum gpu=cpu 0.977,
rough>0.9 1872px mean |mixed-clamp| 0.08665, gpu
checks 6 -> 7, reflect contrib 0.1159 held. Welcome
roughness <= 0.6, mix exactly 0: checks 22,
zone/factorial/glow bit-unchanged (md5 identical,
41.59 vs bob 39.59, planar +17.83 env +5.19,
planar-off p999 102.1 vs 155.0), reflect untrimmed.
Selftest 149 -> 150; atlas-only reversion trips
mix selftest, bad ICD BLOCKED exit 3 mtime held;
welcome segfault x2 memory pressure, attempt3 ok.
Residual centre -14.1, left streak, right-mid halo,
surfel/sunlight/volume-visibility blocked, real GPU
unverified; build/ only, bob sole acceptance.

Volume visibility/offset round (line 4): diagnosis
first -- baseline exact selftest 150, zone 41.59 vs
bob traced 39.59, planar +17.83 env +5.19, bands
+12.85/+8.94/centre -14.13/-1.98/+3.37, right-mid
halo -13.24. Volume diffuse was plain trilinear at
the surface point: camera-side grid clamped, nodes
behind the body leaked into floor/body diffuse.
Landed volume_bake.rt CPU+GLSL single source:
sample offset along normal 0.15 (0.25 x min grid
spacing), per-node tent weight x analytic ellipsoid
segment visibility (direct-light occluder centre/
half/penumbra; ellipsoid inscribes superellipsoid,
corner under-occlusion registered; 32-sample pow
form segfaulted SwiftShader at composite twice),
renormalised over visible weight (constant grid
exact, all-occluded plain fallback), legacy A/B
twin variant. Eevee GPL/BSL nothing copied.
Measured (SwiftShader software Vulkan, not real
GPU, 854x480): vis delta mean -0.000011 abs mean
0.000011 px 12807, zone 41.59 -> 41.58 vs bob
39.59, planar +17.83 held, env +5.18, p999 gap
+41.9, reflection plainly visible, planar-off
none, bloom glow 0.02789/halo 52959 held;
env-off/both-off md5 bit-unchanged; bands centre
-14.13/left streak unchanged, x450-600 -2.00 and
right-mid -13.27 small regressions registered
(leak removal darkens, diffuse term small).
Selftest 150 -> 152, welcome checks 22 -> 23,
gpu_probe 7 green. Negative probes: offset 0
trips selftest, bad ICD BLOCKED exit 3 mtime held.
Residual centre -14.13, left streak, mid halo,
zone +2.00, surfel/sunlight blocked, real GPU
unverified; build/ only, bob sole acceptance.

GGX pdf-lod footprint round (line 4): diagnosis
first -- registered "no pdf lod bias": at mip
3/4 roughness one importance sample represents
16-60x a 128^2 octahedral texel of solid angle
(Omega_s = 1/(N pdf), pdf = D(h)/4) yet
point-fetched mip 0, aliasing the panel edge
into the rough mips. Landed ggx_convolve.rt
CPU+GLSL single source (GPL/BSL nothing
copied): per-sample 4-tap diagonal footprint,
radius 0.5*2^lod-0.5 texels, lod =
clamp(0.5 log2(Omega_s/Omega_p), 0, 4), manual
mip footprint (source view is mip 0 only,
target mips share the image); mip-1 lod exactly
0, rough 0.35 lod ~0.97, 0.7 ~2.97. Selftest
152 -> 154 (lod form + oracle: 64-sample
footprint RMS vs 8192-sample reference beats
64-sample point on a spike field). Measured:
CPU sun rough0.35 2.501 -> 2.529, rough0.7
0.764 -> 0.743; gpu_probe 7 green (SwiftShader
software Vulkan, not real GPU), convolve mip4
err mean 0.00103 (seam clamp-vs-fold taps,
registered), reflect contrib 0.1159 held;
welcome atlas peak mip0 2.649/mip1 1.779/mip4
0.161 mean 0.0423/0.0421/0.0431. Welcome main
frame segfaulted at the composite draw x3
under 8-line memory pressure, same point on
the pre-change baseline -- welcome checks/zone
unverified this round, not faked. Negative
probes: radius 0 trips selftest, bad ICD
BLOCKED exit 3 mtime held. Residual centre
-14.13, left streak, surfel/sunlight blocked,
real GPU unverified; build/ only, bob traced
sole acceptance.

Planar projective footprint round (line 4):
diagnosis first -- baseline exact selftest 159,
reflect+bloom zone 41.58 vs bob traced 39.59,
planar +17.83, bands x0-150 +12.86 / x150-300
+8.94 / centre x300-450 -14.13 / x450-600
-2.00 / x600-854 +3.36 byte lum. The floor
blur was distance-blind: lod from roughness +
camera distance, aniso spacing from the GGX
lobe at infinity, so the body mirror at floor
contact blurred as much as the softbox streak
metres past the reflector. Landed
`src/planar_projective.rt` CPU + GLSL single
source: planar capture alpha now stores inverse
mirrored-camera distance (geometry 1/dist,
background exactly 0 = infinity, RGB capture
md5 unchanged), floor footprint factor
f = 1 - d*invD (mirrored camera / reflector /
reflected surface collinear on the centre ray;
cone angular radius scales by f), lod shifts
log2(f), tap spacing scales f, f=1 background
is the old infinity form exactly. Eevee
GPL/BSL nothing copied. Measured (SwiftShader
software Vulkan, not real GPU, 854x480):
projective A/B delta mean +0.000406 abs mean
0.000627 px 14228 (gate floors ~55%), checks
32 -> 33, reflect+bloom zone 41.58 -> 41.75
vs bob 39.59 (+0.17 registered regression;
sharpening raises streak peak more than
centre), on 40.78 -> 40.91, planar-off 22.95 /
both-off 21.79 / sharp / capture RGB /
projective-off twin all md5 bit-identical to
baseline (legacy form exact), planar contrib
+17.83 -> +17.96, env +5.17, interaction
+4.00, p999 gap +41.9, reflection plainly
visible (reflect px orange 18363 -> 20416,
teal 11716 -> 12016; planar-off none,
side-by-side visual check), floor gradient
blur 0.00003 -> 0.00005, core p999 0.520 ->
0.560 (sharp 0.570); bands centre -14.13 ->
-13.93 toward bob, x150-300 streak +5.21 ->
+5.73 composite away (panel surface f is
also small; factor does not discriminate
panel from body, registered), x0-150 +12.63
unchanged. Selftest 159 -> 164. Negative
probes: factor-form revert trips selftest,
bad ICD BLOCKED exit 3 frame mtime unchanged.
Residual: centre -13.93, left streak, zone
+2.16, depth-edge bleeding at silhouettes
(bilinear inv-depth), surfel/sunlight blocked,
real GPU unverified; frames build/ only, bob
traced sole acceptance.

Per-tap projective lod round (line 4): diagnosis
first -- baseline exact selftest 164, zone 41.75
vs bob traced 39.59, centre -13.93, planar-off
22.95. The projective factor was read once at
the centre UV and its lod offset spent on all 9
aniso taps, so a kernel straddling a silhouette
gave background taps beside the body mirror the
contact-sharp lod (depth-edge bleeding, the
registered residual) and body taps beside a
background centre the blurred lod. Landed
planar_projective projective_tap_lod CPU +
projectiveTapLod GLSL single source: each tap
resolves f = 1-d*invD from its own capture
inverse depth and spends log2(f_tap) on its own
lod over the pre-projective base lod; kernel
spacing stays the centre factor (tap placement
is the centre cone's); uniform depth equals the
centre form exactly. Eevee GPL/BSL nothing
copied, no panel/camera move, reflect untrimmed.
Measured (SwiftShader software Vulkan, not real
GPU, 854x480, welcome checks 33): projective
delta vs off abs mean 0.000627 -> 0.000660 px
14228 -> 15190; zone reflect+bloom 41.75 ->
41.76 vs bob 39.59 (+0.01 registered; edge-only
redistribution, centre band +0.02 byte toward
bob on the same-metric baseline diff), on 40.91,
planar-off 22.95 / projective-off 40.78 /
both-off 21.79 md5 bit-identical to baseline
(legacy twins exact), planar +17.96 env +5.17
interaction +4.00, p999 gap +41.9, reflection
plainly visible (panel streak + body mirror,
side-by-side), planar-off none (bloom p999
102.0 vs on 155.0), bloom glow mean 0.02801
halo 53654 nonzero. Bloom roughness gate
re-sized honestly: floor glow mean sharp/on
inverts 0.09% (0.006333 vs 0.006339, mean not
monotone under depth-aware redistribution), band
0.5%, on > rough strict kept. Selftest 164 ->
165, gpu_probe 7 green reflect contrib 0.1159.
Negative probes: tap-depth-blind form trips
selftest (planar projective tap lod, exit 1,
restored); bad ICD BLOCKED exit 3 frame mtime
unchanged. Three welcome attempts segfaulted in
SwiftShader at varying draws (8-line memory
pressure, composite 26706 words with per-tap
fetches) before the green run, registered.
Residual: centre -13.9 (panel scene skew), left
streak, zone +2.17, mip-chain colour bleeding
across silhouettes at high tap lod (no
edge-aware mip), CPU covered-chain mirror has
no alpha channel and stays centre-lod,
surfel/sunlight blocked, real GPU unverified;
frames build/ only, bob traced sole acceptance.

Coverage-partition round (line 4): diagnosis
first -- baseline exact selftest 165, welcome
33, reflect+bloom zone 41.76 vs bob traced
39.59, planar +17.96 env +5.17 interaction
+4.00; bands y>=300 bloom vs bob x0-150 +12.9
/ x150-300 +9.6 / centre x300-450 -13.9 /
x450-600 -1.9 / x600-854 +3.4 byte lum. Left
band both-off 15.70 already on bob 16.33, so
the excess is planar+env stacking
(interaction +8.6 there), not base diffuse.
One stacking term was a true partition
defect: the CPU covered sample
(sample_aniso_chain_covered) returns the
tap-weighted covered fraction and the caller
fills exactly the complement from env, but
the GPU face weighted the env fallback (and
sharp preserve) by the CENTRE UV coverage
while the reflected sum carried per-tap
coverage -- near the capture border the two
disagree and where tap fraction exceeded
centre coverage the specular lobe counted
twice (env-lit capture reflection plus env
fallback over the same solid angle). Landed
planar_blur env_fallback_weight (covered +
fallback = 1 exactly, CPU + GLSL anisoCov
accumulation single source): env fallback
and sharp preserve weight by tapCoverage;
partition-off twin keeps the legacy centre
form. bloom_extract_glsl moved to
reflect_bloom (1000-line split, same GLSL).
Eevee GPL/BSL nothing copied, no panel/camera
move, reflect untrimmed. Measured
(SwiftShader software Vulkan, not real GPU,
854x480): partition delta mean -0.000006 abs
mean 0.000012 px 535 -- the border
population only, centre fade already wide,
so the defect was real but small and is NOT
the left-band excess; zone reflect+bloom
41.76 -> 41.75 vs bob 39.59, on 40.91,
planar-off 22.95 -> 22.97, env-off 35.74,
both-off 21.79 md5 bit-identical,
partition-off md5 = baseline composite
exact (legacy form), planar +17.94 env
+5.17 interaction +3.98 bloom_planar +18.67
p999 gap +41.9, reflection plainly visible,
planar-off none, bloom glow mean 0.02800
halo 53592 nonzero; bands unchanged within
0.02 (left +12.9, centre -13.9). Selftest
165 -> 166, welcome checks 33 -> 34.
Negative probes: env_fallback_weight
constant 1.0 trips selftest (planar coverage
partition, exit 1, restored), bad ICD
BLOCKED exit 3 frame mtime unchanged.
Residual: left-band excess is the env-fed
capture skybox reflection (planar alone
+3.4 there, +12.0 with env in capture;
fitted halo radiance reflecting at full
strength where bob traced is dark),
centre -13.9 panel scene skew, zone +2.16,
mip-chain colour bleeding across
silhouettes, surfel/sunlight blocked, real
GPU unverified; frames build/ only, bob
traced sole acceptance.


Capture-halo split round (line 4): diagnosis
first -- baseline selftest 166, welcome 34,
reflect+bloom zone 41.75 vs bob traced 39.59,
bands y>=300 bloom vs bob x0-150 +12.9 /
x150-300 +9.6 / centre x300-450 -13.9 /
x450-600 -1.9 / x600-854 +3.4 byte lum; left
both-off 15.70 on bob 16.33, planar alone
+3.4 there, env-in-capture interaction +8.6.
The broad pow3 skybox lobe is fitted primary-
ray halo (panel fog in-scatter), not scene
radiance, and panel geometry is already in
the planar capture at full emissive radiance:
reflecting the broad halo at full
env_intensity counted panel energy twice
over the left floor. Offline floor-mirror
simulation ranked forms: sharp IBL lobe in
capture reads 3x broad on the left band
(rejected); broad+glare both scaled by
env_intensity in capture (base/front radiance
field full, fitted halo env_intensity^2
effective, no new constant) cuts left ~8
byte. Landed skybox skybox_env_radiance_halo
CPU + welcomeEnvSky haloScale GLSL single
source; capture background/fog halo =
env_intensity, legacy twin capture broad-full
exact (halo-legacy zone 40.91 = baseline
composite, planar-off 22.97 / env-off 35.74 /
both-off 21.79 unchanged). WelcomeStats moved
to welcome_chain, make_capture helper (1000-
line rule). Eevee GPL/BSL nothing copied, no
panel/camera move, reflect untrimmed.
Measured (SwiftShader software Vulkan, not
real GPU, 854x480): halo A/B delta mean
-0.003148 abs 0.003148 px 183531 (pure
darkening), zone reflect+bloom 41.75 ->
39.42 vs bob 39.59 (-0.17), on 40.91 ->
38.54, planar +17.94 -> +15.56, env +5.17 ->
+2.80, interaction +3.98 -> +1.61, halo
-2.37 byte; bands left +12.9 -> +8.1,
x150-300 +9.6 -> +7.2, centre -13.9 -> -14.7
(registered worsening, body-mirror/panel
skew), x450-600 -2.6, right +3.4 -> +0.6;
p999 gap +41.9, reflection plainly visible
(refl peak 0.578, planar-off bloom p999
102.0 vs on 155.0, no reflection planar-off),
bloom glow mean 0.02800 halo 53566 nonzero;
env-coupled bloom floor glow fell to
4.83e-6, gate floor re-sized to half of
measured (same sizing rule, dead env still
trips). Selftest 166 -> 167, welcome checks
34 -> 35, gpu_probe 7 green. Baseline +
two halo attempts segfaulted in SwiftShader
at composite/variant draws under 8-line
memory pressure (available <0.5G, same point
pre-change), green on retry, registered.
Negative probes: halo scale revert to 1.0
trips selftest (skybox reflected split,
exit 1, restored); bad ICD BLOCKED exit 3
frame mtime unchanged. Residual: left +8.1
(env geometry/base/front in capture +
planar-alone +2.8), centre -14.7 panel scene
skew, zone -0.17, mip-chain colour bleeding
across silhouettes, envAtlas floor face flat
diffuse in cubemap capture, surfel/sunlight
blocked, real GPU unverified; frames build/
only, bob traced sole acceptance.

Floor direct-spec A/B round (line 4): diagnosis
first -- baseline exact selftest 167, welcome
35, reflect+bloom zone 39.42 vs bob traced
39.59, bands y>=300 x0-150 +8.1 / x150-300
+7.2 / centre x300-450 -14.7 / x450-600 -2.6 /
right +0.6 byte lum. Cell map: bob teal column
x275-325 peak byte ~169 (floor bright>150 px
7055, centroid x338) where eevee reads ~24
(bright px 1, streak peak ~115 at the geometric
mirror point px197); body bbox identical both
frames (orange x322-575), bob panel column
x~280 vs parsed panel projection px177, so the
centre column is panel scene skew plus specular
radiance the planar capture cannot carry
(capture panel emissive 3 vs parsed area-light
intensity 70). Offline direct-lobe simulation
(direct_spec form, floor rough 0.07, panel taps):
factor 0.85 at the mirror floor point, 0.057 at
the centre-column point, 0.038 left foreground
-- centre tail real, left tail smaller, peak at
the parsed panel (no panel/camera move). Landed
the lobe as a factorial A/B arm only:
welcome_shaders floor_spec_on (directSpecSum,
direct_spec single source, same form/gain as
body; default off emits nothing, composite /
planar-off / bloom md5 bit-identical to
baseline), welcome-main-floor-spec variant,
run_floor_spec delta gate, floor-spec byte cell
in welcome_probe.ml, CPU floor-lobe ordering
selftest. Measured (SwiftShader software
Vulkan, not real GPU, 854x480): delta mean
+0.030521 abs mean 0.030521 px 159072 (pure
brightening), zone 38.54 -> 60.94 vs bob 39.59
(+22.40), bands vs bob left +39.9 / streak
+65.0 / centre -7.3 / x450-600 -1.7 / right
+15.2, p999 143.7 -> 182.2 (bob 207.1),
reflection plainly visible, planar-off none,
bloom glow 0.02800 halo 53566 nonzero
unchanged. Decision: centre closes half its
gap (-14.7 -> -7.3) but the lobe stacks over
the planar panel estimator on left/streak/
right and zone overshoots +21.4, so floor
direct-spec does NOT ship default; the arm
stays as the measured partition evidence. A
ship form needs a true partition between the
direct lobe and the planar panel estimator
(not a gain trim), registered residual.
Selftest 167 -> 168, welcome checks 35 -> 36,
gpu_probe 7 green. Three welcome attempts
segfaulted in SwiftShader at the blur-rough
draw under 8-line memory pressure (available
<1G, shader unchanged there), green on retry
twice with identical numbers, registered.
Negative probes: floor-lobe threshold mutation
trips selftest (direct spec floor lobe shape,
exit 1, restored); bad ICD BLOCKED exit 3
frame mtime unchanged.
Residual: centre -14.7 panel scene skew +
direct/planar specular partition, left +8.1,
zone -0.17, mip-chain colour bleeding across
silhouettes, envAtlas floor face flat diffuse
in cubemap capture, surfel/sunlight blocked,
real GPU unverified; frames build/ only, bob
traced sole acceptance.

Floor source-partition + env-atlas floor bake
round (line 4): diagnosis first -- baseline
exact selftest 168, reflect+bloom zone 39.42
vs bob 39.59, bands left +8.1 / streak +7.2 /
centre -14.7 / x450-600 -2.6 / right +0.6;
stacked floor-spec arm zone 60.94. The lobe
double-counts the panels (emissive geometry
in planar capture + analytic direct GGX);
offline audit: direct delta left +32.1 /
streak +61.9 / centre +7.4 / right +14.6
byte, coverage/share weights cannot fix both
bands (left/centre puv inside capture, blurLum
panel share ~0.03 foreground), sharpening
concentrates into the over streak and kills
the centre tail. Landed the true source
partition as a measured A/B arm
(floor_partition.rt shares partition-of-unity
CPU reference): partition capture renders
panel geometry non-emissive (kind 3 emissive
exactly 0, logo/sparkle exact 1), direct lobe
owns panels, geometry/background planar,
uncovered lobe env; capture created lazily
at its last variant (extra capture before
composite segfaulted SwiftShader at composite
draw under 8-line memory pressure, baseline
green control exact, registered). Shipped:
env-atlas/volume capture floor shades the
true floor form (direct diffuse + SH, direct
panel lobe, env spec previous bounce; bounce
1 env off exact), was flat albedo x 0.28.
Measured (SwiftShader software Vulkan, not
real GPU, 854x480, welcome 37 checks):
partition delta mean +0.021590 abs 0.023453
px 158756, zone 59.83 vs stacked 61.01 / on
38.62 / bob 39.59, bands vs bob left +39.9 /
streak +58.3 / centre -7.2 / x450-600 -1.6 /
right +15.2, p999 167.2 (stacked 182.2);
partition removes only streak -6.7 byte vs
stacked, left/centre/right identical -- the
planar panel estimator is small next to the
direct allocation (~8x in streak delta), so
the direct lobe allocation/shape (diffuse/
body-calibrated weights) over-reads the
floor foreground and the arm does NOT ship
default. Env bake: bounce gain +0.0326/
+0.0471 (baseline +0.0022/+0.0024, floor
radiance now gathers), volume spread 0.0502
(baseline 0.0469), on zone 38.54 -> 38.62,
reflect+bloom 39.42 -> 39.50 vs bob 39.59
(centre -14.7 -> -14.5, left +8.1 held,
right +0.6 -> +0.7 small regression
registered), planar +15.58 p999 gap +41.9
reflection plainly visible planar-off none,
bloom glow 0.02800 halo 53566 nonzero.
Selftest 168 -> 171, welcome checks 36 -> 37,
gpu_probe 7 green reflect contrib 0.1159.
Welcome segfaulted repeatedly in SwiftShader
at varying variant draws under 8-line memory
pressure (available <1G; baseline control
green exact), green on retry, registered.
Negative probes: partition share mutation
trips selftest (floor partition source
shares, exit 1, restored); bad ICD BLOCKED
exit 3 frame mtime unchanged.
Residual: centre -14.5 panel scene skew,
left +8.1, direct-lobe floor allocation
over-read (partition arm evidence, not
shipped), zone -0.09, mip-chain colour
bleeding across silhouettes, surfel/sunlight
blocked, real GPU unverified; frames build/
only, bob traced sole acceptance.

Floor disc-integral lobe round (line 4):
diagnosis first -- baseline exact selftest
171, welcome 37, on zone 38.62 reflect+bloom
39.50 vs bob traced 39.59, bands left +8.1 /
streak +7.2 / centre -14.5; partition arm
zone 59.83 bands left +39.9 / streak +58.3 /
centre -7.2. The legacy direct allocation
counts finite emitter size twice: taps
integrate the panel AND alpha_eff^2 =
alpha^2 + r^2/d^2 broadens the lobe, so its
GGX tail reads alpha_eff^2/alpha^2 (~1000x
at floor rough 0.07) too fat -- offline
factor mirror 1.034 / centre 0.058 / left
0.038, grid mean 0.120. Landed the physical
disc integral in direct_spec (CPU
floor_disc_factor + GLSL directSpecFloorSum,
single source): L * sum F G D_sub/(4 ndv) *
domega_tap, domega = area*w*emit/d^2, D_sub
sub-panel broadening alpha^2 +
(area*w/pi)/d^2, Gauss-Legendre 3x3 taps,
body visibility once at panel centre, L =
panel emissive radiance (SOFT_L/R_EM, the
radiance the partition capture removes;
front fill scaled by parsed intensity-per-
area ratio 0.1). Offline mirror 0.373 (n3)
-> 0.450 (n9) vs L*F 0.435, centre/left
tail 0.0020/0.0012. Floor-spec/partition
arms only; default composite/planar-off/
bloom md5 bit-identical to baseline, env
bake gain +0.0326/+0.0471 unchanged.
Measured (SwiftShader software Vulkan, not
real GPU, 854x480, welcome 37 checks):
floor-spec delta +0.008458 px 49060 (legacy
+0.030521/159072), zone 61.01 -> 43.10 vs
bob 39.59; partition delta -0.000473 abs
0.004694 px 48681 (legacy +0.021590/
0.023453/158756), zone 59.83 -> 40.69
(+1.10 vs bob), bands left +39.9 -> +11.3 /
streak +58.3 -> +9.6 / centre -7.2 -> -14.3
(legacy tail was masking the panel scene
skew; on centre -14.5) / x450-600 -3.1 /
right +1.6, partition streak peak 150.2
bright>150 px 4 (legacy 168.0/6164, bob
212.0/2041 streak). Planar +15.58 p999 gap
+41.9 reflection plainly visible, planar-off
zone 23.04 streak band 17.89 (no reflection),
bloom glow 0.02800 halo 53566 nonzero.
Gate floors re-sized ~55% of measured disc
deltas. Selftest 171 -> 173, gpu_probe 7
green reflect contrib 0.1159. Welcome
segfaulted repeatedly in SwiftShader under
8-line memory pressure (composite/env-off/
floor-spec draws; disc GLSL only in its arms
+ module evict before them + GL3/centre-
visibility shrink from 31799 words), green
on retry with identical numbers, registered.
Negative probes: disc weight mutation trips
selftest (direct spec floor disc form,
exit 1, restored); bad ICD BLOCKED exit 3
frame mtime unchanged.
Residual: centre -14.5 panel scene skew
(never fitted), left +8.1 shipped / +11.3
partition, partition zone +1.10 not shipped
default (estimator now physical; ship
decision needs streak peak/band parity),
mip-chain colour bleeding across
silhouettes, surfel/sunlight blocked, real
GPU unverified; frames build/ only, bob
traced sole acceptance.
## Loud blocked / residuals

- GPU execution still blocked:
  sunlight extraction, irradiance atlas composition,
  (SH extraction/diffuse landed, sh_extract.rt;
  irradiance volume grid bake landed,
  volume_bake.rt; roughness mix-to-SH specular
  landed, env_spec.rt),
  surfel bake passes
  (LightEval/RayBuild/LightPropagate/IrradianceCapture/
  IrradianceOffset/Bounds), viewport display passes.
  (Two-probe influence select + per-probe box
  parallax landed in the welcome GPU sample;
  general N-probe atlas-array select shader stays
  blocked.)
  `*_gpu_blocked()` returns a loud error for those
  faces. Bob traced remains the acceptance truth; no
  probe frame enters preview/similarity/verify.
- Shader-side formulas not in the assigned upstream files
  are CPU reference forms from the shared constants/layout,
  registered unverified against the GLSL: roughness→lod
  mapping, planar forward parallax sample offset, volume
  sample-bias combination, SH irradiance convolution
  factors, low-freq light derivation, octahedral fold
  convention. Exact shader parity needs the shader line.
- f64 CPU surface vs upstream f32 GPU structs (widening,
  same formulas).
- Selection/grid sort final tie-break upstream is pointer
  address; here equal keys keep input order (stable).
- `sphere_layer_count` on an empty scene returns 0,
  verbatim upstream; atlas allocation with 0 layers is
  part of the blocked GPU face.
- Registered in `tools/build.ml` (deps core/std) and
  linked into hb_cli; exec PPMs are build/ artifacts,
  never committed, never preview/ledger.
- Depsgraph/DNA object access, depsgraph recalc flags and
  evaluated-object lookup are host execution; inputs are
  plain structs keyed by caller-supplied u64.
