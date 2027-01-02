# hb_eevee_volume

EEVEE volumetric (Frostbite froxel) semantics + CPU and
GPU compute execution in Rattle, eevee branch line 5/8.
Learned from Blender `eevee_volume.{hh,cc}` +
`eevee_volume_shared.hh` and `eevee_subsurface`
(GPL-2.0-or-later, reference read-only, no code or LUT
data copied). bob traced remains the sole acceptance
truth; eevee/GPU frames never enter preview/similarity
ledgers.

Modules: `grid`, `depth`, `properties`, `occupancy`,
`integration` (prefix integration + resolve sampling:
XY bilinear between froxel column centres, Z exact
partial-slice step T = T_a*r^f / L factor (1-r^f)/(1-r)
with r = T_b/T_a under the constant-source/extinction
slice model -- the linear 3D-texture Z mix over-read
T by mae 0.0044 / max 0.031 at slice optical depth 1.2,
partial form exact at f32 rounding, exp_z_audit;
CPU + GLSL + SPIR-V three faces), `module`
(semantics), `exec` (CPU froxel
occupancy -> scattering -> integration -> resolve fog
scene), `scene` (SceneDesc wiring: synthetic + PlayCanvas
welcome exp2 fog/twin softboxes + car volumetric
headlight beams with analytic SSS test channel), `composite`
(composite-frame descriptor: preview 320x180 / full
854x480 extent+tile+samples through the params chain,
SSS channel weight registered), `shadow_map`
(per-light 128x128 depth shadow atlas, true outer-cone
frustum, cube/body box + floor occluders, PCSS sampled
in froxel scatter for welcome/car: dense 9x9 blocker
search + sparse outer ring to +-8 texels at step 2
(area weight 4, gated by the dense-window radius
estimate +1 so small penumbrae are bit-unchanged;
dense 17x17 rejected on unrolled SPIR-V tap cost)
over the capped penumbra footprint (search radius =
penumbra radius by similar triangles; the old 3x3
window returned exactly lit inside the true penumbra)
-> average blocker depth -> similar-triangles penumbra
radius for the descriptor emitter/panel radius
(welcome 0.38, car 0.07; representative 2.50/2.81
texels, cap 8) -> disc-marginal weighted PCF taps
i*radius/6 (i=-5..5, w=sqrt(1-(i/6)^2), each tap
bilinear in visibility over its 2x2 texels, weights
sum to 1 per tap, uniform fields exact; continuous
limit is the exact circular-segment disc visibility
-- half-plane oracle audit welcome mae/max/jump
0.0027/0.0106/0.199, car 0.0015/0.0082/0.236, former
cap geometry (true radius 7.0 texels) now inside
cap 8: 0.0079/0.0170/0.109 vs cap-4
0.0673/0.1763/0.1804; new cap2 geometry (radius 14
> cap 8) 0.1206/0.1769/0.109 registered truncation;
jump vs true max slopes 0.181/0.227), contact
hardening + distance
softening; emitter <= 0 is exactly the old 3x3 PCF
point-light twin (inner search subset), no-blocker
exactly lit; synthetic keeps analytic sphere),
`light_probe` (5x3x5 baked SH L2 irradiance grid
sampled trilinearly in froxel scatter, welcome mode 3,
mode 2 = L1 twin; DC replaces the constant ambient
term mean-normalised -- same total energy, spatial
floor-bounce/backdrop/body-colour distribution -- and
the L1 vector + L2 traceless quadrupole enter through
the exact HG phase convolution DC + g*(A.view_dir)
+ g^2*(view_dir^T B view_dir); B derived from the
3/4(1+mu)^2 lobe mixture of the same directional
terms, so DC/L1 are preserved and radiance stays
nonnegative (share bound loud-fails), g = 0
reproduces the scalar grid; no direct-light or bloom
double count; car ambient 0 bakes exact-zero
DC+L1+L2, synthetic constant; magnitude hierarchy at
welcome g=0.3 audited: DC factor span 0.518 >> L1
relative band g*|A|/DC mean 0.055/max 0.088 >> L2
g^2*|B|/DC mean 0.0068/max 0.0118, interpolated
sample positivity swept over the box),
`bloom`
(froxel-glow bloom feed: resolve exports the integrated
in-scatter image alone, soft-threshold bright pass at
scatter-radiance scale 0.014/knee 0.007 + five-level
ring-gather halo radii 2..32px + centre bright-core
peak term (soft excess above core threshold 0.032/
knee 0.007, gain 1.8 inside intensity, rational
soft rolloff cap 0.012 on the core excess converging
the linear-core overshoot, ring intensity partly
restored 2.2 -> 2.35 so coverage/mean recover),
composited over HDR before tonemap; welcome bright
45694 core 2523 halo coverage 40286px mean_g 0.002298
max 0.091369 (legacy linear 0.113659, pre-core
0.066007) byte_delta 0.732, car bright 1232 core 240
coverage 1371px mean_g 0.000098 max 0.094702 (legacy
0.153921, pre-core 0.063918) byte_delta 0.078;
factorial legacy/lincut/rollonly/core-off/glow-off
in probe (lincut presses mean/coverage, rejected),
glow-off falls back exactly, GPU halo vs CPU max
diff <= 4.2e-6 full frame SwiftShader), `sss_kernel` (Burley
diffusion kernel + disk gather + formula-generated
64-entry transmit LUT, no table copied; SSS scattering
channel consumed in composite resolve, surface-coupled:
entry irradiance at the hit point/face normal
(colour*intensity/dist^2 * max(ndl,0) * spot cone
smoothstep(cos_outer, cos_inner, cos(dir, light->hit))
-- same cone form as froxel scatter, CPU + GLSL +
SPIR-V -- * shadow
visibility * path T_light exp(-avg_density *
(albedo+absorption) * dist) per light,
back face exactly 0) + grazing slab
thickness/cos_view capped 3x, replacing the flat
body-centre incident; shadow coupling executed --
per-light visibility from the same dispatch scatter
uses (off exact twin / analytic occluder sphere /
PCSS atlas at a normal-offset point, GPU resolve
atlas binding 5; car body outside both headlight
frustums so car visibility is exactly 1, welcome
light-facing entry 0.779/1.000, analytic occluder
field ratio on the cone variant);
cone coupling executed -- registered car body sits
behind both headlight cones (cone cos -0.83/-0.98 vs
outer 0.883) so its SSS entry/delta is now exactly 0
(was an unphysical positive tint, full-frame delta_r
0.004881), and the nonzero SSS wiring coverage runs
on the cone-aimed `car_sss_cone` descriptor variant
(headlight dirs aimed at the body, test only);
object-id/depth rejection gather with renormalisation,
CPU + GPU taps 64..128 sharp-edge/constant-preserved;
rejection now also runs over the materialised scene
G-buffer -- `gbuffer` id/depth/radiance field from the
same SceneDesc geometry resolve shades, whole-field
no-bleed bound + constant conservation audit, GPU probe
gather outputs 128..640 field/constant twin),
`sss_rgb` + `sss_frame` (per-channel RGB convolve with
diffuse/SSS separation: the G-buffer carries the SSS
exitance component apart from rgb -- rgb = diffuse +
sss, diffuse = cube_color on body, sss exactly 0 on
non-body/welcome, upload stride 8 -- the gather
convolves the sss field alone and resolve adds
w*(gather(sss)-sss) so diffuse is bit-untouched,
audited as diffuse drift + SSS-component energy shift;
wired into the frame loop as a body-only delta before
the volume blend: CPU `render_scene_sss_frame`, GPU
`sss_resolve` stage writing the full-frame delta
resolve consumes; welcome weight 0 delta exactly 0 /
frame bit-identical, cone variant body changed,
registered car delta exactly 0, non-body 0,
scatter/bloom feed untouched),
`temporal` (history reprojection execution: previous
blended source/extinction grid reprojected by previous
basis rotation + shift, q = R p + shift, into the
current froxel lattice, trilinear-sampled, mixed at
the decision-table opacity n/(n+1) capped by
exponential_frame_count -- invalid history/render/
panoramic/reset exactly 0 and the frame bit-identical,
disoccluded froxels keep current exact, stored history
is the blended grid; basis must be a proper rotation,
reflection/scale/shear loud, identity R is exactly the
translation-only twin; CPU scene loop + GPU stage
between scatter and integrate, params 2152..2165
opacity/shift/basis; welcome_temporal two-frame
variant nonzero with 0.01 rad yaw, registered scenes
opacity 0 identity basis; history is GPU-resident:
stage 8 `history_store` copies the blended scatter
grid into a ping-pong history-out buffer every frame
(exact copy, sentinel-audited, registered opacity-0
frames bit-identical), and `welcome_temporal_resident`
runs six frames on one device planned by one
`HistoryAccumulator` state machine (`resident_plan`:
opacity 0 -> 1/2 -> 2/3 -> sampling-reset exactly 0
with resident history present but unsampled, CPU
reset frame bit-identical to its no-history twin ->
1/2 -> 2/3, accumulation restarted from the reset
frame's stored grid; cap-0 render/panoramic/no-
reprojection and explicit invalidate share the
restart) reading only the previous frame's stored
buffer -- history never CPU-uploaded between frames,
GPU frames and final history grid vs the CPU chain),
and the GPU
compute face: `gpu_plan` (own GLSL for occupancy /
scatter / integrate / sss_resolve / resolve /
sss_gather / bloom / temporal +
stage and buffer plan, params 2166 floats with bloom
chain at 118..125 + light-probe DC 127..352 + SH L1
352..1027 + SH L2 1027..2152 + temporal 2152..2165 +
slice_quad 2165), `slice_quad` (two-point Gauss-
Legendre slice-integrated scatter source: lighting
averaged over each slice's ray segment at nodes
mid +- span/(2*sqrt(3)), exact for cubics, props/
extinction stay the segment average so transmittance
is untouched; mode exactly 0 centre / 1 quadrature /
2 node-density-weighted quadrature / 3 mode 2 +
exponential slice integration, partial loud;
registered scenes 0 bit-identical, `car_slicequad`
variant 1 live CPU + GLSL + SPIR-V scatter
emission-select, audit cubic Gauss err 9.5e-7 vs
centre 2.70, inverse-square segment Gauss err
0.0110 vs centre 0.0833; car preview delta vs
registered twin mean_b +4.85e-5 / shaft +6.91e-4,
occupied 138780 and meanT 0.547146 exact both,
bloom bright 148 nonzero; mode 2 `welcome_slicecov`
averages sigma_s(node)*L(node) with the point
density of the same field the segment average
integrates -- mode 1 factored sigma_s(avg) out and
dropped the density/lighting covariance, charging
average density against lighting at nodes outside
the medium on partial-support boundary slices;
covariance audit step-support factored err 0.25 vs
weighted 0.039, correlated ramp factored err 1/3 vs
weighted exact; welcome preview delta vs mode-1
twin mean_r +8.5e-7 / mean_b -4.9e-7 (floor
boundary slices; shaft segment unchanged),
occupied 174640 and meanT 0.924576 exact both,
bloom bright 6062 nonzero; extinction/occupancy
untouched, mode-1 emission word-identical; mode 3
`car_sliceexp` reconstructs the source linearly
through the mode-2 nodes and integrates it exactly
against in-slice extinction -- the plain average
handed to the constant-source step S*(1-T)/sigma
charges the far half at full strength; effective
source avg + (S1-S0)*sqrt(3)*(phi(x)-1/2),
phi = 1/x - 1/(exp(x)-1), x = sigma*h per channel,
constant source and x -> 0 exact; audit at x = 2:
ramp exact vs average err 0.0677 (46% of exact),
growing exp(u) source err 0.0025 vs average 0.1106;
car preview delta vs mode-2 twin mean_r +7e-8 /
shaft +3.8e-7 (per-slice x = sigma*h is small at
sigma 0.04, so the correction is honest-small),
occupied 138780 and meanT 0.547146 exact both,
bloom bright 148 nonzero; CPU + GLSL + SPIR-V
emission-select, registered and mode-1/2 emissions
unchanged),
`gpu_spirv` (own SPIR-V 1.0 compute
emitter; hb_pc_spirv's GLSL frontend loud-blocks
compute/SSBO), `gpu_kernels` (four kernel bodies) +
`gpu_shadow` (PCSS atlas sample SPIR-V mirror) +
`gpu_sss` (SSS gather incl. rejection taps) +
`gpu_bloom` (bloom halo gather + centre core kernel,
taps unrolled from bloom.rt constants) +
`gpu_temporal` (reprojection blend + history-store
kernels + GLSL), `gpu_resident` (six-frame
ping-pong sequence runner with reset frame,
gpu_main only).
The Vulkan runner (`gpu_sys`/`gpu_device`/`gpu_run`)
is reachable only from the `gpu_main` binary root, so
the library and hb_cli never link libvulkan.

