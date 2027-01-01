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
`integration`, `module` (semantics), `exec` (CPU froxel
occupancy -> scattering -> integration -> resolve fog
scene), `scene` (SceneDesc wiring: synthetic + PlayCanvas
welcome exp2 fog/twin softboxes + car volumetric
headlight beams with analytic SSS test channel), `composite`
(composite-frame descriptor: preview 320x180 / full
854x480 extent+tile+samples through the params chain,
SSS channel weight registered), `shadow_map`
(per-light 128x128 depth shadow atlas, true outer-cone frustum, cube/body box + floor
occluders, 3x3 PCF sampled in froxel scatter for
welcome/car; synthetic keeps analytic sphere),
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
DC+L1+L2, synthetic constant),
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
45806 core 2523 halo coverage 40326px mean_g 0.002300
max 0.091372 (legacy linear 0.113668, pre-core
0.066007) byte_delta 0.733, car bright 1232 core 240
coverage 1371px mean_g 0.000098 max 0.094702 (legacy
0.153921, pre-core 0.063918) byte_delta 0.078;
factorial legacy/lincut/rollonly/core-off/glow-off
in probe (lincut presses mean/coverage, rejected),
glow-off falls back exactly, GPU halo vs CPU max
diff <= 4.2e-6 full frame SwiftShader), `sss_kernel` (Burley
diffusion kernel + disk gather + formula-generated
64-entry transmit LUT, no table copied; SSS scattering
channel consumed in composite resolve; object-id/depth
rejection gather with renormalisation, CPU + GPU taps
64..128 sharp-edge/constant-preserved), and the GPU
compute face: `gpu_plan` (own GLSL for occupancy /
scatter / integrate / resolve / sss_gather / bloom +
stage and buffer plan, params 2152 floats with bloom
chain at 118..125 + light-probe DC 127..352 + SH L1
352..1027 + SH L2 1027..2152), `gpu_spirv` (own SPIR-V 1.0 compute
emitter; hb_pc_spirv's GLSL frontend loud-blocks
compute/SSBO), `gpu_kernels` (four kernel bodies) +
`gpu_sss` (SSS gather incl. rejection taps) +
`gpu_bloom` (bloom halo gather + centre core kernel,
taps unrolled from bloom.rt constants).
The Vulkan runner (`gpu_sys`/`gpu_device`/`gpu_run`)
is reachable only from the `gpu_main` binary root, so
the library and hb_cli never link libvulkan.

Verify (repo root, precompiled std `.rti`, `--unproved`):

    ocaml -I tools crates/hb_eevee_volume/probe.ml
    ocaml -I tools crates/hb_eevee_volume/gpu_probe.ml

The GPU probe builds via the hb_gpu imports/image/link
chain and dispatches all six kernels on SwiftShader
Vulkan (synthetic preview, welcome preview/full, car
full 854x480 — same modules, frame + SSS channel via
params chain), asserting readback vs CPU (occupied
exact, glow/beam ratio, mean/min transmittance, SSS
gather, SSS twin delta, LUT error bound); evidence
`build/eevee-volume-*-gpu.ppm` + `.txt`, build/ only.
Detail: `docs/EEVEE_VOLUME_EXEC.md`.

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
GLB depth), SSS rejection against a real scene
G-buffer (synthetic surface fields execute; per-pixel
id/depth feed not wired), history reprojection
execution, 3D-texture froxel
layout and real-GPU frame rate are not wired/verified
(analytic spot/occluder shadow, SSBO form, SwiftShader
software Vulkan only).
