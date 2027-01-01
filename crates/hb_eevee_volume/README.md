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
welcome exp2 fog/twin softboxes), `composite`
(composite-frame descriptor: preview 320x180 / full
854x480 extent+tile+samples through the params chain,
SSS channel weight registered), `sss_kernel` (Burley
diffusion kernel + disk gather, formula-generated, no
LUT), and the GPU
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
Vulkan (synthetic preview, welcome preview, welcome
full 854x480 — same modules, frame via params chain),
asserting readback vs CPU (occupied exact, glow/shaft
ratio, mean/min transmittance, SSS gather); evidence
`build/eevee-volume-*-gpu.ppm` + `.txt`, build/ only.
Detail: `docs/EEVEE_VOLUME_EXEC.md`.

Residuals (loud, not faked): `VolumeModule::execute`
still errors (`GPU_BLOCKED`) — GPU execution lives in
the standalone gpu_main binary, not yet wired back
into the semantic module; SSS transmit LUT is not
copied and not yet formula-derived
(`SSS_TRANSMIT_BLOCKED`); scatter-pass light-probe/
shadow-atlas sampling, SSS object-id/depth rejection,
history reprojection execution, 3D-texture froxel
layout and real-GPU frame rate are not wired/verified
(analytic spot/occluder shadow, SSBO form, SwiftShader
software Vulkan only).