Verify (repo root, precompiled std `.rti`, `--unproved`):

    ocaml -I tools crates/hb_eevee_volume/probe.ml
    ocaml -I tools crates/hb_eevee_volume/gpu_probe.ml

The GPU probe builds via the hb_gpu imports/image/link
chain and dispatches all nine kernels on SwiftShader
Vulkan (synthetic preview, welcome preview/full, car
full 854x480 — same modules, frame + SSS channel via
params chain), asserting readback vs CPU (occupied
exact, glow/beam ratio, mean/min transmittance, SSS
gather, SSS twin delta, LUT error bound); evidence
`build/eevee-volume-*-gpu.ppm` + `.txt`, build/ only.
Detail: `docs/EEVEE_VOLUME_EXEC.md`.

Froxel density is the exact partial-slice average of
the field over each slice's own ray segment (same
closed-form integral, CPU scene/exec + GLSL occupancy/
scatter + SPIR-V occupancy/scatter): boundary slices
carry their in-support fraction instead of centre-
parity full/zero (optical depth was off by up to half
the slice; car far slices are metres thick), varying
fields are segment-averaged instead of centre-sampled,
and occupancy is avg > 0 on all faces. Lighting is
centre-sampled in registered scenes; slice_quad mode
1 (car_slicequad variant) integrates the source over
the segment by two-point Gauss quadrature instead
(source variation across thick far slices averaged,
extinction unchanged), mode 2 (welcome_slicecov)
weights each node by its point density so the
averaged source is avg(sigma_s*L), covariance
included (boundary slices: a node outside the
medium contributes exactly 0), and mode 3
(car_sliceexp) integrates the linear source
reconstruction exactly against in-slice extinction
instead of pricing the plain average as constant.

