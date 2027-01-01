# hb_eevee_volume

EEVEE volumetric (Frostbite froxel) semantics in Rattle,
eevee branch line 5/8. Learned from Blender
`eevee_volume.{hh,cc}` + `eevee_volume_shared.hh`
(GPL-2.0-or-later, reference read-only, no code copied);
style follows `crates/hb_pc_core/src/lib.rt`.

Modules: `grid` (froxel sizing/tile fallback, texture plan,
dispatch), `depth` (integration range, exponential
depth<->froxel mapping, jitter), `properties`
(scattering/extinction/emission/phase, additive combine,
HG source term), `occupancy` (1-bit/froxel bitfield +
hit-list parity prepass model), `integration` (prefix
integration, resolve blend, history table), `module`
(VolumeModule lifecycle + stage plan).

Verify (repo root, precompiled std `.rti`, `--unproved`):

    ocaml -I tools crates/hb_eevee_volume/probe.ml

Residuals (loud, not faked): GPU execution of all four
stages is BLOCKED (`VolumeModule::execute` always errors;
no voxelize/scatter/integrate/resolve backend), light/probe/
shadow evaluation inside the scatter pass is CPU-semantic
only, matrices (winmat/wininv/history reprojection) are
represented by their depth/jitter parameters only, and the
crate is not yet wired into `tools/build.ml`/`hb_cli`
(line-local path only).
