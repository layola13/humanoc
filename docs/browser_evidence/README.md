# Browser evidence for the PlayCanvas export

Real Chromium 154 (headless, SwiftShader WebGL 2, no GPU on this sandbox)
rendering the projects `hb_cli playcanvas-project` writes.

| File | Project | What it shows |
|---|---|---|
| `3d_scene.png` | `examples/3d_scene` | World background colour (0.169,0.173,0.184 at strength 1.35 -> rgb 58,60,63), ground disc and cube lit. |
| `input_keyboard_input.png` | `examples/input_keyboard_input` | The scene with the exported input loop's `window.hbInput` after real KeyboardEvents. |
| `uv_default.png` | checker slab, `uv=true` | Picture sampled on the part's UVs (no triplanar override). |
| `box_default.png` | the same slab, `uv=false`, boxScale 2 | Picture through the triplanar `diffusePS` override on `vPositionW`. |
| `box_scaled.png` | same page, boxScale changed to 8 | Same tab, same scene: the picture changes with the projection scale. |

md5 of the slab captures (one tab each, read before the shot):

```
uv_default.png   85800ebf74db59872018455a92e04c29
box_default.png  e2abcc2ffc8b3a90747d2a2f1af05ca8
box_scaled.png   b2dd6cef828bc652db66a466bbefcaef
```

Reading: the boxed and UV projects render differently, and changing only
the `boxScale` uniform of the triplanar material changes the boxed picture
(`box_default` -> `box_scaled`), while the UV project has no `boxScale`
parameter at all and re-captures identically (`uv_default` = a later
re-capture, 85800ebf...). So the triplanar output does reach the
framebuffer and is driven by the projection scale.

Earlier captures of the same pair had equal md5 because the shot script
picked the first tab matching the URL from a list of stale tabs, so it
silently captured the wrong page; the drivers here attach to one tab at a
time and the sequence script does navigation, read, capture, mutate and
capture over a single WebSocket.

The scripts here are the probe drivers used (no `--screenshot` flag: it
never returns on a page whose render loop never idles):

- `capture_seq.mjs` navigate, poll a value, capture, mutate, capture, on
  one tab and one WebSocket.
- `capture.mjs` a fresh tab, read, optional mutation, two captures.
- `navwait.mjs` navigate a tab and poll an expression with short
  per-call timeouts (the renderer only answers between frames).
- `evalpage8.mjs`, `shot_tab.mjs`, `naverr.mjs` evaluate / capture /
  read console events on an already open tab.

Limit: these prove the scene loads, draws, and that the triplanar
projection responds to its scale. They do not prove every mapped surface
matches bob's rendering pixel for pixel -- the register of
approximations (preset mixes as hints, subsurface as diffuse
transmission, fog height as a linear window) stays in each project's
README.
