# playcanvas_car GPU fast frame (line2, 2026-12-31)

Fast frame only: no ray tracing, never preview/gallery/
similarity ledger/verify. bob traced remains the sole
acceptance truth (docs/PLAYCANVAS_FAST_REDO.md criteria).
2D configurator UI excluded, not scored. Upstream has
shadowsEnabled=false for car; no shadow added here.

## Chain

```
ocaml tools/humanoc.ml example playcanvas_car \
  --gpu-scene-out build/gpu-scene/playcanvas_car/scene.json \
  --size 854x480
ocaml tools/gpu_build.ml
VK_ICD_FILENAMES=/opt/meta-chromium/vk_swiftshader_icd.json \
  ./build/hb_gpu_probe \
  --scene-package build/gpu-scene/playcanvas_car/scene.json \
  --planar-floor --size 854x480 \
  --out build/gpu-scene/playcanvas_car/fast_planar.ppm
```

Package: 159 entities, 118 draws, 164466 verts, 642591
indices, 7 lights (4 strip area + 2 headlight spot + env
fill area), 31 materials after exporter dedup (118 stated
-> 31 unique, consumer cap 64), 12 unique embedded
textures (73 part textures deduped, consumer cap 16) +
2 GLB beside. Consumer gate (write + reread) passes.
SwiftShader exit 0, selftest 584 checks, double run
byte-identical (md5 7058858b...), reverse-order and
mutation probes pass in the plain package frame.

Red concept car is the true Khronos CarConcept GLB;
showroom is the true PlayCanvas showroom GLB. gen.ml
splits multi-primitive CarConcept nodes into one node per
bob part (Base/Base_p1; unnamed tire nodes take parent
group + Tire) so every bob part states a package @node;
geometry verified identical (109 parts, V/F/bbox) and
Extract equivalence ok (245 semantic lines), bob traced
verify ok (118 parts / 7 lights).

## Reflection

Planar, upstream form: one reflection plane at the
platform top (y=0.12, metallic 0.85, roughness 0.12),
showroom floor (y=0, metallic 0.7) shares it. The planar
consumer now groups reflective slabs within 0.25 m plane
height (mask + reflection-drop cover the whole group;
composite Fresnel/roughness read the primary slab).
Floor pixels 82692/409920 (20.2%), changed 78226, mean
delta 46.7B, floor mean RGB (60.4,52.6,39.1) vs main
frame (5.1,4.0,3.0), non-floor moved 0, CPU mirror err
0.000B, composite rerun byte-identical. Panel
reflections read in floor/platform; car reflection under
the car stays faint (steep-angle Fresnel + dark base).

## Wall brightness calibration (user steer)

First GPU frame walls were near black (wall-gap luma
1.0-1.2 vs bob traced 20.7, upstream thumbnail 17.9):
the package fragment has no env/GI and emissiveTexture
is dropped, so walls read only the flat emissiveFactor.
Calibration uses that channel asymmetry, registered here
only, traced parameters unchanged: gen.ml raises the
flat emissiveFactor/strength the fast frame reads and
compensates bob (which reads factor x map x strength)
with dark flat maps in the showroom lightmap slots.

- Wall [0.13,0.1,0.068] -> [1,0.85,0.6] x strength 1.6,
  bob map byte 75
- Ceiling [0.09,0.072,0.05] -> [0.55,0.45,0.32], map 140
- Floor/platform emissive -> [0.5,0.42,0.33], map 54
- Panel strength 7.5 -> 22, gradient map /1.62

Map bytes are empirically tuned: bob traced spp4 after
calibration mean luma 51.94 vs 51.66 before, wall-gap
20.39 vs 20.67, panel 153.4 vs 151.8 — traced frame
unchanged within noise. Fast wall-gap 1.01 -> 16.22
(bob 20.67, upstream 17.94).

## Quantified comparison (854x480, luma regions)

| metric | GPU fast+planar | bob traced spp4 | upstream thumb |
|---|---|---|---|
| mean luma | 41.12 | 51.66 | 45.90 |
| p50 / p95 | 16 / 131 | 19 / 180 | 24 / 165 |
| dark<32 | 0.710 | 0.648 | 0.595 |
| red px | 0.0160 | 0.0332 | 0.0283 |
| wall-gap | 16.22 | 20.67 | 17.94 |
| panel | 130.59 flat | 151.80 (131/176) | 113.65 (75/174) |
| car-red | 14.86 | 82.59 | 21.94 |
| canopy | 9.47 | 19.77 | 45.28 |
| floor region | 4.95 | 13.95 | 31.01 |
| ceiling region | 10.56 | 9.81 | 87.54* |

*upstream ceiling region is the bright strip band in the
320x240 thumbnail framing, not comparable directly.

## Residuals (registered, not faked)

- No env IBL/GI in the package fragment: car paint dark
  (car-red 14.86 vs bob 82.59; clearcoat x16 parts
  dropped), canopy near black, red coverage half of bob.
- Dropped channels, loud-counted at export: emissiveTexture
  x48 (panel gradient flat in fast), occlusionTexture x101,
  transmission x5 (glass normalized to tinted opaque in
  gen.ml; bob keeps transmission), clearcoat x16,
  KHR_texture_transform (normal x45, baseColor x4),
  normalTexture.scale x18.
- Panel reflection sharper/brighter than upstream blur;
  per-slab Fresnel inside the group not stated (primary
  slab material for both).
- bounds_delta 1-2.5 on car parts (producer bounds use
  node TRS only, consumer walks ancestors).
- Configurator / hinge / cabin flight / idle orbit
  blocked as before; no shadow (upstream off); true-GPU
  fps unverified (SwiftShader, no fps reported).
- Export path depends on in-flight dirty-tree work
  (texture/emissive package channels) plus line2 small
  fixes riding that tree: glb_bounds dropped-channel
  registry + emissive strength consumption, exporter
  material/texture dedup, sub-byte PNG decode, dark-clear
  verify collision, planar multi-slab group, pass
  descriptor 4 bindings. HEAD alone cannot export the
  car package yet.
