# playcanvas_hdr pc-render

The HDR example scene drawn for real through the PlayCanvas
lit program on hb_gpu/SwiftShader — not bob, not a preview,
never in the similarity ledger (bob traced stays the sole
acceptance truth; GPU frames enter no preview/gallery/verify).

Chain:

1. `extract_scene.ml` (OCaml glue) reads the part list from
   `../playcanvas_hdr.humanoc`, expands the 51 true-asset
   parts from the baked GLBs (world vertices — gen.ml baked
   the transform chains — PBR factors, diffuse/emissive PNG
   textures decoded to RGBA via ffmpeg; the tree has no PNG
   decoder, missing ffmpeg fails loudly) into
   `build/pc-render-hdr/scene.bin` (generated, uncommitted).
   The vignette billboard part is excluded: it is a registered
   bob compensation for the blocked CameraFrame vignette pass,
   not pc scene geometry.
2. `pc_render_main.rt` builds one standard-material lit
   variant (diffuse+emissive textured frontend via
   `apply_standard_frontend`, ENVATLASHQ reflection /
   ENVALATLAS ambient, one directional fill, scene defines
   TONEMAP=ACES GAMMA=SRGB FOG=NONE, exposure 1.2), assembles
   the lit VS/PS, lowers both stages through hb_pc_spirv,
   links via hb_gpu `spirv_lit_link`, packs per-draw uniforms
   by reflected member name (unknown member/sampler/attribute
   is loud, never zero-fed).
3. `pc_render_device.rt` / `pc_render_handles.rt` /
   `pc_render_submit.rt` draw all 51 parts with depth into
   854x480 on SwiftShader (single submit, readback to PPM).
4. `build_pc_render.ml` drives extract + compile (gpu_build
   deps cached + this crate, Rattle `--unproved`, precompiled
   std `.rti`) + run with phase-marker timestamping + PNG and
   a side-by-side composite against the bob preview
   (left pc-render, right bob; comparison only).

Run from the repo root:

```
ocaml -I tools examples/playcanvas_hdr/pc_render/build_pc_render.ml <out_dir>
```

Scene values, labelled: upstream HDR has no light entity
(helipad envAtlas + exposure 1.2 only). The env atlas image
is not sampled (atlas layout / RGBP decode blocked, named):
`scene_envAtlas`/`scene_skybox` read constant grey-blue, and
one directional fill from the host fill position
(`../main.rt` HOST_FILL) stands in for env directionality.
Camera is the host calibrated framing (HOST_CAMERA, bob z-up
to pc Y-up), fov 80, far 1500.

Blocked, named, not faked: HDR present / colorLUT / bloom /
vignette post chain, true envAtlas sampling, alpha-BLEND
glass (degenerated in the bake, as in bob),
transmission/refraction, shadows (no shadow-casting light
upstream), MSAA samples 4 and texture mips (single sample,
linear/no-mip here — visible aliasing vs bob).

First measured run (2027-01-01, SwiftShader CPU Vulkan,
854x480, 51 draws / 356235 vertices / 8 textures):
extract 7.8s (ffmpeg PNG decode dominates), compile
0.96s deps (cached) + 0.93s this crate, lowering 5ms,
upload 172ms, draw submit->fence 784ms (includes texture
upload copies in the same command buffer), run total 1.15s.

Second measured run (2027-01-01, line7 rerun, SwiftShader CPU
Vulkan, same 854x480 / 51 draws): full driver 11.3s wall
(extract 4.0s, compile deps 2.6s + crate 1.8s, run 1.75s,
png+composite 0.75s); in-run lowering 6ms, link 1ms, upload
175ms, draw submit->fence 1.175s. Bare binary three runs
1.190/0.980/1.167s wall, frames byte-identical (md5
06d08bd576d3a978ffd7566d1290e327). No ICD: loud BLOCKED
exit 2, no bob fallback (probed). Vs bob traced preview
(quantified comparison only, not a similarity score): pc
mean RGB 121.0/129.0/136.8 vs bob 122.4/125.0/128.2 (pc
bluer), MAE 11.86/12.20/16.16 avg 13.41, RMSE 19.51,
pixels maxdiff<=16 55.8%, <=32 87.9%. Visible residuals:
aliasing (no MSAA4/mips), cooler cast, thinner neon, no
bloom. Frames + report copied to
~/workspace/proactivity/2027-01-01-hdr-fastpl/ (outside the
repo, never preview/gallery/ledger). Note: this example
runs via this pc_render driver; the `humanoc.ml --fastpl`
flag itself is still unwired (docs/FASTPL.md contract).
