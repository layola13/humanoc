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
3. `fog(shape=(x, y, z), center=, albedo=)`: the fog is kept in a
   rounded box (a Bevy `FogVolume`'s shape) rather than filling the
   whole scene, and `albedo=` is how much of it scatters on rather
   than absorbs. Outside the box the sky shows as usual.
4. `light(scatter=)`: how much of a light's power the fog takes up.
5. `fog(density="f.png")`: the picture's grey at each point of the box
   is the fog's density there (a FogVolume's density texture; a 2D
   picture is held up through the box).

The patch is three commits on `fog-enhance` (`4e4c7a9`, `4cb7cf4`,
`914d6b4`).

## Evidence

Built with the local Rattle toolchain (`ocaml tools/build.ml bob`),
`selftest: ok`. Compared against an unpatched v1.4 binary
(`/data/tmp/opencode/bob_base2`):

- fog-free scenes byte-identical: 3d_scene, cornell, pbr, bloom_3d,
  animated_material
- fog scenes byte-identical where no lamp is in view: fog_volumes,
  scrolling_fog
- spot beams in fog (`--fast`): dot and dot2 changed, the cone shape
  kept; shaft and vol byte-identical
- after the box: 3d_scene, cornell, pbr, bloom_3d, animated_material,
  fog_volumes, scrolling_fog, volumetric_fog, lightmaps still
  byte-identical; a boxed fog lights only its box (volbox/b4.png vs
  the same fog unbounded, b3.png), and fog_volumes with
  `shape=(2.4, 2.4, 2.6), center=(0, 0, 0.7)` has a lit volume around
  the bunny instead of a grey wash everywhere

The evidence pictures are in `tools/bob-fog-evidence/`: `density.png`
vs `no-density.png` (a fog box with a vertical density picture against
the same fog even), `fog_volume_boxed.png` vs
`fog_volume_unbounded.png` (fog_volumes with a box around the bunny
against the layer filling the scene), `spot_beam.png` (a spot's cone in
fog), and the density picture itself.

What is still not matched to Bevy: a true 3D (voxel) density grid (a 2D
picture held up is what a PNG gives), and per-light volumetric flags
beyond `scatter=`. Matching those exactly also needs Bevy's own renderer
to compare against, which this machine does not have: the refs are not
here, and no Rust/Bevy toolchain is installed.

## Applying

The patch is not committed anywhere yet (the `bob` submodule cannot
carry local commits, AGENTS.md). Apply it to the submodule with

```
git -C bob checkout v1.4
git -C bob apply ../tools/bob-fog-scatter.patch
```

and send it upstream to `bndrwe/bob`, or keep it as a local fork branch.
