# hb_eevee_volume

EEVEE volumetric (Frostbite froxel) semantics + CPU
execution in Rattle, eevee branch line 5/8. Learned from
Blender `eevee_volume.{hh,cc}` + `eevee_volume_shared.hh`
and `eevee_subsurface` (GPL-2.0-or-later, reference
read-only, no code or LUT data copied); style follows
`crates/hb_pc_core/src/lib.rt`. bob traced remains the
sole acceptance truth; eevee frames never enter
preview/similarity ledgers.

Modules: `grid` (froxel sizing/tile fallback, texture plan,
dispatch), `depth` (integration range, exponential
depth<->froxel mapping, jitter), `properties`
(scattering/extinction/emission/phase, additive combine,
HG source term), `occupancy` (1-bit/froxel bitfield +
hit-list parity prepass model), `integration` (prefix
integration, resolve blend, history table), `module`
(VolumeModule lifecycle + stage plan), `exec` (CPU froxel
execution: occupancy -> scattering -> integration ->
resolve, synthetic fog scene to PPM), `sss_kernel`
(Burley diffusion kernel CPU evaluation + disk gather,
formula-generated, no LUT).

Verify (repo root, precompiled std `.rti`, `--unproved`):

    ocaml -I tools crates/hb_eevee_volume/probe.ml

Renders `build/eevee-volume-fog.ppm` (320x180) and
cross-checks PPM bytes + SSS kernel points against
analytic oracles in OCaml. Detail: `docs/EEVEE_VOLUME_EXEC.md`.

Residuals (loud, not faked): GPU execution of all four
stages is BLOCKED (`VolumeModule::execute` always errors;
`exec` is a CPU reference, not a GPU backend), SSS
transmit LUT is not copied and not yet formula-derived
(`SSS_TRANSMIT_BLOCKED`), scatter-pass light-probe/shadow
atlas sampling and history reprojection execution are
not wired (analytic spot/occluder shadow only).