Volumetric light transmittance T_light =
exp(-avg_density * (albedo+absorption) * dist) now
extinguishes the direct beam
in froxel scatter (exec/scene CPU + GLSL + SPIR-V,
avg_density = exact closed-form segment integral
of the density field on the light->receiver segment
-- box slab x exp/exp-sin antiderivatives + blob
chord x quadratic, zero outside volume support --
replacing the 4-point midpoint quadrature that
quantized partial support to quarters and missed
thin blobs entirely / charged 7.5x on a midpoint
hit) and at the SSS entry (same per-light integral,
density_scale coupled through scene resolve +
G-buffer + convolve delta): exact for homogeneous
and varying-density fields alike; vacuum is exactly
the previous form, ambient/probe indirect carries
no T_light (already travelled).

Volumetric emission now executes: the properties
emission channel was stored/validated/additive but
never entered scene/GPU scatter. SceneDesc carries
an emission coefficient e (params 2166..2169,
registered scenes exactly 0, frames bit-unchanged);
source += density * e per froxel -- isotropic Le,
no phase/shadow/T_light/light-scale, density-coupled
so vacuum emits exactly 0 and slice modes 1/2/3 use
the factored/node point density like sigma_s.
CPU scene + GLSL + SPIR-V emission-select
(kernel_scatter_emission, registered module
word-identical). car_emission variant (warm analytic
test coefficient, upstream declares none) vs car
twin: occupied/transmittance exact, warm-ordered
delta, bloom nonzero; homogeneous-slab oracle
L = e/(albedo+absorption) * (1-exp(-sigma*L)) and
density-doubling saturation pinned in selftest.

