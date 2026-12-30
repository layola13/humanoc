# bob fog-scatter patch

`tools/bob-fog-scatter.patch` is a patch on bob v1.4 (`bob/` submodule,
official `bndrwe/bob`), made on the local branch `fog-enhance`.

What it changes (`src/render.rt`):

1. `trace`: the fog's in-scattering (`halo`) runs for every `fog()`,
   not only after weather (`snow()`/`rain()`/`fog(density)`) set
   `air.lit`. A plain `fog()` is fog too, so its lamps show as halos
   and beams. The weather's drifting banks and ground snow stay in
   `halo`, read from `air`.
2. `halo`: a spot's contribution is masked by the same
   `cos_out..cos_in` blend as its surface term, so the beam is the
   cone the spot shines instead of a round halo.

## Evidence

Built with the local Rattle toolchain (`ocaml tools/build.ml bob`),
`selftest: ok`. Compared against an unpatched v1.4 binary
(`/data/tmp/opencode/bob_base2`):

- fog-free scenes byte-identical: 3d_scene, cornell, pbr, bloom_3d,
  animated_material
- fog scenes byte-identical where no lamp is in view: fog_volumes,
  scrolling_fog
- spot beams in fog (`--fast`): dot and dot2 changed, the cone shape
  kept (dot_new.png); shaft and vol byte-identical

The change is an in-scattering improvement, not a full match of Bevy's
`VolumetricFog`/`FogVolume`: bob still has no fog-volume shape, density
texture, or per-light volumetric parameters.

## Applying

The patch is not committed anywhere yet (the `bob` submodule cannot
carry local commits, AGENTS.md). Apply it to the submodule with

```
git -C bob checkout v1.4
git -C bob apply ../tools/bob-fog-scatter.patch
```

and send it upstream to `bndrwe/bob`, or keep it as a local fork branch.
