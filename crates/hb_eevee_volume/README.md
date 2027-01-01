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
welcome/car; synthetic keeps analytic sphere), `sss_kernel` (Burley
diffusion kernel + disk gather + formula-generated
64-entry transmit LUT, no table copied; SSS scattering
channel consumed in composite resolve), and the GPU
compute face: `gpu_plan` (own GLSL for occupancy /
scatter / integrate / resolve / sss_gather + stage and
buffer plan), `gpu_spirv` (own SPIR-V 1.0 compute
emitter; hb_pc_spirv's GLSL frontend loud-blocks
compute/SSBO), `gpu_kernels` (five kernel bodies).
The Vulkan runner (`gpu_sys`/`gpu_device`/`gpu_run`)
is reachable only from the `gpu_main` binary root, so
the library and hb_cli never link libvulkan.

Verify (repo root, precompiled std `.rti`, `--unproved`):

    ocaml -I tools crates/hb_eevee_volume/probe.ml
    ocaml -I tools crates/hb_eevee_volume/gpu_probe.ml

The GPU probe builds via the hb_gpu imports/image/link
chain and dispatches all five kernels on SwiftShader
Vulkan (synthetic preview, welcome preview/full, car
full 854x480 — same modules, frame + SSS channel via
params chain), asserting readback vs CPU (occupied
exact, glow/beam ratio, mean/min transmittance, SSS
gather, SSS twin delta, LUT error bound); evidence
`build/eevee-volume-*-gpu.ppm` + `.txt`, build/ only.
Detail: `docs/EEVEE_VOLUME_EXEC.md`.

Residuals (loud, not faked): `VolumeModule::execute`
still errors (`GPU_BLOCKED`) — GPU execution lives in
the standalone gpu_main binary, not yet wired back
into the semantic module; scatter-pass light-probe
sampling (shadow atlas now executed on analytic
occluder proxies, not true GLB depth), SSS
object-id/depth rejection,
history reprojection execution, 3D-texture froxel
layout and real-GPU frame rate are not wired/verified
(analytic spot/occluder shadow, SSBO form, SwiftShader
software Vulkan only).
