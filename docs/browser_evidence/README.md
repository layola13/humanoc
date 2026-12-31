# Browser evidence for the PlayCanvas export

Real Chromium 154 (headless, SwiftShader WebGL 2, no GPU on this sandbox)
rendering the projects `hb_cli playcanvas-project` writes.

| File | Project | What it shows |
|---|---|---|
| `3d_scene.png` | `examples/3d_scene` | World background colour (0.169,0.173,0.184 at strength 1.35 -> rgb 58,60,63), ground disc and cube lit. |
| `input_keyboard_input.png` | `examples/input_keyboard_input` | The scene with the exported input loop's `window.hbInput` after real KeyboardEvents. |
| `uv_sampled.png` | a slab with `texture=...;uv=true` | Picture sampled on the part's UVs. |
| `box_projected.png` | the same slab with `uv=false` | Picture through the triplanar `diffusePS` override on `vPositionW`. |

The scripts here are the probe drivers used in the browser (no
`--screenshot` flag: it never returns on a page whose render loop never
idles):

- `capture.mjs` opens a fresh tab at a URL, reads a value, optionally
  mutates the scene, and captures the same tab twice (CDP
  `Page.captureScreenshot` with `fromSurface: false`, the only capture
  that returns on software GL).
- `navwait.mjs` navigates a tab and polls an expression with short
  per-call timeouts (the renderer only answers between frames).
- `evalpage8.mjs`, `shot_tab.mjs`, `naverr.mjs` evaluate / capture /
  read console events on an already open tab.

Honest limit: the two slab captures have the same md5 at every probed
angle even when the triplanar `boxScale` uniform is changed, so these
pictures prove the scene loads and draws, not that every mapped surface
differs pixel-for-pixel from its approximation. The projection parameter
was verified to be bound (`material.parameters.boxScale`) and the shader
compiles (no exception), but the slab's visible shading is dominated by
lighting, so the picture difference could not be isolated this way.