Bevy `volumetric_fog` example now renders on eevee
(`--scene volumetric_fog`, user ask: the
`preview/png/volumetric_fog.png` scene through the
froxel pipeline; frame in `build/` only, never
preview/ledger, bob traced sole acceptance).
Descriptor truth from
`examples/volumetric_fog/volumetric_fog.humanoc`:
camera fov 45, FogVolume sigma_ext 0.06
(= 0.1*(0.3+0.3), albedo/absorption 0.5/0.5 so
sigma_s 0.03), asymmetry 0.5, ambient 0, warm sun
+ red point in view space, slice mode 3, shadow
atlas, bloom live. Registered residuals: the
descriptor carries only 2 lights, so the white
spot is omitted (sun shafts + red halo ship);
directional sun is a finite cone at the slat
opening (no separated slat columns, panel slot
blob); red point is a wide spot into the hall (no
omni shadow tile); hall GLB is floor + far cube +
checker backdrop analytic proxies (no walls/roof/
normal map).

Residuals (loud, not faked): bloom halo is a direct
multi-radius ring gather, not a mip-pyramid
downsample/upsample chain (true pyramid passes
blocked); scatter-only feed (panel/scene emissive
bloom belongs to the post chain, not double-counted
here); `VolumeModule::execute`
still errors (`GPU_BLOCKED`) — GPU execution lives in
the standalone gpu_main binary, not yet wired back
into the semantic module; light-probe SH L2 grid now
executed in scatter (welcome; L2 only, no L3+; baked
from analytic proxies, not a captured cubemap/true
GI bake; shadow
atlas likewise analytic occluder proxies, not true
GLB depth; PCSS penumbra cap 8 texels still truncates
wider true penumbrae -- cap2-geometry (radius 14)
oracle audit mae/max/jump 0.1206/0.1769/0.109,
registered), SSS entry now direct cone+shadow+volume
plus indirect ambient/probe exact SH cosine moments
DC/4+(A.n)/6+(n^T B n)/16 (ambient/4 twin, car exact
0, welcome_sss variant nonzero; docs section);
rejection executes over the
materialised analytic-geometry G-buffer; cross-line
deferred/GLB G-buffer merge not wired -- body is still
the analytic cube proxy; temporal basis rotation now
executes (previous_desc box is the mapped-corner AABB,
floor/cube axis-aligned forms exact only for yaw /
small angles, registered; history is GPU-resident
SSBO ping-pong across frames, not yet a 3D-texture
image with hardware trilinear), 3D-texture froxel
layout and real-GPU frame rate are not wired/verified
(analytic spot/occluder shadow, SSBO form, SwiftShader
software Vulkan only); slice quadrature/covariance/
exp integration is live only on the car_slicequad/
welcome_slicequad/welcome_slicecov/car_sliceexp
variants, emission only on car_emission (registered
coefficient 0; enabling either in a registered
scene needs its own bob-side calibration call;
welcome ambient/probe source makes the covariance
delta measurable at the floor boundary, car ambient
0/cone-only does not) -- the synthetic exec oracle stays
centre-form, two-point Gauss does not integrate
shadow/cone discontinuities inside a slice exactly
(smooth variation only; mode 3's linear
reconstruction inherits that limit), and node point density
inherits the field's wisp form (wisp_amp > 0.5 would
make the field itself negative in troughs, as the
segment average already does; registered/variant
descriptors carry 0).
